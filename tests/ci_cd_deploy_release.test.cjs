'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const os = require('os');
const path = require('path');
const crypto = require('crypto');
const http = require('http');
const { execFileSync } = require('child_process');

const REPO_ROOT = path.resolve(__dirname, '..');
const DEPLOY_SCRIPT = path.join(REPO_ROOT, 'scripts/ci_cd_deploy_release.sh');

function sha256File(filePath) {
  return crypto.createHash('sha256').update(fs.readFileSync(filePath)).digest('hex');
}

function httpGet(port, reqPath, method = 'GET') {
  return new Promise((resolve, reject) => {
    const req = http.request({ host: '127.0.0.1', port, path: reqPath, method }, (res) => {
      let body = '';
      res.on('data', (d) => (body += d));
      res.on('end', () => resolve({ status: res.statusCode, headers: res.headers, body }));
    });
    req.on('error', reject);
    req.end();
  });
}

function createIsolatedRepoFixture() {
  const baseDir = fs.mkdtempSync(path.join(os.tmpdir(), 'leeg-cicd-test-'));
  const bareRemote = path.join(baseDir, 'origin-remote.git');
  const bareUpstream = path.join(baseDir, 'upstream-fork.git');
  const workRepo = path.join(baseDir, 'worktree');

  execFileSync('git', ['init', '--bare', bareRemote], { stdio: 'ignore' });
  execFileSync('git', ['init', '--bare', bareUpstream], { stdio: 'ignore' });
  execFileSync('git', ['clone', '--quiet', REPO_ROOT, workRepo], { stdio: 'ignore' });

  // Copy working versions of CI/CD script & .gitignore into the isolated fixture
  fs.mkdirSync(path.join(workRepo, 'scripts'), { recursive: true });
  fs.copyFileSync(DEPLOY_SCRIPT, path.join(workRepo, 'scripts/ci_cd_deploy_release.sh'));
  fs.chmodSync(path.join(workRepo, 'scripts/ci_cd_deploy_release.sh'), 0o755);
  fs.copyFileSync(path.join(REPO_ROOT, '.gitignore'), path.join(workRepo, '.gitignore'));

  // Remove heavy outer pipeline tests inside the fixture clone so nested preflight does not recurse
  for (const rel of ['tests/ci_cd_deploy_release.test.cjs', 'tests/auto_update_3step.test.cjs']) {
    const nested = path.join(workRepo, rel);
    if (fs.existsSync(nested)) fs.unlinkSync(nested);
  }

  execFileSync('git', ['-C', workRepo, 'config', 'user.name', 'CI Test Runner']);
  execFileSync('git', ['-C', workRepo, 'config', 'user.email', 'ci-test@local.invalid']);
  execFileSync('git', ['-C', workRepo, 'add', '.gitignore', 'scripts/ci_cd_deploy_release.sh']);
  execFileSync('git', ['-C', workRepo, 'commit', '-m', 'test: stage ci_cd_deploy_release pipeline'], {
    stdio: 'ignore'
  });
  execFileSync('git', ['-C', workRepo, 'remote', 'set-url', 'origin', bareRemote]);
  execFileSync('git', ['-C', workRepo, 'push', '-u', 'origin', 'HEAD:main'], { stdio: 'ignore' });

  return { baseDir, bareRemote, bareUpstream, workRepo };
}

