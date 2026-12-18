'use strict';
// Optional Telegram bot bridge. OFF by default (local-only first).
// Enabled only when TG_ENABLE=1 and TG_BOT_TOKEN and TG_ALLOWED_CHAT_IDS are all set.
// Outbound HTTPS long-polling to api.telegram.org only; no inbound port is opened.
// Read-only: /health and /status. No command execution is reachable from Telegram.
const path = require('path');

const API = 'https://api.telegram.org';
const TOKEN_RE = /^\d{5,}:[A-Za-z0-9_-]{30,}$/;

function parseAllowed(raw) {
  const ids = String(raw || '').split(',').map((s) => s.trim()).filter(Boolean);
  if (!ids.length || ids.some((i) => !/^-?\d+$/.test(i))) return null;
  return new Set(ids);
}

function createBridge({ token, allowedChatIds, getStatus, fetchImpl = fetch, apiBase = API, log = console.log }) {
  if (!TOKEN_RE.test(token || '')) throw new Error('invalid TG_BOT_TOKEN format');
  if (!(allowedChatIds instanceof Set) || allowedChatIds.size === 0) throw new Error('TG_ALLOWED_CHAT_IDS required');
  let offset = 0;
  let running = false;

  async function call(method, body) {
    const res = await fetchImpl(`${apiBase}/bot${token}/${method}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body)
    });
    if (!res.ok) throw new Error(`telegram ${method} failed: HTTP ${res.status}`);
    const j = await res.json();
    if (!j.ok) throw new Error(`telegram ${method} rejected`);
    return j.result;
  }

  function reply(text) {
    const cmd = String(text || '').trim().split(/[\s@]/)[0].toLowerCase();
    switch (cmd) {
      case '/start':
      case '/help':
        return 'Commands: /health, /status (read-only).';
      case '/health':
      case '/status':
        return JSON.stringify(getStatus(), null, 2);
      default:
        return 'Unknown command. Use /help.';
    }
  }

  async function handleUpdate(update) {
    offset = Math.max(offset, (update.update_id || 0) + 1);
    const msg = update.message;
    if (!msg || !msg.chat) return null;
    if (!allowedChatIds.has(String(msg.chat.id))) {
      log('[tg] ignored message from non-allowlisted chat');
      return null;
    }
    const text = reply(msg.text);
    await call('sendMessage', { chat_id: msg.chat.id, text });
    return text;
  }

  async function pollOnce() {
    const updates = await call('getUpdates', { offset, timeout: 25, allowed_updates: ['message'] });
    for (const u of updates) await handleUpdate(u);
    return updates.length;
  }

  async function run() {
    running = true;
    while (running) {
      try {
        await pollOnce();
      } catch (e) {
        log(`[tg] poll error: ${e.message.replace(token, '***')}`);
        await new Promise((r) => setTimeout(r, 5000));
      }
    }
  }

  return { handleUpdate, pollOnce, run, stop: () => { running = false; } };
}

function startFromEnv(env) {
  if (env.TG_ENABLE !== '1') {
    console.log('[tg] disabled (local only). Set TG_ENABLE=1, TG_BOT_TOKEN, TG_ALLOWED_CHAT_IDS to opt in.');
    return null;
  }
  const allowed = parseAllowed(env.TG_ALLOWED_CHAT_IDS);
  if (!allowed || !env.TG_BOT_TOKEN) {
    console.error('[tg] not started: TG_BOT_TOKEN and numeric TG_ALLOWED_CHAT_IDS are required');
    return null;
  }
  const { readGate, readReport, ROOT } = require('./server.cjs');
  const stateDir = path.resolve(env.ODM_STATE_DIR || path.join(ROOT, '.odm_runtime'));
  const getStatus = () => {
    const gate = readGate(stateDir);
    const report = readReport(stateDir);
    return {
      odmGate: gate.ok ? gate.value : gate.error,
      odmPreflightReport: report.ok ? 'ok' : report.error,
      time: new Date().toISOString()
    };
  };
  const bridge = createBridge({ token: env.TG_BOT_TOKEN, allowedChatIds: allowed, getStatus });
  bridge.run();
  console.log('[tg] enabled: outbound long-polling, allowlisted chats only');
  return bridge;
}

module.exports = { createBridge, parseAllowed, startFromEnv };
