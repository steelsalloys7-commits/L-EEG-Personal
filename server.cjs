'use strict';
// Local-only dev/ODM server. Default: http://127.0.0.1:8420
//   GET /api/health  real service health (static root readable, ODM runtime readable)
//   GET /api/state   validated contents of the ODM runtime (.odm_runtime); 503 if absent
// Static files: index.html and public/ only. No LAN exposure unless ODM_ALLOW_LAN=1.
const http = require('http');
const fs = require('fs');
const path = require('path');

const ROOT = fs.realpathSync(__dirname);
const PUBLIC_DIR = path.join(ROOT, 'public');
const DEFAULT_PORT = 8420;
const SCHEMA = 'STEELS-ODM-TOPOLOGY-v1';
const GATE_VALUES = new Set(['ON', 'OFF']);
const MAX_QUERY_LEN = 200;
const MAX_JSON_BYTES = 256 * 1024;
const LOOPBACK_HOSTS = new Set(['127.0.0.1', '::1', 'localhost']);

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.txt': 'text/plain; charset=utf-8'
};

function resolvePort(env) {
  const raw = env.ODM_PORT || env.DEV_PORT;
  if (raw === undefined || raw === '') return DEFAULT_PORT;
  const n = Number(raw);
  if (!Number.isInteger(n) || n < 1 || n > 65535) {
    throw new Error(`invalid port: ${raw}`);
  }
  return n;
}

function resolveHost(env) {
  const host = env.ODM_HOST || '127.0.0.1';
  if (!LOOPBACK_HOSTS.has(host) && env.ODM_ALLOW_LAN !== '1') {
    throw new Error(`refusing non-loopback host ${host}; set ODM_ALLOW_LAN=1 to override explicitly`);
  }
  return host;
}

function sendJson(res, status, body, req) {
  const text = JSON.stringify(body, null, 2);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff'
  });
  res.end(req && req.method === 'HEAD' ? undefined : text);
}

function readGate(stateDir) {
  const file = path.join(stateDir, 'gate_status');
  let raw;
  try {
    raw = fs.readFileSync(file, 'utf8').trim();
  } catch (e) {
    return { ok: false, error: e.code === 'ENOENT' ? 'gate_status_missing' : 'gate_status_unreadable' };
  }
  if (!GATE_VALUES.has(raw)) return { ok: false, error: 'gate_status_invalid' };
  return { ok: true, value: raw };
}

function readReport(stateDir) {
  const file = path.join(stateDir, 'odm_preflight_report.json');
  let st;
  try {
    st = fs.statSync(file);
  } catch (e) {
    return { ok: false, error: 'preflight_report_missing' };
  }
  if (!st.isFile() || st.size > MAX_JSON_BYTES) return { ok: false, error: 'preflight_report_invalid' };
  try {
    const data = JSON.parse(fs.readFileSync(file, 'utf8'));
    if (!data || data.schema !== SCHEMA || !Array.isArray(data.domains)) {
      return { ok: false, error: 'preflight_report_schema_mismatch' };
    }
    return { ok: true, data, mtime: st.mtime.toISOString() };
  } catch (e) {
    return { ok: false, error: 'preflight_report_unparseable' };
  }
}

function validateQuery(params) {
  const q = params.get('q');
  if (q === null) return { ok: true, value: null };
  if (q.length > MAX_QUERY_LEN || /[\u0000-\u001f\u007f]/.test(q)) return { ok: false };
  return { ok: true, value: q };
}

function resolveStaticFile(pathname) {
  let decoded;
  try {
    decoded = decodeURIComponent(pathname);
  } catch (e) {
    return { status: 400 };
  }
  if (decoded.includes('\0') || decoded.includes('\\')) return { status: 400 };
  const rel = decoded === '/' ? '/index.html' : decoded;
  const segments = rel.split('/').filter(Boolean);
  if (segments.some((s) => s === '..' || s.startsWith('.'))) return { status: 404 };

  const candidates = [];
  if (rel === '/index.html') candidates.push(path.join(ROOT, 'index.html'));
  candidates.push(path.join(PUBLIC_DIR, ...segments));
  for (const candidate of candidates) {
    let real;
    try {
      real = fs.realpathSync(candidate);
    } catch (e) {
      continue;
    }
    const allowed =
      real === path.join(ROOT, 'index.html') || real.startsWith(PUBLIC_DIR + path.sep);
    if (allowed && fs.statSync(real).isFile()) return { status: 200, file: real };
  }
  // SPA fallback only for extension-less routes
  if (!path.extname(rel)) return { status: 200, file: path.join(ROOT, 'index.html') };
  return { status: 404 };
}