test('CI/CD pipeline compiles single inlined bundle, configures remote rules, and pushes compiled release tag', async () => {
  const { baseDir, bareRemote, bareUpstream, workRepo } = createIsolatedRepoFixture();
  try {
    const out = execFileSync(
      'bash',
      [
        'scripts/ci_cd_deploy_release.sh',
        '--tag', 'v1.0.9-ci.1',
        '--remote', 'origin',
        '--remote-url', bareRemote,
        '--upstream-url', bareUpstream,
        '--allow-local-remote'
      ],
      { cwd: workRepo, encoding: 'utf8' }
    );
    assert.ok(out.includes('PUSHED -> origin'), 'Expected pipeline output to confirm tag push');

    // 1. Working tree and main branch remain completely clean (dist/ & build/ ignored)
    const status = execFileSync('git', ['-C', workRepo, 'status', '--porcelain'], { encoding: 'utf8' }).trim();
    assert.equal(status, '', `Expected clean working tree after release deploy, got:\n${status}`);

    // 2. Verify Git remote & safety configuration rules
    const getCfg = (key) => execFileSync('git', ['-C', workRepo, 'config', '--local', '--get', key], { encoding: 'utf8' }).trim();
    assert.equal(getCfg('remote.origin.url'), bareRemote);
    assert.equal(getCfg('remote.origin.fetch'), '+refs/heads/*:refs/remotes/origin/*');
    assert.equal(getCfg('remote.origin.tagOpt'), '--tags');
    assert.equal(getCfg('remote.origin.prune'), 'true');
    assert.equal(getCfg('fetch.pruneTags'), 'false');
    assert.equal(getCfg('push.followTags'), 'false');
    assert.equal(getCfg('transfer.fsckObjects'), 'true');
    assert.equal(getCfg('remote.upstream.pushurl'), 'DISABLED_UPSTREAM_PUSH_LOCKED');
    assert.equal(getCfg('remote.upstream.tagOpt'), '--no-tags');

    // 3. Verify pre-push hook blocks pushing to locked upstream remote AND blocks unverified lightweight v* tags
    assert.throws(() => {
      execFileSync('git', ['-C', workRepo, 'push', 'upstream', 'HEAD:main'], { stdio: 'pipe' });
    }, /DISABLED_UPSTREAM_PUSH_LOCKED|Could not resolve host/);

    execFileSync('git', ['-C', workRepo, 'tag', 'v9.9.9-unverified', 'HEAD']);
    assert.throws(() => {
      execFileSync('git', ['-C', workRepo, 'push', 'origin', 'refs/tags/v9.9.9-unverified'], { stdio: 'pipe' });
    }, /must be an annotated tag/);
    execFileSync('git', ['-C', workRepo, 'tag', '-d', 'v9.9.9-unverified']);

    // 4. Verify annotated compiled release tag was pushed to bare origin remote AND embeds dist/* artifacts
    const remoteTagType = execFileSync(
      'git',
      ['--git-dir', bareRemote, 'cat-file', '-t', 'refs/tags/v1.0.9-ci.1'],
      { encoding: 'utf8' }
    ).trim();
    assert.equal(remoteTagType, 'tag', 'Expected pushed release ref to be an annotated Git tag');

    const localBundlePath = path.join(workRepo, 'dist/l-eeg-personal-release-bundle.cjs');
    const localHtmlPath = path.join(workRepo, 'dist/l-eeg-personal-inlined.html');
    const localManifestPath = path.join(workRepo, 'dist/release-manifest.json');
    assert.ok(fs.existsSync(localBundlePath));
    assert.ok(fs.existsSync(localHtmlPath));

    const remoteBundleBuf = execFileSync(
      'git',
      ['--git-dir', bareRemote, 'show', 'v1.0.9-ci.1:dist/l-eeg-personal-release-bundle.cjs']
    );
    const remoteBundleSha = crypto.createHash('sha256').update(remoteBundleBuf).digest('hex');
    assert.equal(remoteBundleSha, sha256File(localBundlePath), 'Remote tag bundle SHA-256 must match compiled local bundle');

    // 5. Determinism check: re-running with same SOURCE_DATE_EPOCH + tag (--force-tag --no-push) yields bit-identical bundle
    const firstSha = sha256File(localBundlePath);
    execFileSync(
      'bash',
      ['scripts/ci_cd_deploy_release.sh', '--tag', 'v1.0.9-ci.1', '--force-tag', '--no-push', '--allow-local-remote'],
      { cwd: workRepo, encoding: 'utf8' }
    );
    assert.equal(sha256File(localBundlePath), firstSha, 'Expected bit-for-bit reproducible bundle compilation');

    // 6. Programmatically load compiled bundle and verify all Frontend, Backend & EEG DSP contracts
    const bundleMod = require(localBundlePath);
    assert.equal(bundleMod.DEFAULT_PORT, 8420);
    assert.equal(bundleMod.RELEASE_MANIFEST.releaseTag, 'v1.0.9-ci.1');
    assert.ok(bundleMod.RELEASE_MANIFEST.bundledLayers.frontendUi.composeComponentCount >= 17);
    assert.ok(bundleMod.RELEASE_MANIFEST.bundledLayers.backendDataServices.moduleCount >= 12);
    assert.ok(bundleMod.RELEASE_MANIFEST.bundledLayers.eegSignalProcessing.moduleCount >= 6);
    assert.throws(() => bundleMod.resolveHost({ ODM_HOST: '0.0.0.0' }));

    const manifestJson = JSON.parse(fs.readFileSync(localManifestPath, 'utf8'));
    assert.equal(manifestJson.artifacts.bundleSha256, firstSha);

    const stateDir = fs.mkdtempSync(path.join(os.tmpdir(), 'leeg-bundle-srv-'));
    const server = bundleMod.createServer({ stateDir });
    await new Promise((r) => server.listen(0, '127.0.0.1', r));
    try {
      const p = server.address().port;
      const uiRoot = await httpGet(p, '/');
      assert.equal(uiRoot.status, 200);
      assert.ok(uiRoot.body.includes('leegInlinedReleaseDock'));

      const state503 = await httpGet(p, '/api/state');
      assert.equal(state503.status, 503);

      const eegBands = JSON.parse((await httpGet(p, '/api/eeg/check-bands?delta=0.001&gamma=9.9')).body);
      assert.equal(eegBands.bands.value.delta, 0.05);
      assert.equal(eegBands.bands.value.gamma, 1.0);

      const hint = JSON.parse((await httpGet(p, '/api/eeg/hint?symbol=' + encodeURIComponent('Retro 7 Hunt'))).body);
      assert.equal(hint.result.status, 'Found');
      assert.equal(hint.result.hint, 'A7:;retro axiom');
    } finally {
      await new Promise((r) => server.close(r));
      fs.rmSync(stateDir, { recursive: true, force: true });
    }
  } finally {
    fs.rmSync(baseDir, { recursive: true, force: true });
  }
});

test('CI/CD pipeline rejects credential-bearing and cleartext Git remote URLs', () => {
  const { baseDir, workRepo } = createIsolatedRepoFixture();
  try {
    assert.throws(() => {
      execFileSync(
        'bash',
        [
          'scripts/ci_cd_deploy_release.sh',
          '--no-push',
          '--remote-url', 'https://user:ghp_secretTokenValue123456@github.com/example/repo.git'
        ],
        { cwd: workRepo, stdio: 'pipe' }
      );
    }, /Command failed/);

    assert.throws(() => {
      execFileSync(
        'bash',
        [
          'scripts/ci_cd_deploy_release.sh',
          '--no-push',
          '--remote-url', 'http://github.com/example/repo.git'
        ],
        { cwd: workRepo, stdio: 'pipe' }
      );
    }, /Command failed/);
  } finally {
    fs.rmSync(baseDir, { recursive: true, force: true });
  }
});
