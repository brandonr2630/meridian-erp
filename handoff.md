# Meridian ERP — Handoff

*Last updated: 2026-12-02 · Session 78 (follow-up 3)*

---

## Quick Reference

| Item | Value |
|------|-------|
| Live URL | `https://erp.terranresources.com` |
| GitHub repo | `brandonr2630/meridian-erp` |
| Deploy | Push to `master` via PR. `.github/workflows/deploy.yml` calls the shared reusable workflow `brandonr2630/projects/.github/workflows/deploy.yml@master`, which deploys to GreenGeeks over SSH/rsync (the cPanel Fileman API path was retired after the WAF blocks) |
| Supabase | Project "Terran Group ERP" (prod). Free plan cap of 2 projects is full (`terran-lab` is the other) |
| Tests | No CI. Local: `node --test scripts/tests/...`, throwaway-Postgres suites via `bash supabase/tests/d0c_common/run.sh <family>` (Docker) |

---

## Open items (consolidated 2026-10-21; update here, not in old sessions)

**Owner-only checks (Claude cannot log in to the live ERP):**
1. User Management, Edit Permissions and Role Manager load and save after D0d (rollback: `supabase/rollbacks/202610211000_d0d_identity_down.sql`) (S67/S68).
2. Create User and Edit User with a throwaway account, incl. an 11-character password to see the real error (S68).
3. A work order's Schedule card: Apply template, add tasks, milestone, predecessor, Lock baseline; check KPI tiles and Gantt (S66/S68).
4. Viewer / Office Admin login: Work Orders shows "Read-only access" and no Save buttons (S68).
5. Optional Supabase dashboard: "Require current password when updating". Leaked-password protection needs the Pro plan (S68).
6. ~~ProjectLibre fixtures~~ done 2026-10-21 (PR #172). **A2 spec approved 2026-10-26 (S71)**: N1-N11 resolutions and the A2a/A2b/A2c split are in the spec (PR #174). Still yours: the manual interop check (see 9). Optional: an MS Project sample with a real Material resource, so the material round trip can be verified (you have no MS Project, so materials stay unverified).
7. Get the client release / user agreement drafted by your lawyer (S70): restricts use of the information in legal proceedings; ownership stays with Q2 Machines. Also give the lawyer the placeholder file notice `SCHED_WIN_NOTICE` (index.html, schedule window block) that exports currently embed.
9. **Try the schedule window live (S71, PR #177, merged 2026-10-26):** open a saved work order, click **Open schedule**, confirm the window loads (table, Gantt, details), then **Export XML**, open the file in ProjectLibre, and check that dates, links (all four types), lags and milestones match and that no task moves earlier. Then **Import XML** with a ProjectLibre file and check the preview (Apply is disabled by design). Not yet exercised against a real login or real data: only a local page with stubbed data was looked at.
8. Older: PO module live click-through (S48) and PO list search/pagination (S49); `www.erp` alias/cert (S51); rotate the ERP password; confirm the BMS Bar Stock cost in Job Config; watch for GreenGeeks WAF block recurrence (S47).

**Claude-side, waiting on a go-ahead or a trigger:**
- **LIVE APPLY IN PROGRESS (S77, 2026-11-01): schema and status migrations are APPLIED to prod; export, import and audit-reserved are NOT.** Next: export (`202610271200`), then import (`202610271300`), then audit-reserved (`202610290900`), one at a time with the owner's yes, a rolled-back simulated-identity test and `get_advisors` after each. Details in Session 77.
- **To do, security advisor warnings from the status apply (S77), low:** `public.job_sched_dfin` and `public.job_sched_dadd` are flagged `function_search_path_mutable` (WARN). Both are pure IMMUTABLE date helpers that read no tables, so no real exposure. Fix: `ALTER FUNCTION job_sched_dfin(date) SET search_path = public, pg_temp; ALTER FUNCTION job_sched_dadd(date, bigint) SET search_path = public, pg_temp;` on prod AND add `SET search_path = public, pg_temp` to both definitions in `202610271100_a2a_status.sql` (keep the a2a_status tests and rollback green) so file and database match. Not yet done. The same advisor list also shows one INFO (`job_schedule_uid_counter`: RLS on, no policy, intended) and older warnings that are not from A2a (`set_updated_at`, 15 callable SECURITY DEFINER helpers, leaked-password protection).
- **A2a SQL (S73-S74): built, fixed after two independent attack reviews, uid counter done (X26), all gates green. MERGED to master as files in PR #187 (49a8ad3, 2026-10-29); NOT applied to prod** (`supabase/` and `scripts/` are not deployed and the PR touched no web file). **Update S76: M2 (#190) and E1 (#189, audit reserved actions) are also merged as files, and the JS Apply/Replace import is merged and deployed but dormant (#191). Still nothing applied to prod.** **Update S77 (2026-11-01): PR #193 (review fixes r3/r4/r5) merged as files; schema and status are now APPLIED to prod, the rest is not (see the first bullet above and Session 77).** The four migrations are `supabase/migrations/202610271000..1300_a2a_*.sql` (rollbacks in `supabase/rollbacks/`). See Session 74 for what is proven, the open item M2 and the prod pre-checks; E1 is closed as a separate migration in Session 75 (PR open, not applied).
- **A2a, JS side DONE and merged (S71)**: link types FS/SS/FF/SF and task hierarchy in `jcSchedCompute` (PRs #175, #176), the MSPDI codec `schedule-msp.js` (#176), the read-only schedule window with Export XML and an import dry run (#177), and (S72) **Gantt arrows by link type** (#180, dormant until the migration adds `link_type`). **A2a still open:** (1) the SQL side, which needs **Docker** (not installed on the machine used in S71; install it first): the A2 migration (`link_type`, `msp_uid`, `parent_task_id` + cycle guard, depth cap), `job_schedule_status` rewritten with the same link-type and hierarchy rules as the JS (the 52+3 shared fixture cases must pass on SQL too: update `scripts/tests/schedule/sql-fixture-runner.mjs`, which does not pass `link_type` or the new `parent` key yet, so the new cases fail loudly against the old SQL), `prepare_schedule_export`, `import_job_schedule` (needs an independent attack review like D0d), all proven on throwaway Postgres with mutation checks and then applied to prod one step at a time; (2) window editing and Apply import once the RPCs exist; (3) audit row per export; (4) Gantt nesting by `parent_task_id` (summary rows, indent, collapse) once that column exists. Then **A2b** (resources, `task_id` on labour and equipment entries, `jcSaveJobData` change) and **A2c** (undo/redo).
- A2 spec accepted (S71) and **recorded 2026-10-27 (S72, PR #179)**: roadmap row, sequencing steps 2a/2b/2c, decisions 24-25, risks, effort, X1 amendment and rules X24-X30 are in `00-overview.md` / `99-roadmap.md`, and the shared-codec note is at the top of `phase-d-client-portal.md`. Still to settle in the specs when their SQL is written: names of the Phase D agreement tables (X29), and the A2b table names are only reserved (`job_resources`, `job_task_assignments`).
- Pre-existing, not from S72: `node scripts/verify-spec.mjs phase-a-schedule-v2.md` fails on master ("DROP in up-migration without a -- down section"; the Phase A spec embeds the migration executed in Session 61). Decide whether to fix the spec text or relax the check.
- Roadmap: Phase B (quality: ITP, hold points, NCRs), then C (progress, S-curve, snapshots), then D (client portal). D0 prerequisites are done. Needs owner go-ahead.
- Housekeeping: remove merged worktrees under `.worktrees/` with `git worktree remove` (S71: `spec-a2-n1-n11`, `a2a-engine`, `a2a-hier`, `a2a-window`, `handoff-s71`; S72: `a2-roadmap`, `a2-gantt`, `handoff-s72`; all merged once their PRs land).
- Parked: staging deploy gate (S52, blocked on the Supabase project cap); Supabase Branching `main` record stuck in `MIGRATIONS_FAILED` (S52, not the prod database).

**Gotcha:** Edit/Write are blocked on the base repo's worktrees. Write the file to the scratchpad and `cp` it in. Pull or branch from `origin/master` before reading this file (a stale checkout once stopped at Session 51).

---

## Session 79 - Apply pack for all five pending prod steps (PR #215) (2026-12-08)

**Master: `d26409b` (PR #215).** Files only (`supabase/`, `scripts/`), nothing deployed, nothing applied to prod. Still NOT applied to prod: export `202610271200`, import `202610271300`, audit-reserved `202610290900`, the two `ALTER FUNCTION ... SET search_path` statements and the company lock `202612021000`.

**Merged (#215):** `supabase/apply-pack/` now covers every pending step, in this order. Each apply file is an exact copy of its migration; each `*_verify_*_rolled_back.sql` acts as a simulated writer and ends by raising `ROLLBACK_RESULT: PASS ...` (or FAIL), so nothing is saved; each has a rollback.
- `00_precheck_readonly.sql`: the 4-row read-only pre-check (live `job_audit_log` CHECKs and policies, owner of `lock_job_baseline`, existing action types).
- `05/06/95`: the two `search_path` ALTERs, their read-only verify and rollback.
- `10/20/90`: export (already there). `30/31/91`: import. `40/41/92`: audit-reserved. `50/51/93`: company lock.
- `README.md`: order, how to read each pre-check row, what each verify needs.
- `scripts/verify-apply-pack.mjs`: fails when a pack copy drifts from its migration (proven by changing one line of a copy).
- `supabase/apply-pack/prove.sh`: replays prod's current state (D0a, D0c audit, Phase A, a2a schema and status) on a throwaway Postgres 17, runs every step in order, every verify must PASS, and each of 31/41/51 must NOT pass before its migration (negative control), then every rollback and a re-apply. Success token `APPLY PACK PROVED`. Needs Docker Desktop; on this PC the docker CLI is under `%LOCALAPPDATA%\Programs\DockerDesktop\resources\bin` (not on PATH) and Docker Desktop had to be started first.

**Findings while building it:**
- Step 4 (audit-reserved) refuses on purpose when `job_audit_log` still has another permissive INSERT/ALL policy such as the legacy "authenticated users full access". Row 2 of the pre-check shows it before anything is applied. The stub order matters in `prove.sh`: the Phase A stub first, then the D0c audit stub and migration, otherwise the legacy policy survives.
- If row 1 shows a CHECK on `action_type` that rejects `schedule_exported` / `schedule_imported`, widen it before step 2 or every web export fails with no fallback.
- `51` reports its move check as skipped (not failed) when prod has no job with a schedule row or no second company.

**Still blocked on the owner:** run `00_precheck_readonly.sql` in the Supabase SQL Editor and paste the 4 rows (the Supabase MCP is not connected). Then, one step at a time with the owner's yes each time: 05, 10, 30, 40, 50, each followed by its verify script and `get_advisors`.

**Also open:** owner live checks in a browser (#201, #203, #205, #210, #212), rolled-up dates and % in the window table, window editing, A2b/A2c, Phases B-D.

**Housekeeping:** remove worktrees `gn`, `h9`, `h10`, `tc`, `h11`, `h12`, `ap` and `h13` once merged (`h8` is an empty folder Windows would not delete).

---

## Session 78 close - Where things stand and the next step (2026-12-03)

**Master: `078aba4` (PR #213), the last code change is #212.** Nothing in this entry changes code or prod.

**Done after follow-up 5:** a sample MS Project XML with a two-level outline (8 tasks, 2 phases, 6 FS links; built with `MspCodec.build` from `schedule-msp.js` and parsed back, not imported anywhere) was sent to the owner for an Import XML preview. The nested Gantt was also rendered from the real renderer code with sample data in a local static page (not the owner's ERP).

**Waiting on the owner (the only thing that unblocks prod):** the read-only 4-row pre-check was sent as ONE SELECT for the SQL Editor (rows: `job_audit_log` CHECKs, `job_audit_log` policies, owner and security of `lock_job_baseline`, existing `action_type`s). The result has not come back and the Supabase MCP is still not connected. Then, with the owner's yes each time: advisor `ALTER FUNCTION ... SET search_path`, export, import, audit-reserved, company lock `202612021000`, each followed by a rolled-back simulated-identity test and `get_advisors`. Read the CHECK result first: if it rejects `schedule_exported` or `schedule_imported`, widen it before export (otherwise every web export fails with no fallback).

**Owner live checks still open:** nested Gantt and the window table collapse (#210, #212), Open schedule, ProjectLibre round trip (#201, #203, #205). None has been seen in a browser by the assistant.

**Options not started:** apply pack for import and the other migrations (like `supabase/apply-pack/` for export); rolled-up dates and % in the window table; window editing (spec `docs/specs/project-portal/phase-a2-projectlibre.md`); A2b/A2c; Phases B-D.

**Housekeeping:** remove worktrees `gn`, `h9`, `h10`, `tc`, `h11` and `h12` once merged (`h8` is an empty folder Windows would not delete); about 30 older folders remain under `.worktrees/`.

---

## Session 78 follow-up 5 - Collapse in the schedule window table (PR #212) (2026-12-03)

**Master: `55e2d7c` (PR #212).** Deployed (index.html). Still NOT applied to prod: export `202610271200`, import `202610271300`, audit-reserved `202610290900`, the two `ALTER FUNCTION ... SET search_path` statements and the company lock `202612021000` (see follow-up 3, unchanged).

**Merged (#212, read-only, no schema change):**
- `schedWinRows(tasks, phases, collapsed)`: a task with children is a summary (`sum: true`); a collapsed summary hides its whole subtree. Hidden tasks are still marked seen, so the cycle fallback cannot bring them back as roots. A missing or non-Set `collapsed` shows everything (checked with `.has`, not `instanceof Set`, which fails across realms).
- `schedWinRenderTable`: summary rows get a ▾/▸ button (`button.sw-chev`, `aria-expanded`, "Collapse/Expand <name>") and a bold name. The click calls `stopPropagation` (does not select the row), toggles the task id in `schedWin.collapsed` and redraws table and Gantt. The Gantt's `onToggle` now also redraws the table, so both share one fold state (phase ids in the same set are ignored by the table).
- Tests: `schedule-window.test.mjs` +2 (332 total pass). Mutants: window 152/152 (10 new; 3 older ones refreshed because they quoted `schedWinRows(w.tasks, w.phases), byId` and the `walk(t, 0)` calls), gantt 79/79, table 54/54, kpi 31/31, guard-text 19/19, msp 80/80.

**Not verified:** the table was not seen in a browser (the owner's ERP login is not used). Only the Gantt nesting was rendered, from the real renderer code with sample data in a local static page. Check with a job that has sub-tasks: Open schedule, fold a parent in the table and in the Gantt.

**Known limits / next:** a summary row in the table still shows its stored dates, %, and slack, not the rolled-up ones the Gantt derives. Window EDITING (table cells, details pane, stale `updated_at` notice, read-only mode for users without write) is not started; spec in `docs/specs/project-portal/phase-a2-projectlibre.md`.

**Housekeeping:** remove worktrees `gn`, `h9`, `h10` and `tc` once nothing needs them; `h8` is an empty folder Windows would not delete.

---

## Session 78 follow-up 4 - Gantt and table nesting by parent_task_id (PR #210) (2026-12-03)

**Master: `77c092b` (PR #210).** Deployed (index.html). Still NOT applied to prod: export `202610271200`, import `202610271300`, audit-reserved `202610290900`, the two `ALTER FUNCTION ... SET search_path` statements and the company lock `202612021000` (see follow-up 3, unchanged).

**Merged (#210, read-only, no schema change; `parent_task_id` is live since a2a_schema):**
- `jcGanttLayout` (shared by the job card Gantt and the schedule window): inside each phase group a task sits under its parent and its children follow it; a parent that is missing, in another phase or in a cycle makes the task a root (every row of a cycle still shows). A task with children is a `summary` row: thin bracket from the earliest start to the latest end of its dated descendants, % = duration-weighted average of leaves (milestones weigh 0, same rule as the compute), never critical, still an anchor for link arrows. Rows carry `depth`; collapsing a summary (its task id goes in the same `collapsed` set as phase ids) hides all its descendants and no siblings.
- `jcGanttDraw`: summary rows get a ▸/▾ button (`onToggle(r.key)`), children are indented 14 px per level, the bracket is drawn like a phase bar without the row tint.
- `schedWinRows` (window table): each task is followed by its children even when a child sorts first; `depth` no longer counts a self-parent or a cycle as 8 levels.
- Tests: `schedule-gantt.test.mjs` +9, `schedule-window.test.mjs` +1 (330 total pass). Mutants: Gantt 79/79 (17 new), window 142/142 (5 new), table 54/54 (a stale mutant refreshed: #197 changed `cyc = ...`), kpi 31/31, guard-text 19/19.

**Not verified:** nothing was seen in a browser (the owner's ERP login is not used). Check with a job that has sub-tasks (for example a ProjectLibre file with a multi-level outline): children under their parent, summary bracket and %, collapse button.

**Known limits / next:** the stored `progress` of a summary row is not used (the Gantt shows the derived %); the window table still shows a summary's stored dates and no collapse button (only the Gantt collapses). Window EDITING (table cells, details pane, stale `updated_at` notice, read-only mode for users without write) is the other half of "option 3" and is not started; spec in `docs/specs/project-portal/phase-a2-projectlibre.md` ("Staff UI", read-only mode and test plan).

**Housekeeping:** worktrees `gn` and `h9` (branch `docs/handoff-s78-final`, never pushed, its content is superseded) can be removed; `h8` is an empty folder Windows would not delete.

---

## Session 78 follow-up 3 - Company-change race found, reproduced and fixed as a migration (PRs #206-#207) (2026-12-02)

**Master: `4e39956` (PR #208).** Still NOT applied to prod: export `202610271200`, import `202610271300`, audit-reserved `202610290900`, the two `ALTER FUNCTION job_sched_dfin/job_sched_dadd ... SET search_path` statements, and the new company lock `202612021000`. Schema and status are live (Session 77).

**Finding (second independent read of `import_job_schedule`, Low-Medium):** the schedule company guard (`job_schedule_company_guard`) and `jobs_company_change_guard` (A2C02) read only COMMITTED rows and take no lock; FK key-share locks do not conflict with the jobs UPDATE. So an import into an empty job and an admin moving that job to another company could both pass and leave schedule rows in a different company than their job (those rows then become invisible to the job's new company and the old company keeps writing to them). Reproduced on throwaway Postgres in BOTH orders (3 mismatched rows each time). A `FOR SHARE` on the jobs row would not fix it (the guard has already run before it waits). UI row saves do not take the advisory lock (known R3, unchanged).

**Fix (#207, merged as files, not applied):** `supabase/migrations/202612021000_a2a_company_lock.sql` makes `jobs_company_change_guard` take `pg_advisory_xact_lock(hashtext(OLD.id::text))` (the key `import_job_schedule` and `schedule_export_core` already use) before it looks for phases, tasks or links. Only on a real company change. Rollback `supabase/rollbacks/202612021000_a2a_company_lock_down.sql` restores the a2a_schema body and is safe after the a2a_schema rollback too.
- Test family `supabase/tests/a2a_company_lock/`: 2 before, 23 after, 4 rollback checks (key, mode, order lock-before-check, refusals, no-op updates take no lock); `node supabase/tests/d0c_common/mutate.mjs a2a_company_lock` 10/10 caught.
- `supabase/tests/a2a_company_lock/concurrency.sh [migration.sql|none]` runs two real sessions in both orders. `none` reproduces the race (exit 1); with the fix the second session waits (about 3 s) and is refused, 0 mismatched rows.
- `supabase/tests/a2a_all/run.sh` now includes the lock (apply order, rollback first, re-apply). Combined stack, `a2a_schema` and `a2a_import` still pass.

**Apply order now:** advisor to-dos (search_path ALTERs), export, import, audit-reserved, company lock; one at a time with the owner's explicit yes, a rolled-back simulated-identity test and `get_advisors`. The lock migration needs import and export applied first only for the tests that quote them; the function itself is independent of both.

**Also merged:** #206 handoff entry for the web export, #208 this entry. Still blocked on the owner: the 4-row read-only pre-check (or a connected Supabase MCP).

**Housekeeping:** worktrees `rr` (branch `fix/company-change-lock`) and `h7` (nested inside `rr`), both merged, are removed at the end of the session; Windows may leave an empty folder. Pushing from a worktree printed "could not lock config file ... .git/config" (upstream tracking not written); the push itself worked.

---

## Session 78 follow-up 2 - Import security review, codec fixes, web export with stable UIDs (PRs #201-#205) (2026-12-02)

**Master: `c62e8e4` (PR #205).** Still NOT applied to prod: export `202610271200`, import `202610271300`, audit-reserved `202610290900`, and the two `ALTER FUNCTION ... SET search_path` statements from the previous entry. Schema and status are live (Session 77).

**Merged:**
- **#200** UI mutation check for the company_id save rule and the plain-text guard errors (`scripts/tests/ui/schedule-guard-text-mutate.mjs`, 19/19), plus the previous handoff entry.
- **#201** `schedule-msp.js`: repeated links to the same predecessor keep the first and warn (`link-duplicate`; the server refuses a task with the same predecessor twice, so the whole file used to fail). A task left without dates because one date was missing, unreadable or outside 2000-2100 now warns (`dates-dropped`) instead of losing both dates silently. 6 new tests, 13 new mutants (msp-mutate 70/70), JS suite 310/310. Deployed with master; not checked in a browser.
- **#202** this handoff entry (first version).
- **#203** the two cosmetic findings from the review. `clean()` in the codec also strips bidi and zero-width controls (U+00AD, U+061C, U+200B-200F, U+2028-202E, U+2060-206F, U+FEFF; the server strips the same set), so a preview cannot show a reversed name. The import preview compares the project UID with the work order id ignoring case, matching Merge. 3 tests (failing before), 12 mutants: `msp-mutate.mjs` 80/80, `schedule-window-mutate.mjs` 105/105 (the first run found 2 survivors, closed with a foreign-file test and an upper-case-id test). JS suite 314/314. Deployed with master; not checked in a browser.
- **#204** corrects this handoff entry after #203.
- **#205** `schedWinExport` (schedule window, Export XML) now calls `prepare_schedule_export(job, 'staff')` first and writes the permanent MSP UIDs with NO read-only marker, so the same work order can Merge the file back (the import preview recognises it as its own). The UIDs are read back with `select=id,msp_uid` for the job; a phase or task without a UID, a repeated, non-integer or non-positive UID stops the export ("Reload the schedule, then export again"). Only a missing function (`could not find the function`, `PGRST202`, `does not exist`, `HTTP 404`) falls back to the old read-only file (temporary UIDs from 1,000,001 + marker); any other error stops the export with its message. A second click while one export runs does nothing (one call, one audit row). The static guard test now allows exactly two RPCs in the window block (export and import). 8 new tests (7 fail on the old code), 33 new mutants, `schedule-window-mutate.mjs` 137/137 (the first run found 2 survivors, closed), JS suite 320/320. Not checked in a browser. **Dormant until the export migration is applied**: users still get the read-only file.

**Security review of the web import/replace code (read-only, no finding was exploitable):** codec, import window and the start of `import_job_schedule` were read, and 15 hostile files were run through the codec (2000-level outline chain, 5000 links, 400k elements, 5 MB text, malformed and long tags, `__proto__` attributes). All finish under 250 ms; DOCTYPE/ENTITY are refused; no prototype pollution; every file-derived string in the preview goes through `escHTML` (quotes included). Server side: company scope, write atom, approver atom and reason for replace, payload revalidation, fixed search_path. Not covered: the rest of the SQL function body beyond line ~235 (it has its own 154/154 mutants and the Session 73 attack review).

**Blocked on the owner:** the 4-row read-only pre-check (live `job_audit_log` CHECK and policies, owner of `lock_job_baseline`, existing action_types) has been run but never pasted. Needed before export. Apply order: advisor to-dos, export, import, audit-reserved, one at a time with the owner's yes, a rolled-back simulated-identity test and `get_advisors`. The Supabase MCP was not connected.

**Housekeeping:** Windows refuses to delete some merged worktree folders (permission denied); git no longer lists them but empty folders may remain under `.worktrees/` (sp-fix, hm, sec, mf, h3, bu, ex). Nothing uncommitted is left in any worktree from this session. `a2a-sql-r2` is locked and left.

**Risk to check when applying export:** once `prepare_schedule_export` exists, a failing audit write (for example a live `job_audit_log` CHECK that rejects `schedule_exported`) makes EVERY web export fail with that error, and there is no fallback (only "function missing" falls back). The owner's 4-row pre-check and `supabase/apply-pack/20_verify_export_rolled_back.sql` exist to catch this before apply. Also: export writes one `schedule_exported` audit row per click and assigns `msp_uid` to rows that have none.

**Offered, not started:** window editing and Gantt nesting by `parent_task_id`; cleaning old `.worktrees` folders; A2b/A2c; Phases B-D; owner live checks (Open schedule, ProjectLibre round trip, lawyer's agreement).

---

## Session 78 follow-up - Plain-text guard errors, export apply pack, search_path pin, UI mutants (2026-12-01)

**Master: `09f8dfe` (PR #199).** Still NOT applied to prod: export `202610271200`, import `202610271300`, audit-reserved `202610290900`. Schema and status are live (Session 77).

**Merged this session (all after #195):**
- **#196** handoff reconciled (real Session 77 kept, wrong "nothing applied" entry corrected).
- **#197** `jcSchedDbText`: A2L01 / A2L03 / A2C02 guard errors show plain English in the predecessor toast and the job-save toast instead of raw DB text with uuids. Tests in `scripts/tests/ui/schedule-db-text.test.mjs`.
- **#198** `supabase/apply-pack/`: `10_apply_export.sql`, `20_verify_export_rolled_back.sql` (ends in `RAISE EXCEPTION 'ROLLBACK_RESULT: PASS|FAIL'`, so nothing persists), `90_rollback_export.sql`. Proven on throwaway Postgres.
- **#199** `job_sched_dfin` / `job_sched_dadd` now pin `search_path = public, pg_temp` in the status migration (advisor warning). `a2a_status` 1333 checks pass, 107/107 mutants caught. Side effect: pinned functions are not inlined (tiny, not hot). The apply-pack README (empty in #198) is filled in.

**Prod fix still to apply (needs Supabase access and the owner's yes):**
`ALTER FUNCTION job_sched_dfin(date) SET search_path = public, pg_temp;`
`ALTER FUNCTION job_sched_dadd(date, bigint) SET search_path = public, pg_temp;`

**UI mutants:** `node scripts/tests/ui/schedule-guard-text-mutate.mjs` covers the company_id save rule and the plain-text errors: 19/19 caught. Its first run found 2 survivors (case-insensitivity was only tested for one of three patterns); the test now checks all four messages upper-cased and padded. JS suite 304/304.

**Blocked on the owner:** the 4-row read-only pre-check (live `job_audit_log` CHECK and policies, owner of `lock_job_baseline`, existing action_types) was run but the results were never pasted. Needed before export. Then apply order: advisor to-dos, export, import, audit-reserved, one at a time, each with a rolled-back simulated-identity test and `get_advisors`. The Supabase MCP was not connected in these sessions.

**Housekeeping:** `a2a-sql-r2` worktree is locked and left; an empty `.worktrees/sp-fix` folder may remain (Windows refused to delete it).

**Other offered, not started:** independent security review of the web import/replace code; JS export via `prepare_schedule_export`; window editing and Gantt nesting by `parent_task_id`; A2b/A2c; Phases B-D; owner live checks (Open schedule, ProjectLibre round trip, lawyer's agreement).

---

## Session 78 - Pre-apply checks: mutants clean, company_id save fix (PR #195), KNOWN-LIMITS read (2026-12-01)

**Master: `b931746` (PR #195).** No migration was applied in this session. Schema and status were applied on 2026-11-01 (Session 77, below); export, import and audit-reserved are still NOT applied.

**Correction:** an earlier Session 77 entry (PR #194, 2026-11-19) said "nothing applied to prod". That was wrong because the 2026-11-01 handoff commit was never pushed. It is replaced by the Session 77 below; trust Session 77 for what is live.

**Done:**
- **PR #195 (merged, deployed):** `jcSaveJobData` no longer re-sends `company_id` on update (only the insert carries it). Found while checking pre-check (d): saving a job opened before a company switch could move it to the other company, and with the schema live it would fail with A2C02. New test in `scripts/tests/ui/work-orders-readonly.test.mjs` (fails on the old code); JS suite 300/300. Not reproduced in a browser.
- **Mutants re-run on master `da96edd` (not re-run by #193):** `a2a_import` 154/154 caught (6 equivalent, with reasons), `phase_a_sql` 181/181 caught (4 equivalent). Zero survivors. A run takes hours; start Docker Desktop first.
- **`KNOWN-LIMITS.md` read:** nothing lets one company see or change another's data and nothing blocks the next applies. Visible to users: A2L01 / A2L03 show a generic "could not save" until the UI maps them (small JS follow-up, not done).

**Still open for the remaining applies (export, import, audit-reserved):** the owner's 5-row read-only pre-check is still useful for rows 2-4 (live `job_audit_log` CHECK and policies; owner of `lock_job_baseline`); rows 1 and 5 were covered by the schema and status pre-checks in Session 77. Then the Session 77 order: advisor to-dos, export, import, audit-reserved, each with the owner's yes.

**Housekeeping:** merged worktrees were removed this session (see the list in the PR); `a2a-sql-r2` is locked and was left.

---

## Session 77 - Review fixes merged (PR #193); live apply started: schema and status APPLIED to prod (2026-11-01)

**Master at the start of the apply: `7cff12b` (PR #193).** The owner approved each step in chat.

**Merged as files (PR #193, branch `fix/a2a-review-r3`):** review rounds 3 to 5 on the A2a SQL. Medium 1 (uid counter seeding), Medium 2 (status function speed, topological sweep and slices), M-A / M-B (a link can no longer close a loop through the task hierarchy, A2L03; infinite dates no longer crash the status function), numbering UPDATEs in export re-check job and company. Four accepted Lows (L1 to L4) and the earlier accepted limits are written in plain language in `supabase/tests/a2a_schema/KNOWN-LIMITS.md`. The conflict with master's #190 was resolved by taking the branch version of the status migration (master's three cyclic-order test cases were kept and pass). Gates on the merged tree: phase_a_sql 381, a2a_schema 330, a2a_status 1332, a2a_export 118, a2a_import 624, d0c_audit_reserved 42, shared fixture 55/55, combined stack passed, three concurrency scripts OK, old-vs-new status comparison 3280 evaluations with 0 differences, JS 299/299.

**Applied to prod (project `fcagxvjxfqqkmuposmcb`), via the Supabase MCP:**
1. `a2a_schema` (file `202610271000_a2a_schema.sql`). Pre-checks: 8 tasks, 0 links, no cross-company or cross-job rows, no A2a objects. After: columns `link_type`, `msp_uid` (tasks and phases), `parent_task_id`; table `job_schedule_uid_counter` (RLS on, no policy); 9 functions and 8 triggers. Rolled-back test with simulated users: self-parent A2H04, hierarchy loop A2H02, link to own parent A2L01, link with another company's id A2C01, insert with `msp_uid` as `authenticated` A2U01, normal `SS` link and re-parent accepted; the update-`msp_uid` case hit 0 rows under RLS so it did not exercise the guard (the insert case did). Nothing persisted.
2. `a2a_status` (file `202610271100_a2a_status.sql`). Before and after status for the 3 jobs with tasks was identical (Late -28 / At risk 0 / Late 6). Rolled-back test: link types FS, SS, FF, SF each moved the forecast end as expected, a parent task computed, an infinite "today" returned a status. Grants unchanged: `authenticated` and `service_role`, not `anon`.

**NOT applied yet:** export `202610271200`, import `202610271300`, audit-reserved `202610290900` (E1). Nothing in the `audit_log` action list on prod has the five reserved actions yet.

**Gotchas from this apply:**
- The Supabase MCP needs the SQL text pasted in, so I sent the migrations WITHOUT their comments. The code is identical to the files, but the migration registry on prod shows the names `a2a_schema` and `a2a_status` with auto timestamps, not `202610271000` / `202610271100`. Keep that in mind for any later registry sync or `supabase db push`; the files in `supabase/migrations/` remain the source of truth.
- `job_task_links` columns are `task_id` and `predecessor_id` (not `depends_on_task_id`); the older `job_tasks.depends_on` column also exists.
- Use `EXCEPTION 'ROLLBACK_RESULT ...'` inside a DO block to run a test and discard it; the result comes back in the error message.

**Next, in order:** (1) the two advisor to-dos in Open items; (2) plan then apply export, then import, then audit-reserved, each with the owner's yes and the same checks; (3) after the SQL is live: wire export to `prepare_schedule_export` and send `based_on` / `file_name` on import, audit row per export, Gantt nesting by `parent_task_id`, friendly UI text for A2L01 / A2L03 (today a generic error); (4) amend the spec payload text to match `toPayload`; (5) owner live checks (items 1 to 4, 7, 9); (6) A2b / A2c later. Optional decision: an infinite `due_date` now reads as the far end of the calendar rather than "no due date" (recommendation: leave).

**Housekeeping:** the worktree `.worktrees/a2a-review-r3` and the older `a2a-sql*` / `handoff-s74*` / `handoff-s76` worktrees can be removed once nothing is needed from them.

---

## Session 76 - M2 and E1 merged, JS Apply/Replace import built and deployed (dormant) (2026-10-29)

**Master at the end of this session: `65d007f` (PR #191).** All merges were confirmed by the owner one by one. Nothing was applied to prod.

**Merged as files (not applied):**
- #189 `feature/audit-reserved-actions`: migration `202610290900_d0c_audit_reserved.sql` + rollback + test family + `scripts/verify-audit-reserved.mjs` (E1, see Session 75).
- #190 `feature/a2a-status-perf`: M2 fixed in `202610271100_a2a_status.sql`. Links are visited in topological order (Kahn over IN/OUT nodes; a cycle falls back to stored order). 6,000-task chain 31 s -> 1.2 s. Status suite 138, 43+ mutants caught (cyclic-case tests added for the survivors).

**Merged and deployed (dormant until the SQL is applied):**
- #191 `feature/schedule-apply-import`: the schedule window can now **Apply import** with Append, Merge or Replace. Functions in the `SCHEDULE WINDOW` block: `schedWinImportModes`, `schedWinBasedOn`, `schedWinImportBody`, `schedWinImportError`, `schedWinReplaceCounts`, `schedWinImportApply` (calls `jcRpc('import_job_schedule', ...)`). Replace asks for a confirmation and a reason (max 500). Merge is only offered for files exported by Meridian for the same job. Until the migrations exist, the call fails and the panel says the feature is not available yet.
- Tests: `scripts/tests/ui/schedule-window.test.mjs` 49 tests; `schedule-window-mutate.mjs` 103 mutants, all killed. A visual check of the real page found a bug the tests missed (result panel title) and it was fixed.

**Shown to the owner (no code change):** mockups, then real screenshots of the import preview, the "not available" message, the Replace dialog and the Gantt (phase rows, progress, critical bars, today line, arrows per link type, milestone, predecessor column such as `Strip stator FF+2d`).

**NOT built yet:** export through `prepare_schedule_export` (stable IDs, so Merge becomes available for real exports); editing inside the window; Gantt nesting by `parent_task_id` (needs the schema migration applied); A2b (resources, `task_id` on labour/equipment entries); A2c (undo/redo); Phases B, C, D.

**Next (in order):**
1. Owner runs the combined read-only 5-row pre-check in the Supabase SQL Editor (cross-company counts, audit checks, audit policies, baseline owner, dates outside 2000-2100) and sends the result.
2. With the owner's explicit go-ahead, apply one migration at a time, verifying with a simulated identity after each: schema -> status -> export -> import, then audit-reserved. Each has a rollback in `supabase/rollbacks/`.
3. Owner live checks: Open schedule on a real work order; ProjectLibre round trip (item 9); lawyer's client agreement (item 7).
4. After the SQL is live: wire export to `prepare_schedule_export`, then Gantt nesting, then window editing.

**Housekeeping:** many merged worktrees remain under `.worktrees/` (a2a-sql*, status-perf, sched-apply, audit-reserved, handoff-s74*); `git worktree remove` them when convenient (`a2a-sql-r2` is locked). The root checkout `z-master` is 29 commits behind origin/master (read-only by convention); its `CLAUDE.md` edits are uncommitted.

**Gotcha:** Docker commands need `...DockerDesktopesourcesin` on PATH and Docker Desktop running; from PowerShell call Git Bash explicitly.

---

## Session 75 - E1 closed as a migration (audit reserved actions), with drift guards (2026-10-29)

**Branch `feature/audit-reserved-actions` (PR open, NOT applied to prod).** Files only: a migration, its rollback, a test family, a guard script and a CLAUDE.md rule.

**Why:** the second attack review's E1 (a writer forging audit rows) was proven only on the Phase A test stub. The real D0c insert policy (`202610210100_d0c_audit.sql`) already requires `user_id = auth.uid()`, the write atom, an own-company job and no `staff.access.%`, so a forged identity is already blocked. What was left: a writer inserting a made-up row under their OWN name with a type the database functions write (`schedule_imported` with a fake recovery copy, `baseline_locked`, ...).

**What it does:** `202610290900_d0c_audit_reserved.sql` recreates the same policy (`d0c_job_audit_log_insert`) with `action_type NOT IN ('baseline_locked','baseline_reset','visibility_changed','schedule_exported','schedule_imported')`. These are written only by SECURITY DEFINER functions (lock_job_baseline, job_visibility_guard, schedule_export_core, import_job_schedule), which bypass RLS. A DENY-list on purpose: the web app ignores audit write errors, so an allow-list would silently lose any new type the app starts writing. The app writes only `job_saved` and `job_deleted`. The policy carries a COMMENT listing the rule.

**Configuration safeguards (so it does not bite later):**
- The migration stops with SQLSTATE 55000 if another permissive INSERT/ALL policy for the API roles exists (the legacy "authenticated users full access", or one added by hand in the dashboard): otherwise it would silently do nothing. Proven by a one-off run (legacy policy and a hand-made policy: refused; a SELECT-only policy: applies).
- `scripts/verify-audit-reserved.mjs` (13 tests in `scripts/tests/audit/reserved.test.mjs`): every action type written by a migration must be reserved, the writer must be SECURITY DEFINER, no type the app writes may be reserved, and a dynamic action_type it cannot read is an error. Run it before merging anything that touches job_audit_log writers.
- A rule in the project `CLAUDE.md` ("Audit log rule") says the same for future sessions.

**Proof:** family `d0c_audit_reserved`: 4 before, 42 after, 7 after rollback; 17 mutants: 15 caught, 2 equivalent with written reasons (the `job_id IS NOT NULL` clause is redundant with the `IN (SELECT ...)` check, since NULL IN is never true; the guard failure path cannot be re-applied by the harness and was proven by the one-off run). Rollback restores the exact D0c policy.

**Before applying to prod:** pre-check 2 (live `job_audit_log` policies) must show the D0c policies and no other permissive INSERT/ALL policy; otherwise the migration refuses by design. Apply AFTER the A2a migrations or independently (it does not depend on them).

**Gotcha:** the D0a base stub has no `t_val`; use `t_dml` with a SELECT (`rows:1`) in the d0c_* families.
**Gotcha:** Docker Desktop must be running (engine up) before any suite: after a reboot start it first (`Docker Desktop.exe` in `%LOCALAPPDATA%\Programs\DockerDesktop`).

---

## Session 74 - Docker working; A2a SQL fixes finished; second attack review; four more fixes (2026-10-28)

**Nothing from this session is applied to prod.** The SQL (`feature/a2a-sql`, bdf0fce) was merged to master as files in PR #187 (49a8ad3) on 2026-10-29; the deploy workflow excludes `supabase/` and `scripts/`, so nothing changed on the live site. Other branches and the worktrees under `.worktrees/` are local. Integration branch: `feature/a2a-sql` = bdf0fce (contains the S73 leaves, the first review's fixes, round 2 and the uid counter).

**Docker:** Docker Desktop 29.9.2 is installed (WSL 2, virtualization had to be enabled in the MSI BIOS). It is a per-user install, so `docker` is NOT on the PATH of Claude Code shells: prepend `C:\Users\User\AppData\Local\Programs\DockerDesktop\resources\bin` to PATH (also needed for `docker-credential-desktop`). From PowerShell use `& "C:\Program Files\Git\bin\bash.exe" supabase/tests/...`. Docker Desktop must be running.

**Done:**
- Finished the paused `feature/a2a-sql-fixes` work: added the tests that kill the three surviving import mutants (m2 peel decrement, m3 task uid above the cap, l5 phase recovery row) and fast-forwarded `feature/a2a-sql` to it. Mutation runs: schema 39/39, export 39/39, import 127/127.
- **Second independent attack review** (fresh agent, every finding proven on throwaway Postgres). No High; the cross-company fix (H1, trigger A2C01) held. Findings and what was done (branch `feature/a2a-sql-r2`, now merged into `feature/a2a-sql`):
  - **M1 fixed:** a writer could store a task end date in year 99999 and make `job_schedule_status` raise "integer out of range" for the whole job (dashboard, nightly snapshot). Dates are now clamped to 2000-01-01..2100-12-31 when loaded. No CHECK constraint was added on purpose (a NOT VALID CHECK would also block updates of any legacy row with an odd date).
  - **L1 fixed:** a writer could set one `msp_uid` to 100000000 and block import and export for good. When max + n does not fit, import (append, merge) and export now take the first unused numbers (helper `sched_free_uids`, in the schema migration); replace restarts its counter at 0 because it deletes every stored row. Side effect: "uid space exhausted" is now practically unreachable. Two old tests that expected the refusal were rewritten. NOTE: this reuses numbers in that corner case, which interacts with the open uid-reuse decision below.
  - **L2 fixed:** names made only of braille blank U+2800, combining grapheme joiner, variation selectors, Khmer inherent vowels or other space characters (U+00A0, U+2000-200A, U+3000, ...) are now empty and get "(unnamed)"; those spaces become a plain space inside text; marks inside real text (emoji U+FE0F) are kept.
  - **L3 fixed:** `jobs_company_change_guard` (SQLSTATE A2C02) refuses to change `jobs.company_id` while the job has phases, tasks or links (otherwise import would be blocked by A2C01 for good).
- 45 new mutants for these fixes; every run ends with 0 survivors after tests were added for 7 that first survived (they became equivalent while only a cap-level uid was used; fixed with tests that tell the plain path from the gap path). Final totals: schema 54/54, status 24/24, export and import clean.
- Gates on `feature/a2a-sql` (c52b655): Phase A 10/381/21, schema 139, status 125, export 100, import 578, shared fixture 55/55 on SQL, combined stack + reverse rollbacks twice + re-apply passes. JS suite untouched (273/273 at S72).
- Added `CLAUDE.md` guidance (commands, schedule section) in the Z: root checkout only (uncommitted there); not part of any PR.

**NOT fixed (reviewer's findings, your call):**
- **M2 (Medium, pre-existing Phase A design):** `job_schedule_status` is quadratic on long dependency chains (6,000 tasks about 31 s; over the 8 s timeout from about 3,500). Fix: process links in dependency order. Own change, needs its own tests and the shared fixture.
- **E1 (Medium for audit integrity):** a writer can INSERT `job_audit_log` rows with another user's id and an RPC action type (`schedule_imported`, `baseline_locked`). Proven only on the test stub policy (staff FOR ALL, no user_id check). **Check the live audit policies first** (the D0c audit work may already restrict this). Fix idea: WITH CHECK user_id = auth.uid() and block RPC-only action types from direct insert.
- Unproven concerns recorded by the reviewer: a C2 writer can set `depends_on` to a C1 task uuid (Phase A column, existence oracle); any read user can append `schedule_exported` rows without limit (log flooding); a possible deadlock (clean 40P01) between a UI parent update and replace; a merge on a 9,990-task chain takes about 5 s (close to the 8 s limit).

**Update (later on 2026-10-28): the uid-reuse decision was made** (owner: per-job counter) and is implemented on `feature/a2a-sql` (bdf0fce, branch `feature/a2a-sql-uid`). What changed against the L1 text above:
- New table `job_schedule_uid_counter` (job_id PK, FK ON DELETE CASCADE, `last_uid` 0..100000000; RLS on, no grant to any API role) and function `sched_next_uids(job, company, n, replace)` in the schema migration (`sched_free_uids` is gone). Export and import take their numbers from it. The counter only moves forward, so a number is never handed out twice, not after a delete, replace or re-import (X26). A uid a writer sets by hand (even the cap) cannot block the job: the counter ignores stored uids and numbers a stored row holds are skipped.
- First use of a job: the counter starts at the highest stored uid of the job's own company (rows of other companies and uids above the cap are ignored); if that leaves no room (a planted cap), it starts at 0 and skips used numbers. Replace: the stored rows are about to be deleted, so they do not count as used, but the counter does not go back.
- "uid space exhausted" is raised only when fewer than n numbers are really left (now reachable only by the counter itself).
- The replace restart-at-0 of the L1 fix is gone; the old gap-fill helper is replaced.
- A prod caveat: rolling back the schema migration drops the counter table (numbers already handed out stay on the rows); a later re-apply re-initialises each job from its highest stored uid, so a deleted highest uid could be reused after a rollback.
- Gates on `feature/a2a-sql` (bdf0fce): Phase A 381, schema 162, status 125, export 103, import 583, shared fixture 55/55, combined stack with reverse rollbacks passes. Mutation runs: schema 70/70, status 24/24, export 33/33, import 136/136 (23 new mutants for the counter; 30 stale ones for the old code were removed).

**Decisions still open for the owner (item 1 below is DONE, kept for the record):**
1. **Uid reuse (X26) - DONE, see the update above:** recommended a per-job high-water mark so a deleted uid is never handed out again. The L1 gap fill and the replace restart now reuse numbers in the corner case; decide whether the high-water mark replaces them.
2. M2 and E1 as separate follow-ups (recommended), or before the migrations go live.
3. The S73 list: `file_name` and `based_on` from the JS side, prod pre-checks, push and PRs.

**Prod pre-checks (read-only, still to run before ANY apply):** (a) rows whose `company_id` differs from their job's company in job_phases, job_tasks, job_task_links (expect 0 0 0; query in the a2a_schema migration header); (b) the live `job_audit_log.action_type` CHECK and the live policies on `job_audit_log` (E1); (c) ownership of the new functions equals the `lock_job_baseline` owner; (d) nothing in the app changes `jobs.company_id` of a job that has a schedule (L3); (e) legacy task dates outside 2000-2100 (M1: the clamp only changes what the status function sees). Then apply one migration at a time with simulated-identity verification.

**Gotchas learned:**
- A mutation-run output filtered with `grep` lost the result once (the final line says "mutation check passed: N/N mutants caught", no "SURVIVED" lines when clean): redirect the full output to a file and read it afterwards.
- `supabase/tests/a2a_status/20_after.sql` is generated: edit `20_after.template.sql` and run `node supabase/tests/a2a_status/gen-cases.mjs`.
- Tests that call `t_job(N)` create the job: call it once per N (use a variable) and `t_jid(N)` to look it up. `t_pl(phases, tasks, job)` needs the job as 3rd argument to carry the project uid, otherwise the file imports as foreign.
- The `d0c_common/mutate.mjs` harness uses the FIRST occurrence of each `find`; a mutant needs a unique pattern. Mutations that only change the cap-level case can become equivalent once there is a gap-fill path.
- Long `node -e "..."` commands with nested quotes break in Git Bash: write a script to the scratchpad and run it. Node on Windows does not see `/tmp`; use `cygpath -m`.
- The migrations in the working tree are CRLF (git autocrlf); scripts that edit them must preserve line endings.
- Stray containers: `docker rm -f` names starting with `d0c-`, `review-`, `a2a-all-`.

**Next:** (1) the owner runs the four read-only prod pre-checks in the Supabase SQL Editor (project "Terran Group ERP") and sends the results (one combined SELECT was given in chat: cross-company row counts; `job_audit_log` CHECK and policies; owner of `lock_job_baseline`; task dates outside 2000-2100); (2) apply to prod one migration at a time (schema, status, export, import) with simulated-identity verification after each, only with the owner's go-ahead; (3) E1 follow-up: the real D0c insert policy already requires `user_id = auth.uid()` (the reviewer proved the forged-identity case only on a stub), so what is left is a writer inserting RPC-only action types under their own id; fix = a small separate migration that allow-lists the action types the app writes directly (`job_saved`, `job_deleted` in index.html; every other audit row comes from definer functions or the service role), after confirming the live policy with pre-check 2; (4) JS: send `based_on` and `file_name` and wire Apply and the Replace dialog (mockups shown to the owner: schedule window and Replace dialog with a required reason); (5) M2 follow-up; (6) A2b and A2c.

---

## Session 73 - A2a SQL built on throwaway Postgres in four parallel leaves; independent attack review found a High; fixes PAUSED (2026-10-27)

**Nothing from this session is merged, pushed or applied to prod.** All of it is on LOCAL branches in worktrees under `.worktrees/` on the Z: checkout. Docker now works (Docker Desktop must be running; open a new session after starting it).

**Branches (all local):**
- `feature/a2a-sql` (4819ba1) = integration branch: base contract + the four leaves merged + one integration fix + `supabase/tests/a2a_all/run.sh`. This is the one to continue from.
- Leaves (already merged into the integration branch, kept for reference): `feature/a2a-sql-schema` (42a8179), `-status` (92e3123), `-export` (468b2eb), `-import` (fc0145c).
- `feature/a2a-sql-fixes` (worktree `.worktrees/a2a-sql-fixes`): fixes for the attack review, **paused, gates NOT all met** (commit fc67dae "wip: a2a fixes (paused)"). Implemented, green per that agent's own last runs (not re-run by me): H1 company guard trigger (A2C01) in the schema migration plus company scoping in import and export; M2 cycle check limited to the graph reachable from new edges; M3 named NOT VALID range constraints on msp_uid (1..100000000); L4 merge unpublishes a task whose phase changes; L5 full-row recovery, row locks first, baseline_reset audit; L6 name cleaner; L7 ATTACK_NOTES. Last seen: schema 127, export 97, import 549, status pass, combined stack pass, Phase A 10/381/21, fixture 55/55, mutants schema 39/39 and export 39/39. OPEN: the import mutation run FINISHED with 3 survivors (the first report said it stopped early; that was wrong): m2 "the peel only decrements by one per round" (needs a test with a task that has two predecessors in the same round), m3 "counter counts task uids above the cap" (the test only covers a huge uid through the phase side of the counter), l5 "recovery phases keep only id and name" (no assertion checks full phase columns in the recovery copy). Import gate G2 is therefore NOT met. No final serial mutant re-run for schema/export after the last edits. Edited files are LF. Re-run every gate before merging.

**What was built (new migrations, none applied):**
- `202610271000_a2a_schema.sql`: `job_task_links.link_type`, `msp_uid` on phases and tasks (unique per job), `job_tasks.parent_task_id` (ON DELETE SET NULL) plus the `job_tasks_parent_guard` trigger: same job and company, no self-parent, no cycle, a task chain at most 5 deep (phase is level 1, cap 6), subtree-depth check on re-parent, job/company change rejected while a task has a parent or children. Error classes A2H01-A2H06.
- `202610271100_a2a_status.sql`: `job_schedule_status` honours the four link types and the hierarchy and mirrors `jcSchedCompute`. Shared fixture passes 55/55 on SQL (was 48/55). A pass that does not settle stops and carries on like the JS instead of raising (ruling: a raising function would break the dashboard and nightly snapshot for that job).
- `202610271200_a2a_export.sql`: `prepare_schedule_export(job, kind)` (public wrapper, refuses non-staff kinds to API sessions) over `schedule_export_core`; stable uids max+1 across phases and tasks, writers only, advisory lock (real two-session test), audit row `schedule_exported`. Phase D must call `schedule_export_core(job,'client')` from its definer.
- `202610271300_a2a_import.sql`: `import_job_schedule(job, mode, payload, reason)` (append/merge/replace) plus 7 helpers. Accepts exactly what `schedule-msp.js toPayload` emits (links nested in `tasks[].links`; `project.uid`, `project.manager` marker).

**Tests (integration branch, run from the repo root with Git Bash):** `bash supabase/tests/d0c_common/run.sh <family>` for `phase_a_sql` (10/381/21), `a2a_schema` (6/101/6), `a2a_status` (9/122/13), `a2a_export` (5/90/6), `a2a_import` (5/483/5); `node supabase/tests/d0c_common/mutate.mjs <family>`: schema 27/27, status 20/20, export 28/28, import 90/90 (serial, run before the fixes); `bash supabase/tests/phase_a_sql/run-fixture.sh` 55/55; `bash supabase/tests/a2a_export/concurrency.sh`; `bash supabase/tests/a2a_all/run.sh` (all four migrations together, fixture, reverse rollbacks twice, re-apply). JS suite unchanged, 273/273. `d0c_common/run.sh` gained an optional per-family `requires.txt` (migrations applied before the family stub).

**Integration finding (fixed on `feature/a2a-sql`):** the import accepted 6 nested unphased tasks while the parent trigger caps a chain at 5; the import now counts the implicit phase level.

**Attack review of `import_job_schedule` (independent security-reviewer agent, every finding proven on throwaway Postgres):**
- **HIGH:** policies on `job_phases`, `job_tasks` and `job_task_links` check only `company_id`, not that `job_id` belongs to that company (Phase A and the older job_tasks policy). A writer in company C2 who knows a C1 job id (it is the Project UID in exports and in the `#/schedule/<job_id>` route) can plant rows in the C1 job. A merge then copies C1 names and dates into C2-readable rows, and a planted `msp_uid` 2000000000 or `updated_at` in 2099 blocks the C1 user's append and replace permanently. Export has the same job_id-only scoping. **Planned fix (not finished):** a company-matches-job trigger on the three tables (in the schema migration), `company_id = job company` on every stored-row predicate in import and export, and an import check that raises if foreign-company rows exist. **Prod pre-check needed before applying:** count rows whose `company_id` differs from their job's company in the three tables.
- MEDIUM: the cycle check re-scans all stored links (10 s with a ~10k-task chain, over the 8 s timeout); check only the payload edges. MEDIUM: a writer can set `msp_uid` near 2147483647 and block imports or overflow export; add CHECK `msp_uid <= 100000000`.
- LOW: a merge can make a published task client-visible by dropping its phase (set `client_visible=false` when `phase_id` changes); replace recovery keeps ids and names only (store `to_jsonb(row)` and lock the rows before copying); invisible characters (U+061C, U+3164, tag range) survive the name cleaner; `ATTACK_NOTES.md` R1 is wrong (audit-log UPDATE/DELETE are revoked; the real risk is a forged `schedule_imported` row) and R3 has a small window.
- Held up: grants and anon, search_path, no dynamic SQL, company-scoped atoms, payload type confusion, baseline-guard bypass, concurrent appends.

**Decisions still open for the owner:**
1. Uid reuse: `max+1` can reuse a uid if the highest row was deleted, but X26 says never reused. Recommend a per-job high-water mark (a design change).
2. The JS side must send `file_name` and `based_on` (= max `updated_at` over the job's phases, tasks and links; required when the job already has rows; a mismatch raises 40001). `toPayload` emits neither. The spec's payload JSON differs from `toPayload` (nested links, key names); `toPayload` wins and the spec text should be amended.
3. Prod pre-checks before ANY apply: the cross-company row count above; the live `job_audit_log.action_type` CHECK (none in the stubs, live not seen); ownership of the new functions equals the `lock_job_baseline` owner; apply one migration at a time with simulated-identity verification (the D0/Phase A method).
4. (Done in S74: `feature/a2a-sql` was merged to master as files in PR #187.)

**Gotchas learned:**
- In Windows PowerShell plain `bash` is WSL's bash (no distro installed): use `& "C:\Program Files\Git\bin\bash.exe" supabase/tests/...` from `Z:\09-DevPro\projects\meridian-erp`. The old `phase_a_sql/run.sh` named in S72 does not exist; the baseline is `bash supabase/tests/d0c_common/run.sh phase_a_sql`.
- `git worktree add` with a relative path from inside another worktree nests it wrongly (`.worktrees/.worktrees/...`): run it from the repo root.
- Parallel leaves that each pass alone can still conflict on merge (the depth cap): always run the combined stack (`a2a_all/run.sh`) and every family on the merged branch.
- Stray containers from killed mutation runs (`d0c-*`, `impdbg`, `dbgpg`) can be removed with `docker rm -f`; `open-webui` is unrelated.

**Next (superseded by Session 74):** the fixes branch was finished and merged into `feature/a2a-sql` in S74; see Session 74 for the current list.

---

## Session 72 - A2 recorded in the specs; Gantt arrows by link type (2026-10-27)

**Merged to master:**
- **#179 (docs):** X1 amended (summary rows weight 0) and rules **X24-X30** added to `00-overview.md` section 8; A2 added to the phases list and reserved table names; `99-roadmap.md` gained the A2 phase row, sequencing steps 2a/2b/2c (with what is already done), decisions 24-25, three risks, a rough effort row and two cross-phase rules; `phase-d-client-portal.md` got an amendment (client download goes through the shared codec and `prepare_schedule_export(..., 'client')`); the A2 spec is marked accepted and its "files to update" list marked done. verify-spec (A2, B, C, D, overview), verify-roadmap and verify-guards pass.
- **#180:** the Gantt draws arrows by link type: FS unchanged byte for byte, SS start to start, FF finish to finish, SF start to finish, with the matching approach side and a detour through the gap between rows when an arrow would double back. Missing or unknown type = FS; the same pair with different types draws both. 44 Gantt tests, mutation harness 62/62. Looked at in the real page with stubbed data. Dormant on the live page until `link_type` exists.

**State at the end of the session:** master f91c553; 273 tests pass (`node --test scripts/tests/ui/*.test.mjs scripts/tests/schedule/*.test.mjs`); mutation harnesses: compute 67/67, codec 57/57, window 44/44, Gantt 62/62. No open PRs.

**Not done (unchanged from S71):**
- (Resolved in S73: Docker works.) Old text: Docker was not installed. Windows 11 Home steps given to the owner: check virtualization in Task Manager, `wsl --install` (admin PowerShell) and restart, install Docker Desktop (WSL 2 backend), then verify with `docker --version`, `docker run --rm hello-world` and `docker run --rm postgres:17-alpine postgres --version` (the runner `supabase/tests/d0c_common/run.sh` uses `postgres:17-alpine`). Open a NEW session afterwards so the app picks up the command, run `bash supabase/tests/phase_a_sql/run.sh` as a baseline (before 10, after 381, rollback 21), then write the A2 SQL.
- Owner item 9 (try **Open schedule** on a real work order and the ProjectLibre interop) and the lawyer items.
- Gantt nesting by `parent_task_id` (waits for the column).

**Gotchas:**
- The Gantt mutation harness (`scripts/tests/ui/schedule-gantt-mutate.mjs`) requires each pattern to occur exactly once in `index.html`; when you change the connector code, update the mutants that quote it (two had to be rewritten in S72).
- A background `node` server started for a visual check reports "failed, exit 127" when it is killed afterwards; that is the expected result of stopping it (Stop-Process on the listening port).
- An auto-fix monitor was switched on for PRs in the S72 session; no CI exists on this repo, so it has nothing to react to.

**Next:** install Docker and start a new session; then the SQL half of A2a (see the Claude-side list); in parallel the owner checks above.

---

## Session 71 - A2 resolved and A2a built on the JS side: link types, hierarchy, MSPDI codec, schedule window (2026-10-26)

**Merged to master (all deploy automatically on push):**
- **#174 (docs):** N1-N11 resolved in `docs/specs/project-portal/phase-a2-projectlibre.md` plus the A2a/A2b/A2c split and the fixture findings. Owner approved. Later amended after reading the code: N3-N5 (see Findings).
- **#175:** `jcSchedCompute` handles link types FS/SS/FF/SF (forward and backward pass). Missing or unknown type = FS, so nothing changes until the migration adds `link_type`. 7 hand-derived fixture cases, critical-set and slack asserts. The 45 original cases pass unmodified.
- **#176:** (a) hierarchy in `jcSchedCompute` (`parent_task_id`): a row with children is a summary: derived dates from its leaves, weight 0, never critical, excluded from progress and forecast; output gains `summaries`; links out of a summary use its derived start/end; FS/SS into a summary constrain every leaf. **Approximations, flagged with a `summary-link-approx` warning and ignored:** FF/SF into a summary, and SS/SF out of a summary in the backward pass. Parent cycles are cut with `hierarchy-cycle`. 3 more fixture cases (now 55 shared cases). (b) **`schedule-msp.js`**, the pure MSPDI codec at the repo root: `parse`, `toPayload`, `build`.
- **#177:** read-only schedule window, route `#/schedule/<job_id>` (new tab from an **Open schedule** button on the Schedule card): KPI strip, task table (phases, predecessors with type and lag, slack, critical marker), details pane, the Phase A Gantt, **Export XML** and **Import XML dry run** (parse + preview; Apply disabled, says the DB upgrade is needed). Nothing in the window writes to the DB (a test asserts it). `index.html` now loads `schedule-msp.js` with a script tag.

**Tests:** 272 pass (`node --test scripts/tests/ui/*.test.mjs scripts/tests/schedule/*.test.mjs`); mutation harnesses: compute `node scripts/tests/schedule/mutate.mjs` 67/67, codec `node scripts/tests/schedule/msp-mutate.mjs` 57/57, window `node scripts/tests/ui/schedule-window-mutate.mjs` 44/44. verify-spec / verify-roadmap / verify-guards pass. The window was also looked at in a real browser page (served locally, login and data stubbed): layout, escaping, import preview, export, route restore; no console errors. **Not** tested against real Supabase or a login.

**Findings worth remembering:**
- **The job-card save deletes every entry row for the job and re-inserts them with new ids** (`jcSaveJobData`, all seven entry tables). So N4's `task_id` must be part of the job-card row model and written on every save; a separate update would be erased. There are seven entry tables (labour, equipment, material, consumable, hardware, tooling, subcontractor); only labour and equipment carry time. `labour_entries.tasks` / `equipment_entries.tasks` are catalogue task names from `config_tasks`: a different concept, do not reuse.
- **ProjectLibre dates:** a task that starts mid-day (13:00) legitimately ends the next working day, so a day-granular recompute of finish dates corrupts valid data (my first version did, on fixtures 01 and 02). Rule now: keep the stored finish unless it falls on a NON-working day of the file's calendar (fixture 06, stale across an exception); then recompute from the calendar using time of day. Zero-duration leaves are treated as milestones (fixture 01 has two).
- **`escHTML(0)` returns an empty string** (it tests truthiness). Any number passed to it vanishes at 0 ("0%" showed as "%"). The window uses `schedWinEsc` (stringifies first). Check this anywhere else numbers go through `escHTML`.
- Export UIDs are TEMPORARY (1,000,001+) with `Project/Manager = meridian-readonly-export`, because stable UIDs come from `prepare_schedule_export` (not built). So an exported file is "foreign" on import (append/replace only) until then. The file carries a placeholder ownership notice, wording for the lawyer.
- The Gantt renderer still draws arrows end-to-start whatever the link type and does not nest by `parent_task_id`.
- Two-tab token refresh race (spec R3) was not touched; Supabase's refresh-token reuse window should cover it but it was not exercised.
- **Docker is not installed** on the machine used this session (`docker: command not found`). Every SQL change in this project must be proven on throwaway Postgres first, so the SQL half of A2a is blocked on that.

**Gotchas:**
- Shell quoting: a missing closing quote in a long `node "...path"` Bash command fails with "unexpected EOF"; check quotes before blaming the script. For multi-line JS edits write a script file to the scratchpad instead of `node -e`.
- `Edit` works on files in `.worktrees/<name>/` (the old "Edit/Write are blocked" gotcha did not bite this session). `git worktree add` needs `--no-track` against `refs/remotes/origin/master`, or it prints a tracking hint and (once) failed to check out.
- `fixture.json` is CRLF with 1-space indent and no trailing newline: append cases by splicing text, never re-serialise (it rewrites the whole file).
- PR bodies/commits: the session ends commits with the Co-Authored-By line given by the app.

**Next (in order):** install Docker; then SQL for A2a (see Claude-side list); owner item 9 (live check of the window and ProjectLibre interop); lawyer items; roadmap/X-rule edits for A2; Phase B on go-ahead.

---

## Session 70 - A2 owner decisions recorded; MSPDI fixtures merged; handoff and spec corrections (2026-10-21)

**Done:**
- `handoff.md` restructured (PR #170): newest session first, stale statuses fixed, consolidated Open items.
- The owner answered A2 open questions O1-O8. **Changed:** O1 real task hierarchy, O2 resources in A2 with auto-fill from the job-card sections, O5 undo/redo built, O6 clients see baseline behind a release agreement (ownership stays with Q2 Machines). O3, O4, O7, O8 keep their defaults.
- A2 spec amended (new "Owner decisions" section, Superseded markers, new design points N1-N11, proposed X29 and X30) and a Phase D amendment (agreement gate, open questions 9-10). Spec text only: no migration, no code.
- **MSPDI fixtures merged (PR #172)**: six ProjectLibre files (01 realistic mixed-link job with % complete, 02 all four link types with lag and lead, 03 two summaries and a milestone, 04 four-level hierarchy, 05 resources and a baseline, 06 Mon-Fri calendar with a holiday exception), one **synthetic** 07 (hand-written Material resource, not from any real tool), `README.txt` with expected values, and a `.gitattributes` keeping them LF.
- **Findings from real ProjectLibre output** (full list in the fixtures README): link type codes 0=FF 1=FS 2=SF 3=SS; lag in tenths of a minute; durations in working hours, never days; hierarchy from OutlineLevel only (WBS is unreliable); unassigned tasks use placeholder resource -65535; ProjectLibre does NOT export Material resources correctly (written as Work, junk work value seen); stored finish dates can be stale across calendar exceptions; the default save is the native .pod, and saves on the Z: drive can leave a `_tmp0.xml` instead of the real file.
- Fixed here: the A2 spec is merged (PR #168), not unpushed; `CLAUDE.md` line count for `index.html` (about 20,350).

**Next:** you have the client agreement drafted by your lawyer; resolve N1-N11 and decide whether to split A2 into A2a (links, hierarchy, codec, window), A2b (resources and job-card fill), A2c (undo/redo); then the engine (see Open items). Codec rules the fixtures force: durations hours to days via the file calendar; recompute finishes across calendar exceptions and warn; skip placeholder resources; warn and drop quantities on material-like resources; never trust WBS.

**Gotcha:** before writing "unpushed" or "not merged", check `git branch -a --contains <sha>` or `gh pr list`; handoff text goes stale.

---

## Session 69 — Phase A2 spec (ProjectLibre / MS Project compatibility) written; PR #137 verified (2026-10-21)

**Done:**
- **PR #137 (browser history sync) verified working live by the owner.** Closes the "merged unverified" note in Session 51.
- **Phase A2 spec written and committed** on branch `docs/phase-a2-projectlibre` (off `origin/master`, worktree `.worktrees/spec-a2-projectlibre`), file `docs/specs/project-portal/phase-a2-projectlibre.md`. **Merged to master via PR #168.** `verify-spec`, `verify-roadmap` and `verify-guards` pass. Spec only: no migration applied, no code changed.
- ProjectLibre is installed at `C:\Program Files\ProjectLibre` (`ProjectLibre.exe`, bundled runtime; no separate Java needed). It is a GUI app: used for creating fixtures and manual interop checks, not scriptable from here.

**What A2 decides (owner goals: share files with ProjectLibre/MS Project, copy a proven platform's features, link tasks to Work Orders for resources/QC/documents, client download of the schedule):**
- A2 is **additive on top of Phase A, which is already live** (migration `phase_a_schedule_v2`, Session 66). Do not amend the Phase A spec.
- **MS Project XML (MSPDI) is the only interchange format.** `.mpp` (proprietary binary) and `.pod` (ProjectLibre native, believed Java-serialised, unverified) are out; users re-save as XML. Owner rarely receives `.mpp`.
- Schema (additive, no new table): `job_task_links.link_type` (FS/SS/FF/SF), `msp_uid` on `job_phases` and `job_tasks` (one UID space per job), RPCs `prepare_schedule_export` and `import_job_schedule` (atomic; append / merge / replace; replace and baseline need `ops:work-orders:approve`, replace needs a reason).
- Calendar: Meridian schedules in calendar days. Export writes a 7-day calendar and pins starts with Start No Earlier Than so ProjectLibre cannot pull tasks earlier; import takes the file's dates as authoritative.
- **Dedicated schedule window:** full-screen route `#/schedule/<job_id>`, opened in a new tab from the Work Order's Schedule card (task table, Gantt, details pane, import/export dialogs). Codec in its own pure file `schedule-msp.js`; `jcSchedCompute` and the Gantt functions stay in `index.html` and are reused.
- **Client download** (contract only; built in Phase D): client-visible rows only (X22), no assignee names, weights, critical flag or baseline; audited via `prepare_schedule_export(..., 'client')`.
- Proposes cross-phase rules X24-X28 (link types, interchange, UID space, audit/no-publish on import, task id as the anchor for later phases). They are **not yet added** to `00-overview.md`, `99-roadmap.md` or `phase-d-client-portal.md`; the spec ends with the list of those edits to make on acceptance.
- Out of scope, with reasons: resources and utilisation (own phase "R", reuse `employees` and `config_equipment`), working calendars, scheduling constraints, arbitrary outline depth (two levels only; deeper levels flattened with a warning), task notes, Gantt drag-edit.

**Risks to remember:**
- **R1: the MSPDI details come from the public schema and memory; no ProjectLibre file has been inspected.** Fixtures from the owner come first.
- Link types change `jcSchedCompute` and SQL `job_schedule_status`, which Phase A shipped. FS-only results must stay identical (the 45-case shared fixture must pass unmodified).
- Two tabs may race on token refresh (`tryRestoreSession()`); check before building the new-tab window.
- `import_job_schedule` is a definer function that can delete (replace mode) and must be owned by the owner of `lock_job_baseline`; it needs the independent attack review that D0d got.

**Open questions in the spec (defaults apply unless the owner objects):** O1 flatten deeper outlines; O2 defer resources to Phase R; O3 copy-and-verify the codec into the portal; O4 codec in its own file, window inline; O5 no undo in v1; O6 no baseline in client files; O7 imported weights NULL; O8 add nullable `task_id` notes to the B and C specs.

**Next steps:**
1. **Owner:** create 3-4 sample projects in ProjectLibre and save each as MS Project XML (simple FS chain; mixed link types with lag and lead; milestones plus a summary task; resources plus a baseline; a Mon-Fri calendar project). Commit them under `scripts/tests/schedule/mspdi/`. Add an MS Project sample if available.
2. Owner review of the A2 spec and its open questions (done 2026-10-21, see Session 70).
3. On acceptance: add the roadmap row, X24-X28 and the Phase D note.
4. Build order: engine (link types, extended fixture) first, then the codec, then the migration on the throwaway Postgres, then window UI, import dialog, export menu.

**Housekeeping / gotchas found this session:**
- The `Z:\09 DevPro\projects\meridian-erp` checkout was on `docs/handoff-pr137-note` and its `handoff.md` stopped at Session 51; `origin/master` was at Session 68. Pull or branch from `origin/master` before reading the handoff.
- Edit/Write are blocked on the base repo's worktrees: write the file to the scratchpad and copy it in with `cp`.
- Still open from earlier sessions: `www` alias/cert to-dos (Session 51), the PO module live click-through (Session 48), PO list search/pagination check (Session 49), rotate the ERP password, confirm the BMS Bar Stock cost in Job Config, GreenGeeks WAF block recurrence, and the owner checks listed in Session 68.

---

## Session 68 — Wrap-up and where things stand (2026-10-21)

**Done this stretch (all merged to master, all applied/deployed as noted):**
- D0 hardening chain COMPLETE on prod: D0a (staff-only + storage), D0b (`erp-user-access` function), D0c (all five families), D0d (identity-table RLS, `d0d_identity`). Legacy open policies 0; 88 `d0c_` policies; client-like logins and `anon` see nothing.
- Edge functions deployed (`verify_jwt=false`): `create-erp-user` v9, `update-erp-user` v4 (company-scoped authorisation, real Auth error messages, 12-character minimum), `erp-user-access` v1.
- Phase A live: migration `phase_a_schedule_v2` applied; UI (KPI strip, baseline lock, custom Gantt, task table with phases/milestones/weights/predecessors/publish toggle) deployed; the shared progress/status rule exists once in SQL and once in JS and a 45-case hand-derived fixture passes on both.
- Bug fix #165: closing a modal opened from the work-order form no longer reloads the Work Orders list (deleting a schedule phase used to drop the open job).

**Owner checks still open (only the owner can do these; Claude cannot log in):**
1. Live ERP, as yourself: open User Management, Edit Permissions and the Role Manager; confirm they load and save after D0d (REST call shapes were verified at SQL level only; if anything fails, run `supabase/rollbacks/202610211000_d0d_identity_down.sql`).
2. Live ERP: Create User and Edit User with a throwaway account (new function versions); try an 11-character password to see the real error.
3. Live ERP: a work order's Schedule card: Apply template, add tasks, a milestone and a predecessor, Lock baseline; check the KPI tiles and the Gantt.
4. Real viewer / Office Admin login: Work Orders shows "Read-only access" and no Save buttons.
5. Optional Supabase dashboard settings: "Require current password when updating"; leaked-password protection needs the Pro plan.

**Known limits (not fixed, by design or deferred):**
- `user_has_perm()` is not company-scoped (a role holding an atom in one company applies across the user's companies); D0d's helpers are company-scoped but the older D0c policies still use it.
- A holder of `admin:users` can create a user with a fresh email through `create-erp-user` and assign any non-super role in their company: `admin:users` means every non-super atom in that company. Assignments are not capped by the assigner's own atoms (only role edits are).
- Office Admin can rename approved cost items (RLS cannot restrict columns); `employees` PII is readable by all Work Orders/AP readers; commercial job columns are visible to read roles.
- A refused job delete (no delete right) can look successful in the UI (`jcDeleteJob`).
- `job_drawings.storage_key` prefix = `company_id` is not enforced yet (Phase B guard).
- The publish-refusal for a write-only role (no `ops:work-orders:approve`) could not be tested live (no such role; SQL editor sessions are exempt); it is covered by the throwaway-Postgres suite.
- Security advisors that remain: `set_updated_at` mutable search_path (minor) and the intended SECURITY DEFINER-helper lints (RLS helpers, `lock_job_baseline`).

**Next on the roadmap (not started; needs owner go-ahead):** Phase B (quality: ITP, hold points, NCRs), then Phase C (progress updates, S-curve, snapshots), then Phase D (client portal; D0 prerequisites are done). Method that worked: spec review, parallel agents per leaf in their own worktrees, every SQL change proven on throwaway Postgres (`bash supabase/tests/d0c_common/run.sh <family>`), mutation checks, an independent attack review for security SQL, apply to prod one family at a time with simulated-identity verification in a rolled-back transaction.

**Housekeeping:** many local worktrees remain under `.worktrees/` (d0a/d0b/d0c-*, phase-a-*, authz-tighten, d0d, fix-phase-delete, handoff-*, spec-project-portal); all their branches are merged, so they can be removed with `git worktree remove` when convenient.

---

## Session 67 — D0d identity-table RLS built, tested, and APPLIED to prod 2026-10-21 (migration d0d_identity)

**APPLIED to prod 2026-10-21 with owner go-ahead** as `d0d_identity` (pre-flight: live policies matched the rollback exactly, no triggers, none of the d0d_ functions existed; the one active user without a home company is Brandon, a super admin, unaffected by the guards). **Live verification as the four real users plus throwaway probe users inside a rolled-back transaction: 73 PASS, 0 FAIL** (logins, own-row reads, last_login and force_password_change paths; Vikash and Office Admin refused every escalation; a probe company admin allowed legitimate rename/re-role/overrides and refused puppet insert, super-role assignment, self-edit, cross-company and super-admin tampering; client-like login and anon see nothing; Brandon and Vanessa keep full ability). Post-check: 4 users, 6 assignments, 7 roles (no probe leftovers), 88 d0c_ policies, 0 open permissive policies. Advisors: only the expected extra SECURITY DEFINER-helper lints for the d0d_ RLS helpers. **Owner check still to do in the live ERP:** open User Management, Edit Permissions and the Role Manager as yourself and confirm they load and save (REST call shapes were verified at SQL level only). Rollback: supabase/rollbacks/202610211000_d0d_identity_down.sql.

**Date:** 2026-10-21. Branch `feat/d0d-role-escalation`. Files: `supabase/migrations/202610211000_d0d_identity.sql`, `supabase/rollbacks/202610211000_d0d_identity_down.sql`, `supabase/tests/d0d_identity/` (`10_stub_extra.sql`, `15_before.sql`, `20_after.sql`, `30_rollback.sql`, `mutations.json`, `live_verify.sql` + `live_verify_stub.sql`). Nothing was applied to prod and `index.html` is untouched.

- **Holes closed:** (1) any `admin:users` holder in ANY company could assign any role (incl. super_admin) to anyone incl. self and rewrite role/overrides of any row in a company they only belong to; (2) any active staff member could INSERT an `erp_users` row for an arbitrary `auth_user_id` (a client login becomes "staff"), edit colleagues' profile, or change own `is_active`/`company_id`; (3) a company admin with `admin:roles` could create/edit a custom role carrying `admin:companies` and assign it; any login (incl. a future client) could read all roles.
- **Design:** helpers `d0d_can_admin_users(cid)` (super OR `admin:users` through a role assigned IN that company), `d0d_my_erp_user_id`, `d0d_actor_has_atom`, `d0d_role_assignable`, `d0d_overrides_ok`, `d0d_role_is_super`, `d0d_user_is_super`, `d0d_atom_true` (same truthiness as the live `(x->>k)::boolean`, never raises). Policies `TO authenticated`; ucr gets RESTRICTIVE `d0_no_anon` + `d0_staff_only`, `erp_users` and `erp_roles` get `d0_no_anon` only (login must read own row); `roles_select` = `is_erp_staff()`. No DELETE policy on ucr. Triggers `d0d_ucr_guard`, `d0d_users_guard`, `d0d_roles_guard` (SECURITY INVOKER, bypass for `current_user` in postgres/service_role/supabase_admin).
- **Deviations/additions:** ceiling rule on role edits (a non-super may only newly grant atoms it holds in the role's company); a non-super cannot touch a super admin's profile/assignment/role; `admin:companies` may only be absent or exactly `false` for non-supers (garbage values would make the live helpers raise); role id/company_id/is_system immutable; roles_delete refuses super-carrying roles for non-supers; overrides may not carry `admin:companies`.
- **Tests:** `bash supabase/tests/d0c_common/run.sh d0d_identity` -> before 20 / after 425 / rollback 15, re-apply 425. `node supabase/tests/d0c_common/mutate.mjs d0d_identity` -> 87/87 caught, 9 documented equivalents. `live_verify.sql` (rolled-back DO block, 73 checks) passes on the stub populated with the four real users.
- **To apply:** run the migration in the SQL editor, then `live_verify.sql`, expect `FAILS: 0` in the error text; roll back with the down script if any real-user check fails. Audit any SECURITY DEFINER function that writes these three tables first (they run as the owner and skip the guard triggers by design).
- **Review round 2 (independent attack review, all fixed with tests first):** (1) `erp_users` INSERT is super-only (no puppet users / client takeover; create-erp-user uses service_role); (2) profile columns are global, so a non-super may change someone else's row only if they administer the home company AND every company the person has an assignment in (`d0d_can_admin_user`); (3) role ceiling is symmetric (adding AND removing an atom needs the atom); (4) non-super role writes must use real booleans (a planted string made `user_has_perm` raise 22P02 for holders); (5) `d0d_user_is_super` / `d0d_role_is_super` answer only to user admins and `roles_select` = global + own-company roles (+ all for supers); (6) two mutants formerly listed as equivalent now have tests.
- **Known residuals:** an `admin:users` holder can still create a puppet user with a fresh email through the edge function and assign any non-super role in their company, i.e. `admin:users` effectively means every non-super atom in that company. Older residuals: (erp_users INSERT and shared-user lockout are now closed); assignments are not capped by the assigner's atoms (only role edits are).

---

## Session 66 — Phase A migration APPLIED to prod (2026-10-21)

**Date:** 2026-10-21, owner go-ahead. Migration `202610210600_phase_a_sql.sql` (PR #162) applied as `phase_a_schedule_v2`. Pre-flight (read-only): `job_tasks` had 0 rows, no triggers, 4 permissive policies, the 12 live columns the tests assumed; none of the new tables/functions existed; legacy `depends_on` data clean (0 self, cross-job, dangling, cycles). The Phase A UI (PR #163) went live earlier in fallback mode and now picks up phases, links, milestones, weights, KPI strip, baseline lock.

**Applied:** tables `job_phases`, `job_task_links` (RLS on, 4 policies each `TO authenticated`); 8 new `job_tasks` columns + 2 check constraints; 7 triggers (cycle guard, baseline guard, `set_updated_at` x3, visibility guard x2 with exactly 2 args); functions `lock_job_baseline` (definer, authenticated only), `job_visibility_guard` (trigger-only, no API EXECUTE), `job_task_client_visible`, `job_task_weight`, `job_task_planned_pct`, `job_schedule_status` (invoker; `anon` cannot execute any of them).

**Verified live as simulated identities in one rolled-back transaction (49 checks, all as expected):** Vikash (operations_tech) created phase/tasks/milestone/link, a legacy-columns-only insert still works, milestone start<>end, cycle, self-link, bad colour and negative weight refused (23514), direct baseline write refused, `lock_job_baseline` locked 3 tasks, a re-baseline without reason refused and with reason worked, 2 audit rows with `username` = Vikash Rambaran, publish then rename auto-unpublished with audit reasons `publish`,`wording_edited`, stale `updated_at` in the body was overwritten, deleting a phase left tasks unphased. Office Admin: reads phases/links/status, cannot insert (RLS 42501), update touched 0 rows, cannot lock. Brandon (super admin): lock/re-baseline ok. A signed-in user with no company membership (client-like): 0 phases/tasks/links, 0 status rows, lock and insert refused. `anon`: 0 rows, status and lock denied. `authenticated` cannot call `job_visibility_guard()`. Post-check: tasks 0, phases 0, links 0, no leftover audit rows, jobs 13, open permissive policies 0, `d0c_` policies 88.

**Not verifiable live:** the publish-refusal for a write-only role without `ops:work-orders:approve` (no such live role; the migration-session exemption `session_user = postgres` applies in the SQL editor): covered by the throwaway-Postgres suite (381 asserts, 181/181 mutants).

**Advisors:** only new line is `lock_job_baseline` being executable by `authenticated` as SECURITY DEFINER (intended; the permission and company checks are inside). Trigger functions `job_task_links_no_cycle` / `job_tasks_baseline_guard` keep the default EXECUTE grant (they cannot be called outside a trigger).

**Rollback:** `supabase/rollbacks/202610210600_phase_a_sql_down.sql`.

**Still to do:** (1) owner check in the live ERP: open a work order, Apply template, add tasks/milestone/predecessor, lock baseline; (2) D0d (role-escalation RLS on `erp_user_company_roles` / `erp_users`, with a function for the Edit Permissions modal); (3) Phase B, C, then D.

---

## Session 65 — Phase A task table + phases/links data layer (live since Session 66; degrades without the migration)

> Status: superseded. Migration applied in Session 66; the fallback path is now only a safety net.

**Date:** 2026-10-20. Branch `feat/phase-a-ui-table` (stacked on `feat/phase-a-compute`). Staff UI leaf of Phase A in `index.html`: the Schedule card's data layer and task table. Block `// ── SCHEDULE TASK TABLE ──` ... `// ── END SCHEDULE TASK TABLE ──` sits directly above `jcLoadTasks()` (CSS: `/* schedule-table:begin */` block next to the `.jc-sched-*` rules); `jcLoadTasks/jcRenderTasks/jcAddTask/jcTaskSet/jcDeleteTask` were rewritten in place. Globals `jcSchedPhases` / `jcSchedLinks` are declared right after `jcTasks`.

- **Degrades gracefully:** `jcLoadTasks` also reads `job_phases` and `job_task_links`; if either errors (tables not migrated yet) the card runs the v1 table (single `depends_on` select, no phase/milestone/weight/client columns, no `phase_id` in inserts, no `is_critical` writes) and shows a quiet notice. Nothing was run against prod.
- **New columns:** Phase select, Milestone checkbox (sets end = start; weight field disabled), Weight (empty = NULL, placeholder = effective weight via `jcTaskWeight`), Predecessors dropdown (checkbox list; diff against `job_task_links`: adds POSTed first, removals DELETEd by id, first predecessor mirrored into `depends_on`; the DB "dependency cycle" error toasts and reverts), "Client" toggle per task and per phase (needs `ops:work-orders:approve` to enable; after a wording edit the server's row is merged and an "Unpublished by edit: re-publish" badge shows).
- **Phases bar:** Apply template (only with no phases; ONE array POST, `JC_PHASE_TEMPLATES` default five, sort_order 10..50, `byJobType` empty), + Add phase, inline rename, up/down (rewrites sort_order with gaps of 10), delete (confirm; tasks fall to Unphased). Catalogue picker over `config_tasks` places a task via `categoryToPhase[category]`; unmapped categories are flagged in the picker. There was no existing schedule "add from catalogue" flow, so this picker is new. New tasks join the phase of the last row.
- **Critical cache:** after load and every edit `jcSchedCompute` runs and `is_critical` is PATCHed for differing rows in at most two `sbPatchWhere` calls (writers only, silent on failure, never retried by itself). A very large diff could exceed URL limits (about 200 ids); not chunked.
- **updated_at:** `job_tasks`, `job_phases`, `job_task_links` were added to `NO_UPDATED_AT` so the shared helpers stop sending a client `updated_at` (the migration's trigger owns it). Until the migration is applied `job_tasks.updated_at` is therefore no longer bumped by task edits.
- **Edits to one task are serialised** (`jcSchedSerial`), so a slow earlier PATCH cannot overwrite a later one; Add Task / Apply template ignore double clicks.
- **Contract with the other leaves:** after every load and edit `jcRenderSchedKpis()` then `jcRenderSchedGantt()` are called, each guarded by `typeof === 'function'`.
- **Tests:** `node --test scripts/tests/ui/schedule-table.test.mjs` (54) and `node scripts/tests/ui/schedule-table-mutate.mjs` (54/54 mutants caught). `scripts/tests/schedule/compute.test.mjs` gap check relaxed (other leaves add blocks between the compute block and `jcLoadTasks`).
- **Not verified:** a real browser against a migrated database (no migration exists in prod); the picker/dropdown styling.

---

## Session 64 — Phase A custom Gantt renderer (UI only; reads the new columns, live since Session 66)

> Status: superseded. Migration applied in Session 66; not yet seen in the live ERP by the owner (see Open items).

**Date:** 2026-10-20. Branch `feat/phase-a-ui-gantt` (stacked on `feat/phase-a-compute`). Replaces the frappe-gantt chart in the per-job "Schedule & Tasks" card with a dependency-free renderer in ONE block of `index.html`, `// ── SCHEDULE GANTT RENDERER ──` ... `// ── END SCHEDULE GANTT RENDERER ──`, directly below `// ── END SCHEDULE COMPUTE ──`, plus one CSS block `/* schedule-gantt:begin */ ... end`. The only other edit: `jcRenderSchedGantt()` now just calls `jcRenderJobGantt()` (same name, `#jc-sched-zoom` Day/Week/Month = 28/8/3 px per day). The portfolio Gantt and `jcLoadGanttLib` are untouched. No prod change, no SQL.

- **Pure layout + dumb drawer:** `jcGanttLayout(model, opts)` returns plain data (rows with y, bars x/width, ghost, progress width, diamonds, TODAY x, axis ticks, connector paths); `jcGanttDraw(el, layout, ui)` only draws it with `createElementNS` / `textContent` / `setAttribute` (never innerHTML). `jcRenderJobGantt()` never throws (quiet "could not be drawn").
- **Reads at call time:** `jcTasks`, `jcSchedPhases`, `jcSchedLinks` (undefined = []), the open job's due date/status from the live form (`#jc-f-due-date`, active `#jc-status-btns` button) with `jcDashData` as fallback. Critical colouring uses `jcSchedCompute().crit`; if compute throws it falls back to the cached `is_critical`. With no `jcSchedLinks` rows it builds links from the legacy `depends_on`.
- **Behaviour:** phase headers (tint, chevron, derived span, weighted % from `phaseRollups`, thin rollup bar) + implicit Unphased group; ghost bar from baseline (35%, 4 px lower, thinner); milestone diamonds (filled at 100, red outline when past today and incomplete); gold TODAY line above the bars (middle of today's local-date cell, flag in the sticky axis; scrolled into view on open / zoom change); critical-only connectors with a "Show all dependencies" toggle; hover tooltip incl. slip days and "Added after baseline". Collapse state lives in a module Set, reset when the job id changes, kept across redraws together with the scroll position.
- **Deviations / choices:** the sticky date axis is its own small `<svg>` above the body `<svg>` (sticky cannot live inside one svg); left pane is `position:sticky; left:0` inside one scroll container so horizontal scroll moves only the timeline. Dates outside 1990..2100 count as bad data (row shows "unscheduled"). A task with only one date is "unscheduled". End before start draws the span between and flags it in the tooltip. The month name repeats about every 180 px in the axis so it stays readable when scrolled. Right padding leaves 240 px for a milestone label.
- **Tests:** `node --test scripts/tests/ui/schedule-gantt.test.mjs` (43 tests: pure layout, fake-DOM drawer incl. XSS, entry point, static checks); `node scripts/tests/ui/schedule-gantt-mutate.mjs` breaks the block 50 ways and must catch all. Looked at in a real browser on a scratch page (outside the repo) at all three zooms; not yet seen inside the live ERP page (needs the migration + login).
- **Next:** merge after the KPI strip and task-table branches; check the card once the migration is applied (a long job at Month zoom, many phases, narrow windows: the left pane is a fixed 320 px).

---

## Session 63 — Phase A KPI strip + baseline lock UI (live since Session 66)

> Status: superseded. The `lock_job_baseline` RPC exists in prod since Session 66; the owner check of the Schedule card is still open (see Open items).

**Date:** 2026-10-20. Branch `feat/phase-a-ui-kpi` (stacked on `feat/phase-a-compute`). One block `// ── SCHEDULE KPI ──` ... `// ── END SCHEDULE KPI ──` above the compute block, one CSS block `/* schedule-kpi:begin */`, and the Schedule card now has `<div id="jc-sched-kpis">` above the bar (legacy `#jc-sched-overall` kept, hidden).

- **Entry point** `jcRenderSchedKpis()` (never throws; the task loader/table agent must call it after every load/edit). Reads `jcTasks`, `jcSchedPhases`, `jcSchedLinks`, `jcCurrentJobId` at call time and the job status / due date from the form (`jcSchedJobCtx()`), so it must also be called when the due date or status changes.
- **Tiles:** Overall progress (bar + planned marker) and Schedule status pill with "Handover forecast .. · due .. (+N d)", all from `jcSchedCompute`.
- **Baseline:** caption from max `baseline_locked_at` plus the latest `job_audit_log` baseline row for the name (cached). Button (`ops:work-orders:approve`, not read-only, saved job, a dated task): first lock = confirm dialog, re-baseline = inline mandatory reason. Calls RPC `lock_job_baseline(p_job_id, p_reason)` via `sb('rpc/...')`; a missing function shows "Baseline locking is not available yet".
- **Not applied / not verified:** the RPC does not exist in prod until the SQL migration leaf lands, so the button cannot be exercised end to end; no real-browser run behind the login (only a static render of the tiles in dark and light themes).
- **Tests:** `node --test scripts/tests/ui/schedule-kpi.test.mjs` (30) and `node scripts/tests/ui/schedule-kpi-mutate.mjs` (31/31 caught).

---

## Session 62 — Phase A compute module + shared fixture (JS side; wired into the UI in Sessions 63-65)

> Status: superseded. Wired in by the Session 63-65 UI leaves; live since Session 66.

**Date:** 2026-10-20. Branch `feat/phase-a-compute`. Adds the one shared, DOM-free compute block to `index.html` (`// ── SCHEDULE COMPUTE (shared) ──` ... `// ── END SCHEDULE COMPUTE ──`, directly above `jcLoadTasks()`): `jcTaskWeight`, `jcPlannedPct`, `jcSchedCompute({tasks, links, phases, job, today})`. Nothing calls it yet; no UI, no migration, no prod change.

- **Mirrors the SQL** `job_task_weight`, `job_task_planned_pct`, `job_schedule_status` in `docs/specs/project-portal/phase-a-schedule-v2.md` line by line (SQL is canonical). Constants `JC_SCHED_LATE_DAYS = 5` / `JC_SCHED_GAP_PTS = 10`, five labels, 2 dp stored values (integer hundredths, half-up), display integer = half-up of the stored 2 dp value, UTC day-number date maths (no `Date`).
- **Deliberate differences:** a dependency cycle returns `warnings: ['cycle']` instead of raising; null/NaN inputs are coerced (progress 0, weight NULL, lag 0).
- **Spec vs SQL:** the SQL stores the status gap in an `integer` variable, so `overall - plannedToday` is rounded half away from zero before `< -10` (gap -10.4 is On track, -10.5 is At risk). The prose says `gap < -10` on the numeric value. JS follows the SQL; the fixture pins both cases.
- **Tests:** `node --test scripts/tests/schedule/compute.test.mjs` (45 hand-derived cases in `scripts/tests/schedule/fixture.json`, shared with the SQL run; plus unit, cycle, determinism, static, constant-mirroring tests). `node scripts/tests/schedule/mutate.mjs` breaks the block 45 ways and must catch every one.
- **Next:** wire the module (KPI strip, Gantt, portfolio colouring) after the Phase A migration lands; run the same fixture against the SQL functions.

---

## Session 61 — Phase A (Schedule v2) SQL built and tested on throwaway Postgres, applied to prod in Session 66

> Status: superseded. Applied to prod 2026-10-21 as `phase_a_schedule_v2` (Session 66). The "Next" list below is historical.

**Date:** 2026-10-21. The desk-checked SQL in `docs/specs/project-portal/phase-a-schedule-v2.md` was executed for the first time on a throwaway Postgres 17 (Docker). Nothing was applied to prod, no Supabase MCP tool was used, `index.html` is untouched. The spec now embeds the executed migration verbatim plus an "Execution notes" section.

| File | What |
|---|---|
| `supabase/migrations/202610210600_phase_a_sql.sql` | `job_phases`, `job_task_links`, 8 new `job_tasks` columns, cycle/baseline/publish guards, `lock_job_baseline`, `job_task_client_visible`, `job_task_weight`, `job_task_planned_pct`, `job_schedule_status`, RLS. Idempotent. Name ends `_phase_a_sql` so the shared runner finds it. |
| `supabase/rollbacks/202610210600_phase_a_sql_down.sql` | The `-- down` block made real; runs twice without error; `depends_on` untouched. |
| `supabase/tests/phase_a_sql/` | `10_stub_extra` (live `job_tasks`/`job_audit_log`/jobs policy, write-only role, PostgREST-like `authenticator` session), `15_before`, `20_after`, `30_rollback`, `mutations.json`, `run-fixture.sh`, `fixture-sample.json`. |
| `scripts/tests/schedule/sql-fixture-runner.mjs` | SQL side of the shared fixture (`scripts/tests/schedule/fixture.json`, written by the compute leaf). Prints `SQL FIXTURE PASSED n/n cases`. |

**Results:** `bash supabase/tests/d0c_common/run.sh phase_a_sql`: before 10, after 381 (twice: after the re-apply too), rollback 21, all green. `node supabase/tests/d0c_common/mutate.mjs phase_a_sql`: 181/181 non-equivalent mutants caught (185 listed, 4 documented equivalent). Own fixture sample 5/5; shared fixture 44/45 (the one miss is the JS expectation for gap -10.40, which assumes the old v_gap int bug; SQL is right per X20).

**Spec bugs found by running it (all fixed in the migration and the spec):** (1) `job_schedule_status.v_gap` was `int`, rounding the gap and moving the "gap < -10" boundary; (2) new-table policies lacked `TO authenticated` (anon got 42501 from `my_company_ids()` instead of zero rows); (3) the `depends_on` backfill would abort the whole migration on a legacy cycle, self-reference or cross-job parent (now skipped with a NOTICE); (4) the baseline guard trusted a bare setting (now also needs `current_user` = owner of `lock_job_baseline`, and the RPC switches it off); (5) `lock_job_baseline` and `job_schedule_status` did `SELECT *` from `jobs` (cost columns); now only `job_no`, `status`, `due_date`.

**Traps worth remembering:** `SET ROLE authenticated` inside a postgres session keeps `session_user = postgres`, which the X19 exemption lets through: publish-guard tests must use `t_dml_api` (`SET SESSION AUTHORIZATION authenticator`). BEFORE triggers run before RLS WITH CHECK, so some refusals are 23514/P0001, not 42501. `service_role` over REST is NOT exempt from the publish guard.

**Known limits (not fixed, report only):** `user_has_perm` is not company-scoped (a user with approve in company B and membership in A can lock A's baseline); `job_phases.job_id`/`job_tasks.phase_id` are not checked against the row's company (same as live `job_tasks`); the guard writes an audit row against whatever `job_id` the row carries.

**Next:** (1) owner review of the PR; (2) before applying to prod run read-only pre-flights: legacy `depends_on` cycles/self/cross-job rows (expect NOTICEs), the Q-D SECURITY DEFINER sweep after; (3) apply with `apply_migration`, then verify as simulated identities incl. through the real REST API (publish as write-only role refused); (4) drop the real `fixture.json` into `scripts/tests/schedule/` and run `bash supabase/tests/phase_a_sql/run-fixture.sh`; (5) UI leaf (Phase A UI, shared JS compute) is a separate PR.

---

## Session 60 — create-erp-user v8 DEPLOYED; company-scoped user-admin functions DEPLOYED (v9 / v4, 2026-10-21)

> Status: create-erp-user v9 and update-erp-user v4 deployed 2026-10-21 (see the DEPLOYED note below).

**Date:** 2026-10-20. (1) `create-erp-user` v8 (real Auth error messages, PR #149) deployed to prod with `verify_jwt=false`; probed without credentials: OPTIONS 200, POST without token 401. (2) Closes the parked finding that both user functions authorised with the non-company-scoped `user_has_perm('admin:users')`.

| File | What |
|---|---|
| `supabase/functions/{create,update}-erp-user/authz.ts` | IDENTICAL copy in both folders (a test fails on drift; the deploy takes one folder per function). Verifies the bearer token with Supabase Auth, then reads the caller's rights from the database (service role, keyed on the verified user id): `isSuper` = an active role with `admin:companies`; `adminCompanies` = companies where a role assigned IN THAT COMPANY carries `admin:users`. |
| `create-erp-user/handler.ts` (+ `index.ts`) | Caller must administer the TARGET company; company must exist; role must exist and be global or owned by that company; only a super admin may assign a role with `admin:companies`; server-side 12 character password minimum and email/uuid validation; everything is checked before anything is created; writes a `staff.create` audit row (no secrets). |
| `update-erp-user/handler.ts` (+ `index.ts`, `errors.ts`) | Super admin may change anyone; otherwise the caller must administer EVERY company the target belongs to and the target must not be a super admin; callers with no admin rights get 403 before any lookup (no existence oracle); 12 character minimum (was 8); the real Auth reason is reported (it read `message`, GoTrue sends `msg`); `staff.credentials.update` audit row names fields only. Source is now in the repo (it was not before). |
| `supabase/tests/authz/` | 39 tests against an in-memory Auth/PostgREST fake (`node --test supabase/tests/authz/create.test.mjs supabase/tests/authz/update.test.mjs`) and `mutate.mjs` (25 deliberate breakages, all caught). |

**DEPLOYED 2026-10-21 with owner approval** (create-erp-user v9, update-erp-user v4, `verify_jwt=false`; probed without credentials: OPTIONS 200, no token 401, forged token 401). Not yet exercised as a real admin: test Create User and Edit User with a throwaway account. (Original note: deploying changes live behaviour of Create User and Edit User, so it waited for approval (`verify_jwt=false`, deploy folder contents of each function incl. `authz.ts` and `errors.ts`). After deploy, test with a throwaway user as an admin.

**Finding (separate, bigger, NOT fixed):** the same escalation exists at the database level, so tightening the functions alone does not close it. `erp_user_company_roles` INSERT/UPDATE policies (`ucr_insert`, `ucr_update`) allow any holder of `admin:users` (not company-scoped) to assign or change ANY role, including `super_admin`, for rows in their companies; `erp_users` UPDATE (`rls_erp_users_update`) lets ANY staff member in a company edit every profile in it (name, `is_active`, `company_id`). The ERP's Edit Permissions modal writes `erp_user_company_roles` directly. Fix = a D0d migration (role-assignment policies requiring a company-scoped admin and forbidding `admin:companies` roles unless super admin; restrict `erp_users` updates) plus routing the modal through a function. Needs its own tests and approval.

---

## Session 59 — D0c APPLIED to prod (all five families, 2026-10-20)

**Date:** 2026-10-20. The legacy `"authenticated users full access"` (`USING true`) policies are gone. Each family was applied on its own with a pre-flight, `apply_migration`, then verification as simulated identities (`SET LOCAL ROLE authenticated` + `request.jwt.claim.sub` in rolled-back `DO` blocks, one sub-transaction per identity), stopping for the owner's go-ahead before the next family.

| # | Family | Prod migration name | PR | Notes |
|---|---|---|---|---|
| 1 | audit | `d0c_audit` | #150 | `job_audit_log` append-only, company-scoped; service_role path unaffected |
| 2 | entries | `d0c_entries` | #151 | 28 policies on 7 entry tables; QQL-only staff cannot see, insert, re-point or delete another company's rows; entry rows unchanged (160/14/14/14/0/0/14) |
| 3 | bills | `d0c_bills` | #153 | `bill_edit_events`, `bill_lines_archive` append-only, scoped via `bills`; forged author and other-company bill refused |
| 4 | config | `d0c_config` | #152 | 9 catalogs + `employees` + `notification_types`, 50 policies; admins full, ops_tech read-only, Office Admin = bill-sync only |
| 5 | jobs (last) | `d0c_jobs` | #154 | scoped select (company + `ops:work-orders:read/write`), insert/update need write, delete needs `is_company_admin`; trigger `d0c_jobs_lock_company` blocks changing `company_id` (42501) |

**Jobs verification (temp TRL job, rolled back):** Brandon (QQL+TRLLC+TRL) sees 14, can create/save/delete, move-to-TRL refused. Vanessa (QQL) and Vikash (ops_tech) see 13, cannot see/create/edit TRL; both can create and save QQL jobs; Vikash cannot delete (0 rows), Vanessa can. Office Admin reads jobs and entries, no writes. Client 0 rows everywhere; anon 0 or denied. Audit insert and drawing upload work for writers. Post-check: 13 jobs, no leftover test rows, audit rows or storage objects.

**Post-state (prod):** legacy open policies 0; permissive `true` policies 0; 88 `d0c_%` policies; every permissive policy references an identity. D0a's restrictive `d0_staff_only` / `d0_no_anon` stay. Security advisors show nothing from D0c (remaining: `set_updated_at` search_path, the expected SECURITY DEFINER helper lint, leaked-password protection off).

**Rollback:** `supabase/rollbacks/*_d0c_<family>_down.sql` (reverse order: jobs, config, bills, entries, audit). Rolling back reopens the family to every logged-in staff member.

**Decision (owner):** Office Admin stays read-only on work orders; on config tables it has bill-sync only (add item/asset, re-price).

**Known limits (not fixed):**
- `user_has_perm()` is not company-scoped: a role holding an atom in one company applies across the user's companies.
- Office Admin can rename approved cost items (RLS cannot restrict columns).
- Deleting a job the user may not delete looks successful in the UI (`jcDeleteJob` uses `sbDelete`).
- `employees` PII is readable by all Work Orders/AP readers; commercial job columns are visible to read roles.
- `job_drawings.storage_key` prefix = `company_id` is still not enforced (Phase B guard).

**Still to do:** (1) owner real-login check of the read-only UI as viewer / Office Admin; (2) deploy `create-erp-user` v8 (approval, `verify_jwt=false`); (3) tighten `create-erp-user` / `update-erp-user` authorisation (company-scoped) and fix `update-erp-user`'s wrong error field; (4) optional dashboard: "Require current password when updating", leaked-password protection (Pro plan); (5) Phase A (grouped Gantt, KPIs, shared progress/publish functions), then B, C, D. Run all new SQL on the throwaway Postgres first.

---

## Session 58 — Work Orders read-only mode (companion to D0c; shipped before D0c was applied)

**Date:** 2026-10-20. D0c makes the database refuse work-order writes (jobs, entries, audit rows) without `ops:work-orders:write`, but the Work Orders UI only gated the nav item on `:read`, so a read-only user (viewer, Office Admin) could click Save. Without this change they would get either a visible "Save failed" or, when no child rows need inserting, a false "saved" (RLS-denied PATCH/DELETE return HTTP 200 with zero rows, no error). No data is lost either way (denied deletes and denied inserts are symmetrical), but the message is wrong.

| Change (`index.html`) | Notes |
|---|---|
| `jcIsReadOnlyRole()`, `jcDenyIfReadOnly()`, `jcApplyWriteAccess()` (block marked `D0c-UI`) | Roles without `ops:work-orders:write`: New Job / Save / Duplicate hidden (6 buttons), form inert (`jc-readonly`), banner "Read-only access", toolbar (back to list, search, print) kept clickable via `.jc-form-wrap.jc-ro-role .jc-toolbar`. Applied when Work Orders loads and when a job opens; `jcSetLocked` no longer re-enables a read-only role's form. |
| `jcNewJob`, `jcSaveJob`, `jcDuplicateJob` | Start with `if (jcDenyIfReadOnly()) return;` (defence in depth). |
| `sbPatchChecked()` | Throws when a PATCH returns no rows. Used for the job save (`jcSaveJobData`) and task edits (`jcTaskSet`), so a refused update is reported instead of looking like success. |
| `scripts/tests/ui/work-orders-readonly.test.mjs` | 13 tests (`node --test scripts/tests/ui/work-orders-readonly.test.mjs`); 10/10 deliberate breakages caught. Also verified in a real browser DOM (modified page served locally) by simulating a read-only and a writer `_perms`. |

**Not covered:** job DELETE (`jcDeleteJob`) still uses `sbDelete` with `return=minimal`, so a refused delete would look successful; it is already admin-gated in the UI and is touched by the D0c audit PR, so left alone here. Other modules (AP bills, invoices) have the same "denied update looks like success" shape but are out of scope.

---

## Session 57 — create-erp-user real error messages; repo copy refreshed (deployed as v8, then v9, see Session 60)

**Date:** 2026-10-20. The Create User form showed only "Failed to create auth user" for every failure: Supabase Auth reports its reason in `msg`/`error_code`, but the function read only `message`. Found when creating the throwaway test user (an 11-character password was rejected by the 12-character minimum with no explanation).

| File | What |
|---|---|
| `supabase/functions/create-erp-user/errors.ts` | `describeAuthError(body, status)`: uses `msg` > `message` > `error_description` > `error`; clear sentences for `weak_password` (with reasons) and `email_exists`/`user_already_exists`; status normalised; no unrelated fields leak. |
| `supabase/functions/create-erp-user/index.ts` | Refreshed from the deployed v7 (the repo copy was stale: it checked a dropped `role` column) with ONLY the auth-error path changed (v8). **Not deployed yet** (needs approval; deploy with `verify_jwt=false`). |
| `supabase/tests/create_user/errors.test.mjs` | 8 tests: `node --test supabase/tests/create_user/errors.test.mjs`; mutation check: ignoring `msg`, dropping the weak-password branch, unchecked status and dropping the email wording are each caught. |

**Also in this PR:** the ERP's three client-side password checks (create user, edit user, first-login forced change) now require **12 characters** to match the Supabase minimum (they said 8, so 8-11 character passwords passed the form and were then rejected by Auth). `update-erp-user` has the same wrong-error-field bug as `create-erp-user` (its source is not in the repo; refresh from the deployed version and apply `describeAuthError` in a follow-up).

**Supabase Auth settings confirmed from dashboard screenshots 2026-10-20:** sign-ups OFF, anonymous sign-ins OFF, manual linking OFF, **Confirm email ON**, Secure email change ON, Secure password change ON, **minimum password length 12**, 'Require current password when updating' OFF (optional; if turned on, retest the forced first-login password change). Leaked-password protection and session time-boxing need the Pro plan.

**Finding (not changed, owner decision):** `create-erp-user` authorises with `user_has_perm('admin:users')`, which is NOT company-scoped, and accepts any `role_id` and `company_id` from the request. So any holder of `admin:users` (e.g. a `company_admin`) could create a user in ANY company with ANY role, including `super_admin`. Currently harmless (no active `company_admin` users), but it should be tightened: require `is_company_admin(company_id)` for the target company and only a super admin may assign a role with `admin:companies`. Same non-company-scoped pattern in `update-erp-user`.

---

## Session 56 — D0b erp-user-access edge function (built, tested, DEPLOYED and live-verified 2026-10-20)

**Date:** 2026-10-20 · Spec: Phase D, D0b. Closes the gap that `toggleUserActive`/`removeUser` only flipped `erp_users.is_active` or deleted the row, leaving a working Supabase login.

| File | What |
|---|---|
| `supabase/functions/erp-user-access/handler.ts` | `POST {auth_user_id, action: deactivate\|activate\|remove}`. Verifies the caller's token with Supabase Auth (`/auth/v1/user`), then authorises with the caller's own token: super admin, or `is_company_admin` for EVERY company the target belongs to; only a super admin may act on a super admin; no self-targeting. Effects after authorisation only: deactivate = row then ban; activate = unban then row; remove = ban then delete (if CRM/drawing/role records still reference the profile the delete fails with 23503, so the profile is kept inactive and `removed:false` is returned). Writes a `staff.access.*` row to `job_audit_log`. Non-admins get 403 even for unknown targets (no existence oracle). |
| `supabase/functions/erp-user-access/index.ts` | Deno entry. **Deploy with `verify_jwt=false`** (like the other ERP functions): the CORS preflight has no Authorization header. CORS allows only `https://erp.terranresources.com` (env `ALLOWED_ORIGINS`). |
| `index.html` | `toggleUserActive`/`removeUser` now call the function via `callUserAccess()`; no direct `is_active` patch or `erp_users` delete remains. The list reloads after every attempt (a partial result may have changed the row). |
| `supabase/tests/d0b/handler.test.mjs` | 22 unit tests against an in-memory fake of Auth + PostgREST that records call order: `node --test supabase/tests/d0b/handler.test.mjs`. Mutation check: removing the per-company check, the super-admin rule, the self-target rule, the admin gate, or reordering the ban is each caught (one equivalent mutant: skipping the first token check is still caught by the uuid check). |

**Deployed 2026-10-20** (`erp-user-access` v1, `verify_jwt=false`; PR #147 merged, UI live). **Live-verified** through a real admin session with a throwaway user: deactivate (row inactive, login banned until 2126, audit row, user then sees 0 jobs), activate (ban cleared, sees 13 jobs again), remove (profile deleted, no orphan role rows, login stays banned, 3 `staff.access.*` audit rows); plus no-change probes (self-target 400, bad action 400, non-uuid 400, unknown user 404, forged token 401). Not exercised live: the 403 path for a non-admin caller (unit-tested) and the FK-retain path of `remove` (unit-tested).
**Known limits:** admins with `admin:users` can still change `erp_users.is_active` directly through the REST API (not just this function); a ban does not invalidate an already-issued access token (up to 1 hour) but D0a's `is_erp_staff()` cuts data access immediately once `is_active=false`. The repo copy of `create-erp-user` is stale versus the deployed v7 (it checks a dropped `role` column) and should be refreshed from the deployed source.

---

## Session 55 — D0a staff-only hardening (built, tested, APPLIED to prod 2026-10-20)

**Date:** 2026-10-20 · Spec: `docs/specs/project-portal/phase-d-client-portal.md` (D0)

| File | What |
|---|---|
| `supabase/migrations/202610200900_d0a_staff_only_storage.sql` | `is_erp_staff()`; RESTRICTIVE `d0_staff_only` (authenticated) and `d0_no_anon` (anon) on the 21 open-policy tables plus `notification_types`; tenant-scoped, permission-checked `job-drawings` storage policies (company prefix only, no legacy fallback; `ops:work-orders:read` to view, `write` to upload, company admin to delete); `company-logos` upload limited to the company's admin (or super_admin for `new-*` logos); restrictive staff-only/anon-deny guards on the ERP buckets; `search_path` pinned on 4 functions; `next_job_no()` and `is_company_admin()` revoked from anon/PUBLIC and `next_job_no()` checks `is_erp_staff()`; audit-log index. |
| `supabase/rollbacks/202610200900_d0a_down.sql` | Exact prior policies, grants and function bodies. |
| `supabase/tests/d0a/` | `bash supabase/tests/d0a/run.sh` runs everything on a throwaway Postgres 17 container (needs Docker) seeded with a stub of the live schema. |

**Test evidence (2026-10-20):** 9 checks prove the holes exist before; 195 checks after (all 22 tables as client/removed/anon/staff, storage as seven roles, logos, function ACLs and `search_path`, Q-C/Q-R inventory gates); 8 after rollback; idempotent re-apply; re-apply after rollback; mutation check: breaking the migration three ways (permissive staff policy, missing company-prefix check, missing staff check) is caught each time.

**Limits:** the stub is not Supabase (storage.objects is a plain table; auth.uid() reads a setting). Behavior to be aware of: the Office Admin role (1 active user) lacked `ops:work-orders:read/write`, so that user lost drawing view/upload (see Applied below); staff are NOT company-scoped on the 22 tables until D0c (restrictive policy only removes non-staff). D0b (edge function that bans removed staff) is still to do. Deploy now excludes `supabase/` along with `docs/specs/` and `scripts/`.

**Security review fixes (same session):** the first draft kept a legacy-key storage fallback that matched `job_drawings.storage_key`; any company member can write that table, so a member could plant a row naming another company's object and read (or, as admin, delete) it. A first fix limited it to non-UUID keys but still trusted client-writable rows. **Final design: no fallback at all.** Drawing access is decided by the key's company prefix alone, and step 0 of the migration aborts (changing nothing) if any existing `job-drawings` object does not follow `<company_id>/<job_id>/...` (live check 2026-10-20: 0 of 1). Covered by 'IDOR' tests (they failed against the fallback) and an abort test; 195 checks pass after, plus rollback and re-apply. **Follow-up (Phase B guard / D0c):** also enforce that `job_drawings.storage_key` starts with `company_id/` on INSERT/UPDATE.

**Applied to prod 2026-10-20** (migration `d0a_staff_only_storage`, via Supabase `apply_migration`, single transaction; the migration role could create policies on `storage.objects`). Pre-flight: 0 non-conforming drawing keys, 0 key/company mismatches, all 4 auth users have an active `erp_users` row.

**Live verification (simulated identities in rolled-back transactions, no writes):** the 3 staff with work-order permissions (2 super_admin, 1 operations_tech) see exactly what they saw before (13 jobs, 160 labour entries, 11 employees, 55 config_materials, the 1 drawing); a client-shaped user with no staff row sees 0 everywhere and `is_erp_staff()` is false; anon sees 0 jobs and `next_job_no()` is denied (42501); a client calling `next_job_no()` gets `forbidden`. Inventory gates: Q-R 0, 44 `d0_*` policies on the public tables, 4 new + 2 restrictive storage policies and 0 identity-free permissive storage policies, all 6 definer functions pin `search_path` with no PUBLIC/anon execute, audit index present.

**Office Admin:** role `Office Admin` (company QQL, 1 active user) was granted `ops:work-orders:read` only (before: `finance:ap:read`, `finance:ap:write`, `sales:vendors:write`). Verified: sees the 1 drawing, cannot upload (42501) or delete, still sees 13 jobs. Side effect: that user now sees the Work Orders section. Undo: remove the `ops:work-orders:read` key from that role's `permissions`.

**Rollback:** `supabase/rollbacks/202610200900_d0a_down.sql` (tested).

**Still to do:** (1) real-login check by the owner as `operations_tech` and `viewer` (open/save a work order, upload and view a drawing PDF, Job Config); (2) owner dashboard: turn **Confirm email ON** (currently off; all 4 users already confirmed; sign-ups, anonymous sign-ins and manual linking are off as intended) and confirm Secure email/password change and min password length 12; (3) D0b edge function (ban removed/deactivated staff); (4) D0c per-family scoping; (5) follow-up: enforce `job_drawings.storage_key` starts with `company_id/` on INSERT/UPDATE (Phase B guard or D0c); (6) Phase A. Note: the advisor warning 'anonymous access policies' (lint 0012) lists many tables including untouched ones; it reflects policy shape, not the anonymous sign-in setting, and clears as D0c scopes policies.

---

## Session 54 — Per-job schedule (second-tier Gantt)

**Date:** 2026-10-19

The Work Orders Gantt (Session 53) is the portfolio view; this adds the per-job tier: planned tasks with progress, drawn as a Gantt inside the job form.

| File | Change | Notes |
|---|---|---|
| `supabase/migrations/20261019_job_tasks.sql` | New `job_tasks` table + RLS | `job_id` FK cascade, `company_id`, `task_name`, `start_date`/`end_date` (end >= start CHECK), `progress` 0-100, `assignee`, `depends_on` (self-FK, SET NULL), indexes on job_id / (company_id, job_id) / depends_on. SELECT = company members; INSERT/UPDATE/DELETE = members + `user_has_perm('ops:work-orders:write')`. **No `created_by` column on purpose** (avoids the auth.users-vs-erp_users FK trap). |
| `index.html` — "Schedule & Tasks" card | New card after Customer & Job Info | Task table (name, assignee, start, end, % done, depends-on, delete) + read-only frappe-gantt below it, with progress fill and dependency arrows. Overall progress = simple average of task %. |
| `index.html` — `jcLoadTasks/jcRenderTasks/jcAddTask/jcTaskSet/jcDeleteTask/jcRenderSchedGantt` | Inline CRUD (same pattern as `job_drawings`) | Rows save immediately; needs a saved job. Moving a start past the end drags the end; end-before-start is rejected; circular dependencies refused; progress clamped. Task names go through `escHTML` (frappe uses innerHTML). Late = end date passed and < 100% (red progress). |
| `index.html` — `jcOpenJob` / `jcResetForm` / save | Hooks | `jcLoadTasks()` after open; tasks cleared on reset; card re-rendered after first save. Locked (Invoiced/Closed) jobs inherit `.jc-readonly`; users without `ops:work-orders:write` see inputs disabled. |

### Notes

- **Migration must be applied to prod before the UI works** (`jcLoadTasks` toasts an error until the table exists).
- Tested on a mock harness only (CRUD, validation, dependency arrow, XSS text). Not tested against live Supabase/RLS.
- Not done: drag-to-edit bars, task templates from `config_tasks`, job-level progress shown on the portfolio Gantt.

---

## Session 53 — Work Orders Gantt view (read-only)

**Date:** 2026-10-19

### Done

| File | Change | Notes |
|---|---|---|
| `index.html` — Work Orders dashboard | New **List / Gantt** toggle (`jcSetDashView`) | Gantt shares the existing search/status/priority filters via `jcGetFiltered()`. Zoom: Day / Week / Month. |
| `index.html` — `jcRenderGantt()`, `jcGanttTasks()`, `jcLoadGanttLib()` | frappe-gantt 1.0.3 (MIT) lazy-loaded from jsDelivr on first use | Same pattern as `loadSheetJS()`. Bar = `date_received` → `due_date` (done jobs: `date_completed`; open overdue jobs run to today). Jobs with no dates are hidden and counted in the toolbar note. Click bar → `jcOpenJob(id)`. |
| `index.html` — `jcLoadDashboard()` select | Added `date_completed` | Only data change; no schema/migration. |
| `index.html` — CSS | Maps frappe `--g-*` vars to ERP theme vars | Chart follows light/dark theme; status colours: Received grey, In Progress blue, On Hold amber, Completed/Invoiced/Closed green, Overdue red. |

### Notes

- **Follow-up (same session):** bar labels removed; added a **Job No. / Customer list column** left of the chart (`#jc-gantt-list`, click row → `jcOpenJob`). Row height 48 and header 85 (=45+30+10 frappe spacing) are hard-coded to match frappe's layout — change them together with `bar_height`/`padding`/header options in `jcRenderGantt()`.
- Read-only by design (`readonly: true`). Drag-to-edit dates is deferred until RBAC (`ops:work-orders` write) and the Invoiced/Closed lock rules are decided.
- Tested on mock jobs in a stub page (render, status classes, click handler, theme). **Not yet verified against live Supabase data in the full app.**
- Light theme not eyeballed; only dark checked.

---

## Session 52 — Staging deploy gate — PARKED

**Date:** 2026-09-04
**Trigger:** Spec/implementation-plan review concluded meridian-erp (live financial data, multi-company, no reviewer) is worth a staging gate before prod pushes. Started building it; blocked partway through on a Supabase account limit.

### Done this session

- `staging` branch created, `.github/workflows/deploy-staging.yml` added — deploys full tree via rsync to a `staging-erp.terranresources.com` doc root once secrets + subdomain exist. `master` / `deploy.yml` untouched.
- Schema + seed SQL for a staging Supabase project pre-built: 31 core ERP tables, all RLS policies, 3 `SECURITY DEFINER` helper functions (`is_super_admin`, `my_company_ids`, `user_has_perm`) reconstructed from prod via SQL introspection, plus synthetic seed data (company "Staging Test Co", one user per role, one balanced journal entry, one AR invoice, one AP bill). Saved locally for now — needs a durable home in-repo once the staging project exists (e.g. `supabase/staging/`).
- Confirmed prod database itself is healthy: 45/45 migrations applied cleanly (checked directly against `supabase_migrations.schema_migrations`).

### Parked — blocked on Supabase project cap

Terran Group org is on the Supabase free plan, capped at 2 active projects — already at cap (`Terran Group ERP` prod + `terran-lab`). Creating a 3rd (staging) project needs either freeing a slot (pause `terran-lab`) or upgrading the org to Pro (~$25/mo, also unblocks Supabase Branching — see below). User is handling this manually; parking here until a slot exists.

### To-do (resume when unblocked)

- [ ] Free a Supabase project slot or upgrade org plan
- [ ] Create "Terran Group ERP — Staging" project (same org, `us-east-1`)
- [ ] Apply prebuilt schema DDL + seed SQL — create 4 real Supabase Auth users first, patch their IDs into the seed file before running it
- [ ] Add `STAGING_SUPABASE_URL` / `STAGING_SUPABASE_KEY` as `meridian-erp` repo secrets
- [ ] cPanel: create `staging-erp.terranresources.com` subdomain, Directory Privacy (Basic Auth) + `X-Robots-Tag: noindex` header (instructions already handed to user)
- [ ] First dry-run promotion (`staging` → PR → `master`) once the whole chain works end to end

**Unrelated finding, not blocking:** prod project's Supabase *Branching* feature has a `main` branch record stuck in `MIGRATIONS_FAILED`. This is the Branching preview-database replay failing, not the live production database (which is fine, see above). Worth checking Dashboard → Database → Branches for the actual error text at some point; not urgent.

---

## Session 51 — www alias/cert to-do (OPEN)

**Date:** 2026-08-21
**Trigger:** User hit `NET::ERR_CERT_COMMON_NAME_INVALID` on `www.erp.terranresources.com` — typo, cert only covers bare `erp.` subdomain.

### To-do (manual cPanel/DNS, no MCP/API access for this)

- [ ] Add `www.erp` as cPanel subdomain/alias, issue AutoSSL cert, redirect → `erp.terranresources.com`
- [ ] Same for `www.terranresources.com` (main site not live yet — wire ahead of launch)
- [ ] Check `www.q2m.io` coverage
- [ ] coc-website: skip until real domain confirmed (`toddsroadcoctt` is a cPanel account label, not a domain)

**Also this session:** `feat/browser-history-sync` — [PR #137](https://github.com/brandonr2630/meridian-erp/pull/137) merged to `master`, deployed. Hash-based view routing + `openModal()`/`closeModal()` history-aware modal lifecycle for 17+ deep-linked record modals; also fixed `voidReasonResolve()` to close via `closeModal()` instead of a raw `classList.remove` (was bypassing the new history sync). No CI configured on this repo (only a skipped Supabase Preview check) — merge went out unverified beyond manual review; the PR's own test-plan checklist (Back/Forward through modals, deep-link refresh restore, PO duplicate/edit regression) has not been run live.

---

## Session 50 — `bill_lines_archive` missing PO columns — RESOLVED

**Date:** 2026-08-14
**Trigger:** User editing a live bill (linking a previously-unlinked line to Inventory) hit `Error saving edit: Could not find the 'po_id' column of 'bill_lines_archive' in the schema cache`.

**Root cause:** `bill_lines_archive` was created in Session 45 (Edit Bill feature) with columns mirroring `bill_lines` at that time. Session 48's Purchase Orders module later added `po_id`/`po_line_id` to `bill_lines` (and `bill_lines`'s own archive-write path in `saveBillEdit()` was updated to include them), but nobody added the matching columns to `bill_lines_archive` itself — same bug class as Session 48's `created_by` FK hotfix: a sibling/dependent table not kept in sync when a live table's schema changed.

**Fix:** `ALTER TABLE bill_lines_archive ADD COLUMN po_id uuid, ADD COLUMN po_line_id uuid;` — applied live via Supabase MCP migration `add_po_columns_to_bill_lines_archive`. No FK added (kept loose, matching the table's existing `item_id`/`item_category` columns, which are also FK-less by design — archive rows are audit history, not meant to be constrained to live operational tables). Verified columns exist post-migration. No bill was saved before the error hit, so no data cleanup needed.

**Lesson:** when a live table gains a column that a `saveXEdit()`/archive path also starts writing, check every table that path writes to — not just the primary table's own constraints. This is the second instance of this exact bug class in two sessions; worth a deliberate sweep next time a schema change touches any table with an archive/audit sibling (`bill_lines_archive` is the only one currently in the schema, but the pattern will recur if more are added).

---

## Session 49 — PO list view: search/status filter + pagination — MERGED, LIVE

**Date:** 2026-08-13
**Branch:** `claude/serene-hawking-14b5b8` — [PR #131](https://github.com/brandonr2630/meridian-erp/pull/131) merged to `master` (`5c6beef`), deployed.

### What this is

Closes the gap Session 48 flagged and deferred: `#view-purchase-orders` had a bare `<table>` with no toolbar or pagination, unlike every other list view (AP, Clients, Vendors). Added the same `.table-toolbar` pattern — search by PO#/vendor, status filter (draft/open/closed/cancelled) — plus `PAGE_SIZE`/`renderPager` pagination, cloned directly off `renderAPTable`/`setApPage`/`filterAP`.

### Changes

- New state: `_poFiltered`, `poPage` (mirrors `_apFiltered`/`apPage`)
- `renderPOTable()` now paginates (`list.slice(poPage * PAGE_SIZE, ...)`) and renders `renderPager(...)`
- New `setPoPage(n)` / `filterPO()`, wired to new `#po-search` / `#po-status-filter` toolbar inputs
- `loadPurchaseOrders()` resets `poPage = 0` on reload, matching `loadAP()`

No RBAC changes — view already gated by `finance:ap:read` nav perm; row actions already check `finance:ap:write`/`approve`.

### Not verified live

No local Supabase session in this branch's worktree — verified inline-script syntax (`node --check`) and a clean console on app boot only. Search/filter/pagination against real PO data still needs a human click-through.

---

## Session 48 — Purchase Orders module — MERGED, LIVE, ONE HOTFIX SHIPPED

**Date:** 2026-08-08
**Branch:** `feat/purchase-orders` — [PR #128](https://github.com/brandonr2630/meridian-erp/pull/128) merged to `master` (`83ea9dd`), deployed.
**Hotfix:** [PR #129](https://github.com/brandonr2630/meridian-erp/pull/129) — merged (`a74a797`), deployed.
**Spec:** `docs/superpowers/specs/2026-08-08-purchase-orders-design.md`
**Plan:** `docs/superpowers/plans/2026-08-08-purchase-orders.md`

### What this is

New PO module upstream of Bills — raise a PO (vendor + line items), Send it (assigns `PO-####` via `sequence_counters`, PDF + email), link it when creating a Bill (vendor-scoped picker auto-populates Bill lines from the PO's remaining quantity), and consume the PO's line quantities as Bills are recorded against it. Placed in Finance → Transactions, between Accounts Payable and Vendors, sharing the existing `finance:ap:read`/`write`/`approve` permission atoms (write = prepare, approve = Send/Close/Cancel — no new RBAC atoms). Remaining quantity is computed on read (never a stored counter), so Void Bill and Edit Bill need no special-case PO logic.

### Progress (16-task plan, all done via `superpowers:subagent-driven-development` — fresh subagent per task, two-stage review each: spec compliance then code quality, with fix/re-review loops)

| Task | Status |
|---|---|
| 1. Schema: `purchase_orders` + `po_lines` + `bill_lines.po_id`/`po_line_id` | ✅ done — 2 migrations (`add_purchase_orders`, `fix_purchase_orders_rls_and_naming`); code review caught missing `is_super_admin()` RLS bypass, a denormalized `po_lines.company_id`, missing `UNIQUE(company_id,po_no)`, and `qty`/`rate` columns that should've been `quantity`/`unit_price` to match every sibling line table |
| 2. State/loader plumbing | ✅ done |
| 3. Nav/dispatch wiring | ✅ done |
| 4. List view + `renderPOTable()` | ✅ done — review caught a dead `data-perm` on the "+ New PO" button, an ungated Duplicate action, and a loading-indicator that never actually showed on first load |
| 5. PO modal HTML | ✅ done |
| 6. Modal JS (vendor search, lines, save/edit draft) | ✅ done — review caught a real new bug (vendor payment-terms select silently blanking for non-standard values) and a missing date validation |
| 7. Send action (PO numbering) | ✅ done |
| 8. Duplicate as template | ✅ done — review caught a race window (modal should open before the async line fetch, not after) |
| 9. Close/Cancel + remaining-qty computation | ✅ done — review caught a stale-cache read in `recomputePOStatus` that could leave a PO permanently stuck `closed` with no reopen path |
| 10. PDF generation | ✅ done — implementer caught the plan's draft was wrong (needs an `<iframe>`, not a `<div>`, for the preview modal) |
| 11. Email delivery (8th doc type) | ✅ done |
| 12. Bill modal PO picker + auto-populate | ✅ done — **highest blast-radius task**, modifies the live `selectBillVendor()`/Bill modal; review caught the shared `purchaseOrders` global being empty when navigating straight to AP (fixed with a fallback fetch) |
| 13. Over-billing warning | ✅ done — review caught the confirm dialog's multi-line message rendering as one run-on sentence (`white-space:pre-wrap` fix), and a network failure that would silently block Save with zero feedback |
| 14. Persist PO linkage through Bill save/edit/void | ✅ done — **highest-risk task in the plan**, touches `saveBill`/`saveBillEdit`/`voidBill`/`collectBillFormLines`/`openEditBill`. Code review found a **Critical** bug: a `recomputePOStatus()` failure after a successful save was showing "Error saving bill" with the modal still open and the Save button re-enabled — a user retrying would create a duplicate bill with its own sequence number. Fixed: recompute now runs after the success signal, wrapped in its own try/catch with a soft warning toast, never reaching the outer error handler |
| 15. AP table PO#/date column | ✅ done — first-draft implementation would have clobbered the shared `purchaseOrders` global with partial-select rows, silently corrupting `onBillPOPicked()`'s currency/terms lookup; fixed with a separate `_apPOLookup` variable |
| 16. Final verification | ✅ static/holistic review done; live click-through still not done by a human — see below |

### Final holistic branch review

A last pass reading the entire 34-commit diff as one unit (not per-task) found no critical/important integration issues — naming, RBAC gating, schema usage, and the full create→send→bill→recompute→PDF/email→close lifecycle are consistent across all 16 tasks. Two cosmetic items noted, not blocking: a dead `_poEditId` state variable (never read — `savePODraft()` uses the DOM hidden field instead), and the design spec still says `sequence_type: 'po'` where the actual (correct, convention-matching) code uses `'purchase_order'`.

### Hotfix — `created_by` FK violation on PO save (RESOLVED)

**Trigger:** first live save attempt (the real click-through this module was still waiting on) immediately hit `insert or update on table "purchase_orders" violates foreign key constraint "purchase_orders_created_by_fkey"`.

**Root cause (confirmed via live `pg_constraint` query before touching code):** `purchase_orders.created_by` references `auth.users(id)` — that's how Task 1's schema was written from the start. `savePODraft()` was writing `currentUser.id`, the `erp_users` table's own primary key — a different ID space. This was a regression introduced during Task 6's own code review: a reviewer "corrected" the original (correct) `currentUser.auth_user_id` to `currentUser.id` by pattern-matching against `erp_roles.created_by`/`job_drawings.created_by`, both of which reference `erp_users(id)` — a different FK target than `purchase_orders` actually declares. Nobody in that review chain checked `purchase_orders_created_by_fkey`'s own definition before making/approving the change.

**Fix:** one line, `created_by: currentUser.id` → `currentUser.auth_user_id` in `savePODraft()`. [PR #129](https://github.com/brandonr2630/meridian-erp/pull/129), merged.

**Lesson for future review passes on this module:** when "fixing" a field to match a sibling table's convention, verify the CURRENT table's own constraint, not just that the sibling's constraint exists — two tables having a same-named column doesn't guarantee the same FK target.

### Outstanding — live click-through still not done by a human

Beyond the one bug found above, the rest of the spec's 9-step manual test plan hasn't been run:

1. Send a PO, confirm PDF/email work.
2. Create a Bill against that vendor, confirm the PO picker appears and auto-populates correctly.
3. Partially bill it, confirm remaining-qty tracking and PO auto-close behave as designed.
4. Void one of the bills, confirm the PO reopens.
5. Test the over-billing warning by entering a qty above the PO line's ordered amount.
6. Regression-check a plain Bill with no PO link — must behave identically to before this module existed.
7. Test as a non-admin user with only `finance:ap:write` (not `:approve`) — confirm they can prepare but not Send/Close/Cancel a PO.
8. Delete all test data afterward, confirm zero residue via SQL — matching this project's standing convention.

Given the hotfix above, treat every other write path in this module (Send, Duplicate, Close/Cancel) as worth a `created_by`/FK sanity check too if any of them turn out to write a similar audit column — this bug class could recur wherever a reviewer "aligned" a field to the wrong sibling.

### Carried over from Session 47

- **Rotate the ERP password** — plaintext in chat, Sessions 43 + 45 — still not done.
- Temp WAF whitelist — GreenGeeks unblock was temporary, watch for recurrence.
- Double-check "BMS Bar Stock - 2-3/4" OD" cost in Job Config.

### Deferred (flagged, not part of this module)

- **PO list view has no search/filter/pagination** (every other list view in the app does) — spun off as a separate background task, not part of this PR. Closed in Session 49.

---

## Session 47 — Site down: GreenGeeks WAF IP block from missing favicon — RESOLVED

**Date:** 2026-07-29
**Trigger:** `erp.terranresources.com` timing out (browser network error, `ERR_CONNECTION_TIMED_OUT`) — no recent deploy.

**Diagnosis:** DNS resolved fine, but TCP connect on 443 (and eventually 80) died with no response — timeout, not refused. Same dead result on `terranresources.com` and `q2m.io`, same shared IP (`108.178.43.98` / `chi203.greengeeks.net`). Traceroute reached GreenGeeks' Chicago DC cleanly; only the box itself was silent. Checked GitHub Actions history — last deploy was 2026-07-06, so ruled out the deploy pipeline. Confirmed `meridian-erp`'s deploy already uses the shared SSH/rsync reusable workflow (`brandonr2630/projects/.github/workflows/deploy.yml@master`, migrated in that repo's PR #4) with all required secrets present — no Fileman-API exposure left.

**Root cause (per GreenGeeks support):** our IP got auto-blocked by their WAF for an unusually high rate of 404s. Not a code/deploy bug, not a server outage — an IP-level block, since cleared + temp-whitelisted by GreenGeeks.

**Follow-up fix — the actual 404 source:** `index.html` had no `<link rel="icon">`, so every browser tab silently falls back to requesting `/favicon.ico`, which 404s (confirmed live before the fix). Over enough page loads/refreshes that's a steady background 404 stream — the likely trigger for the WAF block. Fixed in [PR #126](https://github.com/brandonr2630/meridian-erp/pull/126): added `<link rel="icon" href="assets/meridian-logo-web.svg" type="image/svg+xml">`, reusing the existing SVG logo (no new asset). Merged, deployed, verified live (`favicon.ico` link now resolves, `assets/meridian-logo-web.svg` returns 200).

### Outstanding

- **Temp whitelist** — GreenGeeks said the IP unblock is temporary. If the 404 rate wasn't purely favicon-driven, the block could recur; worth checking back with GreenGeeks or watching for another timeout report.
- Carried over from Session 46: **rotate the ERP password** (plaintext in chat, Sessions 43 + 45 — still not done).
- Carried over: double-check "BMS Bar Stock - 2-3/4" OD" cost in Job Config (see Session 46).

---

## Session 46 — AP table Actions-column overflow — RESOLVED (3 iterations)

**Date:** 2026-07-06
**Trigger:** After Session 45 shipped the Edit Bill feature, the AP bills table's Actions column (now up to 4 buttons: Pay/Edit/History/Void) started spilling past the browser viewport on the live site.

**Root cause:** `.main` (the flex layout pane next to the sidebar) had no `min-width`, so once a row's content got wide enough it refused to shrink and blew the whole app layout past the viewport edge instead of scrolling/clipping.

**Fix history (each merged + deployed to `erp.terranresources.com`, verified live via `curl` each time before declaring done):**
1. **PR #121** — `min-width:0` on `.main` (fixes the real layout bug) + `.table-wrap` `overflow:hidden→auto` (scroll fallback for wide tables). Correct but the scrollbar was default 4-5px, too subtle to notice — user reported "still cut off."
2. **PR #122** — tried `position:sticky` on the Actions column. Wrong approach: sticky `<td>` in a `border-collapse` table doesn't reserve its own space, so it overlapped Balance Due. Reverted in #123.
3. **PR #123** — reverted sticky; scoped a taller (8px), gold-colored scrollbar to `#ap-bills-wrap` only. Technically worked but the user correctly flagged it as tedious: reaching the scrollbar for a top-of-list row meant scrolling all the way down first.
4. **PR #124 (final)** — actual root fix: collapsed all but one contextual action (Approve/Pay) into a "⋯" overflow menu per row, reusing the existing `#report-dl-menu` fixed-position dropdown pattern (avoids clipping inside the scrollable table). Also applied the pre-existing `.data-table-compact` class to tighten cell padding. Result: the table fits entirely within normal viewport widths with **zero horizontal scroll needed** — the actual problem (too many always-visible buttons) is gone, not just scrolled-around.

**Lesson for next time:** when a table row needs more than ~2 actions, reach for the overflow-menu pattern immediately — don't iterate through scroll/sticky fixes first. The `#ap-row-menu` implementation (`toggleApRowMenu()`/`closeApRowMenu()`, ~line 9825) is a reusable reference for collapsing any other action-heavy table row in this app.

**Also caught and fixed during Session 45's live verification (not a regression, just documenting):** editing a bill's inventory-linked line with a test rate silently overwrote a real catalog item's cost — restored via SQL, see Session 45 entry above. Reinforces: never edit an existing catalog item during live testing without confirming its current cost first.

### Outstanding

- **Rotate the ERP password** — plaintext in this chat twice now (Session 43, Session 45). Still not done.
- **Double-check "BMS Bar Stock - 2-3/4" OD" cost in Job Config** — restored to TT$400.00 based on the most recent real job entry, not a confirmed pre-test snapshot.

---

## Session 45 — Edit Bill feature — BUILT, LIVE-VERIFIED, PR NOT YET OPENED

**Date:** 2026-07-05 to 2026-07-06
**Branch:** `feat/edit-bill` — not yet pushed/PR'd.
**Spec:** `docs/superpowers/specs/2026-07-05-edit-bill-design.md`
**Plan:** `docs/superpowers/plans/2026-07-05-edit-bill.md`

### What this is

Continues Session 44's brainstorm (Q3 answered: **A — required "reason for edit" field**). Lets an admin edit a Draft or Approved bill's line items + notes (header fields stay locked), with a required reason, a relational archive of the prior lines (`bill_edit_events` + `bill_lines_archive`), and a new "Edits" tab on the existing bill History modal. Editing an Approved bill re-runs the Phase 1 catalog-sync logic, so a previously-unlinked line can be linked to a new or existing inventory item after the fact — the original motivating use case from Session 44.

### Progress (8-task plan, all done via `superpowers:subagent-driven-development` — fresh subagent per task, two-stage review each)

| Task | Status |
|---|---|
| 1. Schema: `bill_edit_events` + `bill_lines_archive` | ✅ done — applied via Supabase MCP, verified live |
| 2. AP list: Edit button + edit-aware History button | ✅ done (one review fix: scoped the edit-history existence check to `currentCompany.id`) |
| 3. Bill modal edit-mode scaffolding (`setBillModalMode`, reason field, Save Changes button) | ✅ done |
| 4. Extract `collectBillFormLines()` out of `saveBill()` (DRY, no behavior change) | ✅ done — independently diff-verified byte-for-byte identical aside from the scoped wrapper changes |
| 5. `openEditBill()` + inventory-link prefill (`jcPrefillBillLineLink`) | ✅ done |
| 6. `saveBillEdit()` — archive-then-resave-then-resync | ✅ done (one review fix: reordered to insert-new-lines-before-deleting-old, so a mid-save failure leaves duplicates rather than zero lines) |
| 7. History modal "Edits" tab | ✅ done |
| 8. End-to-end manual verification | ✅ done — see below |

### Live verification (Q2 Machines, via the local `feat/edit-bill` checkout pointed at production Supabase)

Full click-through: created a Draft bill (2 lines, one linked to an existing Materials item) → edited it while still Draft (changed a quantity, confirmed empty-reason save is blocked, saved with a reason) → approved it (BILL0041) → edited the now-Approved bill, linking the previously-unlinked line to a **new** Consumable catalog item via "+ Add new item…" → verified via SQL that `bill_edit_events`/`bill_lines_archive` captured both edits correctly, `bills.status` never changed, and the new catalog row was created → verified History → Edits tab renders both events with correct editor/timestamp/reason and expandable prior-line snapshots → recorded a payment and confirmed the Edit button disappears once a bill has payments.

**Incident during testing — caught and fixed:** the second edit's test line reused a real production catalog item ("BMS Bar Stock - 2-3/4\" OD") with an arbitrary test rate ($50), which — because the cost-sync logic is working correctly — overwrote its real cost. Caught by cross-referencing `material_entries` (a real job entry had used it at $400 the day before) and restored `config_materials.default_unit_cost_ttd` to 400.00. **Worth double-checking that item's cost in Job Config** — $400 is the best available reconstruction (most recent real usage) but wasn't confirmed byte-for-byte against a pre-test snapshot.

All test data (bill, bill_edit_events, bill_lines_archive, payment, payment_allocations, journal entry/lines, the test Consumable catalog row) deleted after verification — confirmed zero residue via SQL.

### Next steps when resuming

1. Run `superpowers:finishing-a-development-branch` to decide push/PR/merge for `feat/edit-bill`.
2. Still outstanding from Session 43: **rotate the ERP password** — it went through this chat in plaintext a *second* time (Session 45, for live testing), on top of the still-unrotated Session 43 exposure.

---

## Session 43 — Inventory-Linked Purchasing, Phase 1 — DONE, MERGED, DEPLOYED

**Date:** 2026-07-03 to 2026-07-05
**Branch:** `feat/inventory-linked-purchasing` — merged to `master` via [PR #118](https://github.com/brandonr2630/meridian-erp/pull/118), deployed live.
**Hotfix:** [PR #119](https://github.com/brandonr2630/meridian-erp/pull/119) — merged, deployed.
**Spec:** `docs/superpowers/specs/2026-07-03-inventory-linked-purchasing-design.md`
**Plan:** `docs/superpowers/plans/2026-07-03-inventory-phase1-catalog-link.md`

### Status: Phase 1 fully shipped and live-verified

All 14 plan tasks complete, merged, deployed to `erp.terranresources.com`. Then did a full manual click-through on production (logged in as Brandon, Q2 Machines company) covering:
- Job Config admin CRUD for Hardware/Tooling/Fuel catalogs — all 3 tabs verified working
- Work Order form: Hardware row, Tooling row, Equipment row's new Fuel Type/Qty/Cost/Amount sub-fields — all auto-fill and total correctly, Costing Summary math confirmed exact
- Save → reload → reopen round-trip — confirmed all new entry types persist correctly
- AP → Bill Lines "Link to Inventory": existing-item cost sync (5.00→7.00 confirmed), new-item creation (new Consumable catalog row created), plain/unlinked bill regression (unaffected)

**Real bug found + fixed during live testing:** `saveBill()`'s `bill_lines` bulk insert failed with `"Error saving bill: All object keys must match"` whenever one line was linked to an existing catalog item (carries `item_id`) and another line created a new item (no `item_id`) — PostgREST rejects a bulk insert where array elements don't share an identical key set. Fixed by building every line with the same explicit 8 keys, defaulting `item_category`/`item_id` to `null`. Shipped as PR #119, verified live after fix (BILL0039 saved cleanly with mixed line types).

All test data (ZZTEST-prefixed bills, catalog rows, Work Order WO-007) deleted from production after verification — confirmed zero residue via SQL.

**Outstanding — not yet done:** rotate the `brandon_r@terranresources.com` ERP password (it went through this chat in plaintext when the user shared it for live testing). Reminder given to user, not actioned by Claude.

### What this is

Materials/Consumables in Work Orders are entered manually with no link to what Finance/AP actually purchased — costs drift, every purchase needs a duplicate Job Config edit. This phase links AP bill lines to job-costing catalogs so approving a purchase auto-updates the catalog (cost sync now; full stock-quantity tracking is a later phase, deliberately deferred). Also adds two new machine-shop-specific cost categories: **Hardware** (fasteners/bearings, split from Materials — different suppliers/cost profile) and **Tooling** (cutting tools, split from Consumables — different cost profile, reported separately in job costing). **Fuel** is a third new category but explicitly NOT stocked (just-in-time purchase per user) — it's a price-reference catalog only, consumed via a sub-entry on Equipment rows (tied to the specific generator/vehicle), not a standalone job-entry table.

Full category set going forward: Materials · **Hardware** · Consumables · **Tooling** · Equipment (Fuel rides under Equipment).

Phased roadmap (user explicitly asked to phase toward full inventory):
- **Phase 1 (this session, in progress):** new categories + AP-bill-line → catalog cost sync only. No stock quantities yet.
- **Phase 2 (not started):** `stock_moves` ledger, `qty_on_hand`/`avg_unit_cost_ttd` on catalogs, weighted-average costing.
- **Phase 3 (not started):** job-form UI shows qty on hand, warns (not blocks) on overdraw.
- **Phase 4 (named only, not designed):** reorder alerts.

Executed via `superpowers:subagent-driven-development` — fresh subagent per plan task, two-stage review (spec compliance, then code quality) each.

### Progress (Phase 1 plan, 14 tasks total)

| Task | Status | Commit |
|---|---|---|
| 1. Schema: `config_hardware`/`config_tooling`/`config_fuel` | ✅ done | (Supabase migration only, no commit — see note) |
| 2. Schema: `hardware_entries`/`tooling_entries` + `equipment_entries` fuel columns | ✅ done | (Supabase migration only) |
| 3. Schema: `bill_lines.item_category`/`item_id` | ✅ done | (Supabase migration only) |
| 4. Job Config admin CRUD tabs (Hardware/Tooling/Fuel) | ✅ done | `09f0c6e` |
| 5. Load new catalogs into `jcConfig` | ✅ done | `60ef4c2` |
| 6. Hardware/Tooling row functions (Work Order form JS) | ✅ done | `8e8b1b7` |
| 7. Hardware/Tooling cards HTML + Costing Summary rows | ✅ spec-approved, code-quality review was in flight when paused | `b514dd2` |
| 8. Equipment row fuel sub-fields | ⬜ not started | — |
| 9. Save — `jcCollectFormData`/`jcSaveJobData` | ⬜ not started | — |
| 10. Load — `jcOpenJob`/`jcPopulateForm`/`jcDuplicateJob` | ⬜ not started | — |
| 11. Costing Summary totals wiring | ⬜ not started | — |
| 12. AP Bill Lines — inventory link UI | ⬜ not started | — |
| 13. Approval-time catalog sync | ⬜ not started | — |
| 14. End-to-end manual verification | ⬜ not started | — |

**Schema migrations applied live** (Supabase project `fcagxvjxfqqkmuposmcb`, no local migration files — matches existing convention for this table family):
- `add_config_hardware_tooling`, `add_config_fuel` + follow-up fixes `fix_config_hw_tool_fuel_rls_role` (RLS was scoped to `public` instead of `authenticated` — caught by code review, fixed), `add_config_hw_tool_fuel_submitted_by_fkey` (missing FK vs. sibling tables — caught by code review, fixed)
- `add_hardware_tooling_entries` (RLS role scoped correctly on first try, having learned from the above), `add_fuel_columns_to_equipment_entries`, `add_hardware_tooling_entries_job_id_index` (missing index vs. sibling — caught by code review, fixed)
- `add_bill_lines_inventory_link` (bill_lines.item_category + item_id, no FK — intentionally polymorphic across 5 catalog tables, app-enforced)

### Review findings worth remembering

- This table family's RLS convention is `for all to authenticated using (true) with check (true)` — **must include `to authenticated` explicitly**, or Postgres defaults the policy to role `public`, silently widening access to the `anon` key. Caught on Task 1, applied correctly from Task 2 onward.
- `config_*` catalog tables have a `submitted_by → auth.users(id) ON DELETE SET NULL` FK; entry tables (`*_entries`) have a `job_id → jobs(id) ON DELETE CASCADE` FK **and** a btree index on `job_id` — both must be replicated on any new table in either family.
- `jcConfig.materials`/`.consumables` mappings were retrofitted with `id:r.id` (previously only had name/unit/cost) — needed for Task 12/13's AP bill-line linking. Confirmed safe: nothing in the codebase destructures these objects positionally or checks their key count.
- `jcRefreshRowDropdowns` intentionally has no Fuel block — fuel has no standalone job-entry table/dropdown of its own; it's only consumed inside Equipment rows (Task 8). **Task 8 must add a fuel-select refresh to the existing `#jc-equip-body` refresh loop in `jcRefreshRowDropdowns`**, not just wire fuel into newly-created rows — this was flagged mid-session and must not be dropped.

### Next steps when resuming

1. Finish Task 7's code-quality review (result was in-flight when the session paused — just re-dispatch a fresh code-quality reviewer against commit `b514dd2` if the prior one didn't land, or check for its output first).
2. Continue Tasks 8–14 in order via the same subagent-driven-development loop (implementer → spec reviewer → code-quality reviewer, fix loops as needed).
3. Remember the Fuel-dropdown-refresh note above when doing Task 8.
4. Task 14 is manual E2E verification against the live Supabase project — no automated tests exist for this repo.
5. Branch is **not pushed, no PR yet** — that's appropriate for `superpowers:finishing-a-development-branch`, to run once all 14 tasks are done and reviewed.

---

## Session 42 — Job-open toast wording fix (RESOLVED)

**Date:** 2026-07-03
**PR:** [#111](https://github.com/brandonr2630/meridian-erp/pull/111) — merged, deployed

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `index.html` — `jcPopulateForm()` (line ~7803) | Job-open toast reworded | Was `showToast('✓ Job ' + row['Job No'] + ' loaded.', 'success')` — green checkmark, same styling as the save-success toast, causing the user to misread it as a save confirmation (flagged Session 41). Changed to `showToast('Opened ' + row['Job No'] + '.', 'info')` — blue `.toast.info` style, visually distinct from `.toast.success` at a glance. |

### Notes

- Resolves Session 41 open item: toast on opening a WO sounded like "Job saved". Confirmed pre-existing "loaded" toast (not a mislabeled save) — fixed by making it visually distinct rather than just re-wording, since shared green/checkmark styling was the actual source of confusion.
- Save toast (`✓ Job {no} saved.`, green, `jcSaveJobData()` ~line 7582) unchanged.

---

## Session 41 — Work Order floating nav pill (RESOLVED)

**Date:** 2026-07-01
**PRs:** [#106](https://github.com/brandonr2630/meridian-erp/pull/106) · [#107](https://github.com/brandonr2630/meridian-erp/pull/107) · [#109](https://github.com/brandonr2630/meridian-erp/pull/109) — all merged, deployed

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `index.html` — `.jc-toolbar` | New floating "nav pill" | Fixed bottom-center pill (`#jc-float-pill`) mirroring the Work Order form toolbar: All Jobs, Duplicate, Search, Save, Print. Hidden while the Job Cards dashboard (not a form) is open. |
| `index.html` — `jcMarkDirty()` / `jcMarkClean()` | Pill dirty-ring hook | Pill gets a pulsing red ring (`.jc-float-pill.dirty`) when `jcIsDirty` is true; ring clears on save. Reuses the existing dirty-tracking functions — no new state. |
| `index.html` — `jcInitFloatPill()` | New init function | Called once from `loadJobCards()`. |
| `index.html` — `jcFloatPillFocusSearch()` | New helper | Pill's search button scrolls the real toolbar into view and focuses `#jc-search-input` (pill doesn't duplicate the search input itself). |
| `index.html` — `.jc-toolbar` div (PR #107 hotfix) | Missing `id` added | PR #106 shipped `jcInitFloatPill()` calling `document.getElementById('jc-toolbar')`, but the div only had `class="jc-toolbar"` — no `id`. One-line fix: added `id="jc-toolbar"`. |
| `index.html` — `jcInitFloatPill()` (PR #109 fix) | `IntersectionObserver` → scroll listener | Root cause of "still broken after id fix": the observer was attached to `#jc-toolbar` while it sat inside a `display:none` ancestor (`#jc-form-wrap`). Once the form opened and the user scrolled the *nested* `overflow:auto` container (`#job-cards-body`, not the window), Firefox never recomputed the intersection — callback never fired again. Chrome's compositor recomputes more aggressively and happened to mask it, so it initially looked Chrome-only-broken until cross-browser testing. Replaced with a direct `scroll` listener on `#job-cards-body`, throttled via `requestAnimationFrame` — deterministic in both browsers, no IO nested-scroll-root ambiguity. |

### Debugging trail (for future similar bugs)

1. Static code review (id-fix session) found nothing wrong — correct instinct, the code *was* fine for Chrome.
2. Live repro via chrome-devtools MCP against the local file (bypassing login by forcing view/form classes) confirmed the pill worked correctly in a clean Chrome session — ruled out a Chrome-side code bug, pointed at environment (stale-tab hypothesis).
3. Connected the Claude-in-Chrome extension, drove a fresh logged-in Chrome tab on the live site directly (job WO-006) — pill worked. Reinforced the stale-tab theory.
4. User then reported Firefox also broken, then Chrome broken again on their own tab (a different tab than the automated one). Had the user run live console checks in their real Firefox tab: `window._jcFloatPillInit` was `true` (observer attached), `#jc-form-wrap` was `.active`, `#jc-toolbar`'s `getBoundingClientRect()` was fully negative (well scrolled past) — every condition for `.show` was met, but the class was never added. That pinpointed the observer callback itself as stale/never re-firing, not a state or CSS issue.
5. Fix: stopped relying on `IntersectionObserver` for a target inside a nested (non-window) scroll container; used a plain scroll listener instead.

### Possibly unrelated side report (still open)

- User flagged that opening ("selecting") a Work Order shows a toast that reads like "Job saved" immediately, before any change is made. Investigated — the only matching toast is the pre-existing `showToast('✓ Job ' + row['Job No'] + ' loaded.', 'success')` at `jcOpenJob()` (line ~7794), which says **"loaded"**, not "saved", and fires whenever any job is opened (predates this session's work). Not yet confirmed whether this is: (a) the user misreading "loaded" as "saved" and the behavior is fine as-is, or (b) an actual mislabeled/unwanted toast to remove. **Needs clarification from user next session.**

---

## Session 40 — Dashboard zone flash fix + RBAC-aware Recent Activity

**Date:** 2026-06-24
**PR:** [#104](https://github.com/brandonr2630/meridian-erp/pull/104) — merged

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `index.html` — `loadDashboard()` | All `_show()` gates moved before first `await` | Previously, zone visibility was applied AFTER `await Promise.all([...])` (~500 ms network gap). All permission consts (`_hasAR`, `_hasAP`, `_hasQuotes`, `_hasOps`, `_hasForex`) and the `_show()` helper are now declared and called synchronously at function entry — before any DB fetch — so restricted zones are hidden before the browser can repaint. |
| `index.html` — `loadDashboard()` | Duplicate `const` blocks removed | The old Zone 1 / Zone 2 gate blocks (with redundant `const _hasAR = ...`, `const _show = ...` declarations) and the `const _hasOps` / `const _hasForex` lines were removed. Would have thrown `SyntaxError: Identifier '_hasAR' has already been declared` in strict mode and caused redundant DOM writes. |
| `index.html` — `loadRecentActivity()` | Rewritten to be RBAC-aware | Was always fetching invoices + quotations + delivery notes regardless of role. Now builds `fetches[]` conditionally: `finance:ar:read` → invoices; `sales:quotes:read` → quotations; `ops:delivery:read` → delivery notes; `ops:work-orders:read` → jobs (work orders). An `operations_tech` sees only work orders + delivery notes. `finance_manager` sees invoices. `sales_rep` sees quotations + delivery notes. Admins see all four. Results merged and sorted by date, capped at 10 rows. |

### Recent Activity feed → permission mapping

| Activity type | Permission gate | Navigate to |
|--------------|----------------|-------------|
| Invoices (📄) | `finance:ar:read` | `ar` |
| Quotations (📝) | `sales:quotes:read` | `quotations` |
| Delivery Notes (🚚) | `ops:delivery:read` | `delivery-notes` |
| Work Orders (🔧) | `ops:work-orders:read` | `work-orders` |

### Notes

- Zone flash fix is purely a code-order change — no new logic, no new permissions, same set of `_show()` calls just moved 30 lines earlier in the function.
- `coPfx` in `loadRecentActivity()` replicates the `isSuperAdmin()` cross-company filter: super admins see all-company activity across all four document types.
- Jobs fetch uses `select=job_no,customer,status,created_at,company_id` (no wildcard) to minimize payload.
- Job status values ("Open", "In Progress", "Completed", "Invoiced", "Closed") render via `.badge` base class; no specific badge-{status} CSS exists for those values — they show as plain grey badges.

---

## Session 39 — Dashboard RBAC gating + sidebar flash fix

**Date:** 2026-06-24
**PR:** [#102](https://github.com/brandonr2630/meridian-erp/pull/102) — merged

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `index.html` — `.sidebar` CSS | `opacity: 0; transition: opacity 0.15s ease` added | Sidebar starts invisible; revealed at the end of `applyRoleNav()` after permissions are applied. Eliminates the brief full-menu flash visible to restricted roles on every login and session restore. |
| `index.html` — `applyRoleNav()` | Sidebar reveal at end | `document.querySelector('.sidebar').style.opacity = '1'` appended after all nav-item and section visibility rules run. |
| `index.html` — Dashboard HTML | Zone wrapper divs + card IDs added | Each dashboard zone wrapped in a named `<div id="dash-*-zone">` so the zone label disappears alongside its cards. Card IDs added: `dash-card-overdue`, `dash-card-due7`, `dash-card-expiring`, `dash-card-bills`, `dash-card-drafts` (Zone 1); `dash-card-total-ar`, `dash-card-total-ap`, `dash-card-conversion`, `dash-card-revenue` (Zone 2). Button IDs added: `dash-btn-invoice`, `dash-btn-quotation` (header); `qact-*` on all 9 Quick Action buttons. |
| `index.html` — `loadDashboard()` | Per-zone permission gating | After each zone renders, `_show(id, bool)` helper sets `display:none` on hidden elements. Zone 1 (Attention Required): AR cards gated on `finance:ar:read`, Expiring Quotes on `sales:quotes:read`, Bills on `finance:ap:read`. Zone 2 (Business Snapshot): same atoms per card; zone hidden entirely if user has none. Zone 3 (Operations): `ops:work-orders:read` gates both zone visibility and the two `sbGet('jobs',...)` fetches. Zone 3b (Exchange Rates): `canFinance()` gates zone + `renderDashForex()` call. Header buttons and Quick Actions gated per their respective write/read atoms. |
| `index.html` — `loadDashboardCRM()` | Dead column check replaced | Was `currentUser.module_sales_crm === false \|\| !currentUser.module_sales` — both columns were dropped in Phase 4. Now `can('sales:crm:read')`. |

### Dashboard zone → permission mapping (reference)

| Zone | Cards / elements | Permission gate |
|------|-----------------|-----------------|
| Needs Attention | Overdue Invoices, Due in 7 Days | `finance:ar:read` |
| Needs Attention | Expiring Quotes | `sales:quotes:read` |
| Needs Attention | Bills Due Soon | `finance:ap:read` |
| Needs Attention | Draft Documents | any of the three above |
| Business Snapshot | Total Receivable, Revenue This Month | `finance:ar:read` |
| Business Snapshot | Total Payable | `finance:ap:read` |
| Business Snapshot | Quote Conversion | `sales:quotes:read` |
| Sales Pipeline (CRM) | whole zone | `sales:crm:read` |
| Operations | whole zone + DB fetch | `ops:work-orders:read` |
| Exchange Rates | whole zone | `canFinance()` |
| `+ Invoice` header button / Quick Action | visibility | `finance:ar:write` |
| `+ Quotation` header button / Quick Action | visibility | `sales:quotes:write` |
| New Delivery Note Quick Action | visibility | `ops:delivery:read` |
| New Client Quick Action | visibility | `sales:clients:read` |
| New Vendor Quick Action | visibility | `finance:ap:write` |
| Receive Payment Quick Action | visibility | `finance:ar:write` |
| Aged Receivables Quick Action | visibility | `finance:ar:read` |
| Aged Payables Quick Action | visibility | `finance:ap:read` |
| P&L Report Quick Action | visibility | `finance:reports:read` |

### Notes

- Data fetches for finance zones (invoices, bills, quotations) still execute regardless of permission — RLS at the DB level returns empty results for unauthorized users. Only the Operations zone fetch is skipped client-side (no point firing the query if the zone is hidden).
- `_show(id, bool)` is a locally-scoped helper inside `loadDashboard()` — not exported.
- Zone wrappers mean both the section label and its cards disappear together when a role has no access.
- An `operations_tech` sees Operations zone only. A `sales_rep` sees Sales Pipeline + Expiring Quotes card. A `finance_manager` sees all Finance zones + Exchange Rates. `company_admin` / `super_admin` see everything.

---

## Session 38 — Work Orders table heading fix + Drawing PDF Upload

**Date:** 2026-06-23
**PRs:** [#99](https://github.com/brandonr2630/meridian-erp/pull/99) · [#100](https://github.com/brandonr2630/meridian-erp/pull/100) — both merged

### What Changed

#### PR #99 — Work Orders dashboard table heading fix

| Item | Change | Detail |
|------|--------|--------|
| `index.html` — Work Orders `<thead>` | Missing "Location" `<th>` restored | "Location" (workshop/site) column had no heading, shifting "Priority" and all subsequent headings one column right; last column was headingless. `<th style="width:100px">Location</th>` added in correct position. |
| `index.html` — Work Orders `<thead>` | All column headings center-justified | `style="text-align:center"` added to each `<th>` in the Work Orders dashboard table. |

#### PR #100 — Drawing Control Register: PDF upload, view, archive, hard delete

New feature: each row in the Drawing Control Register can now have a PDF attached, viewed via signed URL, soft-archived, restored, or permanently deleted (admin-only).

**Supabase changes** (applied via MCP):

| Item | Change |
|------|--------|
| `job_drawings` table | New table replacing `jobs.drawings` JSONB for all new operations. Columns: `id`, `job_id` (FK→jobs CASCADE), `company_id`, `drawing_no`, `drawing_title`, `revision_no`, `date`, `source` (default 'Client'), `storage_key`, `archived`, `archived_at`, `archived_by`, `created_at`, `updated_at`, `created_by`. |
| `is_company_admin(cid UUID)` | New SECURITY DEFINER function. Checks `admin:users` OR `admin:settings` permission for calling user in given company. `search_path = public, pg_temp`. Mirrors client-side `isAdmin()`. |
| RLS policies | 5 policies on `job_drawings`: SELECT active (members), SELECT archived (admins), INSERT (members), UPDATE (members + WITH CHECK), DELETE archived (admins). All use `IN (SELECT my_company_ids())` — not `= ANY()` which fails on this project. |
| Indexes | `idx_job_drawings_job_id`, `idx_job_drawings_company_job (company_id, job_id)` |
| `job-drawings` storage bucket | Private bucket, 20 MB limit, PDF only. 3 storage RLS policies: upload (members), view/sign (members), delete (admins). |
| JSONB migration | Existing `jobs.drawings` JSONB rows migrated to `job_drawings` rows at migration time. |

**index.html changes:**

| Area | Change |
|------|--------|
| CSS | `.btn-upload-pdf`, `.btn-view-pdf`, `.btn-replace-pdf`, `.jc-dr-pdf-cell` — new rules |
| `jcOpenJob()` | `Promise.all` expanded to include `job_drawings` fetch as 7th element |
| After `jcPopulateForm()` | Renders active and archived drawing rows from DB |
| `jcResetForm()` | Clears archived section (hide, clear innerHTML, reset count to 0) |
| `jcPopulateForm()` | Removed old `parse(row['Drawings Detail']).forEach(d => jcAddDrawingRow(d))` call |
| `jcCollectFormData()` | Drawings collection uses `tr[data-drawing-id]` selector; collects snake_case fields with DB `id` |
| `jcSaveJobData()` | PATCHes drawing field edits via `Promise.all` before returning `savedId`; no longer serializes to `jobs.drawings` JSONB |
| Drawing register `<thead>` | New **PDF** column inserted between Source and ✕; archived section HTML added below "+ Add Drawing" button |
| `jcAddDrawingRow(d)` | Fully rewritten to take DB row object; renders PDF cell with Upload/View state |
| `jcSetDrawingRowHasFile(rid, storageKey)` | Helper — swaps Upload button to View + Replace on a row |
| `jcAddNewDrawingRow()` | Guards on `jcCurrentJobId`, INSERTs to DB, renders returned row |
| `jcUploadDrawingPdf(drawingId, rid, fileInput)` | Validates PDF + ≤20 MB, uploads to Storage, PATCHes `storage_key` |
| `jcViewDrawingPdf(storageKey)` | POST to sign endpoint, opens signed URL in new tab |
| `jcArchiveDrawing(drawingId, rid)` | Confirm, PATCH `archived=true/archived_at/archived_by`, move row to archived section |
| `jcRenderArchivedDrawings()` / `jcAppendArchivedRow()` | Renders archived section; XSS-safe via `mkSpan()` helper using `textContent` |
| `jcToggleArchivedDrawings()` | Collapse/expand archived section |
| `jcRestoreDrawing(drawingId, archivedRid)` | PATCH `archived=false`, move back to active register |
| `jcHardDeleteDrawing(drawingId, storageKey, archivedRid)` | Typed-`DELETE` confirm, storage DELETE, row DELETE (admin-only) |

**Docs committed to master:**
- `docs/superpowers/specs/2026-06-23-drawing-pdf-upload-design.md`
- `docs/superpowers/plans/2026-06-23-drawing-pdf-upload.md`

### Notes

- `job_drawings` has `updated_at` — `sbPatch()` auto-injection works fine.
- RLS uses `IN (SELECT my_company_ids())` throughout — `= ANY(my_company_ids())` fails on this Supabase project.
- `jobs.drawings` JSONB column left in place but ignored by JS going forward.
- Storage objects become orphaned when a job is deleted (CASCADE removes DB rows only — no automatic storage cleanup).
- XSS: `jcAppendArchivedRow` originally interpolated user data into `innerHTML`; fixed via `mkSpan()` helper using `textContent`.

---

## Session 37 — User Management RBAC re-architecture + Edit User

**Date:** 2026-06-23
**PRs:** [#95](https://github.com/brandonr2630/meridian-erp/pull/95) · [#96](https://github.com/brandonr2630/meridian-erp/pull/96) · [#97](https://github.com/brandonr2630/meridian-erp/pull/97) — all merged

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `index.html` — `#modal-create-user` | Full RBAC re-arch (PR #95) | Moved outside `#view-user-management` as `modal-overlay`. Removed hardcoded role dropdown (User/Sales/Admin/Super Admin) and all Finance/Sales/Operations module checkboxes. Role dropdown now dynamically populated from `erp_roles` via `openCreateUserModal()`. |
| `index.html` — Dead functions removed (PR #95) | Deleted | `closeUserModal`, `umRoleChanged`, `umModuleToggle`, `umFormatModules` — all predated Phase 4 RBAC and are gone. |
| `index.html` — `loadUserManagement()` (PR #95) | Parallel fetch | Fetches `erp_users` + `erp_user_company_roles?select=user_id,role_id,erp_roles(name)` in parallel; merges `_rbac.role_name` onto each user. |
| `index.html` — `umRenderTable()` (PR #95) | Updated | Shows `_rbac.role_name` badge; Modules column removed (6 cols total). |
| `index.html` — `saveNewUser()` (PR #95) | Rewritten | Sends `{ name, email, password, role_id, company_id }` only. |
| `create-erp-user` Edge Function | v5 deployed | v4 bug: `erp_users.email` is NOT NULL but was not inserted → "Failed to create ERP user profile". Fixed by including `email` in insert payload. Also improved error messages to surface the actual Postgres detail. |
| `index.html` — `#modal-edit-user` (PR #96) | New modal | Root-level `modal-overlay`; fields: Name, Email, New Password (blank = no change), Company. |
| `index.html` — `openEditUserModal()` (PR #96) | New function | Pre-fills from `_umAllUsers` cache (synchronous; no DB round-trip). |
| `index.html` — `saveEditUser()` (PR #96) | New function | Patches `erp_users` directly for name/company; calls `update-erp-user` Edge Function only when email or password actually changed. |
| `update-erp-user` Edge Function | v1 deployed | Validates caller via `user_has_perm('admin:users')` RPC; updates Supabase Auth user via `PUT /auth/v1/admin/users/:id` (service role). |
| `index.html` — `NO_UPDATED_AT` set (PR #97) | Bug fix | `erp_users` has no `updated_at` column; added to `NO_UPDATED_AT` so `sbPatchWhere` stops injecting it. Was causing "Could not find the 'updated_at' column of 'erp_users' in the schema cache" on Edit Role and Edit User saves. |
| `index.html` — `umRenderTable()` actions (PR #96) | **Edit** button added | "Edit" button opens `#modal-edit-user`; placed before "Edit Role" in the actions cell. |

### Notes

- `erp_users` has no `updated_at` — never patch it with one. Already excluded via `NO_UPDATED_AT`.
- `create-erp-user` v5 rolls back (deletes auth user) if the `erp_users` insert fails, preventing orphaned auth accounts.
- Role assignment failure during user creation is non-fatal — user exists with no role; admin can fix via **Edit Role**.

---

## Session 36 — Work Order numbering fix + Role Management nav fix

**Date:** 2026-06-22
**Branch:** (direct edits to `index.html`)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `index.html` — `jcNewJob()` | Removed pre-fetch of job number | Was calling `jcFetchNewJobNo()` at form-open, consuming a sequence slot even if the user cancelled without saving — causing gaps. Number now assigned at first save. |
| `index.html` — `jcDuplicateJob()` | Removed pre-fetch of job number | Same gap issue as above. |
| `index.html` — `jcSaveJobData()` | Fetch job number at save time | When `!jobId` (new job), fetches `jcFetchNewJobNo()` before building the DB record; updates `#jc-job-no-display` with the assigned number. |
| `index.html` — `jcFetchNewJobNo()` | Updated fallback | Fallback was `'JC-DRAFT'` → changed to `'WO-DRAFT'`. |
| `index.html` — Role Management nav item | `data-perm` fixed | Was `admin:roles` (atom missing from system role JSONB) → changed to `admin:users` (same gate as User Management). Inner span classes also corrected to match sidebar convention. |
| `index.html` — `loadRoleManagement()` | Admin guard added | Added `isAdmin()` check matching `loadUserManagement()` pattern. |
| `index.html` — `VIEW_SECTIONS` | `role-management` added | Ensures Setup section auto-expands when navigating to Role Management. |
| `supabase/migrations/20260622_work_order_renumber.sql` | New migration **(manual apply required)** | Rewrites `next_job_no()` to emit `WO-###` prefix; renumbers all existing jobs from `WO-001` ordered by `created_at`; syncs `job_audit_log`; resets sequence. |

### Manual steps required

1. Apply `supabase/migrations/20260622_work_order_renumber.sql` in Supabase SQL Editor.

### Notes

- Job numbers now assigned at first save, not at form-open. The `#jc-job-no-display` shows `—` while filling in a new form; number appears after the first save.
- Role Management is now visible to any user with `admin:users` permission (same as User Management). If you want to restrict it to super-admins only, change `data-perm` back to `admin:companies`.

---

## Session 35 — Email Delivery + Notification System

**Date:** 2026-06-22
**Branch:** `feat/email-delivery` (open PR pending)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `supabase/migrations/20260622_email_delivery.sql` | New migration (applied) | Adds `companies.send_from_email`, `notification_types` (7 seeded rows), `notification_preferences`, `notification_log` tables; `overdue_notified_at` on `crm_tasks`, `jobs`, `invoices`; RLS policies |
| `supabase/functions/send-document-email/` | New Edge Function (deployed ACTIVE) | Validates caller JWT → resolves company → strips data URI prefix → calls Resend API with PDF attachment. Falls back to `accounts@terranresources.com` if `send_from_email` unset |
| `supabase/functions/send-notification/` | New Edge Function (deployed ACTIVE) | Handles 7 notification event types; cron auth (source=cron requires SERVICE_ROLE_KEY bearer); preference opt-out check; interpolates `{{double_brace}}` templates; logs all sends to `notification_log` |
| `index.html` — html2pdf.js | `_loadHtml2Pdf()` + `generatePDFBase64(source)` | Lazy CDN loader; A4/scale:2; accepts DOM element or HTML string; returns data URI. Off-screen staging div `#email-pdf-staging` at line 4583 |
| `index.html` — Email modal | `#modal-send-email` | To / Subject / Message fields; pre-filled from `_resolveEmailMeta(type, id)`; send button calls `sendEmailDocument()` |
| `index.html` — Email functions | `openEmailDocument`, `_resolveEmailMeta`, `_buildEmailPDF`, `sendEmailDocument` | Core email flow. `_buildEmailPDF` handles 7 doc types (invoice, quotation, delivery-note, credit-note, receipt, work-order, ar-statement) |
| `index.html` — ✉️ buttons | AR, Quotations, DN, CN, Receipt tables | 5 email buttons added next to existing 🖨 buttons |
| `index.html` — Work Order Receipt | `buildWorkOrderReceiptHTML(job, labour, materials, consumables, company)` | Renders labour/materials/consumables tables + sign-off block. ✉️ button in WO dashboard for Completed/Invoiced jobs (stopPropagation) |
| `index.html` — AR Statement | `buildARStatementHTML(contact, invoices, company)` + contact filter | Contact filter dropdown `#ar-contact-filter` in AR toolbar; `#ar-email-stmt-btn` visible when contact selected; `_emailARStatement()` helper |
| `index.html` — Settings | `send_from_email` field in Company Settings modal | Load / save / reset wired to `erp-co-send-from` input |
| `index.html` — Notification triggers | `_sendNotification()` + 3 trigger sites | `task.assigned` in `saveTask()`; `deal.won`/`deal.lost` in `saveOpportunity()` + `quickMarkOpp()` |
| `index.html` — Notification prefs UI | `loadSettingsNotifications()` + `toggleNotificationPref()` | "Email Notifications" section in Settings; toggle grid; admin sees all 7 types, non-admin sees 5 (direct only); upsert via `resolution=merge-duplicates` |
| `supabase/migrations/20260622_pg_cron_overdue_notifications.sql` | Manual-apply SQL file | pg_cron jobs for overdue tasks (07:00), jobs (07:05), invoices (07:10) UTC daily. One-shot via `overdue_notified_at`. **Replace `{SERVICE_ROLE_KEY}` before applying.** |

### DB migrations applied (production)

- `20260622_email_delivery` — notification tables, sentinels, `send_from_email`

### Manual steps remaining

1. ~~Verify `q2m.io` in Resend~~ ✅ done
2. ~~Add `RESEND_API_KEY` to Supabase Edge Function secrets~~ ✅ done
3. Set `send_from_email = noreply@q2m.io` for Q2M company in ERP → ERP Companies → Edit → "Send From Email"
4. Apply `supabase/migrations/20260622_pg_cron_overdue_notifications.sql` in Supabase SQL Editor after replacing `{SERVICE_ROLE_KEY}`

### Hotfix applied post-merge

- `companies.pdf_page_size` column was missing from DB (pre-existing gap — code referenced it but migration was never written). Added via `ALTER TABLE companies ADD COLUMN IF NOT EXISTS pdf_page_size text DEFAULT 'letter'` directly in SQL Editor (2026-06-22).

### Notes

- `job.assigned` trigger skipped — jobs form uses free-text `accepted_by`, no user UUID linkage
- Work-order + AR-statement email paths in `_buildEmailPDF` were forward references (added in Tasks 7+8 — both now resolved)
- Edge Functions deployed with `verify_jwt: false` (functions do their own JWT validation internally)

### Outstanding (carried forward)

- **Enable leaked password protection** — Supabase Dashboard → Authentication → Passwords
- **Job → Invoice link** — completed job pre-fills Meridian invoice (Session 21)
- **Job Cards PDF** — printable work order report
- **Work Orders in Client 360** — requires `contact_id` FK on `jobs`

---

## Session 34 — RBAC RLS infinite recursion fix

**Date:** 2026-06-22
**Branch / PRs:** [PR #86](https://github.com/brandonr2630/meridian-erp/pull/86) · [PR #87](https://github.com/brandonr2630/meridian-erp/pull/87)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `erp_user_company_roles` RLS policies | Replaced inline self-referential EXISTS subqueries with `user_has_perm()` SECURITY DEFINER helper | All three policies (`ucr_select_own`, `ucr_insert`, `ucr_update`) contained inline EXISTS subqueries that queried `erp_user_company_roles` from within an `erp_user_company_roles` policy — causing infinite recursion on every login. PR #86's two-query `loadAndBuildPerms` surfaced this via the debug toasts. |
| `user_has_perm(perm text)` DB function | New SECURITY DEFINER helper | Checks whether the current user has a given permission atom by joining `erp_users → erp_user_company_roles → erp_roles`. Runs as definer (superuser), bypassing RLS — no recursion. `REVOKE` from anon/public; `GRANT` to authenticated. Applied via migration `fix_ucr_rls_infinite_recursion_use_secdef_helper`. |
| Debug toasts removed from `loadAndBuildPerms` | Cleanup — PR #87 | "RBAC debug: loaded 40 permissions" confirmed green. Removed all three diagnostic `showToast` paths. |

### DB migrations applied (production)

- `fix_ucr_rls_infinite_recursion_use_secdef_helper`

### Root cause chain (Sessions 33–34)

1. Phase 4 dropped `erp_users.role` column → `is_super_admin()` and `my_company_ids()` broke (Session 33 fixed)
2. PostgREST embedded join `erp_roles(*)` silently returned null → `loadAndBuildPerms` got `buildPerms({},{})` (Session 33 fixed with two-query approach + debug toasts)
3. Two-query fix hit the actual DB call → RLS policy on `erp_user_company_roles` self-references `erp_user_company_roles` → infinite recursion (Session 34 fixed with `user_has_perm()`)

### Outstanding

- **Enable leaked password protection** — Supabase Dashboard → Authentication → Passwords (manual toggle only)
- **Job → Invoice link** — completed job's costing summary pre-fills a Meridian invoice (Session 21)
- **Job Cards PDF** — printable job card / work order report
- **Work Orders in Client 360** — requires adding `contact_id` FK to `jobs` table

---

## Session 33 — RBAC Phase 4 cutover bug fixes

**Date:** 2026-06-22
**Branch / PR:** [PR #86](https://github.com/brandonr2630/meridian-erp/pull/86)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `is_super_admin()` DB function | Rewrote to use `erp_user_company_roles` | Was `WHERE erp_users.role = 'super_admin'` — Phase 4 dropped that column. Fixed to JOIN `erp_user_company_roles` → `erp_roles` and check `(permissions->>'admin:companies')::boolean = true`. Applied via Supabase migration. |
| `my_company_ids()` DB function | Rewrote to use `erp_user_company_roles` | Was querying dead `user_company_access` table. Fixed to `SELECT ucr.company_id FROM erp_users eu JOIN erp_user_company_roles ucr ON ucr.user_id = eu.id WHERE eu.auth_user_id = auth.uid()`. Applied via Supabase migration. |
| `erp_roles` SELECT RLS policy | `auth.role()='authenticated'` → `auth.uid() IS NOT NULL` | `auth.role()` reads `request.jwt.claim.role` which can be null in some Supabase JWT configurations. `auth.uid() IS NOT NULL` is universally reliable. Applied via Supabase migration. |
| `loadAndBuildPerms()` | Split embedded join into two explicit queries | PostgREST embedded join `erp_roles(*)` was silently returning null (schema cache + RLS interaction). Now: (1) fetch UCR row, (2) fetch `erp_roles` by `id`. Prevents `buildPerms({},{})` silent fallback. |

### DB migrations applied (production)

- `fix_is_super_admin_and_my_company_ids_drop_role_column_ref`
- `fix_erp_roles_select_policy_use_uid_not_null`

### Outstanding

- **Enable leaked password protection** — Supabase Dashboard → Authentication → Passwords (manual toggle only)
- **Job → Invoice link** — completed job's costing summary pre-fills a Meridian invoice (Session 21)
- **Job Cards PDF** — printable job card / work order report
- **Work Orders in Client 360** — requires adding `contact_id` FK to `jobs` table

---

## Session 32 — Aesthetic redesign + Companies page fix

**Date:** 2026-06-20
**Branch / PRs:** [PR #78](https://github.com/brandonr2630/meridian-erp/pull/78) · [PR #79](https://github.com/brandonr2630/meridian-erp/pull/79)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `index.html` promoted from `index2.html` | Aesthetic redesign goes live | `index2.html` was a UI/UX enhancement of `index.html`. Pre-promotion diff: 211 lines added (pure CSS + minor layout). All JS functions, Supabase calls, localStorage keys, nav routes, and event listeners verified identical between old and new. Zero functional changes. |
| `index-archive-20260620.html` | Previous `index.html` archived locally | Kept as an untracked file — same convention as the existing `index2–5.html` archives. Not committed to git. |
| `design.md` | New design system doc | Full design system markdown (colors, typography, spacing, components, screens) written to project root for use with Google Stitch. Not deployed. |
| `view-erp-companies` → `view-companies` | Companies page restored | `navigate('companies')` activates `#view-companies` but the div had `id="view-erp-companies"` after the redesign merge, rendering a blank page. Renamed the div ID (single character change, line 2805). No callers of `navigate('erp-companies')` in the file; legacy switch alias in `loadViewData` is harmless. |

### Deploy notes

- PR #79 auto-deploy failed with HTTP 415 (WAF blocked the Fileman upload — transient). Manual `workflow_dispatch` immediately after succeeded and delivered the fix.

### Outstanding

- **Enable leaked password protection** — Supabase Dashboard → Authentication → Passwords (manual toggle only)
- **Job → Invoice link** — completed job's costing summary pre-fills a Meridian invoice (Session 21)
- **Job Cards PDF** — printable job card / work order report
- **Work Orders in Client 360** — requires adding `contact_id` FK to `jobs` table

---

## Session 31 — Client 360 view

**Date:** 2026-06-20
**Branch / PR:** [PR #76](https://github.com/brandonr2630/meridian-erp/pull/76)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `360` button on Clients table | New action button per row | Calls `open360(clientId)` → sets `currentClient360Id` → `navigate('client-360')`. |
| `view-client-360` | New full-page view | Static container (`#c360-root`) rendered entirely by JS. Shares the `.page-body` scroll wrapper; no static page-header (header is part of the dynamic render). |
| `loadClient360()` | Parallel fetch of 9 tables | `Promise.all` over `contact_persons`, `crm_opportunities`, `crm_activities`, `crm_tasks`, `invoices`, `payment_receipts`, `quotations`, `delivery_notes`, `credit_notes` — all filtered by `contact_id=eq.{id}`. `payment_receipts` and `credit_notes` use `.catch(() => [])` for graceful fallback. Client header comes from the existing `contacts` global (no extra fetch). |
| `_render360(d)` | Main renderer | Left sidebar: avatar initials, financial summary (total billed, balance due, open deals, pipeline value in client's currency, open tasks, last activity, credit limit), contact persons with title/phone/email. Right: `table-wrap` with tab bar + `#c360-content` div. |
| `_build360Timeline(d)` | Timeline merge function | Normalises all 8 record types to `{ date, icon, title, meta, amount, amountStyle }` and sorts by `date` descending. Payment receipts with `status='voided'` excluded. |
| `_render360TL(items)` | Timeline renderer | `.c360-tl` list with emoji icon, title, muted meta line, right-aligned amount (coloured for payments/credit notes). |
| `switch360Tab(tab, el)` | Tab switching | Reads `_c360Data` (module-level); re-renders `#c360-content` from already-fetched data — no re-fetch on tab switch. |
| `_render360Deals/Invs/Quotes/DNs/CNs/Tasks` | Per-tab table renderers | Standard `.data-table` tables. Delivery Notes and Credit Notes tabs only rendered in the tab bar when `d.dns.length` / `d.cns.length > 0`. Tasks empty state links to `openNewTask(null, clientId)`. |
| `_open360NewOpp(clientId)` | New deal shortcut | Calls `openNewOpportunity()` then immediately sets `#opp-contact` dropdown value to the client — no modal changes needed. |
| `.c360-*` CSS | 36-line block | Grid layout (240px sidebar + `minmax(0,1fr)`), panel cards, avatar, stat rows, contact person rows, tab bar with gold active indicator, timeline item rows. Collapses to single-column below 900 px. |
| Module / sub-module guard | `client-360` added | Added to `sales` module guard and `module_sales_orders` sub-guard — same access level as Clients view. Added to `VIEW_SECTIONS['client-360'] = ['sales']`. |
| State vars | `currentClient360Id`, `_c360Data` | Added alongside existing CRM state (line ~11531). |

### Architecture notes

- **Jobs not included** — `jobs.customer` is a free-text field, not a `contact_id` FK. To add Work Orders to the 360 view, add a `contact_id` column to the `jobs` table and filter by it here.
- **No re-fetch on tab switch** — all data is held in `_c360Data` after the initial load. Switching tabs is instant.
- **`_oppEffectiveStatus(o)`** — reused from the Pipeline module (already global) for deal status badges in the timeline and Deals tab.
- **Payments currency** — `payment_receipts` has no `currency` column; amounts are shown via `fmtNum` (no currency symbol) rather than `fmt`. The currency is implied by the linked invoice.

### Outstanding

- **Enable leaked password protection** — Supabase Dashboard → Authentication → Passwords (manual toggle only)
- **Job → Invoice link** — completed job's costing summary pre-fills a Meridian invoice (Session 21)
- **Job Cards PDF** — printable job card / work order report
- **Work Orders in Client 360** — requires adding `contact_id` FK to `jobs` table

---

## Session 30 — Fix voidVendorPayment status value

**Date:** 2026-06-20
**Branch / PR:** [PR #74](https://github.com/brandonr2630/meridian-erp/pull/74)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `voidVendorPayment()` — status value | `'void'` → `'voided'` | The patch to `payments` was writing `status: 'void'` but the render guard in `openBillPaymentHistory` (`p.status === 'voided'`) and the re-void guard in `voidVendorPayment` (`payment.status === 'voided'`) both checked against `'voided'`. After a successful void, the Void button remained active and the double-void guard never fired — enabling duplicate JE reversals. One-character fix. |

### Outstanding

- **Enable leaked password protection** — Supabase Dashboard → Authentication → Passwords (manual toggle only)
- **Job → Invoice link** — completed job's costing summary pre-fills a Meridian invoice
- **Job Cards PDF** — printable job card / work order report

---

## Session 29 — Nav and Dashboard layout tweaks

**Date:** 2026-06-20
**Branch / PRs:** [PR #71](https://github.com/brandonr2630/meridian-erp/pull/71) · [PR #72](https://github.com/brandonr2630/meridian-erp/pull/72)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| Sidebar: "Sales" → "CRM" | Section label renamed; CRM sub-menu dissolved | "Sales" heading renamed to "CRM". The collapsible CRM sub-section (with its own header and toggle) was removed — Sales Leads, Pipeline, Activities, Tasks are now flat top-level items in the section alongside Quotations and Clients. `VIEW_SECTIONS` updated to remove `'sales-crm'` from auto-expand arrays; stale `sub-section-sales-crm` hide logic removed from `applyRoleNav`. |
| Dashboard: Sales Pipeline zone moved | Promoted to just below Business Snapshot | Zone 3c (Sales Pipeline stat cards + funnel) moved from between Exchange Rates and Recent Activity to immediately after the Business Snapshot zone. New order: Attention Required → Business Snapshot → **Sales Pipeline** → Operations → Exchange Rates → Recent Activity. |

### Outstanding

- **Enable leaked password protection** — Supabase Dashboard → Authentication → Passwords (manual toggle only)
- **Job → Invoice link** — completed job's costing summary pre-fills a Meridian invoice
- **Job Cards PDF** — printable job card / work order report

---

## Session 28 — Convert to Quote + CRM Dashboard Widget

**Date:** 2026-06-20
**Branch / PR:** TBD — all changes to `index.html` only.

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `_quoFromOppId` | New state var | Holds the opportunity ID being converted while the quotation modal is open. Reset to `null` by `openNewQuotation()` and cleared immediately before the write-back in `saveQuotation()`. |
| `openConvertToQuote(oppId)` | New function | Calls `openNewQuotation()` (initialises blank form), then sets `_quoFromOppId = oppId` and pre-fills: contact (id + search display), currency from the opportunity, notes from opportunity `description`, and first line item (opportunity name as description, qty=1, unit_price=opportunity value if set). |
| `saveQuotation()` write-back | Conditional PATCH after save | If `_quoFromOppId` is set when `saveQuotation()` completes: PATCHes `crm_opportunities.quotation_id = quoId`, updates the in-memory `crmOpps` array entry, resets `_quoFromOppId`, shows a "created and linked" toast instead of the normal one. |
| Pipeline table — Convert button | 📝 button on won deals | Shown when `effStatus === 'won' && !o.quotation_id`. Calls `openConvertToQuote(o.id)`. |
| Pipeline table — Quote linked badge | `✓ Quote` badge on linked deals | Shown when `effStatus === 'won' && o.quotation_id`. Green text, no action. |
| Dashboard Zone 3c | New "Sales Pipeline" zone | Inserted between the Forex zone and Recent Activity. Four stat cards: Open Deals (count + open value in base currency), Won This Month (count + value), Win Rate (all-time %, won ÷ (won + lost)), Open Tasks (count + "N overdue" if any, red border when overdue). Stage funnel below the cards: Prospect › Qualified › Proposal › Negotiation counts for open deals. Entire zone hidden when `module_sales_crm === false`. |
| `loadDashboardCRM()` | New async function | Called fire-and-forget from `loadDashboard()`. Fetches `crm_opportunities` (Q.crmOpps()) and `crm_tasks` (open only). Computes all KPIs and renders the zone. |

### Architecture notes

- **`_quoFromOppId` lifecycle:** set by `openConvertToQuote` after the modal is ready; cleared at the start of `saveQuotation`'s success branch (before the PATCH) so a modal close without saving leaves no stale state.
- **In-memory sync:** after the `quotation_id` write-back, `crmOpps[oppIdx]` is updated in place — so if the user navigates to Pipeline on the same session, the "✓ Quote" badge renders immediately without a round-trip.
- **Dashboard CRM zone** uses `_oppEffectiveStatus(o)` for backward compat (same as the Pipeline view). Win rate denominator is `won.length + lost.length`; shows `—` if both are zero (no closed deals yet).
- **Open Tasks card** overdue check uses `todayDate()` and compares `t.due_date`. Red border applied via `.stat-card` `borderColor` (same pattern as overdue invoices card).

### Outstanding

- **Enable leaked password protection** — Supabase Dashboard → Authentication → Passwords (manual toggle only)
- **Job → Invoice link** — completed job's costing summary pre-fills a Meridian invoice
- **Job Cards PDF** — printable job card / work order report

---

## Session 27 — CRM module UI (pipeline enhancements + contact persons + contact linking)

**Date:** 2026-06-20
**Branch / PR:** TBD — all changes to `index.html` only.

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| Opportunity modal | Status, Source, Probability, Lost Reason fields added | Status (open/won/lost) is now separate from Stage. Stage dropdown removes won/lost — those are outcomes, not pipeline positions. Source: referral/cold_call/website/repeat/other. Probability: 0–100 integer %. Lost Reason: text field, shown only when status=lost. |
| `oppStatusChange()` | Show/hide Lost Reason field | Called on status dropdown change; hides Lost Reason unless status=lost. |
| `_oppEffectiveStatus(o)` | Backward-compat status resolver | Returns `o.status` if not 'open'; falls back to legacy `o.stage` ('won'/'lost') for records created before Session 26. |
| `openEditOpportunity()` | Populates new fields on edit | Maps legacy stage='won'/'lost' to status; sets stage to 'negotiation' for legacy won/lost records (since won/lost removed from stage dropdown). |
| `saveOpportunity()` | Writes status, source, probability, lost_reason, won_at, lost_at | Sets `won_at` / `lost_at` to `nowISO()` only when status first transitions to that value. |
| `quickMarkOpp(id, status)` | One-click Won / Lost from table row | 🏆 and ✗ buttons shown on open deals in the pipeline table; fires a confirm then patches status + won_at/lost_at. |
| Pipeline table | Added Status + Probability columns | Status badge shows effective status; Prob. column shows `—` when null. Quick Won/Lost buttons only on open deals. |
| Pipeline filter | Status filter added | All Status / Open / Won / Lost; filters on `_oppEffectiveStatus`. |
| `renderPipelineStats()` | Updated to use effective status | Won This Month now reads `won_at` for timestamping (falls back to `updated_at`). |
| Activity modal | Contact + Contact Person fields | Contact dropdown (from global `contacts`); Contact Person loaded async from `contact_persons` on contact selection via `onActContactChange()`. Opportunity remains optional. Validation: at least one of contact or opportunity required. |
| Activities table | Contact column added | Shows trading_name/name for `contact_id`; Contact column added between Subject and Opportunity. |
| `filterActivities()` | Searches contact name | Contact name included in full-text search. |
| Task modal | Contact + Contact Person fields | Same pattern as activity modal: contact select → `onTaskContactChange()` → CP select populates. Validation: contact or opportunity required. |
| Tasks table | Contact column added | Between Title and Opportunity columns. |
| `filterTasks()` | Searches contact name | Contact name included in full-text search. |
| Contact Persons modal | New `modal-contact-persons` | Opens per client from the Clients table (👥 button). Shows all contact persons with Primary badge, status, and edit/delete/set-primary actions. |
| Contact Person form | New `modal-cp-form` | Add/edit a contact person: name, title, email, phone, is_primary checkbox, notes. Setting primary auto-clears is_primary on all other persons for that contact (bulk PATCH then individual PATCH). |
| Client table | 👥 Persons button | Each client row now has a Contact Persons button before the Edit button. |
| State vars | `contactPersons`, `_editCPId`, `_cpClientId` | Added alongside existing CRM state. |

### Architecture notes

- **`_oppEffectiveStatus(o)`** — the canonical way to determine a deal's outcome. Always call this rather than reading `o.status` directly, to handle the pre-Session-26 dataset where status defaults to 'open' even for deals with stage='won'/'lost'.
- **Activity / Task validation** — both modals now require at least one of `contact_id` or `opportunity_id`. The "None" option is still available in each dropdown; the save function checks both before submitting.
- **Contact Person CP select (activities/tasks)** — `_refreshActCPSelect` / `_refreshTaskCPSelect` fire an async `sbGet('contact_persons', ...)` each time a contact is selected. The field (`act-cp-field` / `task-cp-field`) is hidden when no contact is selected, visible when one is.
- **Bulk is_primary reset** — `saveContactPerson()` and `setPrimaryCP()` both call `sbPatchWhere('contact_persons', 'contact_id=eq.${id}', { is_primary: false })` before setting the new primary. This is not atomic but safe for a single-user session; a race would be caught on the next load.

### Outstanding

- **"Convert to Quote" on won deals** — carried from Session 18
- **CRM pipeline KPI widget on Dashboard** — carried from Session 18
- **`voidVendorPayment()` untested** — carried from Session 22

---

## Session 26 — CRM schema migration (contact_persons + enriched CRM tables)

**Date:** 2026-06-20
**Branch / PR:** No code change to `index.html` this session — schema-only. Supabase migration `crm_schema_v1` applied directly to `fcagxvjxfqqkmuposmcb`.

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `contact_persons` table | New | Multiple people per company/contact. Replaces flat `contact_person_*` columns on `contacts` (those columns kept for backward compat — deprecate later). Columns: `id`, `company_id`, `contact_id` (FK → contacts, cascade), `name`, `title`, `email`, `phone`, `is_primary`, `notes`, `is_active`, `created_at`, `updated_at`. Indexes on `contact_id` and `company_id`. |
| Existing contact persons | Migrated | `contact_person_name/title/email/phone` from `contacts` copied into `contact_persons` as `is_primary=true` records. **20 records migrated.** |
| `crm_activities` | 2 columns added | `contact_id` (FK → contacts, set null on delete), `contact_person_id` (FK → contact_persons, set null on delete). Activities can now be logged against a client directly, without requiring an opportunity. App rule: at least one of `contact_id` or `opportunity_id` must be set. |
| `crm_tasks` | 2 columns added | Same pattern as `crm_activities` — `contact_id` and `contact_person_id` added. |
| `crm_opportunities` | 6 columns added | `status` text NOT NULL default `'open'` check (`open`/`won`/`lost`) — outcome, separate from `stage` which tracks pipeline position; `probability` integer 0–100; `source` text (referral, cold_call, website, repeat, etc.); `lost_reason` text; `won_at` timestamptz; `lost_at` timestamptz. Indexes on `status` and `company_id`. |

### Architecture notes

- **`contact_persons` vs flat columns:** The old `contact_person_*` fields on `contacts` still exist and all existing save/load paths still write to them. `contact_persons` is additive — the CRM UI will read from it; the accounting UI still uses the flat columns. Clean-up pass deferred until after the CRM module UI is built.
- **`sales_leads` is NOT a CRM prospect table.** It is an internal salesperson/account-executive roster used to attribute quotations to reps (`quotations.sales_lead_id`). The CRM pipeline lives entirely in `crm_opportunities`, with `stage='prospect'` as the entry point. No changes to `sales_leads`.
- **status vs stage on opportunities:** `stage` = where in the sales process (prospect → qualified → proposal → negotiation); `status` = outcome (open / won / lost). A deal moves through stages while `status='open'`, then closes as won or lost.
- **Reference doc:** `crm-reference/twenty-capabilities.md` — full feature catalogue of Twenty CRM (twentyhq/twenty), retained as a build reference for the native CRM module.

### Outstanding

- **CRM module UI** — schema is ready; no JS changes made this session. Next: build the enhanced Pipeline, Activities, Tasks, and Contact Persons views in `index.html`.
- **"Convert to Quote" on won deals** — carried from Session 18
- **CRM pipeline KPI widget on Dashboard** — carried from Session 18
- **`voidVendorPayment()` untested** — carried from Session 22

---

## Session 25 — Labour table redesign in Work Orders

**Date:** 2026-06-18
**Branch / PR:** [PR #67](https://github.com/brandonr2630/meridian-erp/pull/67)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| Employee column | Replaces free-text Technician field | Dropdown populated from `employees` table (Job Config); `jcConfig.employees` added to config load |
| Classification | Now autofill (read-only display) | Autofills from employee's `job_classification` on selection; hidden `<input type="hidden">` holds value for collect |
| Tasks column | New inline column | Modal multi-select from `config_tasks`; button shows count ("2 tasks") with gold border when populated; replaces the old "Add Task" sub-row pattern under each labour entry |
| Start / End | Now true time pickers | Were already `type="time"` but Hrs calculation now rounds to nearest **whole number** (was 2 decimal places) |
| Hrs | Auto-calculate | Derived from End−Start difference; user can still override manually |
| Type | Unchanged | Reg/OT auto-detected at >8 hrs |
| Rate | Autofills on employee/location change | Workshop vs Onsite rate from `config_labour`; re-fires on Location dropdown change |
| Date sort | Sort dropdown on Date column header | Click opens "↓ Newest First / ↑ Oldest First" menu; default `desc`; icon updates to reflect state |
| Add Labour Entry | Moved above table | Button sits above the table; new rows prepend to `<tbody>` (newest at top); matches default sort direction |
| Data collect | ID-based selectors | `jcCollectFormData` now uses element IDs (`${rid}-date`, `${rid}-emp`, etc.) instead of fragile positional `querySelectorAll` |
| Save path | `technician` column | `r.employee \|\| r.tech` — backward compatible with rows created before this session |
| Load path | `Labour Detail` JSON | `tech:` key renamed to `employee:` in the DB→form mapping |
| Sort on load | `jcSortLabour(jcLabourSortDir)` | Called in `jcPopulateForm` and `jcDuplicateJob` after rows are added, ensuring saved jobs always open sorted newest-first |

### Architecture notes

- **`jcConfig.employees`** loaded alongside other config in `jcLoadConfig()` via `sbGet('employees','order=name')`. Carries `{ name, classification }`.
- **Classification chain:** Employee select → `jcOnLabourEmpChange(rid)` → `jcSetLabourClassification(rid, cls)` → looks up rate in `jcConfig.labour` → fills `${rid}-rate`.
- **Location change** fires `jcOnLabourLocChange2(rid)` → reads hidden classification value → `jcSetLabourClassification` → recalculates rate.
- **Tasks modal** is dynamically appended to `<body>` as `#jc-tasks-modal-overlay`; saves JSON to `data-tasks` attribute on the tasks button cell.
- **`jcAddTaskSubRow`** is still present and unchanged — still used by Equipment rows which retain the sub-row task pattern.
- **Backward compat:** old `tech` field in stored Labour Detail falls through to `r.employee||r.tech` on save. On load, `r.technician` (DB column) maps to `employee` key; the employee dropdown is set to that string value (may not match if name changed).

### Outstanding

- **Job Costing module** — placeholder nav item in place; full build not yet scheduled
- **voidVendorPayment() untested** — carried over from Session 22

---

## Session 24 — Sub-module permissions & Edit Permissions flow

**Date:** 2026-06-17
**Branch / PR:** [PR #66](https://github.com/brandonr2630/meridian-erp/pull/66)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| Sub-module permissions | 7 new boolean columns on `erp_users` | `module_finance_ar`, `module_finance_ap`, `module_finance_bank`, `module_finance_ledger`, `module_finance_reports`, `module_sales_crm`, `module_sales_orders` — all default `true`. Applied via Supabase MCP migration. |
| Hierarchical module checkboxes | Create User modal redesigned | Finance and Sales parent checkboxes now expand to sub-checkboxes. Unchecking a parent disables and clears its children. Sub-items: Finance → AR & Credit Notes / AP & Vendors / Bank & Cash / Ledger / Reports; Sales → CRM / Orders. |
| Edit Permissions modal | New flow for existing users | "Edit" button added to each user row. Opens a modal with Role, Company, and the full hierarchical module tree pre-populated from the user's current flags. Saves via `sbPatchWhere` directly to `erp_users`. |
| `applyRoleNav()` | Per-nav-item visibility | Sub-flags now hide individual nav items within enabled modules (e.g. `module_finance_bank=false` hides `nav-bank`). Reports sub-section header hidden when `module_finance_reports=false`; CRM sub-section header hidden when `module_sales_crm=false`. |
| `navigate()` guard | Sub-flag route blocking | Sub-module guard added below the module-level guard. Blocked views redirect to dashboard. |
| `umFormatModules()` | Modules column shows sub-access | Table column now shows e.g. `Finance (AR, Bank) · Sales` instead of just `Finance · Sales` when partial access is granted. |
| Edge Function v2 | Accepts and stores all 7 new flags | `create-erp-user` updated and redeployed (version 2). |

### Architecture notes

- **Sub-flags are only enforced when the parent module is enabled.** If `module_finance=false`, all finance sub-flags are irrelevant (entire section is hidden). Sub-flags only narrow access within an enabled module.
- **Existing users** get all sub-flags defaulting to `true` via SQL `DEFAULT true`, so no access regression for users created before this session.
- **Edit Permissions** PATCHes `erp_users` directly with the caller's user token — RLS on `erp_users` allows admins to update any row in their company.

### Outstanding

- **Job Costing module** — placeholder nav item in place; full build not yet scheduled
- **voidVendorPayment() untested** — carried over from Session 22

---

## Session 23 — Nav restructure, User Management, module access control, forex widget

**Date:** 2026-06-17
**Branch / PR:** [PR #65](https://github.com/brandonr2630/meridian-erp/pull/65)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| Navigation restructured | Full sidebar reorganisation | Finance: added "Transactions" sub-label, Vendors moved in from Setup. Sales: Sales Leads moved into CRM sub-section as first item, Clients moved in from Setup, Delivery Notes moved out. Workshop → **Operations**: renamed throughout; Job Cards → **Work Orders** (all UI labels updated, internal function names unchanged). Delivery Notes moved to Operations. Operations gains Job Costing placeholder. Setup: ERP Companies → **Companies**, Clients/Vendors removed, User Management added. |
| User Management | New admin-only view under Setup | View all users (name, role, module access, company, last login, status). Create user via Edge Function (name, email, temp password, role, module flags). Deactivate/reactivate and remove with confirmation. Module checkboxes dimmed for admin/super_admin roles (they have full access regardless). |
| Module-based access control | New permission layer on top of roles | `erp_users` gains `module_finance`, `module_sales`, `module_operations` boolean columns (default `true`). Non-admin users only see the sidebar sections their profile permits. Navigation guard in `navigate()` redirects restricted views to dashboard. Admins bypass module flags entirely. |
| Force password change | First-login password intercept | `erp_users` gains `force_password_change` boolean (default `false`). New users created with this flag set. `doLogin()` and session-restore both check the flag and show a change-password screen before `initApp()`. Supabase `PUT /auth/v1/user` updates the password; flag cleared in `erp_users` on success. |
| Forex rates widget | Dashboard Zone 3b | Three rate cards (TTD/USD, USD/TTD, GYD/USD) rendered below the Operations stats zone. Feeds from existing `exchangeRates` object and `exchange_rates` table. Shows effective date and a Refresh button (`refreshForexRates()` → `fetchAndSaveRates()` → re-render). |
| Supabase Edge Function | `create-erp-user` deployed | Validates caller is admin/super_admin using their JWT, creates Supabase auth user via service role, inserts `erp_users` profile. Cleans up auth user if profile insert fails. Service role key never touches the browser. |
| SQL migration | 4 columns added to `erp_users` | `module_finance`, `module_sales`, `module_operations` (boolean, default true); `force_password_change` (boolean, default false). Applied via Supabase MCP. |

### Architecture notes

- **Module vs role:** roles determine what a user can *do* (post, void, finance); module flags determine what sections they can *see*. Admins see everything regardless of flags.
- **Edge Function:** deployed at `fcagxvjxfqqkmuposmcb/functions/v1/create-erp-user`. Called from `saveNewUser()` with the user's bearer token (`_accessToken`). `verify_jwt: false` — the function validates the caller manually to support CORS preflight.
- **Route aliases:** `'job-cards'` and `'erp-companies'` kept as legacy aliases in `loadViewData()` to handle any cached/bookmarked routes.
- **Job Costing:** nav item added under Operations; view is a placeholder ("Coming soon"). Full module not yet built.

### Outstanding

- **Job Costing module** — placeholder nav item in place; full build not yet scheduled
- **voidVendorPayment() untested** — carried over from Session 22

---

## Session 22 — JWT auto-refresh & escHTML bug fix

**Date:** 2026-06-17
**Branch / PR:** [PR #64](https://github.com/brandonr2630/meridian-erp/pull/64)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `sb()` — JWT auto-refresh | Added retry-on-401 logic | When a Supabase REST call returns 401 (expired access token), `sb()` now silently calls `sbAuthRefresh()` with the stored refresh token, calls `persistSession()` with the new token, then retries the original request once. If refresh fails, `clearSession()` is called and the login overlay is shown — user sees "Session expired. Please log in again." instead of a generic save error. |
| `escHtml` → `escHTML` in job cards module | Fixed 28 call sites in the Workshop / Job Cards module (lines 5671–6676) | Session 21 introduced the module using `escHtml()` (mixed case), but the ERP only defines `escHTML()` (all caps). This caused "Save failed: escHtml is not defined" on any job card save. Fixed via `replace_all` in [PR #63](https://github.com/brandonr2630/meridian-erp/pull/63). |

### Architecture notes

- **Token lifetime:** Supabase access tokens expire after 1 hour. `tryRestoreSession()` already proactively refreshes within 5 minutes of expiry on page load. The new 401-retry in `sb()` covers tokens that expire mid-session (e.g., a tab left open past 1 hour).
- **Retry is single-shot:** if the retry also returns non-OK, the error propagates normally. This prevents infinite loops if there's a genuine auth issue.

### Outstanding

- No new outstanding items (escHTML and JWT expiry both resolved this session)

---

## Session 21 — Workshop / Job Cards module

**Date:** 2026-06-17
**Branch / PR:** [PR #61](https://github.com/brandonr2630/meridian-erp/pull/61) · Supabase migration applied directly

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| Workshop nav section | New collapsible sidebar section with **Job Cards** and **Job Config** | Job Config hidden for non-admin roles via `applyRoleNav()`; `sales` role can see Job Cards |
| `view-job-cards` | Full job management view — dashboard + 10-card job form | Dashboard: KPI strip (open / overdue / in-progress / completed), sortable/searchable register table, status pills. Form cards: Job Details, Labour, Equipment, Materials, Consumables, Sub-contractors, QC Checklist, Costing Summary, Drawings/Specs/Reports, Sign-off & Completion |
| `view-job-config` | Tabbed config manager (admin-only) | 7 tabs: Labour · Equipment · Materials · Consumables · Tasks · QC Checklists · Employees — full add/edit/delete, shared `#jc-cfg-modal` |
| Dashboard Workshop zone | New stat row on the ERP main dashboard | 4 cards: Open Jobs, Overdue, Due This Week, Completed This Month — overdue card gets red border when count > 0 |
| Supabase schema | 14 new tables applied to ERP project (`fcagxvjxfqqkmuposmcb`) | `jobs`, `labour_entries`, `equipment_entries`, `material_entries`, `consumable_entries`, `subcontractor_entries`, `job_audit_log`, `employees`, `config_labour`, `config_materials`, `config_consumables`, `config_tasks`, `config_qc_checklists`, `config_equipment` |
| `next_job_no()` RPC | Postgres sequence `job_no_seq` → `JC-0001`, `JC-0002`, … | Called via `sb('rpc/next_job_no', { method:'POST', body:{} })` when opening a new job form |
| Multi-company scoping | All job queries include `company_id=eq.${currentCompany.id}` | `UNIQUE (company_id, job_no)` constraint on `jobs` |
| API pattern | All Supabase SDK calls converted to ERP raw-fetch wrappers | `sbGet / sbPost / sbPatch / sbDelete / sbDeleteWhere` throughout; no Supabase JS SDK dependency |
| Namespace | All DOM IDs prefixed `jc-`; all JS functions/vars prefixed `jc` or `jcCfg` | Prevents collision with existing ERP identifiers |

### Architecture notes

- **Entry points:** `loadJobCards()` (dashboard) and `loadJobConfig()` (config manager)
- **Config cache:** `jcConfig` object loaded on every `loadJobCards()` call; also refreshed after any add/edit/delete in Job Config so form dropdowns stay current
- **Save pattern:** job header PATCH/POST, then parallel DELETE + re-INSERT for all entry child tables (labour, equipment, materials, consumables, sub-contractors)
- **QC state** stored as JSONB on the `jobs` row; drawings/specs/reports likewise
- **Job audit log** fires fire-and-forget on every save; failures do not block the save

### Outstanding

- **Job → Invoice link** — completed job's costing summary pre-fills a Meridian invoice (replaces the old "Q2M Job Cards link" backlog item)
- **Job Cards PDF** — printable job card / work order report
- **Job number prefix per company** — currently hardcoded `JC-`; may want company-configurable prefix like invoice numbering

---

## Session 20 — Security hardening (XSS, CSV injection, Supabase)

**Date:** 2026-06-11
**Branch / PR:** [PR #58](https://github.com/brandonr2630/meridian-erp/pull/58) · 3 Supabase migrations (applied directly)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| Stored XSS | ~70 interpolation sites wrapped in `escHTML` | User-entered fields (names, descriptions, references, addresses, logo URLs) were rendered raw into `innerHTML` across tables, dropdown builders, global search, dashboard activity feed, report views, and PDF/report HTML builders. `escHTML` itself now also escapes `'` |
| CSV exports | Formula-injection guard + `String(cell ?? '')` coercion | Report CSV and CoA CSV prefix `'` on cells starting `=` `+` `@` or non-numeric `-`; CoA export also gained quote doubling (was producing corrupt CSV); fixes crash on numeric cells and `0` exporting as empty |
| `filterJE` crash | Null guard on `entry_no` / `description` | Search threw when a JE had a null description |
| AR customer cell | Dropped raw `contact_id` fallback | Unknown contact now shows `—` instead of the raw UUID |
| Supabase: function `search_path` | `my_company_ids`, `is_super_admin`, `set_line_total` pinned to `search_path = public` | Advisor `function_search_path_mutable` |
| Supabase: anon EXECUTE revoked | RLS helper functions no longer callable by `anon`/`public`; `authenticated` keeps EXECUTE (required for policy evaluation) | Anon REST/RPC now gets explicit 401/42501 |
| Supabase: storage policies | Logo uploads now require authentication (INSERT policy was open to `anon`); broad SELECT policy dropped so the public bucket can no longer be listed | Public object URLs unaffected (verified 200 after change) |
| `.gitignore` | `node_modules/` added | Local tooling scratch from slide generation |

### Verification

All inline `<script>` blocks parse clean under Node; public logo URL serves (200); anonymous storage upload rejected (400); anonymous RPC rejected; security advisors re-run clean apart from intentional `authenticated` EXECUTE on RLS helpers.

### Outstanding

- **Enable leaked password protection** — Supabase Dashboard → Authentication → Passwords (cannot be set via SQL/MCP)
- Auth tokens live in `localStorage` (`erp_session`) — standard for a static-host Supabase app, but means any future XSS regression exposes the JWT; keep escaping discipline for new renderers
- No CSP meta tag — of limited value while all CSS/JS is inline (`unsafe-inline` would be required), revisit if the app is ever split into files

---

## Session 19 — Custom SVG nav icons

**Date:** 2026-06-10
**Branches / PRs:** [PR #55](https://github.com/brandonr2630/meridian-erp/pull/55) · [PR #56](https://github.com/brandonr2630/meridian-erp/pull/56)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| `assets/` directory | New | Holds custom SVG icon files deployed alongside `index.html` |
| Accounts Receivable nav icon | `📤` → `assets/Acc Receivables Icon.svg` | Green dollar-sign split icon |
| Accounts Payable nav icon | `📥` → `assets/Acc Payables Icon.svg` | Red dollar-sign split icon |
| Cash Flow nav icon | `💸` → `assets/Cash Flow Icon.svg` | Yellow dollar-sign with + symbol |
| Credit Notes nav icon | `↩️` → `assets/Credit Note.svg` | Custom credit note icon |

Icons are rendered as `<img src="assets/..." style="width:18px;height:18px;vertical-align:middle;">` inside the existing `.nav-item-icon` spans.

### Outstanding

- No new outstanding items

---

## Session 18 — CRM Module & Sales nav amalgamation

**Date:** 2026-06-10
**Branch / PR:** [PR #53](https://github.com/brandonr2630/meridian-erp/pull/53)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| Nav section renamed | "Sales & Marketing" → "Sales" | Amalgamates the old section with the new CRM sub-group |
| CRM sub-group | New collapsible "CRM" sub-group under Sales with Pipeline, Activities, Tasks | Mirrors the Finance > Reports sub-group pattern; auto-expands via `VIEW_SECTIONS` |
| `view-pipeline` | New page — stat cards (Open Deals, Open Value, Won This Month, Win Rate) + filterable Opportunities table | Filters: search, stage, type, owner; inline 📅 / ✅ buttons to log activity or add task from a deal row |
| `view-crm-activities` | New page — Activity Log table | Filters: search, type (call/email/meeting/note), date range; type badges use new CSS classes |
| `view-crm-tasks` | New page — Tasks table with stat cards (Overdue, Due Today, Due This Week, Completed) | Inline ✓ button marks task complete without opening modal; overdue dates highlighted red |
| 3 new Supabase tables | `crm_opportunities`, `crm_activities`, `crm_tasks` | RLS via `rls_crm_*` ALL policies using existing `my_company_ids()` / `is_super_admin()` helpers; cascade delete on activities and tasks when an opportunity is deleted |
| Badge CSS | 14 new badge classes: prospect, qualified, proposal, negotiation, won, lost, standard, development, call, email, meeting, note | Added after existing badge rules |
| `Q` object | `crmOpps`, `crmActivities`, `crmTasks` query builders added | Company-scoped, ordered by `created_at.desc` / `activity_date.desc` / `due_date.asc` |
| `NO_UPDATED_AT` | `crm_activities` and `crm_tasks` added | Neither table has an `updated_at` column |
| `applyRoleNav` `salesVisible` | `nav-pipeline`, `nav-crm-activities`, `nav-crm-tasks` added | Sales role can access all CRM views |

### Schema

**`crm_opportunities`:** id · company_id · contact_id · name · stage (prospect/qualified/proposal/negotiation/won/lost) · type (standard/development) · value · currency · expected_close · description · quotation_id · owner_id (erp_users) · created_at · updated_at · **status** (open/won/lost) · **probability** (0–100) · **source** · **lost_reason** · **won_at** · **lost_at** *(bold = added Session 26)*

**`crm_activities`:** id · company_id · opportunity_id · type · subject · notes · activity_date · user_id (erp_users) · created_at · **contact_id** · **contact_person_id** *(bold = added Session 26)*

**`crm_tasks`:** id · company_id · opportunity_id · title · description · due_date · assignee_id (erp_users) · completed · completed_at · created_at · **contact_id** · **contact_person_id** *(bold = added Session 26)*

**`contact_persons`** *(new Session 26):* id · company_id · contact_id · name · title · email · phone · is_primary · notes · is_active · created_at · updated_at

### Outstanding

- "Convert to Quote" on a won opportunity (write `quotation_id` back to opportunity, pre-fill quote form)
- CRM pipeline KPI widget on the Dashboard (deals by stage, conversion rate)

---

## Session 17 — Cash Flow Statement

**Date:** 2026-06-10
**Branch / PR:** [PR #49](https://github.com/brandonr2630/meridian-erp/pull/49)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| Cash Flow Statement view | New `view-cf` page with From/To date pickers, Preview, Download ▾, and Run Report | Matches the exact structure of P&L / BS / TB views |
| Nav item | "💸 Cash Flow" added under Finance → Reports sub-menu after Trial Balance | Wired to `navigate('cf')` |
| `VIEW_SECTIONS` | `cf: ['finance', 'finance-reports']` added | Auto-expands the Finance and Reports sections on navigation |
| `loadViewData` | `case 'cf': initReportDates()` | Populates default date range on first visit |
| `initReportDates` | `cf-date-from` / `cf-date-to` added to the date-init arrays | Defaults to current calendar year |
| `downloadReportAs` titleMap | `cf: 'Cash Flow Statement'` | Enables PDF, HTML, CSV, and Excel export |
| `getBSBalances(coId, date)` | New helper — returns a `{ account_id: debit-credit balance }` map for all posted JEs up to `date` | Shared by both opening and closing balance snapshots |
| `runCF()` | Indirect method: Net Income → Depreciation add-back → Working Capital changes → Investing (fixed assets) → Financing (long-term debt + equity movements) → Net Change in Cash → Reconciliation against actual bank/cash balances | WC lines filtered to non-zero only; reconciliation banner green (✓) or amber (⚠ with gap amount) |

### Logic notes

- **Sign convention:** `chg(open, close) = -(close - open)` works for both asset and liability accounts using raw debit-credit balances — asset decrease and liability increase both yield positive cash flow.
- **Cash accounts:** identified as `account_type='asset'` AND (`account_subtype='cash'` OR `is_bank=true`).
- **Depreciation:** detected by account name regex `/depreciation|amortiz/i` within expense accounts; added back in the operating section.
- **Reconciliation gap:** if `calcNet ≠ actualNet`, an amber banner shows the gap and prompts the user to check account sub-type assignments or unposted entries.

### Outstanding

- CRM module — designed, not yet built at the time (built in Session 18)

---

## Session 16 — Typography preferences

**Date:** 2026-06-10
**Branches / PRs:** [PR #46](https://github.com/brandonr2630/meridian-erp/pull/46) · [PR #47](https://github.com/brandonr2630/meridian-erp/pull/47)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| Typography section in Settings | Three range sliders — UI Text (12–18 px), Headings (16–28 px), Table Numbers (11–17 px) — let each user adjust font sizes independently | Prefs stored in `localStorage` under `erp_font_prefs`; applied via CSS custom properties `--fs-ui`, `--fs-heading`, `--fs-mono`; Reset to defaults button; sliders sync when Settings view opens |
| Early font apply | Font prefs applied in an IIFE before first paint, same pattern as the existing theme toggle | Prevents flash of default sizes on reload |
| CSS vars wired to key rules | `body`, `.btn`, `.page-title`, `.modal-title`, `.data-table td`, `.data-table td.mono`, `.field input/select/textarea`, `.filter-select` all consume the new vars | PR #47 extended coverage after UI Text slider appeared unresponsive — most elements had explicit `13px` overrides blocking body inheritance |

### Outstanding

- CRM module — designed, not yet built at the time (built in Session 18)

---

## Session 15 — AR / AP table sorting & date range filter

**Date:** 2026-06-10
**Branches / PRs:** [PR #41](https://github.com/brandonr2630/meridian-erp/pull/41) · [PR #42](https://github.com/brandonr2630/meridian-erp/pull/42) · [PR #43](https://github.com/brandonr2630/meridian-erp/pull/43) · [PR #44](https://github.com/brandonr2630/meridian-erp/pull/44)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| AR sortable columns | Invoice No., Customer, Date, Due Date headers are clickable asc/desc sort toggles | `arSortCol` / `arSortDir` state vars; `sortAR(col)` toggles direction; sort applied to filtered list before page slice |
| AP sortable columns | Bill No., Supplier, Date, Due Date headers are clickable asc/desc sort toggles | `apSortCol` / `apSortDir` state vars; `sortAP(col)` toggles direction; same pattern as AR |
| AP Invoice No. column | Vendor's own invoice reference (`vendor_ref`) shown between Bill No. and Supplier | Field already captured in the bill form; was not displayed in the table |
| AR / AP date range filter | From / To date pickers added to both table toolbars | `ar-date-from`, `ar-date-to` filter by `invoice_date`; `ap-date-from`, `ap-date-to` filter by `bill_date`; either bound optional; works alongside search and status filters |

### Outstanding

- CRM module — designed, not yet built at the time (built in Session 18)

---

## Session 14 — Collapsible sidebar nav & item reorder

**Date:** 2026-06-10
**Branches:** `feat/collapsible-sidebar-nav` → [PR #38](https://github.com/brandonr2630/meridian-erp/pull/38) · `chore/nav-reorder` → [PR #39](https://github.com/brandonr2630/meridian-erp/pull/39)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| Collapsible nav sections | Finance, Sales & Marketing, Setup collapse/expand with `+`/`−` toggle | Collapsed state persisted to `localStorage` under key `erp_nav_state`; `restoreNavState()` called on init |
| Finance > Reports sub-group | Aged Receivables, Aged Payables, P&L, Balance Sheet, Trial Balance moved from top-level Reports section into a nested sub-group under Finance | Top-level Reports section dissolved; sub-group independently collapsible; `applyRoleNav()` hides the sub-header when all children are role-hidden |
| Auto-expand on navigate | `navigate()` calls `expandSection()` for each parent in `VIEW_SECTIONS[view]` | Clicking a collapsed section's item expands it before activating |
| Finance item order | AR → Credit Notes → AP → Bank & Cash → Journal Entries → Chart of Accounts | Transactional-first order consistent with Xero/QB/Sage |
| Sales item order | Sales Leads → Quotations → Delivery Notes | Workflow/funnel order; "Sales Lead Reports" renamed to "Sales Leads" |
| Handoff cleanup | Removed orphaned `## Sessions` header, stale Code Review Backlog section, duplicate References section; moved deploy path into Quick Reference | Structural issues from prior sessions |

### Outstanding

- CRM module — designed, not yet built at the time (built in Session 18)

---

## Session 13 — P&L bug fix & handoff cleanup

**Date:** 2026-06-10
**Branch:** `fix/pl-report-null-uuid-and-handoff` → [PR #36](https://github.com/brandonr2630/meridian-erp/pull/36)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| P&L null UUID error | `runPL()` now fetches `jeIds` once upfront and returns early with "No posted journal entries found for this period." when null | `getPostedJEIds` returns `null` when no posted JEs exist in the range; interpolating that into `journal_id=in.(null)` caused Postgres to throw `invalid input syntax for type uuid: "null"` — matching guard already existed in `runBS()` |
| Handoff header | Corrected `Session 11` → `Session 12`, date → 2026-06-10 | Stale from prior session |
| Handoff Next Up | Inlined full CRM architecture design — replaced "See memory for details" | Handoff must be self-contained without relying on session memory |

### Outstanding

- CRM module — designed, not yet built at the time (built in Session 18)

---

## Session 12 — Multi-company fixes & RLS hardening

**Date:** 2026-06-09
**Branches:** `fix/ar-receipts-overdue-status` → [PR #31](https://github.com/brandonr2630/meridian-erp/pull/31) · `fix/ar-payment-bank-account-filter` → [PR #32](https://github.com/brandonr2630/meridian-erp/pull/32) · `fix/bank-account-save-null-account-id` → [PR #33](https://github.com/brandonr2630/meridian-erp/pull/33) · `fix/bank-account-gl-optional` → [PR #34](https://github.com/brandonr2630/meridian-erp/pull/34) · `fix/bank-account-gl-soft-validation` → [PR #35](https://github.com/brandonr2630/meridian-erp/pull/35)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| Receipts button on overdue invoices | Added `'overdue'` to status check in `renderARTable` line 7426 | Invoices marked overdue by pg_cron after a partial payment had lost their Receipts button |
| AR payment modal bank account filter | `openReceivePayment` now shows all accounts: matching currency first, others in an "Other currencies" optgroup | Terran Resources invoices showed "No matching bank accounts" due to currency mismatch |
| Bank account save NULL constraint | `saveBankAccount()` now sends `account_id: null` (was missing key); `account_id` column made nullable via migration | `null value in column "account_id"` error when no GL account selected |
| GL account soft-require | GL account required when asset accounts exist; optional (with hint) when CoA not set up; amber "No GL" badge on unlinked accounts in Settings table | Best-practice guard: ensures journal entries are always created for properly configured accounts |
| Chart of Accounts seeded | 47 standard accounts (1000–5300) created for TRL (TTD) and TRLLC (USD) via Supabase migration, mirroring QQL structure | Terran entities had no CoA — GL dropdowns were empty |
| Full RLS hardening | All 28 tables: 45 open `qual: true` policies replaced with 31 scoped policies; `my_company_ids()` and `is_super_admin()` SECURITY DEFINER helpers added | Supabase advisor flagged 3 tables with RLS disabled and others with open policies |

### Outstanding

- CRM module (3 tables: contacts, activities, deals) — design drafted, not yet built

---

## Session 11 — Backlog Items 7 & 13–17

**Date:** 2026-06-09
**Branch:** `fix/backlog-7-13-14-15-16-17` → [PR #30](https://github.com/brandonr2630/meridian-erp/pull/30)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| 7 | Accessibility | `aria-label` added to all icon-only buttons: 3 topbar (🔔 🌙 ⚙️) + 14 table action buttons (Edit, Delete, Preview, Print, Remove line) |
| 13 | Modal widths | `.modal` → `min(560px,95vw)`, `.modal-lg` → `min(800px,95vw)`, `.modal-xl` → `min(820px,95vw)`; 4 inline `max-width` overrides updated to use `min()`; redundant tablet media query rule removed |
| 14 | Contact search factory | `createContactSearch({ inputId, resultsId, typeFilter, showOnEmpty, queryFn, subtitleFn, onSelect })` replaces 4 separate search functions (`searchBillVendor`, `searchInvContact`, `searchQuoContact`, `searchDNContact`) — ~80 lines removed |
| 15 | Supabase filter constants | `Q` object with 6 query builders (`contacts`, `bankAccounts`, `salesLeads`, `clients`, `vendors`, `companies`) replaces hardcoded filter strings at ~20 call sites |
| 16 | In-view loading state | All 5 load functions (`loadAR`, `loadAP`, `loadClients`, `loadVendors`, `loadQuotations`) now dim the existing table (opacity 0.5, pointer-events none) when refreshing in-view; show spinner only on first load. `try/finally` ensures cleanup |
| 17 | Logo MIME validation | `previewCompanyLogo` now rejects non-image files (`image/jpeg`, `image/png`, `image/webp`) before the size check |

### Outstanding

- CRM module (3 tables: contacts, activities, deals) — design drafted, not yet built

---

## Session 10 — Backlog Items 8–12

**Date:** 2026-06-09
**Branch:** `fix/backlog-8-9-10-11-12` → [PR #29](https://github.com/brandonr2630/meridian-erp/pull/29)

### What Changed

| Item | Change | Detail |
|------|--------|--------|
| 8 | Date comparisons | `.slice(0,10)` on `due_date` / `valid_until` in `loadDashboard` — handles ISO timestamp suffixes, prevents overdue/due-soon miscounts |
| 9 | Null FK guards | `|| {}` added to `contacts.find()` in bill payment and history flows for consistency with PDF function pattern |
| 10 | Promise.all fetches | `contacts` + `bankAccounts` now fetched in parallel in `initApp()` and `switchCompany()` — saves one sequential round-trip per load/switch |
| 11 | Lazy logos | `loading="lazy"` on company logo `<img>` in the switcher dropdown and ERP companies table |
| 12 | PDF page size | New **Page Size** field (Letter / A4) in company modal, saved to `companies.pdf_page_size`. `coPageSize()` and `coPageDims()` helpers drive `@page` CSS and page container dimensions in all three PDF renderers |

### Outstanding

- Item 7 (High): `aria-label` on icon-only buttons
- Items 13–17 (Medium): modal widths, contact search factory, Supabase filter constants, loading states, logo MIME validation

---

## Session 9 — Z-index CSS Constants

**Date:** 2026-06-09
**Branch:** `fix/z-index-constants` → [PR #28](https://github.com/brandonr2630/meridian-erp/pull/28)

### What Changed

| Change | Detail |
|--------|--------|
| `--z-topbar: 100` | `.topbar` |
| `--z-dropdown: 200` | `.company-dropdown`, `.split-btn-menu`, `#report-dl-menu`, `.global-search-results`, `.contact-search-results` (corrected from 9999) |
| `--z-sidebar-overlay: 290` | `.sidebar-overlay` (mobile backdrop) |
| `--z-sidebar: 300` | `.sidebar` (mobile panel, media query) |
| `--z-modal: 600` | `.modal-overlay` |
| `--z-toast: 700` | `.toast` |
| `--z-login: 800` | `.login-overlay` |

All 11 hardcoded `z-index` values replaced. `.contact-search-results` was incorrectly set to `9999` (above modals); corrected to `var(--z-dropdown)`.

### Outstanding

- CRM module (3 tables: contacts, activities, deals) — design drafted, not yet built

---

## Session 8 — Table Pagination

**Date:** 2026-06-08
**Branch:** `feat/table-pagination` → [PR #27](https://github.com/brandonr2630/meridian-erp/pull/27)

### What Changed

| Change | Detail |
|--------|--------|
| `PAGE_SIZE = 50` constant | Shared page size used across all paginated tables |
| `renderPager()` helper | Returns a `.table-pager` bar with "Showing X–Y of Z" and ← Prev / Next → buttons; returns empty string if data fits on one page |
| `.table-pager` CSS | Flex bar below each table; `border-top: 1px solid var(--border)` |
| AR Invoices pagination | `renderARTable` slices by `arPage`; `filterAR` resets page; `setArPage(n)` for nav |
| AP Bills pagination | `renderAPTable` extracted from inline `loadAP`; `filterAP` implemented (was empty stub — now searches bill no. / supplier, filters by status); `setApPage(n)` |
| Quotations pagination | `renderQuotationsTable` slices by `quoPage`; `filterQuotations` resets page; `setQuoPage(n)` |
| Clients pagination | `renderClientsTable` slices by `clientsPage`; `filterClients` resets page; `setClientsPage(n)` |
| Vendors pagination | `renderVendorsTable` slices by `vendorsPage`; `filterVendors` resets page; `setVendorsPage(n)` |

Summary stat cards and all global `.find()` lookups are unaffected — full datasets are still fetched.

### Outstanding

- CRM module (3 tables: contacts, activities, deals) — design drafted, not yet built

---

## Session 7 — Receipt History Modal Layout

**Date:** 2026-06-08
**Branch:** `fix/receipt-history-modal-layout`

### What Changed

| Change | Detail |
|--------|--------|
| Modal wider | `max-width` increased from `700px` to `min(880px, 95vw)` — all 8 columns now fit without horizontal scrolling |
| Body padding removed horizontally | `modal-body` padding set to `16px 0` (top/bottom only) so table uses the full modal width |
| Compact cell padding | `.data-table-compact` class added: `9px 10px` padding vs the default `11px 16px`; applied to the receipts table only |

### Outstanding

- CRM module (3 tables: contacts, activities, deals) — design drafted, not yet built

---

## Session 6 — Receipt History Modal Fix

**Date:** 2026-06-08
**Branch:** `fix/receipt-history-modal-close`

### What Changed

| Change | Detail |
|--------|--------|
| Receipt history modal auto-close | 🖨 Print button in `modal-invoice-receipts` now calls `closeModal('modal-invoice-receipts')` before `openReceiptPDF()` — previously the history modal remained open and obscured the receipt preview |

### Outstanding

- CRM module (3 tables: contacts, activities, deals) — design drafted, not yet built

---

## Session 5 — AR Void + PDF Escaping

**Date:** 2026-06-08
**Branch:** `fix/ar-void-pdf-escaping`

### What Changed

| Change | Detail |
|--------|--------|
| AR receipt void | `voidARReceipt(receiptId, invoiceId)` — prompts for reason, reverses JE (Dr AR / Cr Bank), marks `payment_receipts.status = 'voided'`, restores invoice `balance_due` and recalculates status (`posted`/`partial`/`paid`), reverses bank account balance |
| Void button in receipt history | "Receipts" modal action column now shows a Void button (admin-only via `canVoid()`) alongside the print button for non-voided receipts |
| PDF metaRows HTML escaping | `escHTML()` applied to 12 user-entered fields across 6 PDF functions: `inv.client_ref`, `quo.client_ref`, `lead.name`, 6× DN fields (`client_ref`, `carrier`, `driver`, `vehicle_ref`, `recipient_name`, `delAddr`), `cn.reason`, `receipt.reference`, `incotermsPlace`, `notesText` |

### Outstanding

- CRM module (3 tables: contacts, activities, deals) — design drafted, not yet built

---

## Session 4 — Receipt PDF

**Date:** 2026-06-08
**Branch:** `feature/receipt-pdf`

### What Changed

Added a full receipt issuance system for AR client payments — PDF generation, post-payment confirmation modal, and receipt reprint history.

| Change | Detail |
|--------|--------|
| Supabase migration | Added `contact_id` (FK → contacts) and `status` (`posted`/`voided`) to `payment_receipts`; backfilled `contact_id` from invoices |
| Post-payment confirmation modal | `modal-payment-confirmed` — shows receipt no., invoice ref, amount, method, remaining balance with "Print Receipt" button |
| Receipt PDF | `openReceiptPDF(id)` + `buildReceiptPDFHTML()` — single-page receipt with company header, invoice table (No./Date/Total/This Payment/Balance After), amount in words, remarks, dual signature line |
| Amount in words | `amountToWords(amount, currency)` — handles TTD, USD, GYD |
| Receipt history | "Receipts" button on partial/paid AR invoice rows → `openInvoiceReceiptHistory()` → list of all receipts with per-row reprint button |
| Print CSS | `modal-receipt-pdf` added to all `@media print` rules |

### Outstanding

- CRM module (3 tables: contacts, activities, deals) — design drafted, not yet built

---

## Session 3 — GitHub Infrastructure

**Date:** 2026-05-16
**Commit:** `f6ca401`

### What Changed

Switched to the centralised reusable deploy workflow. All deploy logic now lives in `brandonr2630/projects`.

| Change | Detail |
|--------|--------|
| Reusable deploy workflow | `deploy.yml` reduced from 130 lines to 14 — calls `brandonr2630/projects/.github/workflows/deploy.yml@master` |
| Auto-merge enabled | PRs merge as soon as opened (no required status checks) |
| GitHub Projects board | [github.com/users/brandonr2630/projects/1](https://github.com/users/brandonr2630/projects/1) — all 5 repos linked |

### Outstanding

- No known outstanding items

---

## Session 2 — Infrastructure Overhaul

**Date:** 2026-05-16
**Commits:** `7334849`, `3a23b33`, `7cc0edb`, `f227ba2`

### What Changed

Brought the deploy pipeline up to the same standard as q2m-website. Fixed binary file corruption, added manual redeploy trigger, moved credentials to secrets, cleaned up dead files.

### Changes Made

| Change | Commit |
|--------|--------|
| Deploy workflow: hybrid binary upload, directory creation, `workflow_dispatch` | `7334849` |
| Removed dead `.cpanel.yml` | `3a23b33` |
| Moved `HOST` and `CPANEL_USER` from hardcoded to GitHub Secrets | `7cc0edb` |
| README: corrected live URL and deploy section | `f227ba2` |
| Branch protection ruleset on `master` (requires PR) | — |

### Deploy Workflow Behaviour

| Trigger | Files uploaded |
|---------|---------------|
| Push to `master` (via PR) | Only files changed in the push |
| Manual `workflow_dispatch` | All tracked files (`git ls-files`) |

Binary files (images, fonts) go through `Fileman/upload_files` (multipart). Text files go through `Fileman/save_file_content`.

### Required GitHub Secrets

| Secret | Value |
|--------|-------|
| `CPANEL_API_TOKEN` | cPanel API token (rotate in cPanel → Security → Manage API Tokens) |
| `CPANEL_HOST` | `https://chi203.greengeeks.net:2083` |
| `CPANEL_USER` | `terranre` |

### Outstanding

- No known outstanding items for this repo

---

## Session 1 — Deploy Pipeline Fix

**Date:** 2026-05-09
**Commit:** `c5ba3cf`

### What Changed

Replaced the original git-pull based deploy with direct Fileman API upload via GitHub Actions. The previous approach used cPanel Git Version Control which required server-side git access — unreliable on shared hosting.

### Fix Applied

Rewrote `.github/workflows/deploy.yml` to upload files directly via `Fileman/save_file_content` on push to `master`. Incremental deploy only (files changed in the push).

**Note:** This initial version used `save_file_content` for all files (text-only). Binary file support was added in Session 2.

---

## Architecture Reference

### Application

The entire app is `index.html` — approximately 20,350 lines (measured 2026-10-21) of inline CSS and JavaScript. **Never edit `index-archive-*.html` or `index2–5.html`; those are archives.**

### Backend

- **Supabase** — primary data store, called directly via a thin fetch wrapper
- All DB access goes through `sb()` → `sbGet / sbPost / sbPatch / sbPatchWhere / sbDelete / sbDeleteWhere`
- **Auth:** Supabase JWT. Session (access token + refresh token) persisted to `localStorage`, restored on load by `tryRestoreSession()`
- **Multi-company:** every record scoped to `currentCompany.id`. Company switcher in topbar; `switchCompany(id)` reloads view data

### Navigation & State

- `navigate(view)` sets `currentView` and calls `loadViewData(view)`
- Global state declared at `// ── STATE ──` (~line 3373): `currentUser`, `currentCompany`, `companies`, `accounts`, `contacts`, `journalEntries`, `bankAccounts`, etc.

### Roles (RBAC — Phase 4 complete)

Roles now live in `erp_roles` (jsonb permissions) + `erp_user_company_roles` (user↔company↔role assignment). The old `erp_users.role` column and all `module_*` columns were dropped in Phase 4.

Permission engine: `loadAndBuildPerms()` → `buildPerms(rolePerms, overrides)` → `_perms = {...rolePerms, ...overrides}`. Lookup: `can('domain:module:action')`.

Thin wrappers still exist for legacy call sites: `isAdmin()`, `isSuperAdmin()`, `canPost()`, `canVoid()`, `canFinance()`, etc.

System roles: `super_admin` · `company_admin` · `finance_manager` · `sales_rep` · `operations_tech` · `viewer`. Custom roles per company also supported.

### Modules

Dashboard · Chart of Accounts · Journal Entries · AR · AP · Vendor Payments · Clients · Vendors · ERP Companies · Settings · Bank Accounts · Bank Transactions & Reconciliation · Bills · Financial Reports (P&L · Balance Sheet · Trial Balance · Cash Flow · Aged AR/AP) · Quotations · Delivery Notes · Credit Notes · Sales Leads · CRM (Pipeline · Activities · Tasks) · **Workshop (Job Cards · Job Config)**

### Currencies

TTD (`TT$`) · USD (`US$`) · GYD (`G$`) — formatted via `fmt(amount, currency)`

### PDF & Exports

PDFs rendered client-side with a custom multi-page renderer. SheetJS lazy-loaded from CDN on first Excel export. Report download menu is a shared fixed component.

---

## Known Issues

No open defects. Known limits, by design or deferred (details in Sessions 59 and 68):

- `user_has_perm()` is not company-scoped; the older D0c policies still use it (D0d helpers are company-scoped).
- An `admin:users` holder can create a user with a fresh email through `create-erp-user` and assign any non-super role in their company; assignments are not capped by the assigner's own atoms.
- Office Admin can rename approved cost items (RLS cannot restrict columns); `employees` PII is readable by all Work Orders/AP readers; commercial job columns are visible to read roles.
- A refused job delete (no delete right) can look successful in the UI (`jcDeleteJob`); other modules share the "denied update looks like success" shape.
- `job_drawings.storage_key` prefix = `company_id` is not enforced yet (Phase B guard).
- The publish refusal for a write-only role cannot be tested live (no such role); it is covered by the throwaway-Postgres suite.
- Advisors that remain: `set_updated_at` mutable `search_path` (minor) and the intended SECURITY DEFINER-helper lints.

## Backlog

Items are grouped by theme and ordered by suggested priority within each group. Tick them off as sessions complete them.

### Sales & CRM

- [x] **CRM module** — Pipeline, Activities, Tasks views under the Sales nav; `type: development` for dev inquiry handling. Built in Session 18.
- [x] **"Convert to Quote" on won deals** — write `quotation_id` back to the opportunity and pre-fill the quote form. Built in Session 28.
- [x] **Client 360 view** — unified client profile (timeline, financials, deals, invoices, quotes, tasks). Built in Session 31. Work Orders excluded pending `contact_id` FK on `jobs`.
- [x] **Email delivery** — send invoices, quotes, and receipts directly from the app via Supabase Edge Function → Resend/SendGrid. Closes the biggest day-to-day manual step. Built in Session 35 (Edge Function `send-document-email`, Resend).
- [ ] **Recurring invoices** — flag an invoice as recurring with a frequency; auto-generate the next one on due date. Useful for retainer/monthly clients.
- [ ] **Overdue reminders** — automated or one-click email reminder for outstanding AR balances. Drives off existing `balance_due` and `due_date` fields.

### Finance

- [x] **Cash Flow Statement** — indirect method; `runCF()` + `getBSBalances()` helper. See Session 17.
- [x] **Purchase Orders** — PO that a bill can be matched against; enables approval-before-spend workflows and 3-way matching. Built in Session 48 (module live; list search/pagination Session 49).
- [ ] **VAT / Tax report** — output tax vs input tax by period; useful for filing. Derived from tax-category accounts already in the CoA.
- [ ] **Spend approval thresholds** — bills/POs above a configurable amount require admin approval before payment is released. Ties into existing role system.
- [ ] **Credit limit management** — configurable credit limit per client; warning or block when a new invoice would exceed it.

### Dashboard & Reporting

- [ ] **Cash position widget** — sum of all bank account balances by currency on the dashboard. Data already in `bank_accounts`.
- [ ] **Receivables / payables aging chart** — visual bar chart version of the aged AR/AP reports shown on the dashboard.
- [x] **Sales pipeline KPIs** — deals by stage, conversion rate, average deal size. Dashboard Zone 3c built in Session 28.

### Usability

- [ ] **Keyboard shortcuts** — `N` new record in current view, `S` save, `/` focus search. High ROI for daily users.
- [ ] **Bulk operations** — multi-select rows in AR/AP to mark as sent, batch-apply a payment, or export selected.
- [ ] **Global search / command palette** — `Ctrl+K` to jump to any client, invoice, or bill by number/name.

### Integration

- [x] **Workshop / Job Cards module** — fully assimilated into the ERP in Session 21; no longer a separate app integration. Schema lives in the ERP Supabase project.
- [ ] **Job → Invoice link** — completed job's costing summary pre-fills a Meridian invoice. Now feasible as a same-project query (no cross-project integration needed).

---

## Next Up

See "Open items" at the top for the live list. Product to-dos not yet scheduled:

- [ ] **Job -> Invoice link** - completed job's costing summary pre-fills a Meridian invoice (Session 21)
- [ ] **Job Cards PDF** - printable job card / work order report for the workshop floor
- [ ] **Work Orders in Client 360** - add `contact_id` FK to `jobs`, then wire into `loadClient360()`
- [ ] **Orphaned storage cleanup** - job deletion cascades DB rows but leaves `job-