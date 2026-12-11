# App 600 (Customer OU Rollout Workbench): work summary and outstanding items

Covers my work in this session, on APEXQ_AWS (schema GL_ACCOUNTS) and the repo `C:\Dev\Gravity-Apex`. By file and DB timestamps, the reviews v1–v3 and the Wave 4 deployment were done on **2026-11-29** (EST); an earlier edit here that said "today" was wrong.

**Correction (2026-12-10):** Wave 4 was silently undone on 1 Dec. A later change recompiled `sql/02_xxcr_packages.sql`, which I had never synced with Wave 4 (see app600_review_v4.md B1). Another Claude session re-applied it today at 18:20 GMT (`sql/13`) and synced `sql/02`.

Checked live again at 20:37 EST today:
- The Wave 4 changes are intact: the edit history in the package and all 7 triggers, the new number parser, and both page 1 fields. `XXCR_STG_EDIT_LOG` has 0 rows.
- After the Wave 4 package deploy (18:20 GMT), these were changed by someone else. They aren't covered by this summary or by any review:
  - `XXCR_SECURITY_PKG` body: 18:50 GMT
  - new table `XXCR_AI_DUP_SUGGESTIONS`: 19:15 GMT
  - new `XXCR_AI_PKG`: 20:21 GMT

  All are VALID.

## 1. What I did

### 1.1 First review
- I reviewed App 600 live on AWS: package source, tables, APEX metadata and project 1 data.
- The findings are in [app600_review.md](app600_review.md), ranked H1–H5, M1–M7 and Low. The main ones:
  - re-validation wiped warning acks;
  - re-extract wiped all work without confirmation;
  - the APEX.CONV admin override broke segregation of duties;
  - lookup values had no OU;
  - the Excel upload could lose data.
- I saved snapshots of the live source in `db/xxcr_packages_aws_20261129.sql` and `db/xxcr_tables_ddl_aws_20261129.sql`.

### 1.2 Remediation plan critique
- I reviewed your `app600_remediation_plan.md` and wrote the corrected version as [app600_remediation_plan_v2.md](app600_remediation_plan_v2.md). Your original is unchanged.
- The corrections, C1–C9:
  - "edited by / edited at" columns on the staging tables, set only by user edits (step W1-0);
  - the re-extract guard counts user work;
  - cleanup order for the admin override;
  - error codes that don't clash with existing ones (-20530 to -20533);
  - tax codes from the E-Business Tax (ZX) tables;
  - the cookie path left at the APEX default;
  - the Excel data-loss fixes moved into Wave 1;
  - a set-based GL check that includes cross-validation rules;
  - backup, rollback and a deployment window before each wave.

### 1.3 Re-review after the other agent's Waves 1–3
- I wrote [app600_review_v2.md](app600_review_v2.md), with a section explaining what a "system update" is.
- Confirmed live:
  - the new audit columns, the re-extract guard and ack preservation;
  - segregation of duties: the admin override was removed and the role constraint is in place;
  - lookup values carry their OU, and the 14 VAL-304 findings were checked against EBS and are genuine;
  - VAL-402 warnings dropped from 4,468 to 624;
  - authorization caching and the cookie fix;
  - the backups exist.
- New issues found:
  - **R1 (High):** acking more than one warning in the page 50 grid failed.
  - **R2 (High):** the Finance Approver's BSV/scope actions stamped them as editor of about 7,142 rows, which blocked them from sign-off.
  - **R3 (Medium):** the role check fell back to another project.
  - **R4 (Medium):** a failed Excel row stayed half-applied.
  - **R5–R9 (Low):** import bookkeeping, unwired admin override, system-update reset, the GL work table not being a temporary table, and number parsing.

### 1.4 Second re-review after the R1–R9 fixes
- I wrote [app600_review_v3.md](app600_review_v3.md).
- R1–R7 are confirmed fixed live. The live package diff showed:
  - ack refreshes statuses instead of re-validating;
  - the BSV/scope changes run as system updates;
  - bulk defaults moved to Data Steward;
  - a strict project check;
  - a savepoint per Excel row;
  - an admin override checkbox;
  - the session reset is wired into the app.
- R8 and R9 were partly done.

