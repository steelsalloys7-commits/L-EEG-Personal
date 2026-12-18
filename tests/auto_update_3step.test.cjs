'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const crypto = require('crypto');
const http = require('http');
const { execFileSync, spawnSync } = require('child_process');

const REPO_ROOT = path.resolve(__dirname, '..');
const DEPLOY_SCRIPT = path.join(REPO_ROOT, 'scripts/ci_cd_deploy_release.sh');
const AUTO_UPDATE_SCRIPT = path.join(REPO_ROOT, 'scripts/auto_update_3step.sh');

function sha256File(filePath) {
  return crypto.createHash('sha256').update(fs.readFileSync(filePath)).digest('hex');
}

function getFreePort() {
  return new Promise((resolve, reject) => {
    const srv = net.createServer();
    srv.listen(0, '127.0.0.1', () => {
      const p = srv.address().port;
      srv.close((err) => (err ? reject(err) : resolve(p)));
    });
    srv.on('error', reject);
  });
}

function httpGet(port, reqPath) {
  return new Promise((resolve, reject) => {
    const req = http.get(
      { host: '127.0.0.1', port, path: reqPath, agent: false, headers: { Connection: 'close' }, timeout: 3000 },
      (res) => {
        let body = '';
        res.on('data', (d) => (body += d));
        res.on('end', () => resolve({ status: res.statusCode, body }));
      }
    );
    req.on('error', reject);
    req.on('timeout', () => {
      req.destroy();
      reject(new Error('HTTP request timed out'));
    });
  });
}

function createTwoCloneUpdateFixture() {
  const baseDir = fs.mkdtempSync(path.join(os.tmpdir(), 'leeg-3step-test-'));
  const bareRemote = path.join(baseDir, 'origin-remote.git');
  const seedRepo = path.join(baseDir, 'seed');
  const workRepo = path.join(baseDir, 'client-worktree');
  const publisherRepo = path.join(baseDir, 'publisher-worktree');

  execFileSync('git', ['init', '--bare', bareRemote], { stdio: 'ignore' });
  execFileSync('git', ['clone', '--quiet', REPO_ROOT, seedRepo], { stdio: 'ignore' });

  fs.mkdirSync(path.join(seedRepo, 'scripts'), { recursive: true });
  fs.copyFileSync(DEPLOY_SCRIPT, path.join(seedRepo, 'scripts/ci_cd_deploy_release.sh'));
  fs.copyFileSync(AUTO_UPDATE_SCRIPT, path.join(seedRepo, 'scripts/auto_update_3step.sh'));
  fs.chmodSync(path.join(seedRepo, 'scripts/ci_cd_deploy_release.sh'), 0o755);
  fs.chmodSync(path.join(seedRepo, 'scripts/auto_update_3step.sh'), 0o755);
  fs.copyFileSync(path.join(REPO_ROOT, '.gitignore'), path.join(seedRepo, '.gitignore'));

  for (const nested of ['tests/ci_cd_deploy_release.test.cjs', 'tests/auto_update_3step.test.cjs']) {
    const p = path.join(seedRepo, nested);
    if (fs.existsSync(p)) fs.unlinkSync(p);
  }

  execFileSync('git', ['-C', seedRepo, 'config', 'user.name', 'Seed Builder']);
  execFileSync('git', ['-C', seedRepo, 'config', 'user.email', 'seed@local.invalid']);
  execFileSync('git', ['-C', seedRepo, 'add', '.gitignore', 'scripts/ci_cd_deploy_release.sh', 'scripts/auto_update_3step.sh']);
  execFileSync('git', ['-C', seedRepo, 'commit', '-m', 'chore: add 3-step auto-updater and release bundler'], {
    stdio: 'ignore'
  });
  execFileSync('git', ['-C', seedRepo, 'remote', 'set-url', 'origin', bareRemote]);
  execFileSync('git', ['-C', seedRepo, 'push', '-u', 'origin', 'HEAD:main'], { stdio: 'ignore' });

  execFileSync('git', ['clone', '--quiet', '--branch', 'main', bareRemote, workRepo], { stdio: 'ignore' });
  execFileSync('git', ['-C', workRepo, 'config', 'user.name', 'Client Node']);
  execFileSync('git', ['-C', workRepo, 'config', 'user.email', 'client@local.invalid']);

  execFileSync('git', ['clone', '--quiet', '--branch', 'main', bareRemote, publisherRepo], { stdio: 'ignore' });
  execFileSync('git', ['-C', publisherRepo, 'config', 'user.name', 'Upstream Publisher']);
  execFileSync('git', ['-C', publisherRepo, 'config', 'user.email', 'publisher@local.invalid']);

  return { baseDir, bareRemote, workRepo, publisherRepo };
}

