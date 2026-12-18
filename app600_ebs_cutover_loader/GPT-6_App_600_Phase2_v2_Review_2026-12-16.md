# App 600 Phase 2 · v2 independent Round 2 review

**GPT-6 (Codex) · 16 December 2026 · Pre-deployment**

## 1. Audit metadata and SHA-256 verification

**13 of 13 files matched Section 2 before source review.** All 26,795 lines were read across the review. The Phase 1 review used full-file comparison with the parent, automated checks over the entire overlay and focused manual inspection of changed routines and their callers. I traced the producer, wire format, EBS consumer and reconciliation together. No other Round 2 review was used. D-01 through D-04 are fixed.

The keys below identify the exact files in all line references. Line numbers are one-based. Each digest is the SHA-256 of the file bytes on disk.

| Key | File read in full | Lines | Result | SHA-256 |
|---|---|---:|---|---|
| E00 | [ebs/00_apps_seed_hz_created_by_module.sql](ebs/00_apps_seed_hz_created_by_module.sql) | 126 | Match | `7c510ce7a3ff7c7edd53d8785027456761e87db7a2444a8b72cd0bc51062d2ee` |
| E01 | [ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql](ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql) | 255 | Match | `68015be61ff9fe82215c60061f8443e48917b2fa02eed2a947d29d70969879eb` |
| E02 | [ebs/02_xxcr_ebs_cust_load.ctl](ebs/02_xxcr_ebs_cust_load.ctl) | 141 | Match | `c60780339bf807a52c7ec8185ecb1b1c021d3a8a4dc9efe06a3a34a1071d72ee` |
| E03 | [ebs/03_apps_xxcr_ebs_cust_load_pkg.sql](ebs/03_apps_xxcr_ebs_cust_load_pkg.sql) | 1920 | Match | `1de4d5f73e31a6258e079562e73139527aa08223420ab241659f1d71c81d7ec7` |
| E04 | [ebs/04_xbol_fnd_conc_prog_reg.sql](ebs/04_xbol_fnd_conc_prog_reg.sql) | 309 | Match | `01fc4b31a82b12d9815720e6c38daf38a8ee7664298adacb9006629076e34971` |
| Runbook | [ebs/README_EBS_CUTOVER_DEPLOY.md](ebs/README_EBS_CUTOVER_DEPLOY.md) | 78 | Match | `e9c06a2c1590a7767c4bfce9760e00c9ce07b4f329d4e44564c0217839077d8c` |
| S02 | [sql/02_xxcr_packages.sql](sql/02_xxcr_packages.sql) | 13319 | Match | `898599e339df9634310095a0fe213894bbeef0de72772d2d9025ca8457719952` |
| S26 | [sql/26_xxcr_phase2_cutover_recon.sql](sql/26_xxcr_phase2_cutover_recon.sql) | 2563 | Match | `f1584d63ff5cb5eef24926aa4d72ebd88541e84c380bd189e5f7ea699d19133b` |
| P0 | [apexlang/cust-rollout/pages/p00000-global-page.apx](apexlang/cust-rollout/pages/p00000-global-page.apx) | 104 | Match | `14b0462c22f778c55de213592564eca9386ce24e7576d6d359f6fc1b37fcf56d` |
| P1 | [apexlang/cust-rollout/pages/p00001-home.apx](apexlang/cust-rollout/pages/p00001-home.apx) | 1752 | Match | `8186c6288bce4ac2549dd5f876d734fdcba6533fee6a2745702027dd7074724e` |
| P10 | [apexlang/cust-rollout/pages/p00010-customers-sites.apx](apexlang/cust-rollout/pages/p00010-customers-sites.apx) | 4705 | Match | `bfd4d051bf107a1993a0a3399c15b625a34ec300dad86a53545718e27ebbaeee` |
| P60 | [apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx](apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx) | 1396 | Match | `a9aa31da58f07b57eda4fcf5fc37f233b65e3bbfaee902d647c000f2ec409935` |
| Menu | [apexlang/cust-rollout/shared-components/lists/navigation-menu.apx](apexlang/cust-rollout/shared-components/lists/navigation-menu.apx) | 127 | Match | `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` |

### Evidence and limits

