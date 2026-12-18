# App 600 Phase 2 EBS Cutover Loader: Pre-Deployment Review

**Date:** 2026-12-16
**Scope:** every file listed in `App_600_Phase2_EBS_Cutover_Summary.md` (sql/26, ebs/01–04, Page 60 and the two overlay files), plus the App 600 code that feeds them (`sql/01`, `sql/02`).
**Verdict:** **Not ready to deploy.** Five blockers. One is a compile failure that would break all of Page 60. Three would load wrong data into EBS or report it as verified when it isn't.

## How this was checked

| Check | How | Result |
|---|---|---|
| 120-column parity (table / ctl / header line / `build_120_line`) | Node script over the 3 files | Names and order match, 120/120 |
| Overlay files vs live app source | `diff` against `applications/cust-rollout/cust-rollout` | Only the intended changes |
| Remote name resolution over `@ADG` | SQLcl `APEXQ_AWS`, read-only | `hz_cust_accounts@ADG` → **ORA-00942**; `apps.hz_cust_accounts@ADG` works |
| Link user and roles | `user`, `user_role_privs@ADG` | `GL_ACCOUNTS` with `APPS_READ_ROLE`, `TMS_ADG_ROLE`, so the ebs/01 grants will reach it |
| `BOLINF`, `XBOL`, value sets | `all_users@ADG`, `fnd_application@ADG`, `fnd_flex_value_sets@ADG` | All exist; no `XXCR_EBS%` objects in prod yet |
| Customer auto-numbering | `ar_system_parameters_all@ADG` | `GENERATE_CUSTOMER_NUMBER = Y` in **all 48 OUs** |
| `HZ_CREATED_BY_MODULES` = `XXCR_ROLLOUT` | `ar_lookups@ADG` | **Missing** in prod |
| Address / site-use DFF mapping | `fnd_descr_flex_column_usages@ADG` | Address DFF matches. Site-use `ATTRIBUTE19` exists only under OU-specific contexts (see H4) |
| IBY account-level payers | `iby_external_payers_all@ADG` | Account level: `org_id` is NULL (72,715 rows). Site level: `org_id` is set |
| Byte vs char semantics | `nls_database_parameters@ADG`, `user_tab_columns` | Both sides use BYTE, same widths. EBS charset is legacy `UTF8` |

Not tested: nothing has been compiled or run on EBS DEV. API behaviour below comes from code reading and TCA knowledge. Each item says what to confirm on DTRXI4.

---

## Blockers (fix before any deployment)

### B1. `XXCR_CUTOVER_PKG` body will not compile, so Page 60 is dead
`reconcile_batch` Stage B uses static SQL against unprefixed remote names, e.g. `hz_cust_accounts@adg` (sql/26:1747, and every Stage B query through 1983). Over `@ADG` these names don't resolve (ORA-00942, verified live). In static PL/SQL that is a **compile error**. The whole package body goes INVALID, which also takes down `readiness_summary_text`, `generate_export_batch` and `get_batch_download`. Page 60 would fail on load.
The same queries also break the standing rules for `@ADG`: `WITH` clauses and ANSI `JOIN`s (rules 4–5).
**Fix:** `apps.` prefix on every remote object, classic comma joins with `(+)`, and inline views instead of `WITH`. Then compile on APEXQ_AWS and time each Stage B query on a real batch.
The "offline-verified" status in the summary doesn't cover this: `apex validate` and the linter never compile the package against the database.

### B2. CRLF line endings will corrupt the last column on the Linux app tier
`append_line` ends every record with `chr(13)||chr(10)` (sql/26:189, 297). SQL*Loader on Linux ends records at LF only, so the CR stays in the last field, `receipt_method_name`, on **every row**:
- `AR_RECEIPT_METHOD` rows fail the lookup (`arm.name = 'X'||CR`) with "Receipt method is missing".
- Rows that should have no receipt method get a one-character CR value instead of NULL.

SFTP in binary mode and the SHA-256 check both keep the CR, by design.
**Fix:** emit LF only (`chr(10)`). Confirm by loading a two-row file on DTRXI4 and running `select dump(receipt_method_name) from …`.

### B3. `NEW_ACCT` is broken three ways
1. **Auto-numbering is on in every OU** (verified). `customer_row` always passes `account_number` (ebs/03:367), and the exporter always sends one: `nvl(tgt_account_number, src_account_number)` (sql/26:1018). TCA rejects a supplied account number when automatic numbering is on, so every genuinely new account fails.
2. **If `tgt_account_number` is blank, the source number is sent.** `match_account('N')` (ebs/03:313-329) then finds the *source* account and marks it `SKIPPED_EXISTS` (ebs/03:345). The row silently becomes an extend of the source account, and `is_new_account()` turns false, so its account-level profile amounts, contacts and payment rows are skipped (ebs/03:817, 954, 1229). Even a *different* existing account number is accepted with no check of party or name, so a collision attaches sites to the wrong customer.
3. **A new party is created, but App 600's children still point at the old party.** `create_cust_account` with an `organization_rec` creates a new TCA party (ebs/03:365-390). App 600 never changes `address_mode` or `contact_action` for `NEW_ACCT`: they default to `REUSE_PARTY_SITE` / `REUSE_PERSON` (sql/01:142, 368; `sync_deltas` in sql/02:6775, 6905). The loader then requires the reused party site or relationship to belong to the *new* party (ebs/03:418-419, 965). Every `NEW_ACCT` site and contact fails.

