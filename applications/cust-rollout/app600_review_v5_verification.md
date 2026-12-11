# Verification of app600_review_v5.md (rechecked 2026-12-10, evening)

This is the second pass. I reread v5, the other Claude session's history ([App 600 AWS bugs and AI improvements], 10 Dec) and app600_review_v4.md, then rechecked every finding I had marked "Partly" or "Not checked". Everything I ran was read-only: repo source (`sql/02` is line-identical to live), live APEXQ_AWS data and metadata, and `@ADG`.

## Timeline (from file and DB timestamps)
| When | What | Who |
|---|---|---|
| 29 Nov 16:46–22:58 EST | Reviews v1–v3; Wave 4 deployed (`sql/11`, edit-log table created 22:56 EST) | Claude, this session |
| 1 Dec | 36-month change recompiled `sql/02`, which never had Wave 4, so **Wave 4 was silently undone** (v4 B1) | Not traced. Root cause: I never synced `sql/02` after Wave 4; I only listed it as housekeeping |
| 3 Dec | TMS auth unification (`xx_tms_security_pkg.authenticate_ebs`); `XXCR_ROLLOUT_PKG` left INVALID (v4 B2) | Not traced |
| 10 Dec 15:24 EST | Review v4 (B1–B7) | Claude, session "App 600 AWS bugs and AI improvements" |
| 10 Dec 18:20 GMT | Wave 4 re-applied (`sql/13`), `sql/02` synced (fixes B1, B2) | Same session |
| 10 Dec 18:50 GMT | B4 role capping deployed (`sql/14`). **This is what introduced H1** | Same session |
| 10 Dec 19:15–20:21 GMT | AI duplicate review: `sql/15`, page 40, then page 80 fix (B7) | Same session |
| 10 Dec 18:30 EST | Review v5 written | Another review session |

## Verdicts (second pass)
- **Confirmed:** true as written.
- **Partly:** the core is true, but part of the claim or its impact is overstated.
- **Wrong:** the claim doesn't hold.

