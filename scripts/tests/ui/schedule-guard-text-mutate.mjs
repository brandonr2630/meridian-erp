// Mutation check for two small UI rules: (1) a job save never re-sends company_id on update, (2) schedule guard errors show plain text.
// Run: node scripts/tests/ui/schedule-guard-text-mutate.mjs
// Each mutant breaks one rule in a COPY of index.html; at least one of the two test files (pointed at the copy via UI_SRC) must fail.
// Each "from" text must occur exactly once. Exit 0 only when every mutant is caught: "mutation check passed: n/n mutants caught".
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, "..", "..", "..");
const testFiles = [join(here, "work-orders-readonly.test.mjs"), join(here, "schedule-db-text.test.mjs")];
const original = readFileSync(join(root, "index.html"), "utf8").replaceAll("\r\n", "\n");

// [name, exact text in index.html (must occur once), replacement]
const MUTANTS = [
  // company_id on job save
  ["insert no longer adds the current company", "await sbPost('jobs', { company_id: currentCompany.id, ...jobRecord });", "await sbPost('jobs', { ...jobRecord });"],
  ["insert adds the wrong company field", "await sbPost('jobs', { company_id: currentCompany.id, ...jobRecord });", "await sbPost('jobs', { company_id: currentUser.id, ...jobRecord });"],
  ["update goes through a different table call", "await sbPatchChecked('jobs', savedId, jobRecord);", "await sbPatchChecked('jobs', savedId, { ...jobRecord });"],
  ["update re-sends company_id", "await sbPatchChecked('jobs', savedId, jobRecord);", "await sbPatchChecked('jobs', savedId, { company_id: currentCompany.id, ...jobRecord });"],
  // plain text mapping
  ["ancestor/descendant text changed", "'A task cannot depend on its own parent task or one of its sub-tasks.'", "'Could not save.'"],
  ["hierarchy cycle text changed", "'That would create a circular dependency through the task hierarchy.'", "'Could not save.'"],
  ["company text changed", "'This job has a schedule, so it cannot be moved to another company.'", "'Could not save.'"],
  ["ancestor/descendant pattern dropped", "/a link cannot join a task and its own ancestor or descendant/i.test(m)", "false"],
  ["hierarchy cycle pattern dropped", "/dependency cycle through the task hierarchy/i.test(m)", "false"],
  ["company pattern dropped", "/cannot change the company of a job that has a schedule/i.test(m)", "false"],
  ["ancestor/descendant pattern case sensitive", "/a link cannot join a task and its own ancestor or descendant/i.test(m)", "/a link cannot join a task and its own ancestor or descendant/.test(m)"],
  ["hierarchy cycle pattern case sensitive", "/dependency cycle through the task hierarchy/i.test(m)", "/dependency cycle through the task hierarchy/.test(m)"],
  ["company pattern case sensitive", "/cannot change the company of a job that has a schedule/i.test(m)", "/cannot change the company of a job that has a schedule/.test(m)"],
  ["unknown message gets generic text instead of null", "  return null;\n}\n// Diff the wanted predecessor list", "  return 'Could not save.';\n}\n// Diff the wanted predecessor list"],
  ["empty input crashes instead of null", "const m = String(msg || '');", "const m = msg.toString();"],
  // call sites
  ["predecessor save ignores the plain text", "plain = jcSchedDbText(msg), cyc", "plain = null, cyc"],
  ["plain-text error no longer reverts the list", "cyc = /cycle/i.test(msg) || !!plain;", "cyc = /cycle/i.test(msg);"],
  ["toast drops the revert note", "showToast(plain ? plain + ' The change was reverted.' :", "showToast(plain ? plain :"],
  ["job save shows the raw error", "(jcSchedDbText(err && err.message) || err.message || err)", "(err.message || err)"],
];

function runTests(src) {
  const r = spawnSync(process.execPath, ["--test", ...testFiles], { env: { ...process.env, UI_SRC: src }, encoding: "utf8", timeout: 120000 });
  return r.status === 0 && !r.error;
}

const tmp = mkdtempSync(join(tmpdir(), "guard-mut-"));
let caught = 0; const survivors = [];
try {
  const base = join(tmp, "base.html"); writeFileSync(base, original);
  if (!runTests(base)) { console.error("baseline run is not green: fix the suite before mutating"); process.exit(2); }
  MUTANTS.forEach(([name, from, to], i) => {
    const n = original.split(from).length - 1;
    if (n !== 1) { console.error("mutant '" + name + "' must match exactly once, found " + n); process.exit(2); }
    const file = join(tmp, "m" + i + ".html");
    writeFileSync(file, original.replace(from, () => to));
    if (!runTests(file)) { caught++; console.log("  caught   " + name); } else { survivors.push(name); console.log("  SURVIVED " + name); }
  });
} finally { rmSync(tmp, { recursive: true, force: true }); }

if (survivors.length) { console.error("mutation check FAILED: " + caught + "/" + MUTANTS.length + " caught; survivors: " + survivors.join("; ")); process.exit(1); }
console.log("mutation check passed: " + caught + "/" + MUTANTS.length + " mutants caught");
