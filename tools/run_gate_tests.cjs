#!/usr/bin/env node
// Runs the regression suite embedded in tripartite_gate_fixed.html headlessly.
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const file = process.argv[2] || path.join(__dirname, "tripartite_gate_fixed.html");
const html = fs.readFileSync(file, "utf8");
const m = html.match(/<script>([\s\S]*?)<\/script>/);
if (!m) { console.error("No <script> block found in " + file); process.exit(2); }

const el = () => ({
  classList: { add() {}, remove() {} },
  addEventListener() {},
  appendChild() {},
  prepend() {},
  children: [],
  style: {},
  set innerHTML(v) {},
});
const sandbox = {
  document: { getElementById: () => el(), createElement: () => el() },
  console, TextEncoder, crypto: globalThis.crypto, globalThis: undefined,
};
sandbox.globalThis = sandbox;
vm.createContext(sandbox);
vm.runInContext(m[1] + "\n;globalThis.__TESTS = TESTS;", sandbox, { filename: file });

let failed = 0;
for (const t of sandbox.__TESTS) {
  const actual = t.run();
  const ok = actual === t.expected;
  if (!ok) failed++;
  console.log(`${ok ? "PASS" : "FAIL"}  ${t.id}  ${t.name}  -> ${actual}`);
}
console.log(`\n${sandbox.__TESTS.length - failed}/${sandbox.__TESTS.length} passed`);
process.exit(failed ? 1 : 0);