- **APEXQ_AWS → QTRXAPX / GL_ACCOUNTS.** Saved SQLcl connection. Read privileges, synonyms, local schema, triggers and aggregate staging counts. Verified the first component of remote GLOBAL_NAME as TTRXI via @TMS, DTRXI4 via @TMS_DTRXI4 and PTRXI via @ADG. Counts describe the current App 600 staging population across projects. They are candidate rows under the stated predicates, not results from an imported v2 file.
- **DTRXI4 / APPS.** Compared all 33 distinct EBS package call names found in E00, E03 and E04 with ALL_ARGUMENTS, including overloads, required names, record types and the positional six-argument HZ_PAYMENT_METHOD_PUB call. Checked record members and table columns using ALL_PLSQL_TYPE_ATTRS and ALL_TAB_COLUMNS and inspected relevant installed package bodies. No unresolved top-level API signature mismatch found. FND_PROGRAM.INCOMPATIBILITY accepts the supplied named arguments and global type G (body 973–980, 1031–1032, 1056–1099). APPS has DBMS_LOCK execution access. DTRXI4 returned five enabled ATTRIBUTE19 contexts (29830, 31970, 36913, 36932, 36933). E03:815–831 gates that value on the target OU context. Verify the segment itself remains enabled on TTRXI. DTRXI4 metadata does not establish TTRXI patch parity.
- **Static checks.** 127 staging columns. All 120 input names and positions agree across E01, E02, S26 heading, parameters and serializer. This check cannot distinguish account from party or preference from primary flag. S02 has 30 remote templates and 58 positional bind occurrences. I found no bind-count or order mismatch. The link allowlist is at S02:529–563 and S26:360–394. Cursor closes are at S02:8801,8833,8884,8996–9001. All 29 SELECT templates returned zero as expected when wrapped in a zero-row count through @TMS with typed sample literals in place of binds and ID lists. The local UPDATE at S02:8732–8754 was inspected only. These probes test SQL resolution, not PL/SQL binding, data conversion or performance.
- **Lint.** Re-ran Enginatics lint on E00 and E03, exit 0. The additional S02/S26 pass returned eight naming or formatting notices, including legacy 30-byte identifier rules that do not establish a defect on the APEX database. ANSI joins persist in the APEX overlays, for example S26:1503–1505. I found no reason to block on formatting.
- **APEX 26.2.0+3479.** Checked parent callers on Pages 5, 40, 50 and 90. No broken callable signature identified. P1:1346–1355,1402–1403,1556–1560 route creation, refresh and extraction. P10:1095–1107,1361–1375,1444–1458,3334–3348,3509–3523 are display-only and query-only. Neither reviewed grid has a regionData row-save process. The upload is at P10:4632–4702. No static evidence of the proposed IG nulling problem. P60:920–926 matches [parent security](../sql/14_xxcr_sec_role_cap.sql) lines 154–157 and 262–268 for global admins. P60:1206–1236,1267–1295,1331–1353 checks the requested batch before fallback, generates the URL with a specific ID and rechecks authorization. S26:2031–2058 audits the request. This proves neither browser checksum acceptance nor transfer completion.
- **Read-only boundary.** Only SELECT statements were used for database inspection, using saved SQLcl connections because no database MCP endpoint was exposed. No kit script execution, compilation, DDL, DML, scheduler or concurrent requests, API writes, SQL*Loader, application import, authenticated UI test or workbook round trip. The brief's prior APEX validation is historical. No recovery action was necessary. The only deliverable is this report.

## 2. Overall v2 verdict

**HOLD — BLOCKERS REMAIN**

- GL_ACCOUNTS cannot resolve the SCN function used by three package entry points. Page 60 depends on one of them before rendering.
- All **4,455 of 4,455** included EXTEND_OU customers have unequal account and party IDs. The consumer reverses the pair.
- The current export predicates select **444 SHIP_TO payment assignments** that the importer explicitly refuses. Relationship reconciliation also expects a different identifier from the one the importer saves.
- A failed instance change can put old staging under a new target label. An error-only import can start from failed validation without a clean batch.
- Fix the contract and state transitions before a write-enabled rehearsal. Then run the five scenarios in Section 5 with a fresh TTRXI project.

## 3. Round 1 closure audit

Only incomplete items appear here. Section 4 gives the repair and failure example for each cross-reference.