| # | Verdict | Evidence | Caused by |
|---|---|---|---|
| C1 | Confirmed | Upload runs `update` on every row it reads, e.g. `update xxcr_stg_customers` at body line 7139. Triggers stamp on any non-system update. Edit log has 0 rows, so no damage yet | Upload loop (pre-existing) + W1-0 triggers; **my Wave 4 edit log makes it permanent** |
| C2.1 | Confirmed | stg 4622 (KOMATSU 141743) paired with 4857 at 88%; identical 4855 (7896455) not paired. Same for 4656 TEREX GLOBAL GMBH | Pre-existing |
| C2.2 | Confirmed | `not exists` keyed on `stg_row_id` only | Pre-existing |
| C2.3 | Confirmed | Only one `REUSE_EXISTING` branch (ADDRESS_SITE), no else. Overwrites `src_addr_hash`. No `sync_deltas` | Pre-existing |
| C3 | Confirmed (numbers exact) | Live `@ADG`: 258 active rows over 7 codes, exactly as v5 (DELIVER_TO 147/10 OUs, DRAWEE 51, INV 38, SELF_SERVICE_USER 10, ACK 7, BOL 3, LATE_CHARGE 2). 46 of them are in OUs 14474/30210. In-scope customers of project 1 have 2 active DELIVER_TO uses, but on sites not staged, so current extracts don't hit them. Any scope change that stages those sites will crash | Pre-existing |
| H1 | Confirmed | `save_user` caps FINANCE_APPROVER(3) down to DATA_STEWARD(2), which gives edit rights. `save_project_access` allows DS(2) under a global FA(3) | **Claude, today** (B4 fix, `sql/14`) |
| H2.1 | Confirmed | Page 10 site-use IG has only `TGT_GL_REC_CONCAT` of the four columns | Pre-existing |
| H2.2 | Confirmed | `TGT_GL_FREIGHT_CONCAT`: 0 references in pages 10 and 15, not a `validate_site_use_row` parameter, not in the workbook code; but VAL-306 checks it (line 5409) | Pre-existing |
| H2.3 | Confirmed | VAL-302 checks only `TGT_GL_REC_CONCAT` | Pre-existing |
| H2.4 | Confirmed (harmless today) | Extract `remap_gl_bsv(..., l_proj.tgt_bsv)` without segment position | Pre-existing |
| H3.1 | Confirmed | Export writes `'Y'` for `[AUTO-EXCLUDED:...]` children, so the upload logs N→Y and the cascade then logs Y→N | Pre-existing |
| H3.2 | Confirmed | `load_lov_col` has no `org_id` filter; dropdown fixed at `$K$2:$K$200`; TAX_CODE has 1,569 rows | Pre-existing (Wave 3 OU fix missed the workbook) |
| H4 | **Confirmed** (my first pass called it overstated; that was wrong) | All 13 unindexed FKs live. While the extract's parent DELETE runs, the child-table lock does block other projects' DML on that table, as v5 says. Only the severity (High vs Medium) is a judgement call | Pre-existing |
| H5.1 | Partly | Re-extract doesn't clear AI suggestions (true), but `apply_suggestions` joins live OPEN duplicates, and `start_review_jobs` deletes orphans on the next run. Display-only | Claude, today |
| H5.2 | Partly | `apply-dup-resolutions` runs on the AI buttons (true). It re-scans/validates only when a resolution is pending (`resolved_at is null`); there are 0 pending now. It also applies any grid edits submitted with the same click | Pre-existing condition + Claude's AI buttons today |
| H5.3 | Confirmed | `SUGGESTION_ID` has no `primaryKey: true` | Claude, today |
| H5.4 | Confirmed | No `sync_deltas` in `apply_suggestions`. Same gap in `resolve_duplicate` and the normal page 40 path | Pre-existing, inherited |
| H5.5 | Confirmed | `p_run_as` creates a session with no role check; `dbms_lob.substr(...,32000)` into `varchar2(32767)`; MACHINES/AFTERMARKET test on the concatenated names; `commit` + `create_job` inside page processing | Claude, today |
| H6.1 | Confirmed | VAL-304 receipt method files under CUSTOMER/SITE_USE (`nvl(pmt.stg_site_use_id, pmt.stg_cust_id)`, line 4842); the edit log records PAYMENT_INSTR | **Me**: the gap was pre-existing, but my edit-log design didn't close it |
| H6.2 | Confirmed | VAL-305 `and pa.stg_site_use_id is not null` | Pre-existing |
| M1 | Confirmed | No limits or validation on the 3 BSV items or the 2 regex items; `refresh_ebs_ref_lovs` runs before the guard | Pre-existing |
| M2 | Confirmed | Page 80 audit reads only `XXCR_ACCESS_AUDIT`; last `LOGIN_OK` 2026-12-03 15:02. Line 1705 can set ROLLOUT_ADMIN, which isn't in the 3-value LOV | Dec 3 auth change |
| M3 | Confirmed | `ACK_YN` editable on ERROR/INFO rows (3,978 INFO). Process sets `g_print_success_message` and also has a static message | Pre-existing |
| M4 | Confirmed | Download: no auth scheme, no null-project guard. Upload: no file-required validation, stale "4 entities" text. No validations for `acct-relates-ig` / `payment-instr-ig`. `multi_curr_summary` only set in enrich (line 3050) | Pre-existing |
| M5 | Confirmed | `EXACT_NORMALIZED_ADDRESS` scored with Jaro-Winkler | Pre-existing |
| M6 | Confirmed | Page 90 counts have no `project_id` filter. Tab 7 still describes `XXCR_SECURITY_PKG.AUTHENTICATE`, `XXCR_SEC_CONFIG`, erpdev4tex. 0 mentions of VAL-304/306/307/404 | Pre-existing + Dec 3 auth change |
| L1 | Partly wrong | HANDOFF says Target BSV NULL (stale, live is 311). But HANDOFF does list `sql/15` / `XXCR_AI_PKG` in its file table (HANDOFF mtime 15:24 EST, before v5) | — |
| L2 | Confirmed | Static banners; `l_cnt` discarded | Pre-existing |
| L3 | Confirmed | No object or page uses `XXCR_SEC_CONFIG` | Dec 3 auth change |

## Bottom line
- **v5 is right.** Of its 30-odd claims:
  - one sub-claim is wrong (L1, that HANDOFF omits the AI package);
  - two are milder than written (H5.1, H5.2);
  - H4 is accurate, and only its severity is debatable.
- **My first pass was wrong on H4, and too lenient on C3** (I called it latent without checking the numbers or the current OUs).
- **Claude's part.** Today's findings:
  - C1 and H6.1 (my Wave 4, 29 Nov);
  - H1 and H5 (Claude's session today).

  Also, Wave 4 was lost on 1 Dec because I didn't sync `sql/02` (v4 B1). It was re-applied today.
- **Everything else** was already in the app and was missed by my reviews v1–v3.
