# Technical Challenge to Claude Opus 5.5 — App 600 Phase 2 `v2.3` Review (Round 5)

**Date:** 2026-12-17  
**Target Review:** [Claude_Opus_5.5_App_600_Phase2_v2.3_Review_2026-12-17.md](Claude_Opus_5.5_App_600_Phase2_v2.3_Review_2026-12-17.md) (`212` lines)  
**Verification Basis:** Direct source audit of the exact `v2.3` `35`-file baseline (`ebs/03`, `sql/02`, `sql/26`, `p00050`, `p00060`, `p00090` — all `35/35` SHA-256 digests unchanged), settled Round 2–3 challenge ledger (§4 of [Model_Review_Brief_v2.3_2026-12-17.md](Model_Review_Brief_v2.3_2026-12-17.md)), and owner-locked decisions `D-01`–`D-06`.

---

## 0. Ready-to-Paste Rebuttal / Concession Prompt for Claude Opus 5.5

```markdown
Read `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Challenge_to_Opus-5.5_v2.3_Review_2026-12-17.md` in full and respond strictly to the 5 targeted fix-direction challenges (`CH-OPUS-R5-01` through `CH-OPUS-R5-05`) against your Round 5 review (`Claude_Opus_5.5_App_600_Phase2_v2.3_Review_2026-12-17.md`).

Note: All 10 of your underlying issue observations (`H-01` `VAL-313` post-cutover `DELTA_RETRY` deadlock, `H-02` `PREPARE_DOWNLOAD_DAT` implicit regeneration, `M-01` 16-ID -> 100-ID `reconcile_batch` chunking + `SITE_USE` joins, `M-02` one-time `v2.2` cleanup gating so redeploys do not depend on every DB link, `M-03` resetting stranded `HEADER = 'VALIDATING'` to `'ERROR'` in `ebs/03` `main` `when others` + surfacing `'VALIDATING'` on Page 60, `L-01` Tab 1 `ACTION_CODE = 'SKIP'` with `Include = 'Y'` guard, `L-02` `lengthb(tgt_tax_reference) > 50` check, `L-03` Target-OU-aware `VAL-203` `ERROR`, `L-04` `raw_phone_number` `NEW_PERSON` phone matching, and `L-05` Page 90 Help alignment) are ACCEPTED for `v2.4`. These 5 challenges strictly refine specific proposed fix directions that would otherwise cause runtime regressions or violate settled Round 3 rules.

Rules:
1. Verify each challenge (`CH-OPUS-R5-01` through `CH-OPUS-R5-05`) read-only against `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\`, `C:\Dev\Gravity-Apex\sql\`, and Oracle EBS/APEX rules.
2. Read-only only: if you run database queries, use `SELECT` only — NEVER run DDL, DML, package compilation, concurrent jobs, or `apex import`, NEVER modify code files, and do NOT read any other model's review or challenge files.
3. For EVERY challenge (`CH-OPUS-R5-01` through `CH-OPUS-R5-05`), give an explicit verdict:
   - **`CONCEDED — WITHDRAWN`** (confirming alignment on the agreed `v2.4` fix direction so the challenged prescription will not be re-raised), OR
   - **`REBUTTED — WITH PROOF`** (citing exact verbatim source lines or live `SELECT` output disproving the challenge).
4. Save your concise response to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Opus-5.5_v2.3_Challenge_Response_2026-12-17.md`.
```

---

## 1. Confirmed Valid Catches Accepted for `v2.4`

Credit where due: Opus 5.5 delivered a crisp, high-signal Round 5 review — programmatically verifying all `35/35` SHA-256 digests, line counts, byte sizes, and dual-tree parity, running five targeted live SQLcl checks (`Q1`–`Q5`: confirming zero `ORA-16000` on `@adg` reconcile CTEs, zero SQL\*Loader byte-width rejects across all 7 `XXCR_STG_*` tables, UTC clock parity across `APEXQ_AWS`/`TTRXI`/`PTRXI`, and `0.18–0.66 s` per 16-ID `SITE_USE` chunk over `@adg`), and flagging genuine operational gaps that complement the `v2.4` plan.

We **accept all 10 underlying diagnoses** for `v2.4`:

- **`H-01` [High — Accepted]:** `VAL-313` (`sql/02:10696-10766`) flags a project's own committed Target-OU `SITE`/`SITE_USE` rows as `ERROR` after post-cutover Excel edits, deadlocking `PTRXI` `DELTA_RETRY` (`sql/26:1024, 1600, 1695`). We will exempt Target-OU `SITE` (`cust_acct_site_id`) and `SITE_USE` (`site_use_id`) rows already `VERIFIED_IN_EBS` in a non-`SUPERSEDED` batch of the same `(project_id, target_ebs_env, tgt_org_id)`, plus Source-OU-only `src_cust_acct_site_id`/`src_site_use_id` in `VAL-314` (see `CH-OPUS-R5-01`).
- **`H-02` Bullet 1 [High — Accepted]:** `PREPARE_DOWNLOAD_DAT` (`p00060:1457-1509`) must **never** call `generate_export_batch`. Button 2 (`2. Download .dat File`) will strictly validate and download the selected batch (raising `ORA-20608`/`ORA-20618` when missing/stale/superseded), and Page 60 will preserve an explicitly selected non-`SUPERSEDED` batch in `P60_BATCH_ID` for reconciliation even if `snapshot_revision` advanced (see `CH-OPUS-R5-02`).
- **`M-01` Half 2 [Medium — Accepted]:** Raise `reconcile_batch` `c_chunk_size` from `16` to `100` (`sql/26:2715`) and replace the 7 correlated scalar subqueries per `SITE_USE` (`sql/26:2805-2812`) with `LEFT JOIN`s — cutting remote round-trips by `6.25x` (see `CH-OPUS-R5-03`).
- **`M-02` Bullet 1 [Medium — Accepted]:** Gate the one-time `v2.1 -> v2.2` legacy cleanup block (`sql/26:233-347`) with an idempotent migration marker so future `sql/26` redeploys execute `0` remote DB-link calls and never mutate post-extract projects (see `CH-OPUS-R5-04`).
- **`M-03` [Medium — Accepted]:** In `ebs/03:2288-2298` (`main`'s `when others` handler), when `l_locked` is true and `l_ctx.run_mode = 'VALIDATE'`, after `rollback;` update `HEADER` from `'VALIDATING'` -> `'ERROR'` with `error_message = substrb(l_error, 1, 2000)` and `commit;` before releasing `l_lock_id`, and surface `'VALIDATING'` in Page 60's status/run-card output.
- **`L-01` [Low — Accepted]:** On Tab 1 (`sql/02:13581-13615`), when `r_cur.include_yn = 'Y'` and `l_eff_inc = 'Y'` while the user types `ACTION = 'SKIP'`, log an explicit `ERROR` delta (*"To exclude a customer, set Include (Y/N) = N; Action is derived from Include."*) without breaking `N -> Y` re-inclusion.
- **`L-02` [Low — Accepted]:** Add a `lengthb(tgt_tax_reference) > 50` check in `validate_site_use_row` and `validate_project` (`sql/02`) to match `HZ_CUST_SITE_USES_ALL.TAX_REFERENCE` (`50 BYTE`) and `ebs/03:902-904`.
- **`L-03` [Low — Accepted with Target-OU-aware fix]:** Upgrade `VAL-203` (`sql/02:9648-9673`) to raise `ERROR` when `tgt_bill_to_location_code` resolves **neither** in included staging **nor** in Target-OU `HZ_CUST_SITE_USES_ALL` (see `CH-OPUS-R5-05`).
- **`L-04` [Low — Accepted]:** Compare both `hcp.phone_number` and `hcp.raw_phone_number` (instead of `nvl(hcp.phone_number, hcp.raw_phone_number)`) in `ebs/03:1516, 1537, 1555` for `NEW_PERSON` phone/mobile/fax re-matching when `lengthb > 40`.
- **`L-05` [Low — Accepted]:** Refresh `p00090-about.apx` to `v2.4` (6-step heading, non-empty Target-OU confirmation switch / `ORA-20609`, `1,000`-customer sync/background dup scan threshold, and stale-revision vs `SUPERSEDED` wording). Also noted the `sql/02` CRLF->LF git-commit hash reminder in §1.1.

---

## 2. Five Surgical Fix-Direction Challenges (`CH-OPUS-R5-01` through `CH-OPUS-R5-05`)

While all 10 underlying observations are valid, **five specific fix prescriptions** in Opus 5.5's report would introduce subtle runtime failures or violate settled Round 3 rules if applied verbatim:

### `CH-OPUS-R5-01` — CHALLENGE `H-01` Blanket `VAL-314` Exemption (`Opus:94, 98`): Exempt Only Source-OU `src_cust_acct_site_id` / `src_site_use_id`, Never Shared `CUSTOMER`/`PARTY`/`PARTY_SITE`/`RELATIONSHIP`

- **Opus 5.5's Challenged Prescription (`Opus:94, 98`):**
  > *"VAL-314 makes it worse: a source-OU site use or party site that the business end-dates after go-live (normal in an OU migration) also becomes a VAL-314 ERROR... **Lean fix:** make VAL-313-B/C/D and VAL-314 lineage-aware. In `validate_project`, collect the `stg_row_id`s that are `VERIFIED_IN_EBS` ... and **skip those IDs in the 313/314 loops**."*
- **Hard Source Proof (`sql/26:1613-1688` & `ebs/03:490-510, 616-628, 696-724, 1424-1436`):**
  1. Every `DELTA_RETRY` `.dat` file re-exports the failed child's required ancestor `CUSTOMER`, `SITE`, and `SITE_USE` rows (`sql/26:1613-1688`) so `ebs/03` can bind parent IDs via `SKIPPED_EXISTS` before creating the retried child.
  2. Inside `ebs/03`, shared TCA active-status checks execute **BEFORE** the `SKIPPED_EXISTS` branches:
     - Pass 1 (`CUSTOMER`): hard-requires active `HZ_CUST_ACCOUNTS.status = 'A'` and `HZ_PARTIES.status = 'A'`.
     - Pass 2 (`SITE` `REUSE_PARTY_SITE`, `ebs/03:616-628`, executing **before** `SKIPPED_EXISTS` at `696-724`): hard-fails with `ORA-20001: The source party site is missing, inactive...` if `HZ_PARTY_SITES.status <> 'A'`.
     - Pass 5 (`CONTACT` `REUSE_PERSON`, `ebs/03:1424-1436`): hard-fails if `HZ_RELATIONSHIPS.status <> 'A'` or expired.
  3. By contrast, `ebs/03` **never** queries the legacy Source-OU `src_cust_acct_site_id` (`314-B`) or Source-OU `src_site_use_id` (`314-C`).
  4. Therefore, blindly skipping all of `VAL-314` (`314-A/B/C/D`) for `VERIFIED_IN_EBS` ancestors would allow an inactivated shared `HZ_PARTY_SITES` or `HZ_CUST_ACCOUNTS` to pass App 600 readiness and **crash in EBS `DELTA_RETRY`**!
- **Proposed `v2.4` Resolution:** Exempt `VERIFIED_IN_EBS` rows in `VAL-313` (`313-B/C/D`) and exempt **only Source-OU `src_cust_acct_site_id` (`314-B`) and Source-OU `src_site_use_id` (`314-C`)** in `VAL-314`, while keeping shared `HZ_CUST_ACCOUNTS`/`HZ_PARTIES` (`314-A`), `HZ_PARTY_SITES` (`314-B` `l_eff_ps_id`), and `HZ_RELATIONSHIPS` (`314-D`) active checks enforced.

---

### `CH-OPUS-R5-02` — CHALLENGE `H-02` Bullets 2 & 3 (`Opus:111-112`): Never Allow `reconcile_batch` on `SUPERSEDED` Batches, and Do Not Block Fresh `CUTOVER` Generation After `VALIDATE`-Only Failure

- **Opus 5.5's Challenged Prescriptions (`Opus:111-112`):**
  > *"- In `generate_export_batch('CUTOVER')`, refuse (new ORA-206xx) to supersede a `CUTOVER`/`DELTA_RETRY` that has a `DOWNLOAD_CUTOVER_DAT` audit row and is not `RECONCILED_OK`, unless the caller passes an explicit admin override.*  
  > *- Optionally allow `reconcile_batch` on `SUPERSEDED` batches. It is read-only evidence and should never be blocked."*
- **Hard Source Proof (`sql/26:1569, 2975-2977, 3150-3170` & `ebs/README_EBS_CUTOVER_DEPLOY.md`):**
  1. **Bullet 3 (`reconcile_batch` on `SUPERSEDED`) is NOT read-only and breaks supersession security:** At `sql/26:3150-3170`, `reconcile_batch` executes `UPDATE xxcr_export_batches SET status = l_final_status ...` (`'RECONCILED_OK'` or `'RECONCILED_PARTIAL'`). Allowing `reconcile_batch` on a `SUPERSEDED` batch would **overwrite `status = 'SUPERSEDED'` back to `'RECONCILED_PARTIAL'`**, resurrecting a retired/remapped batch so `DELTA_RETRY` (`sql/26:1569`, `if l_parent.status = 'SUPERSEDED'`) accepts it as an active `CUTOVER` ancestor — directly violating settled Round 2/3 supersession security (`GPT-6 H1`, `Kimi High 5, 7`, `Ergo NH-03`).
  2. **Bullet 2 conflicts with the normal `VALIDATE`-only failure workflow:** Under the settled runbook (`ebs/README_EBS_CUTOVER_DEPLOY.md` & Round 3 `Opus N-2/N-3`), when an EBS `VALIDATE`-only run fails (or an Admin discovers a data adjustment right after downloading and before `IMPORT`), the standard workflow is to fix Excel and click **1. Generate Export Batch (.dat)** to mint a fresh `CUTOVER` batch (superseding the unimported batch). Blocking `generate_export_batch('CUTOVER')` whenever a prior batch has a `DOWNLOAD_CUTOVER_DAT` row and is not `RECONCILED_OK` would block that normal recovery path and force yet another override toggle on Page 60.
  3. **Why Bullet 1 alone solves `H-02` cleanly:** Once `PREPARE_DOWNLOAD_DAT` (`p00060:1457-1509`) **never calls `generate_export_batch`**, and Page 60 preserves an explicitly selected non-`SUPERSEDED` batch in `P60_BATCH_ID` for reconciliation even after `snapshot_revision` advances (`reconcile_batch` already permits older `snapshot_revision`s on non-`SUPERSEDED` batches!), clicking Download can **never** accidentally generate or supersede an in-flight `CUTOVER` batch.
- **Proposed `v2.4` Resolution:** Implement Bullet 1 (`PREPARE_DOWNLOAD_DAT` never generates) + keep explicitly selected non-`SUPERSEDED` batches selectable for reconciliation; withdraw Bullets 2 and 3.

---

### `CH-OPUS-R5-03` — CHALLENGE `M-01` Half 1 (`Opus:128`): Keep `validate_project` Synchronous With `250`-ID Chunks + Delta-Gated `find_duplicates` (Adopt `100`-ID `reconcile_batch` Chunks)

- **Opus 5.5's Challenged Prescription (`Opus:128`):**
  > *"Reuse the `start_or_run_dup_scan` background pattern for REVALIDATE and for the post-upload validation when the customer count exceeds 1,000."*
- **Technical & UX Proof (`sql/02:8000-8063, 10547, 10807, 13592-13595, 14627-14628` & `D-01`):**
  1. The `> 1,000`-customer slowdown on Page 40 was caused by quadratic Jaro-Winkler fuzzy matching in `find_duplicates`, **not** `validate_project`. `validate_project` executes indexed PK/FK chunk lookups (`50` distinct GL strings per chunk + `VAL-313`/`VAL-314`).
  2. Under **`D-01`**, Customer Party Name, Account Name, Account Number (`1_Customers`), and `REUSE_PERSON` Contact attributes (`4_Contacts`) are **read-only on Master Excel upload**. Gating `find_duplicates(p_project_id)` in `process_excel_upload` (`sql/02:14627`) so it runs **only** when `XXCR_XLS_DELTAS` for `l_import_id` actually modified a duplicate-relevant column (`INCLUDE_YN`, `CASCADE_%`, Tab 2 address fields, or `NEW_PERSON` identity fields) eliminates ~95% of post-upload scans (all GL, terms, credit-limit, relationship, payment, and note edits become instant!).
  3. Raising `VAL-313` and `VAL-314` `l_chunk_sz` from `100` -> `250` (`sql/02:10547, 10807`, well below Oracle's 1,000-item `IN`-list ceiling) cuts remote validation round-trips by `2.5x` (~20–40 round-trips at 5,000 customers = `< 10` seconds), keeping Page 10 uploads and Page 50 `REVALIDATE` fast and synchronous without introducing polling/pending state machines across two additional pages.
- **Proposed `v2.4` Resolution:** Adopt `M-01` Half 2 (`100`-ID `reconcile_batch` chunks + `LEFT JOIN`s in `sql/26:2715, 2805-2812`), raise `VAL-313`/`VAL-314` `l_chunk_sz` to `250`, and delta-gate `find_duplicates` in `process_excel_upload`; withdraw converting Page 50 `REVALIDATE` and Page 10 post-upload validation to async `DBMS_SCHEDULER` jobs.

---

### `CH-OPUS-R5-04` — CHALLENGE `M-02` Bullet 2 (`Opus:142`): Do Not Re-Introduce `WHEN OTHERS` DB-Link Swallowing (Violates Settled Round 3 §4 `CH-GPT6-R3-02`)

- **Opus 5.5's Challenged Prescription (`Opus:142`):**
  > *"Wrap each project's iteration in `begin … exception when others then dbms_output.put_line(…) end`, so an unreachable link skips that project instead of failing the deploy."*
- **Hard Scope & Source Proof (`Model_Review_Brief_v2.3_2026-12-17.md` §4 & `sql/26:233-347`):**
  1. In Round 3 (§4: `CH-GPT6-R3-02` & `Ergo NM-03, NM-04`), `WHEN OTHERS` DB-link error swallowing inside `sql/26:233-347` was explicitly removed so a one-time legacy data migration cannot silently skip an unreachable link and leave legacy `DISBURSEMENTS` IBY rows behind. Re-adding `exception when others then dbms_output.put_line(...)` directly re-introduces that settled Round 3 defect.
  2. **Clean fix that satisfies BOTH Opus `M-02` AND Round 3 §4:** Lines `233-347` exist strictly as a one-time `v2.1 -> v2.2` legacy cleanup for pre-`v2.2` projects (which has already run on `APEXQ_AWS`), while `sql/02` enforces active-profile & `FUNDS_CAPTURE` filtering at extract time plus live `VAL-312` at validation time. Adding an idempotent `xxcr_projects.v22_cleanup_done_yn varchar2(1) default 'Y'` marker (backfilled `'Y'` for already-cleaned projects; checked via `where nvl(p.v22_cleanup_done_yn, 'N') = 'N'`) ensures `0` projects are touched on every subsequent `sql/26` redeploy — completely decoupling `sql/26` hotfixes from `TMS_DTRXI4` and preventing silent mid-project IBY deletions **without** adding any `WHEN OTHERS` swallow!
- **Proposed `v2.4` Resolution:** Adopt `M-02` Bullet 1 (idempotent one-time cleanup marker); withdraw Bullet 2 (`exception when others` swallow).

---

### `CH-OPUS-R5-05` — CHALLENGE `L-03` Fix Options (`Opus:160-163`): Neither Local-Only `VAL-203` `ERROR` Nor Clearing `tgt_bill_to_location_code` Works When the `BILL_TO` Already Exists in Target OU

- **Opus 5.5's Claim & Proposed Fixes (`Opus:161-163`):**
  > *"`sql/02:9654` (WARNING) vs `ebs/03:997-1031`: a non-BILL_TO row whose `bill_to_location_code` resolves neither in EBS nor in the batch always ends in `ERROR`. An acknowledged VAL-203 therefore guarantees a VALIDATE failure. **Raise it to ERROR, or clear `tgt_bill_to_location_code` on export when the BILL_TO is excluded.**"*
- **Hard Source Proof (`sql/02:9648-9673`, `sql/02:10725`, `ebs/03:997-1010`):**
  1. `VAL-203` (`sql/02:9664-9673`) checks **only included staging `BILL_TO` rows** (`xxcr_stg_site_uses bt where bt.include_yn = 'Y'`), whereas `ebs/03:999-1010` resolves `r.bill_to_location_code` against **Target-OU `HZ_CUST_SITE_USES_ALL` first** (`hcsua.org_id = p_ctx.org_id and hcsua.site_use_code = 'BILL_TO' and hcsua.location = r.bill_to_location_code and hcsua.status = 'A'`).
  2. In any non-empty Target OU where a customer's `BILL_TO` **already exists** in Target OU, `VAL-313` (`313-B`, `sql/02:10725`) explicitly instructs the Steward to set **`Include = N`** on that already-existing `BILL_TO` while keeping new `SHIP_TO` site uses (`Include = Y`) that reference `tgt_bill_to_location_code`.
  3. In that real-world scenario, `ebs/03:999-1010` **succeeds with `0` errors**! Applying either of `L-03`'s proposed fixes as written would break it:
     - Raising local-only `VAL-203` to `ERROR` would **hard-block** extending a `SHIP_TO` linked to an existing Target-OU `BILL_TO`.
     - Clearing `tgt_bill_to_location_code` on export whenever the staging `BILL_TO` is excluded would **silently drop** the valid `SHIP_TO -> existing Target-OU BILL_TO` foreign key!
- **Proposed `v2.4` Resolution:** Make `VAL-203` Target-OU-aware (reusing the Target-OU active `BILL_TO` map already queried by `VAL-313` in `validate_project`): raise `ERROR` **only** when `tgt_bill_to_location_code` resolves **neither** to an included staging `BILL_TO` **nor** to an active Target-OU `BILL_TO` for that customer, and emit no error/warning when it resolves in Target OU.
