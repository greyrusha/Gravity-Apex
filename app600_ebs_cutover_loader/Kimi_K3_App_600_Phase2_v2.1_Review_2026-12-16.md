# App 600 Phase 2 `v2.1` — Independent Round 3 Review

**Reviewer:** Kimi K3  
**Date:** 2026-12-16  
**Mode:** Independent, adversarial, read-only pre-deployment review

## 1. Audit Metadata & SHA-256 Verification

All 31 technical deliverables were inspected in full, with targeted parent-repository context where needed. Only the brief and my two permitted Round 2 files were used as prior review material. No other model's Round 1/2/3 review or challenge file was read.

Computed hashes and line counts matched the brief for **31/31 files**, including `sql/26_xxcr_phase2_cutover_recon.sql` at **2,800 lines**:

| # | File | SHA-256 verification |
|---:|---|---|
| 1 | `ebs/00_apps_seed_hz_created_by_module.sql` | MATCH — `fa06d3dfd33dbf18105bc48f5172adbc2ec496c619b624190dccc84d75dc6ca1` |
| 2 | `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | MATCH — `68015be61ff9fe82215c60061f8443e48917b2fa02eed2a947d29d70969879eb` |
| 3 | `ebs/02_xxcr_ebs_cust_load.ctl` | MATCH — `8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c` |
| 4 | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | MATCH — `4ab89e420cbd877a58657da3b94471a870202bec7c0cb96c9d2af3fd06d2e394` |
| 5 | `ebs/04_xbol_fnd_conc_prog_reg.sql` | MATCH — `01fc4b31a82b12d9815720e6c38daf38a8ee7664298adacb9006629076e34971` |
| 6 | `ebs/README_EBS_CUTOVER_DEPLOY.md` | MATCH — `b1a1257de4876ff29c845b8356f848669fea217107ead752940978baab8ad2c4` |
| 7 | `sql/02_xxcr_packages.sql` | MATCH — `045268bd5ef2704a42de2036f1fd3f2a1e9d86880333c1f18574fa660091732e` |
| 8 | `sql/26_xxcr_phase2_cutover_recon.sql` | MATCH — `a2134fe4d35424a2a2edd7b0fb9e06646d62e8e2169ed7d81f3f14754aec0e26` |
| 9 | `apexlang/cust-rollout/pages/p00000-global-page.apx` | MATCH — `14b0462c22f778c55de213592564eca9386ce24e7576d6d359f6fc1b37fcf56d` |
| 10 | `apexlang/cust-rollout/pages/p00001-home.apx` | MATCH — `5fed20a246f2c7a4331685f012be3910b5952b43da909f225b46b7f4f7b1bfdd` |
| 11 | `apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx` | MATCH — `ca99894f73774aba7e538d98537f8e35e0de6a31f3211edec8bf9abfe691642c` |
| 12 | `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | MATCH — `bfd4d051bf107a1993a0a3399c15b625a34ec300dad86a53545718e27ebbaeee` |
| 13 | `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | MATCH — `fced893bb4c02950d2d7b405a42d1fa62fbf049becdd6d373110676f602c72b0` |
| 14 | `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | MATCH — `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` |
| 15 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx` | MATCH — `dc4b0b74e858e6df12603c0d82554d6043a2b80272aa45c175cd4df4ff41134f` |
| 16 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx` | MATCH — `a9c654864f6b1f3fbb5b608d87580044a40eba14bbc69bb30bc2bf17de94aaa7` |
| 17 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx` | MATCH — `6b306775ed21714627ede2ba2045719eb655156a87c7fc03475d94a56e2bf69f` |
| 18 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx` | MATCH — `f38e5fc482613f9f28ced2898a9e27f98405db5e18e78cdf7c8e1a6523f8f20b` |
| 19 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx` | MATCH — `7f10c35eea080f040ed1076349a12855e5830c2cf484bdb12e79c7065c45c6af` |
| 20 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx` | MATCH — `685abfc08166cd64018fdd53356fd65a1162d17c270739a99a11733203f90683` |
| 21 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx` | MATCH — `4792b36a2169976cdb4db342c94fca480c3ceec1d0e9b891c6de8ffa92b3fbcf` |
| 22 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx` | MATCH — `74660bc7d96824261bb584145b2c8c96b2a06c22128be2b5c83d4bb92abcbd90` |
| 23 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx` | MATCH — `892ef9daf4eea02e31f693434c3175ffa65b92a5f165cdea23077955db62aa0e` |
| 24 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx` | MATCH — `6988e980ce3ed4a433dc3f2c2d5aa3608a5db27e7ff48085ee4ca72ef525e4ca` |
| 25 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx` | MATCH — `3b505835c909838e1b3ff3ca57d8689082d8a9e2d6c241a7f6ebb115c811da59` |
| 26 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx` | MATCH — `34a662ee21162b1da93183f56b0c187553cdc4474331a3a9561225b370950eab` |
| 27 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx` | MATCH — `b96b430f1cbace499de0cc09cf4854585a409fc1d930e1a11a0fde9962b28df2` |
| 28 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx` | MATCH — `6931398ff6e07544fb0dd80a8e7d03819898f59f289e83779af781f61c36f86b` |
| 29 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx` | MATCH — `dfa6fbc6b3efbdb7f1153d4baaed80e6f51ae0bf6712ef0ae22c09761eee338b` |
| 30 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx` | MATCH — `d5f4f9916a48c92f4a2e0b83b4b0b056751a1e026a2c8c7797b844f624fff80a` |
| 31 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx` | MATCH — `5b33666cd4c3a2c8f428e925747c3d7a6b7ea95aec2ebba7498eb9636e29f74c` |

### Read-only database checks

- A read-only Oracle outer-join semantics probe through `APEXQ_AWS` / `@ADG` reproduced **`ORA-25556: A predicate without outer join operator (+) not allowed in operand of OR or IN when outer join operator (+) is present`** for the pattern used by the new contact replay query. This corroborates Blocker 1; no package or DML was executed.
- Additional attempted `ALL_ARGUMENTS` dictionary queries through `TMS_DTRXI4` timed out without returning usable results. No finding relies on those attempts.
- Oracle documentation was used only to confirm transaction semantics: `READ ONLY` and `SERIALIZABLE` provide transaction-level consistency, but do not stop other sessions from changing the underlying data.
- No DDL, DML, compilation, concurrent request, SQL*Loader run, APEX import, or transaction-control statement was executed. No existing source file was modified.

## 2. Overall `v2.1` Verdict

# **HOLD — BLOCKERS REMAIN**

- **The EBS loader has a compile-blocking predicate:** the revised `NEW_PERSON` replay query combines a legacy outer join with an ungrouped top-level `OR`, reproduced with ORA-25556 and also logically capable of bypassing identity filters.
- **Legacy provenance and extraction atomicity are unsafe:** migration can certify old staging/caches against the wrong instance, and extraction preparation can commit destructive work even when scheduler creation fails.
- **Reconciliation and export invalidation are incomplete:** CONTACT can still be falsely verified, old delta descendants remain usable after a new CUTOVER, and direct clear/target-scope changes leave stale batches operational.
- **The zero-grant snapshot mechanism is sound in principle but not sufficient:** SERIALIZABLE gives a consistent old snapshot; readiness-changing routines do not share the export project's coordination lock, so a stale-but-consistent export can still be produced.

## 3. Round 2 Closure Audit

Only accepted Round 2 items that remain unresolved are listed:

- **`NEW_PERSON` replay hardening — STILL BROKEN.** `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:1357` retains `(+)`, while `:1364-1389` leaves the matching-email `EXISTS` as an ungrouped `OR` alternative. See Blocker 1.
- **Round 2 High 5 / C-09 reconciliation completeness — PARTIALLY CLOSED.** Expected CONTACT primary is stored/read at `sql/26_xxcr_phase2_cutover_recon.sql:1907-1921` and `:2342`, but the live projection at `:2427-2431` omits person and primary flag, and `:2512-2513` checks only account/site. Wrong-person and expected-`N`/live-`Y` roles can still be verified.
- **Round 2 Blocker 3 / current-instance extraction proof — PARTIALLY CLOSED.** Migration fills `extracted_db_link_name` and `extracted_src_org_id` from mutable current project values at `sql/02_xxcr_packages.sql:77-85`; readiness accepts that inferred provenance at `sql/26:805-808`.
- **Round 2 High 7 / instance-keyed caches — PARTIALLY CLOSED.** New reads are link-scoped, but migration labels all legacy cache rows `ADG` at `sql/02:51` and `:69`, regardless of which instance actually populated the unkeyed v2 cache.
- **Accepted `VAL-309` legacy hardening — PARTIALLY CLOSED.** `sql/02:9411-9425` accepts any included Sheet 5 row with either amount non-null rather than matching currency/both amounts, and also applies parent-customer limits to every BILL_TO row.
- **Round 2 Low 20 / post-compile deployment gate — PARTIALLY CLOSED.** The assertion now exists at `sql/02:13858-13872`, but the script starts with only `set define off` at `:1` and has no `WHENEVER SQLERROR EXIT`, so a continue-on-error client can still report success after migration or compilation errors.

All other accepted Round 2 items were found closed in static source review or are N/A under D-01–D-06. Withdrawn `CH-KIMI-01` through `CH-KIMI-04` claims are not re-raised. The direct `SUPERSEDED` self-gates, terminal-parent retry gate, strict HEADER/detail authentication, autonomous transaction boundaries, 6-argument relationship API call, AR primary guard, D-05 IBY scope/filtering, D-06 CCID checks, and all 23 APEX overlays were materially implemented as claimed.

## 4. New `v2.1` Findings

### Blocker 1 — `NEW_PERSON` replay query is syntactically invalid and logically misgrouped

**Evidence:** `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:1342-1389`, especially `:1357`, `:1364`, and `:1381-1389`.

**Failure mechanism:** The query contains `hr.relationship_id=hoc.party_relationship_id(+)` and then:

```sql
and (trim(r.email_address) is null and ...)
or exists (...)
```

Because `AND` binds more tightly than `OR`, the email-match `EXISTS` can bypass all preceding account/role/relationship/name predicates. On the target Oracle generation, combining this legacy outer join with the top-level `OR` raises ORA-25556 (ORA-01719 on affected earlier patch levels), reproduced by the read-only probe. As static SQL, this prevents a valid package build; even on a permissive parser it risks ambiguous or incorrect replay matches.

**Lean fix:** Wrap both alternatives under one additional `AND`:

```sql
and (
      (no-email replay conditions)
      or exists (correlated matching-email query)
    )
