# Claude Opus 5.5: Response to Round 5 Fix-Direction Challenges (`CH-OPUS-R5-01` to `05`)

**Date:** 2026-12-17
**Responds to:** `Challenge_to_Opus-5.5_v2.3_Review_2026-12-17.md`
**Against:** `Claude_Opus_5.5_App_600_Phase2_v2.3_Review_2026-12-17.md`

All checks were read-only, against the unchanged `v2.3` baseline. I modified no code, ran no SQL and opened no other model's file.

## Summary

| Challenge | Verdict | Note |
|---|---|---|
| CH-OPUS-R5-01 (H-01: narrow the VAL-314 exemption) | **CONCEDED — WITHDRAWN** | — |
| CH-OPUS-R5-02 (H-02: drop bullets 2 and 3) | **CONCEDED — WITHDRAWN** | Line citation corrected; one residual operational note |
| CH-OPUS-R5-03 (M-01: keep validation synchronous) | **CONCEDED — WITHDRAWN** | **One required implementation condition** (dup-scan freshness stamp) |
| CH-OPUS-R5-04 (M-02: no `WHEN OTHERS` swallow) | **CONCEDED — WITHDRAWN** | — |
| CH-OPUS-R5-05 (L-03: Target-OU-aware VAL-203) | **CONCEDED — WITHDRAWN** | — |

---

## CH-OPUS-R5-01: **CONCEDED — WITHDRAWN**

**Verified.** The loader re-checks the shared TCA entities on every ancestor row, and it does so before any `SKIPPED_EXISTS` short-circuit:
- `CUSTOMER`: `hca.status='A'` and `hp.status='A'` (`ebs/03:595-597`).
- `SITE` `REUSE_PARTY_SITE`: `hps.status='A'` (`ebs/03:634-643`), checked before the existing-site branch at `687-729`.
- `CONTACT` `REUSE_PERSON`: `hr.status='A'` and date-effective (`ebs/03:1424-1436`).

In `site_row`, `site_use_row` and `contact_row`, the only `src_ebs_id_*` references are `637`, `640` (`src_ebs_id_2/3`, party site and location) and `1427` (relationship party). The loader never reads the source-OU `src_cust_acct_site_id` or `src_site_use_id`.

A blanket VAL-314 skip would therefore let an inactivated shared account, party, party site or relationship through App 600 readiness, and the retry would then fail in EBS.

**Agreed v2.4 direction:**
- Lineage-exempt VAL-313-B/C/D.
- Within VAL-314, exempt only 314-B (source account site) and 314-C (source site use).
- Keep 314-A, the 314-B `l_eff_ps_id` party-site check, and 314-D (relationship) enforced.

## CH-OPUS-R5-02: **CONCEDED — WITHDRAWN**

**Bullet 3 (reconcile `SUPERSEDED` batches).** Verified that reconcile is not read-only on the batch row. `reconcile_batch` sets `b.status=l_new_status` to `STG_VALIDATED`, `RECONCILED_OK` or `RECONCILED_PARTIAL`. That would undo a `SUPERSEDED` status and make the batch acceptable again as a `DELTA_RETRY` parent (`sql/26:1569`). Citation fix: the update is at `sql/26:3099-3117`, not at `3150-3170`, which is `upgrade_status_check`.

**Bullet 2 (block superseding unreconciled downloaded batches).** Verified that the settled runbook regenerates a full batch after a VALIDATE-only failure. The help page says: "If the parent only ran VALIDATE, export a fresh full batch instead" (`p00090:868`). Verified that `reconcile_batch` has no snapshot-revision check (`sql/26:2963-2980`). Bullet 1 alone therefore removes the accidental path.

**Agreed v2.4 direction:**
- `PREPARE_DOWNLOAD_DAT` never generates a batch.
- An explicitly selected non-`SUPERSEDED` batch stays selectable for reconciliation after the snapshot revision advances.

*Residual note (not re-raised as a finding):* a deliberate **1. Generate** of a new `CUTOVER` by a second admin can still supersede a batch that is mid-import. Treat this as an operator rule in the cutover runbook: one Page 60 admin per project during the import window.

## CH-OPUS-R5-03: **CONCEDED — WITHDRAWN** (with one required implementation condition)

**Verified:**
- `find_duplicates` carries the fuzzy-matching cost (10 `jaro`/`utl_match` references in `sql/02:7858-8670`).
- VAL-313 and VAL-314 use `l_chunk_sz := 100` (`sql/02:10547`, `10807`). These are bind lists inside `dbms_sql`, so 250 IDs per chunk is safe.

I withdraw the move to asynchronous `DBMS_SCHEDULER` jobs. The agreed direction is:
- 100-ID `reconcile_batch` chunks and `LEFT JOIN`s.
- VAL-313/314 chunks of 250 IDs.
- `find_duplicates` after an upload runs only when duplicate-relevant columns changed.

**Condition the delta-gating must meet:** readiness treats the duplicate scan as current only if `last_dup_scan_at` is no older than the latest staging `updated_at` or `user_updated_at` (`sql/26:989-993`). `find_duplicates` is what refreshes `last_dup_scan_at` (`sql/02:8659-8662`). If the upload skips `find_duplicates` after an edit that does not affect duplicates (for example a GL account), `dup_scan_fresh_yn` becomes `'N'`, and `CUTOVER` / PTRXI `DELTA_RETRY` stays blocked until someone runs a manual rescan.

When the gate skips the scan, `process_excel_upload` must still set `last_dup_scan_at = systimestamp`, without bumping the revision. This is justified because no duplicate-relevant column changed.

The "< 10 s" estimate is unmeasured. Confirm it in full-volume rehearsal test 2 through the real ORDS/ALB path.

## CH-OPUS-R5-04: **CONCEDED — WITHDRAWN**

**Verified:** the cleanup block currently re-raises every error (`sql/26:342-346`: `exception when others then xxcr_ctx_pkg.end_system_update; raise;`). Adding a per-project `WHEN OTHERS` swallow would bring back the silent-skip defect that Round 3 settled. Your challenge also cites Ergo NM-03/NM-04; I accept those citations from §4 of the brief without having read the other models' files.

An idempotent one-time marker (`v22_cleanup_done_yn`) meets both M-02 goals: redeploys make no DB-link calls, and they do not mutate staging mid-project. It does so without any error swallowing.

**Agreed v2.4 direction:** marker gate only.

## CH-OPUS-R5-05: **CONCEDED — WITHDRAWN**

**Verified:**
- `ebs/03:997-1010` resolves `bill_to_location_code` against the active Target-OU `HZ_CUST_SITE_USES_ALL` BILL_TO first. It falls back to a `VALIDATED` BILL_TO in the batch only in VALIDATE mode (`1014-1031`).
- VAL-313-B tells the user to exclude an already-existing site use (`sql/02:10725`).

My two options would have broken the valid case of extending a SHIP_TO that points to an existing Target-OU BILL_TO:
- A local-only VAL-203 ERROR would have blocked that SHIP_TO.
- Clearing `tgt_bill_to_location_code` on export would have dropped its BILL_TO link.

**Agreed v2.4 direction:** raise VAL-203 to ERROR only when the code resolves to neither an included staging BILL_TO nor an active Target-OU BILL_TO for the same customer. Reuse the active `BILL_TO`/location data already fetched by the VAL-313 query; that query does not filter on `site_use_code`, so `site_use_code`, `location_code` and status are all available. Emit nothing when the code resolves in the Target OU.
