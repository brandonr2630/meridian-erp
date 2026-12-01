// Tests for jcSchedDbText: plain-language text for the schedule database guards. Run: node --test scripts/tests/ui/schedule-db-text.test.mjs
// index.html is one big inline script, so the function is sliced out of it and evaluated alone; static assertions pin the call sites.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";

const root = join(dirname(fileURLToPath(import.meta.url)), "..", "..", "..");
const SRC = process.env.UI_SRC ?? join(root, "index.html");   // UI_SRC lets a mutation check point at a mutated copy
const html = readFileSync(SRC, "utf8").replaceAll("\r\n", "\n");
const fn = html.match(/function jcSchedDbText\(msg\) \{[\s\S]*?\n\}\n/);
assert.ok(fn, "could not slice jcSchedDbText");
// The code under test is sliced from this repo's own index.html (trusted); it runs in a context with no globals.
const jcSchedDbText = vm.runInContext("(" + fn[0].replace(/^function jcSchedDbText/, "function") + ")", vm.createContext({}));

const ID1 = "3f1c0c1e-0000-4000-8000-000000000001", ID2 = "3f1c0c1e-0000-4000-8000-000000000002";
const A2L01 = `a link cannot join a task and its own ancestor or descendant: ${ID1} and ${ID2}`;
const A2L03a = `a link cannot close a dependency cycle through the task hierarchy: ${ID1} after ${ID2}`;
const A2L03b = `cannot move task ${ID1} under ${ID2}: it would close a dependency cycle through the task hierarchy`;
const A2C02 = "cannot change the company of a job that has a schedule";

test("each guard message becomes plain text without ids", () => {
  assert.equal(jcSchedDbText(A2L01), "A task cannot depend on its own parent task or one of its sub-tasks.");
  assert.equal(jcSchedDbText(A2L03a), "That would create a circular dependency through the task hierarchy.");
  assert.equal(jcSchedDbText(A2L03b), "That would create a circular dependency through the task hierarchy.");
  assert.equal(jcSchedDbText(A2C02), "This job has a schedule, so it cannot be moved to another company.");
  for (const m of [A2L01, A2L03a, A2L03b, A2C02]) assert.ok(!/[0-9a-f]{8}-[0-9a-f]{4}/.test(jcSchedDbText(m)), "no uuid in the text");
});
test("matching ignores case and surrounding text", () => {
  for (const m of [A2L01, A2L03a, A2L03b, A2C02]) {
    assert.equal(jcSchedDbText("ERROR: " + m.toUpperCase() + " (hint)"), jcSchedDbText(m), "upper case: " + m.slice(0, 30));
    assert.equal(jcSchedDbText("  " + m + "  "), jcSchedDbText(m), "padded: " + m.slice(0, 30));
  }
});
test("any other message, and empty input, give null", () => {
  for (const m of ["", null, undefined, "HTTP 500", "permission denied for table job_tasks", "That would create a cycle", 42]) assert.equal(jcSchedDbText(m), null, String(m));
});
test("call sites: predecessor save and job save use the plain text", () => {
  const pred = html.match(/async function jcSetPredecessors\([\s\S]*?\n\}\n/)[0];
  assert.match(pred, /plain = jcSchedDbText\(msg\)/);
  assert.ok(pred.includes("showToast(plain ? plain + ' The change was reverted.'"));
  assert.ok(pred.includes("cyc = /cycle/i.test(msg) || !!plain"), "a plain-text error reverts the list like a cycle does");
  const save = html.match(/async function jcSaveJob\(\) \{[\s\S]*?\n\}\n/)[0];
  assert.ok(save.includes("jcSchedDbText(err && err.message)"));
});