| Round 1 | Status | Evidence and remaining gap |
|---|---|---|
| C-05 | PARTIALLY CLOSED | E00:32–71,82–110,112–122 seeds the plural lookup but directly changes disabled rows and commits before the final AR check. See M3. |
| C-08 | PARTIALLY CLOSED | S02:2830–2855,4359–4384,5752–5756 filters active profiles and S26:1574–1576,1663–1665 isolates amounts. S02:9018–9026 checks only row existence. E03:255–267 accepts inactive target profiles. See H6 and M1. |
| C-09 | STILL BROKEN | S26:2164–2168,2211–2228,2359–2376 can misidentify relationships, accept an unproven batch and verify the wrong values. S26:2552–2561 extends both diagnostic constraints. See B4, H2–H4 and H7. |
| C-10 | PARTIALLY CLOSED | S26:1167–1226,1930–1932 can send retries to changed scope or send ancestors alone. E03:1223–1241 can conflate namesakes. See H1, H8 and H9. |
| C-11 | STILL BROKEN | S26:919,946,1141 depends on unavailable access. S02:5115–5123,8309–8312,9388 can leave misleading project state or validation time. See B1, B3 and H10. |
| C-12 | STILL BROKEN | E03:392–398 allows ERROR on retry import, E03:1854–1879 gives both failure modes the same header. E03:345–353 rejects one literal production mode only. See B5 and H2. |
| C-13 | PARTIALLY CLOSED | S26:1448–1451 carries the survivor IDs. E03:528–539 checks the party site but ignores the selected location. See H7. |
| C-14 | PARTIALLY CLOSED | E03:401–450,694–712,1525,1754–1759 orders site uses correctly but permits unintended promotion and checks the wrong AR field. See H4 and H5. |
| C-15 | PARTIALLY CLOSED | E03:554–579,737–739,1352–1397 improve address, length and responsibility checks. E03:582–597,890–912,1617–1623 still skip material differences. See H3, H6–H8 and H13. |
| C-16 | PARTIALLY CLOSED | P60:917,1020,1371–1379 retains ambiguous dry-run wording, a split filter label and a missing active-project comparison. See M4 and L1. |
| C-18 | PARTIALLY CLOSED | E01:206–244, E03:1906–1920 and E04:289–291 contain guards. S02:13318–13319 has no final check, and S26:2538–2549 checks only its own package. See M2. |
| U-OPUS-2 | PARTIALLY CLOSED | S02:2792–2793,4321–4322 can send a null name. E03:742–757 never enters its fallback in that case. See H11. |
| U-KIMI-1 | PARTIALLY CLOSED | S26:1182–1195,1281–1288 enforces production ancestry and admin access. S26:2471–2480 can revive a superseded ancestor. See H1. |

All other Round 1 items are verified closed at source level or N/A under D-01–D-04. This includes the removal of NEW_ACCT under C-07 and account-level IBY under C-17. B2 and B4 concern the remaining EXTEND_OU and relationship contracts. B6 concerns non-BILL_TO site parents, distinct from excluded account-level rows.

## 4. New v2 findings and residual failure cases

Severity reflects the consequence after upstream defects are fixed. Each scenario is a source trace unless identified as a live SELECT result.

### Blocker

#### B1. The SCN dependency is unavailable to the package owner

**S26:264,919–926,944–960,1135–1151 · P60:1236–1238.** On QTRXAPX only the public synonym was visible for DBMS_FLASHBACK. I found no applicable EXECUTE grant or direct EXECUTE ANY PROCEDURE. Both the unqualified function and `select sys.dbms_flashback.get_system_change_number() from dual` returned **ORA-00904**. The same schema could count 4,455 customers using AS OF TIMESTAMP. DBMS_CRYPTO has a direct grant. Expect a definer-rights compilation failure at the SCN references. No package was compiled to manufacture a compiler diagnostic.