test('3-step auto-updater fast-forwards remote updates, hot-swaps active loopback server, and pushes compiled release tag', async () => {
  const { baseDir, bareRemote, workRepo, publisherRepo } = createTwoCloneUpdateFixture();
  const port = await getFreePort();
  const stateDir = path.join(workRepo, '.odm_runtime');
  const env = { ...process.env, ODM_PORT: String(port), ODM_STATE_DIR: stateDir };

  try {
    // 1. Initial 3-step run starting the live loopback bundle daemon
    execFileSync(
      'bash',
      ['scripts/auto_update_3step.sh', '--allow-local-remote', '--restart-server', '--runtime', 'bundle'],
      { cwd: workRepo, env, encoding: 'utf8' }
    );

    const initialHead = execFileSync('git', ['-C', workRepo, 'rev-parse', 'HEAD'], { encoding: 'utf8' }).trim();
    const initialPid = fs.readFileSync(path.join(stateDir, 'bundle_server.pid'), 'utf8').trim();
    const initialBundleSha = sha256File(path.join(workRepo, 'dist/l-eeg-personal-release-bundle.cjs'));

    const health1 = JSON.parse((await httpGet(port, '/api/health')).body);
    assert.equal(health1.status, 'ok');
    assert.equal(health1.gitCommit, initialHead.slice(0, 7));

    // 2. Publish a new upstream commit to bareRemote/main
    fs.appendFileSync(path.join(publisherRepo, 'README.md'), '\n<!-- 3-step upstream sync test -->\n');
    execFileSync('git', ['-C', publisherRepo, 'add', 'README.md']);
    execFileSync('git', ['-C', publisherRepo, 'commit', '-m', 'docs: upstream release note update'], { stdio: 'ignore' });
    const upstreamNewHead = execFileSync('git', ['-C', publisherRepo, 'rev-parse', 'HEAD'], { encoding: 'utf8' }).trim();
    execFileSync('git', ['-C', publisherRepo, 'push', 'origin', 'HEAD:main'], { stdio: 'ignore' });

    // 3. Run 3-step auto-updater (--push): detects running server, fast-forwards, rebuilds, hot-restarts & pushes tag
    const updateOut = execFileSync(
      'bash',
      ['scripts/auto_update_3step.sh', '--allow-local-remote', '--push'],
      { cwd: workRepo, env, encoding: 'utf8' }
    );
    assert.ok(updateOut.includes('FAST_FORWARDED'), 'Expected Step 1 to fast-forward');
    assert.ok(updateOut.includes('DAEMON_RESTARTED_BUNDLE_PASS'), 'Expected Step 3 to hot-restart active bundle daemon');

    const updatedHead = execFileSync('git', ['-C', workRepo, 'rev-parse', 'HEAD'], { encoding: 'utf8' }).trim();
    assert.equal(updatedHead, upstreamNewHead);

    const updatedPid = fs.readFileSync(path.join(stateDir, 'bundle_server.pid'), 'utf8').trim();
    assert.notEqual(updatedPid, initialPid, 'Expected active server PID to rotate cleanly during hot-swap');

    const updatedBundleSha = sha256File(path.join(workRepo, 'dist/l-eeg-personal-release-bundle.cjs'));
    assert.notEqual(updatedBundleSha, initialBundleSha, 'Expected recompiled bundle for new commit SHA');

    const health2 = JSON.parse((await httpGet(port, '/api/health')).body);
    assert.equal(health2.status, 'ok');
    assert.equal(health2.gitCommit, upstreamNewHead.slice(0, 7));

    const updApi = JSON.parse((await httpGet(port, '/api/update/3step?rev=3')).body);
    assert.equal(updApi.ok, true);
    assert.equal(updApi.update.overallVerdict, 'AUTO_UPDATE_3STEP_PASS');
    assert.equal(updApi.update.steps.length, 3);

    // 4. Verify compiled release tag pushed to bare remote & working tree stayed clean
    const expectedTag = `v1.0.1-${upstreamNewHead.slice(0, 7)}`;
    const tagType = execFileSync(
      'git',
      ['--git-dir', bareRemote, 'cat-file', '-t', `refs/tags/${expectedTag}`],
      { encoding: 'utf8' }
    ).trim();
    assert.equal(tagType, 'tag');

    const cleanStatus = execFileSync('git', ['-C', workRepo, 'status', '--porcelain'], { encoding: 'utf8' }).trim();
    assert.equal(cleanStatus, '');

    const statusReport = JSON.parse(fs.readFileSync(path.join(workRepo, 'build/auto-update-status.json'), 'utf8'));
    assert.equal(statusReport.ok, true);
    assert.equal(statusReport.fastForwarded, true);
    assert.equal(statusReport.previousCommit, initialHead);
    assert.equal(statusReport.activeCommit, upstreamNewHead);
  } finally {
    execFileSync('bash', ['scripts/auto_update_3step.sh', '--stop-server'], { cwd: workRepo, env, stdio: 'ignore' });
    fs.rmSync(baseDir, { recursive: true, force: true });
  }
});