function createServer(options = {}) {
  const env = options.env || process.env;
  const stateDir = path.resolve(options.stateDir || env.ODM_STATE_DIR || path.join(ROOT, '.odm_runtime'));
  const startedAt = Date.now();

  const server = http.createServer((req, res) => {
    if (req.method !== 'GET' && req.method !== 'HEAD') {
      res.writeHead(405, { Allow: 'GET, HEAD', 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Method Not Allowed');
      return;
    }
    let url;
    try {
      url = new URL(req.url || '/', 'http://127.0.0.1');
    } catch (e) {
      res.writeHead(400);
      res.end('Bad Request');
      return;
    }

    if (url.pathname === '/api/health') {
      let index = true;
      try {
        fs.accessSync(path.join(ROOT, 'index.html'), fs.constants.R_OK);
      } catch (e) {
        index = false;
      }
      const gate = readGate(stateDir);
      const report = readReport(stateDir);
      const ready = index && gate.ok && report.ok;
      sendJson(res, ready ? 200 : 503, {
        status: ready ? 'ok' : 'unhealthy',
        service: 'steels-odm-local',
        uptimeSeconds: Math.round((Date.now() - startedAt) / 1000),
        checks: {
          staticRoot: index ? 'ok' : 'index_html_unreadable',
          odmGate: gate.ok ? gate.value : gate.error,
          odmPreflightReport: report.ok ? 'ok' : report.error
        },
        timestamp: new Date().toISOString()
      }, req);
      return;
    }

    if (url.pathname === '/api/state') {
      const q = validateQuery(url.searchParams);
      if (!q.ok) {
        sendJson(res, 400, { ok: false, error: 'invalid_query' }, req);
        return;
      }
      const gate = readGate(stateDir);
      const report = readReport(stateDir);
      if (!gate.ok || !report.ok) {
        sendJson(res, 503, {
          ok: false,
          available: false,
          error: 'odm_runtime_unavailable',
          details: { gate: gate.ok ? 'ok' : gate.error, report: report.ok ? 'ok' : report.error },
          hint: 'Run: ./odm_stack_ctl.sh PREFLIGHT'
        }, req);
        return;
      }
      sendJson(res, 200, {
        ok: true,
        available: true,
        gateStatus: gate.value,
        query: q.value,
        report: report.data,
        reportModified: report.mtime,
        timestamp: new Date().toISOString()
      }, req);
      return;
    }

    const found = resolveStaticFile(url.pathname);
    if (found.status !== 200) {
      res.writeHead(found.status, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end(found.status === 400 ? 'Bad Request' : 'Not Found');
      return;
    }
    fs.readFile(found.file, (err, content) => {
      if (err) {
        res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' });
        res.end('Internal Server Error');
        return;
      }
      res.writeHead(200, {
        'Content-Type': MIME_TYPES[path.extname(found.file).toLowerCase()] || 'application/octet-stream',
        'Cache-Control': 'no-cache',
        'X-Content-Type-Options': 'nosniff'
      });
      res.end(req.method === 'HEAD' ? undefined : content);
    });
  });
  return server;
}

module.exports = { createServer, resolvePort, resolveHost, readGate, readReport, DEFAULT_PORT, ROOT };

if (require.main === module) {
  const port = resolvePort(process.env);
  const host = resolveHost(process.env);
  createServer().listen(port, host, () => {
    console.log(`[odm-server] Listening on http://${host}:${port}`);
  });
  require('./tg_bridge.cjs').startFromEnv(process.env);
}