```

Keep all account, relationship, party, name, job, and department predicates outside that group. Compile and test email, no-email, phone-only, unrelated-email, and multiple-match cases.

### High 2 — Migration certifies legacy staging against unverified current link/OU

**Evidence:** `sql/02_xxcr_packages.sql:75-85`; readiness consumption at `sql/26_xxcr_phase2_cutover_recon.sql:805-808`.

**Failure mechanism:** Every project with staging or an extraction timestamp receives `extracted_db_link_name = current db_link_name` and `extracted_src_org_id = current src_org_id`. In v2 those current values could differ from the instance/OU that actually produced staging. Migration therefore converts the old mismatch into apparently current v2.1 provenance and allows export under the wrong instance or OU.

**Lean fix:** Leave extracted-provenance columns null for legacy projects unless origin is independently proven. Require a successful full extraction before export; do not derive extraction provenance from mutable project scope columns.

### High 3 — `prepare_and_start_extract_job` can commit destructive preparation without starting a job

**Evidence:** Preparation commits at `sql/02_xxcr_packages.sql:5395-5408`; only afterward does it call `start_extract_job` at `:5410`. Scheduler status/job work occurs at `:5487-5508`; the outer exception can roll back only when `l_committed` is false at `:5411-5416`.

**Failure mechanism:** If scheduler creation, argument setting, or enablement fails, cleared staging/saved work, export supersession, and changed instance/OU/filters are already committed. The exception handler cannot restore them. Separate commits also release the project lock and permit concurrent submissions to interleave preparation and job creation.

**Lean fix:** Keep preparation, project locking, status change, scheduler creation, and enablement in one transaction. Remove the pre-start/pre-enable commits; commit only after successful enablement, otherwise roll back to the preparation savepoint and clean disabled scheduler residue.

### High 4 — Legacy cache contents are unconditionally mislabeled as PTRXI/ADG

**Evidence:** `sql/02_xxcr_packages.sql:51`, `:69`, `:1574-1580`; 24-hour freshness skip at `:1104-1116`.

**Failure mechanism:** The v2 unkeyed cache could contain whichever instance was refreshed last. Migration adds `db_link_name DEFAULT 'ADG'` to every existing row without refreshing its contents. A recent TTRXI/DTRXI4 cache can consequently supply another instance's OU, COA, and setup values to PTRXI projects for up to 24 hours.

**Lean fix:** Do not infer cache provenance. Clear legacy cache rows during migration and rebuild each normalized link before use, or mark all inherited rows unusable until explicitly refreshed from the verified link.

### High 5 — Export locking does not coordinate with readiness-changing writers

**Evidence:** Export starts SERIALIZABLE and locks the project at `sql/26:1240`, `:1261-1266`. Writers enter without that lock, including `validate_project` at `sql/02:8733-8735`, `find_duplicates` at `:7426-7434`, `resolve_duplicate` at `:8193-8211`, and `clear_project_extract` at `:2049-2052`.

**Failure mechanism:** Export can lock the project while validation/duplicate scanning is still running and read previously committed errors, duplicate state, and freshness timestamps. It can generate a valid-looking batch immediately before the writer commits new blockers. A concurrent clear presents the same stale-snapshot problem. SERIALIZABLE preserves the old snapshot; it does not serialize against routines that never take the coordination lock.

**Lean fix:** At entry to every public readiness/staging-changing routine, select the project `FOR UPDATE NOWAIT` and hold the lock through commit. Cover validation, duplicate scanning/resolution, clearing, Excel upload, and extraction consistently.

### High 6 — CONTACT reconciliation still produces false greens

**Evidence:** `sql/26:2427-2431` returns only role/account/site identifiers; `:2512-2513` compares only those parents; expected primary is available at `:2342` and staging secondary party ID is available in `l_secondary_ids`.

**Failure mechanism:** A CONTACT role belonging to the wrong person, or having live `primary_flag='Y'` when the export expected `N`, is marked `VERIFIED_IN_EBS` at `:2532` whenever account and site match. A full batch can therefore become `RECONCILED_OK` with incorrect contact identity/primary state.

**Lean fix:** Return `hcar.party_id` and `hcar.primary_flag` in the CONTACT projection. Compare party ID to `l_secondary_ids(l_index)` and primary flag symmetrically to `expected_primary_flag` before verification.

### High 7 — New CUTOVER leaves old DELTA_RETRY descendants downloadable and reconcilable

**Evidence:** Supersession updates only `export_mode='CUTOVER'` at `sql/26:1444-1449`. Download and reconciliation inspect only the selected batch's own status at `:2289-2290` and `:2557-2558`; the run card has the same self-only gate at `:1139`.

**Failure mechanism:** A new CUTOVER supersedes its CUTOVER ancestor, but existing DELTA_RETRY children remain `EXPORTED`, `RECONCILED_PARTIAL`, etc. Their files can still be downloaded/submitted and reconciled even though generating another retry from that lineage is blocked.

**Lean fix:** Supersede all prior importable CUTOVER and DELTA_RETRY batches for the project when generating a new CUTOVER, or apply an ancestor-aware current-lineage check to run-card, download, reconcile, and retry.

### High 8 — Direct Clear Extract and target-scope changes do not supersede old exports

**Evidence:** Page 1 directly calls `clear_project_extract` at `p00001-home.apx:1673-1677`; the procedure deletes readiness/staging state at `sql/02:2052-2114` without touching `XXCR_EXPORT_BATCHES`. `update_target_scope` changes target OU/BSV and validates at `:1639-1697`, also without superseding exports. Download rejects only a batch's own `SUPERSEDED` status at `sql/26:2289-2290`; reconciliation checks current instance but not current target OU/BSV at `:2565-2570`.

**Failure mechanism:** After a direct clear, every old file remains operational even though its source snapshot was discarded. After target-OU/BSV changes, an old-target payload remains downloadable and can still authenticate/reconcile against its original HEADER. Operators can submit payloads the current project configuration no longer represents.

**Lean fix:** Use one project-wide export-supersession helper in the same transaction as both `clear_project_extract` and `update_target_scope`. Also consider a defense-in-depth current target-OU/BSV check on run-card, download, and reconciliation.

### High 9 — Relationship account lookup does not enforce active account/party scope

**Evidence:** `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:1561-1568`, used at `:1581-1585`; relationship creation at `:1634-1644`.

**Failure mechanism:** `account_id()` resolves solely by `account_number`, without `hca.status='A'` or active-party proof. Every `related_account_num` can therefore resolve to an inactive account; a parentless primary lookup has the same gap. The loader may create an unintended Target-OU relationship instead of failing D-01's active-account precondition.

**Lean fix:** Resolve the same active account/party pair used by `customer_row`, at minimum requiring active account status and preferably joining `hz_parties` with active status. Preserve missing/ambiguous-account failure handling for both lookups.

### Medium 10 — `VAL-309` under-validates edits and over-fires on inherited limits

**Evidence:** `sql/02_xxcr_packages.sql:9411-9425`; automatic customer-limit inheritance at `:3325-3330`.

**Failure mechanism:** Any included Sheet 5 row with either amount non-null satisfies the check, even when currency and both amounts differ from the inline values. Separately, applying `c.tgt_*` to every BILL_TO row flags secondary BILL_TO sites with no currency row merely because extraction inherited the primary site's customer-level limits—no user edit is required.

**Lean fix:** Test only changed inline values using null-safe `decode(tgt,src,...)` comparisons. Require a Sheet 5 row matching inline currency, overall limit, and order limit. Handle changed customer-level legacy values separately rather than applying them indiscriminately to every BILL_TO row.

### Medium 11 — Existing PROF_AMT reuse ignores three exported amount attributes

**Evidence:** `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:1173-1186` compares only overall/order credit limits; creation populates the omitted values at `:1201-1203`.

**Failure mechanism:** An existing profile amount becomes `SKIPPED_EXISTS` despite different `min_statement_amount`, `min_dunning_amount`, or `exchange_rate_type`. Sheet 5 is then nominally authoritative while EBS silently retains contradictory values.

**Lean fix:** Select and compare all exported amount attributes with null-safe comparisons and fail on any mismatch, preserving create-only behavior. Extend reconciliation evidence to the same attributes if reuse is to be certified as an exact match.

### Medium 12 — Phase 1 script can still exit successfully after SQL errors

**Evidence:** `sql/02_xxcr_packages.sql:1` has only `set define off`; final assertion is at `:13858-13872`.

**Failure mechanism:** Under continue-on-error SQLcl execution, migration DDL failures or package compilation errors do not necessarily produce a failing client exit. The final assertion does not cover earlier migration DDL failures and is itself subject to the client's error policy.

**Lean fix:** Prepend `whenever sqlerror exit sql.sqlcode rollback` and retain the final `USER_ERRORS` assertion as an additional package-spec/body gate.

## 5. Top 5 Live `TTRXI` Dress-Rehearsal Tests (`Wave 2E`)

1. **Compilation and contact-replay gate.** Compile `ebs/00`, `ebs/03`, `sql/02`, and `sql/26`; inspect `USER_ERRORS` and prove the SQLcl process exits nonzero on an injected compile/migration failure. Test NEW_PERSON replay with email, no email, phone-only, unrelated shared email, and multiple candidates.
2. **Upgrade provenance and scheduler-failure rollback.** Start with legacy caches last refreshed from each of TTRXI/DTRXI4/PTRXI and legacy staging whose current project link/OU differs. Verify all unproven rows fail closed until refreshed/re-extracted. Force scheduler creation/argument/enable failures and prove no staging, saved work, scope, or batch status is committed without an enabled job.
3. **Snapshot and writer-coordination stress.** Run export concurrently with validation, duplicate scanning/resolution, Excel upload, and Clear Extract. Verify project-lock coordination, `ORA-00054`/`ORA-08177` handling, and that no export captures pre-writer state as ready. Confirm autonomous READ ONLY/SERIALIZABLE routines always close their transactions without requiring grants.
4. **Full EBS loader/API matrix.** Load all six decimal fields under a comma-decimal NLS session, then exercise customer/site/site-use/profile/contact/relationship/receipt/IBY paths. Include active/inactive relationship accounts, exact relationship IDs, contradictory AR primary/order inputs, SHIP_TO IBY, polymorphic non-FUNDS_CAPTURE rows, existing profile amounts with all attributes, and missing/inactive/wrong-BSV CCIDs.
5. **Lineage, reconciliation, and APEX runtime.** Create CUTOVER → DELTA_RETRY → new CUTOVER and prove old descendants cannot run. Repeat after direct Clear Extract and target-OU/BSV changes. Reconcile wrong-person and wrong-primary CONTACT rows, strict/missing/duplicate HEADER cases, and chunks over 16 rows. In APEX, verify all link-filtered LOVs, Page 1 cascades, Page 60 filter/redirect/project ownership, and the four scoped action requests.

---

**Verification boundary:** All findings are based on direct source inspection plus the explicitly listed read-only Oracle probe/documentation. No live compilation, SQL*Loader execution, API write, APEX import, scheduler operation, or browser/IG runtime test was performed.