test('3-step auto-updater supports step-by-step (--step 1/2/3), --skip-if-unchanged, and rolls back automatically on broken upstream commit', () => {
  const { baseDir, workRepo, publisherRepo } = createTwoCloneUpdateFixture();
  try {
    // 1. Run Step 1, Step 2, Step 3 individually
    execFileSync('bash', ['scripts/auto_update_3step.sh', '--step', '1', '--allow-local-remote'], { cwd: workRepo });
    execFileSync('bash', ['scripts/auto_update_3step.sh', '--step', '2', '--allow-local-remote'], { cwd: workRepo });
    execFileSync('bash', ['scripts/auto_update_3step.sh', '--step', '3', '--allow-local-remote'], { cwd: workRepo });

    const statusAfterSplit = JSON.parse(
      execFileSync('bash', ['scripts/auto_update_3step.sh', '--status'], { cwd: workRepo, encoding: 'utf8' })
    );
    assert.equal(statusAfterSplit.steps.step1_fetchSyncSnapshot, 'UP_TO_DATE');
    assert.equal(statusAfterSplit.steps.step2_rebuildVerifyBundle, 'RECOMPILED_STAGED');
    assert.equal(statusAfterSplit.steps.step3_activateRestartSync, 'EPHEMERAL_RESTART_PROBE_PASS');

    // 2. Run --qualifying-only --push: first run publishes untagged commit; second run skips already-tagged commit
    execFileSync(
      'bash',
      ['scripts/auto_update_3step.sh', '--allow-local-remote', '--qualifying-only', '--push'],
      { cwd: workRepo, encoding: 'utf8' }
    );
    const firstQualStatus = JSON.parse(
      execFileSync('bash', ['scripts/auto_update_3step.sh', '--status'], { cwd: workRepo, encoding: 'utf8' })
    );
    assert.equal(firstQualStatus.qualifyingOnly, true);
    assert.equal(firstQualStatus.qualifyingVerdict, 'QUALIFYING_UPDATE_APPLIED');
    assert.equal(firstQualStatus.deployResult, 'TAG_PUSHED_origin');

    const secondQualOut = execFileSync(
      'bash',
      ['scripts/auto_update_3step.sh', '--allow-local-remote', '--qualifying-only', '--push'],
      { cwd: workRepo, encoding: 'utf8' }
    );
    assert.ok(secondQualOut.includes('CACHED_VERIFIED'));
    const secondQualStatus = JSON.parse(
      execFileSync('bash', ['scripts/auto_update_3step.sh', '--status'], { cwd: workRepo, encoding: 'utf8' })
    );
    assert.equal(secondQualStatus.qualifyingVerdict, 'NO_NEW_QUALIFYING_UPDATES');
    assert.equal(secondQualStatus.deployResult, 'SKIPPED_ALREADY_TAGGED_origin');

    const goodHead = execFileSync('git', ['-C', workRepo, 'rev-parse', 'HEAD'], { encoding: 'utf8' }).trim();
    const goodBundleSha = sha256File(path.join(workRepo, 'dist/l-eeg-personal-release-bundle.cjs'));

    // 3. Push an upstream commit that violates AndroidManifest zero-INTERNET policy
    const manifestPath = path.join(publisherRepo, 'app/src/main/AndroidManifest.xml');
    const origManifest = fs.readFileSync(manifestPath, 'utf8');
    const badManifest = origManifest.replace(
      '<application',
      '<uses-permission android:name="android.permission.INTERNET" />\n    <application'
    );
    fs.writeFileSync(manifestPath, badManifest);
    execFileSync('git', ['-C', publisherRepo, 'add', 'app/src/main/AndroidManifest.xml']);
    execFileSync('git', ['-C', publisherRepo, 'commit', '-m', 'bad: introduce forbidden INTERNET permission'], {
      stdio: 'ignore'
    });
    execFileSync('git', ['-C', publisherRepo, 'push', 'origin', 'HEAD:main'], { stdio: 'ignore' });

    // 4. Run 3-step auto-updater -> must fail with exit code 3 AND automatically roll back HEAD + dist/
    const failedRun = spawnSync(
      'bash',
      ['scripts/auto_update_3step.sh', '--allow-local-remote'],
      { cwd: workRepo, encoding: 'utf8' }
    );
    assert.equal(failedRun.status, 3, 'Expected exit code 3 (FAIL_CODE=3) when Step 2 policy gate fails');
    assert.ok(failedRun.stderr.includes('ROLLBACK_RESTORED=1'), `Expected ROLLBACK_RESTORED=1 in stderr:\n${failedRun.stderr}`);

    const restoredHead = execFileSync('git', ['-C', workRepo, 'rev-parse', 'HEAD'], { encoding: 'utf8' }).trim();
    assert.equal(restoredHead, goodHead, 'Expected HEAD to roll back automatically to last verified commit');

    const restoredBundleSha = sha256File(path.join(workRepo, 'dist/l-eeg-personal-release-bundle.cjs'));
    assert.equal(restoredBundleSha, goodBundleSha, 'Expected dist/ bundle to match pre-update verified SHA-256');

    const vaultEntries = fs.readdirSync(path.join(workRepo, 'build/failstack_vault'));
    assert.ok(
      vaultEntries.some((f) => f.startsWith('quarantine-') && f.endsWith('.json')),
      'Expected FailstackOnlyVault quarantine record to be written'
    );
  } finally {
    fs.rmSync(baseDir, { recursive: true, force: true });
  }
});