**Fix.** Have the DBA provide the approved direct privilege or an authorized narrow SCN accessor, then prove resolution as GL_ACCOUNTS before DDL. [Oracle documents the EXECUTE requirement](https://docs.oracle.com/en/database/oracle/oracle-database/26/arpls/DBMS_FLASHBACK.html). Retain one SCN for all seven staging sets. The project is locked separately. I found no inevitable ORA-01466 from creating the two export tables, which are outside the seven flashback reads. Test the first export after staging DDL and fail the whole export if the snapshot is unavailable.

#### B2. The CUSTOMER consumer reverses the account and party IDs

**S02:2509–2517,2556–2564 · S26:641,1372–1374,1401–1406 · E03:481–501,519–520.** Wire fields 17 and 18 contain account then party. The predicate asks for account = field 18 and party = field 17, together with the original account number. This fails the first verification pass for ordinary unequal IDs, leaving no usable parent for dependent rows. The live aggregate returned **4,455 / 4,455**.

```sql
select count(*) included,
       count(case when c.src_cust_account_id<>c.src_party_id then 1 end) unequal_ids
from xxcr_stg_customers c
where c.include_yn='Y' and c.action_code='EXTEND_OU'
```

**Fix.** In E03 compare hca.cust_account_id to r.src_ebs_id_1 and hca.party_id to r.src_ebs_id_2. Retain the active account, active party and account-number checks and the returned primary/secondary order. Add a round-trip fixture with unequal IDs.

#### B3. Failed re-extraction can relabel test staging as production

**P1:1548–1560,1604–1614,1628–1635 · S02:565–577,4974–5020,5115–5151 · S26:820–887,1135–1156,1947–1955.** Page 1 updates the source scope and project link. The job submission commits both before queue creation. A queue failure restores only status. A worker failure rolls back the replacement rows and records EXTRACT_ERROR. In either case old rows can remain under the new link. Readiness compares staging timestamps, never the successful extract's instance. An otherwise ready TMS project switched to ADG can yield a PTRXI-labelled CUTOVER. Catch-up also checks a changed OU while silently ignoring a changed instance selection.

**Fix.** Refuse a link or source OU change while staging exists until an explicit clear, or publish the new scope atomically with a successful full replacement. Reject mismatched catch-up selections and block export during failed or incomplete extraction. Checking status alone misses the queue-failure restoration path.

#### B4. Relationship reconciliation consumes the wrong primary key

**E03:1423–1458,1462–1482,1726–1734 · S26:1825–1839,2164–2168,2203–2227,2440–2442.** Both create and skip leave the two customer account IDs in the result. Verification searches CUST_ACCT_RELATE_ID for the first account ID. The pair guard rejects unrelated coincidences. A successful relationship therefore normally becomes MISSING_IN_EBS, prompting another retry. The APEX export join selects **3,446** relationships. Of **99,239** active DTRXI4 relationships, **zero** had CUST_ACCOUNT_ID equal to CUST_ACCT_RELATE_ID.

**Fix.** Keep both account IDs in locals. Use the installed overload returning x_cust_acct_relate_id (DTRXI4 ALL_ARGUMENTS subprogram 6, versus 5). Select that same ID for an existing active OU/pair. Compare relationship type and reciprocal flag as well as both direction flags on skip and verification. The current code stores all three flags but compares two.

#### B5. An error-only import can start from failed validation

**E03:87–91,310–311,392–398,1691–1697,1735,1751–1759,1854–1879 · E04:18 · Runbook:56–67.** A VALIDATE run that finishes with mixed results leaves an ERROR header, ERROR details, VALIDATED siblings and no NEW rows. IMPORT/Yes accepts exactly that state. For example, validation finds an inactive customer A. Its site also errors because the parent failed. Customer B passes. After A becomes active in EBS, IMPORT/Yes rechecks A and commits SKIPPED_EXISTS. The site now sees a ready parent and can create against it. B remains VALIDATED, leaving the header ERROR even if no ERROR details remain. A partial import also sets ERROR, contrary to the runbook. Once only VALIDATED siblings remain, both direct import paths can be blocked.

**Fix.** Simplest safe recovery is VALIDATE/Yes for ERROR and NEW, then normal IMPORT after the clean header. Disable direct IMPORT/Yes unless the header distinguishes a previously clean import attempt. Reject empty retries consistently, including VALIDATE/Yes on a completed batch, and update the SRS description and runbook. Retain LOADED and SKIPPED_EXISTS rows.

#### B6. The export includes payment rows the loader must reject

**S02:5978–6014 · S26:784–795,1846–1860 · E03:986–992,1502 · Runbook:5.** An included site-use parent satisfies export regardless of code. The loader requires BILL_TO. Using the full export joins and inclusion predicates on APEXQ_AWS returned **152 BILL_TO and 444 SHIP_TO** IBY rows. No AR method rows met these predicates. The equivalent non-BILL_TO profile amount count was zero. Correcting B2 alone still leaves hundreds of deterministic payment validation failures in this population.

**Fix.** Surface unsupported parent codes in Phase 1 with the affected count and an explicit resolution. Align readiness and export to the accepted BILL_TO scope for both payments and profile amounts. Do not silently drop requested assignments or redirect them to another site.

### High

#### H1. Retry scope can change, and reconciliation can revive a retired cutover

**[Parent Page 5](../applications/cust-rollout/cust-rollout/pages/p00005-bulk-remap-defaults.apx):434–455 · S02:1416–1444 · S26:1167–1195,1291–1296,1318–1324,2043–2058,2336–2344,2457–2480 · P60:983–992.** Page 5 changes the target OU and BSV in place. Retry compares project and environment but stamps today's scope onto yesterday's failed subset. Separately, reconciling a SUPERSEDED batch replaces its status, allowing it back into the ancestry check. Download still serves retired files although the run card advises regeneration at S26:1019–1024.

**Fix.** Compare normalized link, source OU, target OU and BSV null-safely against the parent. Require a fresh full batch on a scope change. Preserve SUPERSEDED through reconciliation and reject operational download or retry of retired or UUID-less batches. Retain historical visibility. Keep admin and readiness checks for production descendants.

#### H2. Missing header proof and unrecognized modes pass the wrong gates

**E01:35,45 · E03:325–353,363–380 · S26:2359–2378,2391–2406,2432–2442.** Production blocks only the exact DRY_RUN text. A null or unknown mode repeated consistently passes the comparison. The importer never validates the UUID. Reconciliation counts only non-null mismatching headers, so no header or a null UUID yields zero mismatches. Detail rows then attach by batch ID and sequence alone. A partial or recycled stage can supply unrelated evidence.

**Fix.** Require the exact allowed mode/instance matrix, a nonblank 32-hex UUID and consistent header scope. When details exist, require exactly one matching sequence-zero header with the local UUID, environment, OU and count. Compare detail type and staging key as well as sequence. Keep no-stage diagnostics separate from a broken batch.

#### H3. A live ID can verify the wrong business result

**S26:2099–2109,2140–2178,2211–2228,2393–2397,2426–2447.** A customer ID only has to be active. A site or use can belong to another account in the OU. A contact needs any active site role. IBY checks the assignment date alone. An expired AR assignment can verify by name. Expected N versus actual Y is never a mismatch. A partial staging read resets absent lines to PENDING but retains old request IDs and errors under a fresh check time. VALIDATED falls through to PENDING despite the dedicated STG_VALIDATED value.

**Fix.** Include frozen parent keys and expected values in the existing 16-row lookup. Verify actual account, party, site, use, role, payer, instrument, dates and requested flags as applicable. Reject incomplete stage sets before replacing evidence, or mark retained evidence as stale. Map VALIDATED explicitly and count it as pending. The 16 numeric binds plus optional OU bind balance at S26:2180–2197. There is no remote TABLE(collection) dependency.

#### H4. Primary ordering cannot protect a failed or absent primary

**S02:8430–8451 · E03:401–416,694–712,901–905,919–957,1717–1735,1754–1760 · S26:2211–2214.** The preflight rejects more than one Y. If the selected Y fails, the loop still processes the next N. DTRXI4 HZ_CUST_ACCOUNT_SITE_V2PUB:1391–1421 promotes it when no active primary exists. The row can commit and verify, then block the intended Y on retry. I found no simple double-count of live plus imported primaries. The defect is proceeding without the intended one. The installed contact-role uniqueness check at HZ_ACCOUNT_VALIDATE_V2PUB:10499–10510 does include inactive roles, consistent with E03:1254–1269.

**Fix.** Before creating N, establish that a live primary exists for this account, OU and code or fail the dependent row. Re-read the stored flag before commit and compare both directions in reconciliation.

#### H5. AR primary flag and IBY preference are different inputs

**S02:5949–5959,6013–6014,11964–11967 · S26:1896–1911 · E03:443–445,1525–1547,1558–1566.** AR extraction carries the actual primary flag and a null order. Both preflight and API assignment use order = 1, so a normal AR primary requests N. The reverse inconsistency can also make an intended secondary primary. This is a source fixture, not an observed AR row in the staging counts.

**Fix.** Use the explicit primary flag for AR throughout, including skip equality. Reserve order for IBY and reject conflicting editable inputs.

#### H6. Inactive profiles and duplicate Sheet 5 currencies can pass validation

**S02:9092–9107,11789–11834 · E03:255–267,907–911,960–974,1028–1058 · S26:2155–2159,2219–2222.** The target lookup does not require active status. An inactive BILL_TO profile can count as existing, matching limits can skip, and the inactive amount can verify. Separately, two included Sheet 5 rows can converge on USD for one site use. Both can validate against an absent profile. Import commits the first, then conflicts or reuses its ID for the second.

**Fix.** Reject an inactive-only or ambiguous target profile explicitly. Verify active profile, account, BILL_TO, currency and both limits. Enforce one included normalized currency per target site use in project validation and loader preflight. Keep Sheet 5 authoritative.

#### H7. A matching site can hide a different location, hold or accounting setup

**S02:9083–9090 · S26:1449–1451,1468,1566–1573 · E03:528–539,582–597,668–676,741,806–813,833–846,888–912.** A reused party site is checked against the party only. Its current location can differ from field 19. An existing account site returns early even when a requested screening hold differs from ATTRIBUTE11. A matching site use can pass with a different revenue account, payment term or BILL_TO link. A profile ID alone says nothing about the requested credit hold. H3 can mark these rows verified.

**Fix.** Require the frozen location on reuse. For existing rows compare the supplied material values, especially screening and credit holds, GL accounts, terms and BILL_TO. Raise a clear conflict for review, leaving existing EBS records untouched.

#### H8. Contact edits can disappear or be attached to a namesake

**S02:7011–7025,11714–11745 · S26:1731–1750 · E03:1163–1198,1223–1248,1272–1330,1372–1395.** Editing only email, phone or job title keeps REUSE_PERSON. The API path applies those fields only during new-person creation. The current staging count shows **2,779** included site-linked REUSE_PERSON rows with different source and target email. That measures divergence, not its origin or a completed import. On a no-email NEW_PERSON replay, matching names and module at the same site can select a different person and add responsibilities to that role.

**Fix.** Reject unsupported shared-person edits in upload and validation. Require an explicit supported new-person decision for a distinct person. Use a stable reference or fail an uncertain replay for review. Do not equate name plus absence of email with identity.

#### H9. A delta can succeed without its failed item or its outstanding children

**S26:1197–1229,1258–1279,1349–1353,1515–1519,1631–1635,1930–1932,2393–2397 · Runbook:67–68.** Selection starts from error statuses, then expands upward. If a failed amount is excluded, its included customer, site and use can remain and satisfy the nonempty test. If validation stopped before import, unaffected VALIDATED rows become PENDING and are absent from the child. A successful child then covers only part of the rollout. The parent is never reconciled by the child's batch ID.

**Fix.** Count emitted retry subjects separately from prerequisites. Reject zero subjects and report omitted subjects. Require a completed import attempt for a delta or route failed pre-import validation to a new full export. Show remaining parent work separately.

#### H10. Excel edits and warning sign-off can misstate validation freshness

**S02:11510–11535,11566–11616,12062–12097,8100–8114,8309–8312,9155,9329–9331,9388 · S26:820–854.** A collector-only or BILL_TO-link-only edit is written but is missing from the delta log. Applied-cell count can stay zero, suppressing the revision bump, sync, rescan and validation. Acknowledgment calls refresh_val_rollup, which stamps last_validate_at from existing findings without rerunning the rules. A later duplicate scan can therefore leave both timestamps current against an unvalidated edit. The timestamp check still blocks when the duplicate scan is stale.

**Fix.** Log every persisted edit, drive invalidation from actual changed rows and stamp last_validate_at only on successful full validation. Do not let a warning acknowledgment certify unrelated changes.

#### H11. Salesrep fallback happens after the source name has already been lost

**S02:2792–2793,2859–2861,3015,4321–4322,4388–4390,4547 · S26:1550 · E03:742–757.** Both extracts take only JRS.NAME. The resource-name fallback on the target runs only for a supplied name. APEXQ_AWS has **210** included site uses with a source salesrep ID and a null source name. A separately mapped target value may already cover some of them.

**Fix.** Resolve the same resource-name fallback during extraction and catch-up. Flag an unresolved populated source ID when no explicit target mapping exists.

#### H12. Reference data can come from the last project refreshed

**P1:715–718,762–765,834–837,1402–1403 · S02:700–702,928–935,955–978,1375–1394,4974–4983,8559–8564,8611–8615.** Refresh replaces both shared caches. Project A can validate, build a workbook or derive its ledger and COA after project B refreshes from a different instance. Matching numeric OU IDs conceal the switch.

**Fix.** Key both caches and their refresh, metadata, LOV, workbook and validation readers by normalized link. Until then, refuse mismatched cache provenance. Bind new-project OU choices to the new-project instance.

#### H13. IBY extraction and append order can change payment behavior

**S02:5937–5946,5964–5968,5992–5998 · S26:1860,1900,1913–1927,2174–2177 · E03:1597–1662,1735,1754–1759.** The source join lacks the funds-capture and customer-payment restrictions, and the duplicate key omits instrument type. A shared ID can suppress another instrument type. A new payer with priorities 2 then 1 can validate both, commit 2 and fail 1 against the new maximum. In exported order there are **three** non-increasing adjacent preferences among the 152 BILL_TO rows, partitioned by site use and type. Existing assignments bypass preference equality. These are risks, not proof of a target write.

DTRXI4 IBY_FNDCPT_SETUP_PUB:1410–1419,1460–1490,1499–1534 looks up an assignment, shifts priorities and can update an existing match. The importer lock at E03:1838–1844 covers this processor, not another application using the same payer. A concurrent insert between precheck and API can therefore violate create-only intent.

**Fix.** Match payer scope, payment function, flow, type and ID at extraction. Validate the whole proposed order against the existing set, reject duplicate priorities and sort ascending per payer/type. Freeze and compare priority on skips and reconciliation. Serialize payer changes with competing writers or restrict the run to a controlled write window. Check existing IDs, priorities and versions before row commit and roll back unexpected changes.

#### H14. Readiness can supersede a usable batch with a file EBS refuses

**S02:8495–8525,8732–8752,8952–8957 · S26:875–887,1147–1151,1281–1296 · E03:150–198,355–357,806–813.** A blank BSV skips the Phase 1 balancing check. Existing combinations need no posting flag there, and dynamic insertion can turn an absent combination into an acknowledgeable warning. EBS requires a BSV and an existing active detail posting combination. It does not create combinations. The older cutover is superseded before the discrepancy is known.

**Fix.** Apply the loader's header and GL requirements to readiness before supersession. Require a nonblank BSV and an existing posting CCID in the target COA. Keep a draft configuration possible while blocking an unusable export.

### Medium

#### M1. Inline credit controls do not agree

**S02:9010–9026,9751–9760,9944–9946,10230–10232,10807–10832,11144–11155,11488 · S26:856–873.** Any included Sheet 5 row suppresses VAL-309, even a different currency or amount. CUTOVER uses stricter comparisons. Excel styles distinguish inline cells but the generated sheets do not enforce cell locking. The upload guard does reject changed inline amounts.

**Fix.** Share the null-safe currency and amount predicate. Protect the reference cells while leaving intended inputs unlocked. Keep server-side rejection.

#### M2. A failed cleanup or invalid overlay can be missed during installation

**S02:1–8,9401–9417,13318–13319 · S26:13–17,187–256,258–264,2538–2549.** An unreachable qualifying project link re-raises from the single anonymous cleanup block after ending system-update mode. A failed block loses its local changes. Earlier DDL remains. Without a stop-on-error setting in the caller, SQLcl can continue to later statements. S02 has neither a final USER_ERRORS assertion nor local substitution protection for XML entities such as `&amp;`.

**Fix.** Disable substitution and stop on SQL errors at entry. Assert valid spec and body for each package. Preflight only the links required by the cleanup, report the failing link and verify the residual count before proceeding. Re-run the same cleanup after recovery. No evidence that it changes EBS tables.

#### M3. Lookup setup changes disabled rows outside the API

**E00:32–68,71–88,90–122.** The insert uses the lookup handler. An existing disabled row is reactivated by direct FND_LOOKUP_VALUES DML. The commit comes before the AR_LOOKUPS assertion, so a failed final assertion cannot undo the setup.

**Fix.** Fail with a precise setup instruction for an inactive existing code or use an approved supported maintenance API. Complete both verification steps before commit.

#### M4. Reconciliation can act on a stale selection from another project

**P60:1338–1345,1371–1379 · S26:2336–2344.** Reconciliation checks the operator's access to the batch's project but never compares it with the active project. A user authorized in both can update the wrong project's evidence. This does not grant access to an unauthorized project.

**Fix.** Reuse the download membership check on reconciliation and require the active project ID in the package comparison.

#### M5. Account edits can be accepted with no downstream effect

**S02:11135–11141,11220–11229,11240–11245 · S26:1374–1390 · E03:476–502.** The upload records changes such as account name and party name. CUSTOMER correctly only verifies an existing account. A completed rollout cannot deliver those changes.

**Fix.** Mark verification-only account attributes as reference data and reject edits to fields with no supported destination. Keep the existing account read-only.

### Low

#### L1. The filter label contains its own list delimiter

**P60:542–545,917,1020 · S26:1021–1024.** The static LOV uses a comma inside the errors label. It can produce an extra Errors option with no matching filter branch. All eight declared line statuses otherwise have a category. The dry-run label also says non-production although PTRXI validation-only is supported.

**Fix.** Use “Errors / Mismatches & Unconfirmed” as one label and describe the validation-only rule on PTRXI. Confirm the four return values in a rendered session.

## 5. Top five live TTRXI dress-rehearsal tests · Wave 2E

These tests are pending approval and fixes. Use fresh TTRXI data and an authorized nonproduction responsibility. No production import is needed.

| # | Scenario | Required evidence and pass criteria |
|---|---|---|
| 1 | Install and open Page 60 | Verify APEXQ_AWS grants and both package pairs, then repeat setup in the approved test edition. Check the three incompatibility pairs, SRS No default and MOAC denial for an unrelated OU. Simulate an unavailable cleanup link in an isolated test configuration. Installation must stop with a named cause. A valid run must render readiness from a consistent snapshot, including immediately after installation. |
| 2 | Change project, instance and role | Interleave two projects' cache refreshes, fail a repoint before worker startup and after startup, then attempt catch-up and export. No old rows may acquire a new environment. Exercise global admin, steward, approver and viewer in authenticated APEX. Change batch selection just before download. Check checksum handling, file hash, audit count, invalid ID, project switch and superseded batch behavior. |
| 3 | Round-trip the workbook and actual Linux loader | Use unequal customer and party IDs, a selected survivor, one altered inline limit, two currencies, a duplicate currency, an inactive profile and a collector-only change. Verify Sheet 5 authority, revision and fresh validation. Include BMP text, supplementary characters, embedded separators, decimals and a populated column 120. Compare raw bytes, parsed values, header UUID, counts and zero rejects. VALIDATE must create no EBS business data. |
| 4 | Exercise all seven passes and partial recovery | Include a SHIP_TO payment, a primary AR method without order, IBY 2 then 1, same numeric ID across types, an inactive contact primary, namesakes and a failing primary site use. Confirm unsupported rows fail before import. Attempt IMPORT/Yes after failed validation. After correction validate cleanly, interrupt import, recover and replay. Check actual customer, site, role, profile, relationship and assignment IDs, priorities, holds and unchanged pre-existing rows. |
| 5 | Reconcile and retry across boundaries | Use 15, 16 and 17 rows per lookup class and at least one relationship created plus one reused. Check absent/null/wrong UUID, partial staging, wrong parent, altered flag or amount, expired assignment, link failure and delayed visibility. Require exact verified, pending and error counts, preserved evidence after failure, diagnostic-only fallback without stage, no resurrection of retired batches, no cross-OU or ancestor-only retry and no duplicate creates. |

**Release decision.** Re-review the corrected files and rerun the read-only gates before authorizing Wave 2E. A clean lint result or matching column list cannot establish the business meaning of the IDs or a safe recovery path.