**Decision needed first:** does `NEW_ACCT` mean a new account under the **same party** (usual for an OU rollout, and App 600's own About page reads that way) or a new party? For the same party: pass `p_organization_rec.party_rec.party_id = src_party_id`, leave `account_number` NULL so EBS generates it, keep REUSE semantics, and write the generated number back for reconciliation (B4). For a new party, App 600 must force `NEW_ADDRESS` / `NEW_PERSON` on children of `NEW_ACCT` customers.

### B4. Reconciliation reports VERIFIED for things that were never loaded
Stage B matches on account number plus loose keys, ignoring what the loader recorded:
- **`EXTEND_OU` customers** show VERIFIED as soon as the account exists, which it does before any load (sql/26:1735-1759). **`NEW_ACCT` customers carrying the source number** also match the source account (B3).
- **Contacts:** a role matches if its relationship party equals the *source* `src_ebs_id_2` and either has no site or is on any target-OU site (sql/26:1873-1891). Account-level roles aren't OU-specific, so the source's existing roles verify target contacts that were never created.
- **Receipt methods:** any receipt method at the account/location counts, whatever method it is (sql/26:1974-1995).
- **Profile amounts:** only existence is checked, not the amount. This combines with H3.
- **`MISSING_IN_EBS` is set too early:** once staging is loaded, every row still `NEW` (import not yet run) becomes `MISSING_IN_EBS` (sql/26:1999-2004). Meanwhile `STG_LOADED` rows not found live stay in "pending" and are never flagged.
- **`DRY_RUN` reconciles against production.** `@ADG` is the prod standby, but dry runs load into DTRXI4/TTRXI. Reconciling a dry-run batch reads prod: it can't find its staging rows, or finds a prod batch with the same `batch_id`, and shows prod customers as VERIFIED.

**Fix:** when staging rows exist, make the loader's IDs authoritative (`ebs_primary_id` from staging, then confirm *that ID* is live in the target OU). Use the loose matching only as a fallback, labelled as such. Mark `MISSING_IN_EBS` only for `LOADED`/`SKIPPED_EXISTS` rows whose ID isn't found. Block or clearly label recon for `DRY_RUN` batches.

### B5. The CUTOVER gate passes when validation never ran or is stale
`get_readiness_counts` only counts rows currently in `xxcr_val_errors` (sql/26:630-652). If validation never ran, or rows were edited or re-extracted afterwards (sql/02 deletes `xxcr_val_errors` in several places: 1746, 1879, 2143), the count is 0 and CUTOVER opens. `xxcr_projects.last_validate_at` and the per-row `val_status` exist but are ignored.
**Fix:** also require `last_validate_at` is not null and later than the last staging change, and zero included rows with `val_status in ('PENDING','ERROR')`.

### Prerequisite, not a bug: `XXCR_ROLLOUT` created-by-module
The `HZ_CREATED_BY_MODULES` lookup value `XXCR_ROLLOUT` doesn't exist in prod. Every TCA call fails until it does. The README mentions it; it needs a change ticket for DEV, TEST and PROD.

---

## High

**H1. A delta retry silently drops account-level rows of `NEW_ACCT` customers.** A delta is a new `batch_id`. The ancestor `CUSTOMER` row is re-sent, matches the account created in the first batch, and becomes `SKIPPED_EXISTS`. `is_new_account()` needs `LOADED` in the *same* batch, so the retried account-level `PROF_AMT` / `CONTACT` / `PAYMENT_INSTR` rows are marked `SKIPPED_EXISTS` and never created (ebs/03:51-55, 817, 954, 1229). Fix: decide "new account" from a durable marker, e.g. the account's `created_by_module = 'XXCR_ROLLOUT'`, not from the batch status.

**H2. `NEW_PERSON` contacts aren't idempotent, and CUTOVER can be exported twice.** `contact_row` creates the person, org contact and contact points with no existence check (ebs/03:992-1051), which contradicts invariant 5 in the summary. `generate_export_batch` allows any number of `CUTOVER` batches and never sets `SUPERSEDED`. Loading a second CUTOVER file duplicates every new contact. Fix: before creating, check for an existing role with the same name and email under the target account/site, and allow only one non-superseded CUTOVER per project.

**H3. `NEW_ACCT` credit limits come from the profile class, not the file.** `create_cust_account` runs with `p_create_profile_amt => fnd_api.g_true` (ebs/03:381), so it copies the class's currency amounts. Pass 4 then finds those currencies and marks the file's limits `SKIPPED_EXISTS`, and recon shows VERIFIED (B4). The site-level profile already uses `g_false`; use the same here.

**H4. Site-use DFF context will be wrong for the China OUs.** In prod, `ATTRIBUTE19` (legacy customer number) exists only under contexts `29830`, `31970`, `36913`, `36932`, `36933` (the CN OUs, keyed by org_id). Those contexts also hold `ATTRIBUTE21` (`TREX_CN_GTI_TYPE`), which App 600 doesn't extract or export at all. The loader sets `attribute_category := r.dff_context` and `attribute19` (ebs/03:739-744). If that context is the source OU's code (or Global), the value lands under the wrong context or fails DFF validation. With a CN rollout coming (`CN894`), confirm what `xxcr_stg_site_uses.tgt_dff_context` holds, remap it to the **target** org_id code, and add GTI type to the contract.

---

## Medium / low

| # | Issue | Where |
|---|---|---|
| M1 | Account-level IBY payer: prod has `org_id`/`org_type` NULL at account level, but the code queries with `org_id = target` and passes org to `set_payer_instr_assignment`. Expect an invalid-payer error or an odd payer row (`NEW_ACCT` only). | ebs/03:1330-1334, 1358-1363 |
| M2 | A contact with `primary_flag='Y'` may demote the existing primary role (TCA resets the others), against the "never demote" intent applied to site uses. Confirm on DEV. | ebs/03:1060 |
| M3 | A fatal error after init (e.g. ORA-00054 from `for update nowait`, which is outside the per-row handler) ends the request as Warning (`retcode 1`), not Error. | ebs/03:1401, 1582 |
| M4 | Scalar lookups for salesrep, order type and price list raise ORA-01427 on duplicate names, giving a cryptic error. 402 of 7,082 active salesreps have NULL `name`, so consider `jtf_rs_salesreps_mo_v` / the resource name. | ebs/03:588-624 |
| M5 | `NEW_ADDRESS` reuses any active party site matching country, address1, city and postal code, ignoring address2-4 and state. | ebs/03:439-450 |
| M6 | VIEWERs can download the full `.dat` (names, emails, phones, tax refs). This is a policy call; consider `can_edit_or_approve`. | sql/26:1632 |
| M7 | R12.2: the staging table isn't editioning-enabled (`ad_zd_table.upgrade`), and the APPS synonym points straight at the base table. The package comment says "patch edition", but the README never mentions adop. Agree the approach with the EBS DBA. | ebs/01:204, ebs/03:4 |
| M8 | `Yes_No` is table-validated: a constant default of `N` may need to be the displayed value. Check in the Submit Requests form. | ebs/04:208-210 |
| M9 | The delta runbook (same-batch row replacement) can't be followed as written, because App 600 always gives a delta a new `batch_id` and new `seq_no`s. Pick one model and document only that. | ebs/README §Delta retry |
| M10 | The control file uses legacy `UTF8` (matches the EBS DB) while the export encodes `AL32UTF8`. Supplementary characters (4-byte) would make SQL*Loader stop with `ERRORS=0`. Rare in customer data; strip or reject them in `clean_field`. | ctl:11, sql/26:1562 |
| M11 | Staging is keyed by `batch_id` alone. If two APEX environments ever feed the same EBS instance, their identity values collide. | ebs/01:163 |

## What is sound
- Wire contract parity is exact (120/120 names and order, verified by script). Both sides use BYTE semantics with matching widths, so byte overflow isn't a risk.
- No `update_*` TCA calls. A savepoint and commit per row, plus `HEADER` row-count validation, guard well against partial loads.
- The address DFF mapping matches prod `RA_ADDRESSES_HZ`. The site-use Global segments (2, 10, 11, 20) match.
- The ebs/01 grants target roles the `@ADG` link user really has.
- Page 60 does no DML before header, `apex_http.download` is authorization-checked, and the role gates are enforced server-side in the package.
- The overlay files change only what they claim to.

## Claims in the summary to correct
- "Offline-verified": nothing was compiled; B1 would have shown on the first compile.
- Invariant 5 ("every pass checks existence first") is false for `NEW_PERSON` (H2).
- "Reusable for every OU rollout": `NEW_ACCT` (B3) and the CN DFF contexts (H4) say otherwise today.
- `DRY_RUN` + Page 60 reconciliation on DTRXI4/TTRXI doesn't work through a prod `@ADG` link (B4).

## Suggested order
1. Decide what `NEW_ACCT` means (B3).
2. Fix B1, B2, B4 and B5, then H1–H4.
3. Compile sql/26 on APEXQ_AWS and time reconciliation on a real batch.
4. On DTRXI4: create the lookup, deploy ebs/01–04, and run one small batch through VALIDATE and IMPORT, with at least one of each of `EXTEND_OU`, `NEW_ACCT`, `NEW_ADDRESS`, `NEW_PERSON`, an account-level `PROF_AMT`, and an `AR_RECEIPT_METHOD` assignment. Then run a delta retry and a repeated CUTOVER load to prove idempotency.
5. Only then plan TEST and PROD.
