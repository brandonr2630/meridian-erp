// Fails when an apply-pack file is no longer a byte-for-byte copy (line endings ignored) of its migration or rollback.
// The pack is what gets pasted into the SQL Editor by hand, so a stale copy would apply the wrong SQL. Run: node scripts/verify-apply-pack.mjs
import { readFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const norm = (f) => readFileSync(join(root, f), "utf8").replaceAll("\r\n", "\n");
const PAIRS = [
  ["10_apply_export.sql", "migrations/202610271200_a2a_export.sql"], ["90_rollback_export.sql", "rollbacks/202610271200_a2a_export_down.sql"],
  ["30_apply_import.sql", "migrations/202610271300_a2a_import.sql"], ["91_rollback_import.sql", "rollbacks/202610271300_a2a_import_down.sql"],
  ["40_apply_audit_reserved.sql", "migrations/202610290900_d0c_audit_reserved.sql"], ["92_rollback_audit_reserved.sql", "rollbacks/202610290900_d0c_audit_reserved_down.sql"],
  ["50_apply_company_lock.sql", "migrations/202612021000_a2a_company_lock.sql"], ["93_rollback_company_lock.sql", "rollbacks/202612021000_a2a_company_lock_down.sql"],
];
let bad = 0;
for (const [pack, src] of PAIRS) {
  let same = false;
  try { same = norm("supabase/apply-pack/" + pack) === norm("supabase/" + src); } catch (e) { console.error("cannot read " + pack + " or " + src + ": " + e.message); }
  if (!same) { bad++; console.error("DIFFERENT: supabase/apply-pack/" + pack + " vs supabase/" + src); }
}
if (bad) { console.error(bad + " apply-pack file(s) differ from the migration; copy the migration again"); process.exit(1); }
console.log("apply pack OK: " + PAIRS.length + " files match their migrations");
