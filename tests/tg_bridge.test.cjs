'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { createBridge, parseAllowed, startFromEnv } = require('../tg_bridge.cjs');

const TOKEN = '123456789:' + 'A'.repeat(35);

function fakeFetch(sent) {
  return async (url, opts) => {
    sent.push({ url, body: JSON.parse(opts.body) });
    return { ok: true, json: async () => ({ ok: true, result: [] }) };
  };
}

test('disabled by default and without allowlist', () => {
  assert.equal(startFromEnv({}), null);
  assert.equal(startFromEnv({ TG_ENABLE: '1', TG_BOT_TOKEN: TOKEN }), null);
  assert.equal(startFromEnv({ TG_ENABLE: '1', TG_BOT_TOKEN: TOKEN, TG_ALLOWED_CHAT_IDS: 'abc' }), null);
});

test('rejects malformed token and empty allowlist', () => {
  assert.throws(() => createBridge({ token: 'x', allowedChatIds: new Set(['1']), getStatus: () => ({}) }));
  assert.throws(() => createBridge({ token: TOKEN, allowedChatIds: new Set(), getStatus: () => ({}) }));
  assert.equal(parseAllowed('1, -100200'.toString()).size, 2);
});

test('only allowlisted chats get replies; commands are read-only', async () => {
  const sent = [];
  const b = createBridge({
    token: TOKEN, allowedChatIds: new Set(['42']), getStatus: () => ({ odmGate: 'OFF' }),
    fetchImpl: fakeFetch(sent), log: () => {}
  });
  assert.equal(await b.handleUpdate({ update_id: 1, message: { chat: { id: 7 }, text: '/status' } }), null);
  assert.equal(sent.length, 0);
  const out = await b.handleUpdate({ update_id: 2, message: { chat: { id: 42 }, text: '/status' } });
  assert.match(out, /"odmGate": "OFF"/);
  assert.equal(sent.length, 1);
  assert.ok(sent[0].url.endsWith('/sendMessage'));
  const unk = await b.handleUpdate({ update_id: 3, message: { chat: { id: 42 }, text: '/run rm -rf' } });
  assert.match(unk, /Unknown command/);
});