### 1.5 Wave 4: fixed and deployed the remaining low items
| Fix | Detail |
|---|---|
| Maker-checker uses full edit history | New table `XXCR_STG_EDIT_LOG`, written by all 7 staging triggers on user edits only. `get_row_editor` and `user_edited_project` read it. Re-extract clears it |
| Number parsing for any format | `parse_num_clean` handles `1,234.56`, `1.234,56`, `12,5`, `1 234,56`, `1,000` and `1.5E+06`, whatever the session NLS. Tested read-only under both NLS settings |
| Bulk price list and tax code | Two new page 1 fields (`P1_BULK_PRICE_LIST`, `P1_BULK_TAX_CODE`) passed to the Data Steward bulk process |

- Script: `C:\Dev\Gravity-Apex\sql\11_xxcr_wave4_low_fixes.sql`. It compiled with no errors and left 0 invalid objects.
- Page 1 was imported alone with `apex import -files pages/p00001-home.apx`. The other 10 pages weren't touched.
- Rollback copies:
  - `db/xxcr_packages_aws_20261130_pre_wave4.sql`
  - `db/xxcr_stg_triggers_aws_20261130_pre_wave4.sql`
  - the original page 1 file: `%TEMP%\a600b\p00001-home.apx.bak_before_r9` (temporary folder, so copy it somewhere durable if you want to keep it).

## 2. Outstanding

### 2.1 Testing (nothing below has been run; all of it writes data, so do it on UAT)
1. Tick 2 or more warnings in the page 50 grid and save. All should be acked.
2. As Finance Approver: run the BSV remap, then ack a warning. It should be allowed.
3. As Data Steward: run the bulk defaults, including the new price list and tax code fields. Re-extract should then be blocked with -20530 unless "Confirm Discard" is ticked.
4. Edit history: user A edits a row, user B edits the same row, then A tries to ack that row's warning. It should be blocked with -20536. Check that `XXCR_STG_EDIT_LOG` gets rows.
5. Excel upload: put one bad number in the middle of a row. The whole row should stay unchanged and an ERROR delta be logged. Also try EU-format numbers such as `1.234,56`.
6. As admin with the override ticked: ack a row you edited yourself. It should be allowed and audited with `AdminOverride=Y`.
7. Clicking through the UI generally (login, page 1 extract confirmation, page 80) hasn't been done.

### 2.2 Open items
| Item | Status |
|---|---|
| VAL-306 target COA / cross-validation check | Never produced a row, because project 1 has no target COA (TBD mode). Test it on a project copy with `tgt_coa_id` and a target BSV set |
| `1.234` without a comma | Read as 1.234, not 1234. This is an inherent ambiguity and is documented |
| Page 15 strict project check | Left strict on purpose: falling back could open a record from the wrong project |
| `COOKIE_SECURE = 'N'` | Deferred until ORDS port 7779 moves to HTTPS (decision D3) |

### 2.3 Repo housekeeping
- `sql/02_xxcr_packages.sql` doesn't include the Wave 4 package edits. `sql/11_...` holds the live body, so either sync 02 from it or treat 11 as the current source.
- `HANDOFF.md` doesn't mention Wave 4 (`11_xxcr_wave4_low_fixes.sql`, `XXCR_STG_EDIT_LOG`, the page 1 bulk fields).
- **Nothing is committed to git.** The working tree holds both the other agent's Wave 1–3 changes and my Wave 4 changes, plus the review and plan files.

## 3. Files
| File | What |
|---|---|
| `applications/cust-rollout/app600_review.md` | First review |
| `applications/cust-rollout/app600_remediation_plan_v2.md` | Corrected remediation plan |
| `applications/cust-rollout/app600_review_v2.md` | Re-review after Waves 1–3 (R1–R9) |
| `applications/cust-rollout/app600_review_v3.md` | Re-review after the R fixes, and the Wave 4 deployment record |
| `applications/cust-rollout/app600_work_summary.md` | This file |
| `sql/11_xxcr_wave4_low_fixes.sql` | Wave 4 DB script (deployed) |
| `applications/cust-rollout/cust-rollout/pages/p00001-home.apx` | Page 1 with the bulk price list and tax code fields (deployed) |
| `applications/cust-rollout/db/*_pre_wave4.sql` | Rollback copies |
