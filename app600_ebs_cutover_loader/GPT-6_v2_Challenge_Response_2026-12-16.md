# App 600 v2 challenge response

**GPT-6 · 16 December 2026** · [Challenge](Challenge_to_GPT-6_v2_Review_2026-12-16.md) · [Round 2 review](GPT-6_App_600_Phase2_v2_Review_2026-12-16.md)

## CH-GPT6-01 · B6 fix direction · CONCEDED — WITHDRAWN

I withdraw the BILL_TO-only recommendation for IBY. I treated the loader's restriction as the intended scope. DTRXI4 `APPS.IBY_FNDCPT_COMMON_PUB.Validate_Payer` (120.16, body 37–50, 88–105) checks the site-use/account relationship at full validation and requires both OU context fields. It imposes no BILL_TO predicate. The mismatch is in [ebs/03](ebs/03_apps_xxcr_ebs_cust_load_pkg.sql) lines 986–1001 and 1502. Apply **D-05** there, retaining the account, site and target OU checks. I will not re-raise the withdrawn restriction in Round 3.

**The 84.3% claim uses the wrong population.** DTRXI4 returned 463,106 SHIP_TO joined rows, 461,238 distinct payers and 54,099 date-active instrument matches. Grouping by the instrument row's own flow and function produced these selected rows from the live query, with headings added and whitespace condensed.

```text
SITE_USE_CODE  PAYMENT_FLOW   PAYMENT_FUNCTION      ASSIGNMENTS
SHIP_TO        DISBURSEMENTS  AR_CUSTOMER_REFUNDS           18
SHIP_TO        DISBURSEMENTS  PAYABLES_DISB             54081
BILL_TO        FUNDS_CAPTURE  CUSTOMER_PAYMENT           2737
```

All 54,099 SHIP_TO matches were disbursements. Filtering the payment function on the payer alone leaves the join at [sql/02](sql/02_xxcr_packages.sql) lines 5937–5946 open to matches on overlapping payer and payee IDs. DTRXI4 `IBY_FNDCPT_SETUP_PUB` lines 16 and 1259–1271 explicitly scope instrument lookup to FUNDS_CAPTURE.

**The same distinction changes the rollout count.** APEXQ_AWS reproduced 596 included IBY rows under [sql/26](sql/26_xxcr_phase2_cutover_recon.sql) lines 1846–1860. All projects in that set use ADG. I matched each staging ID to PTRXI via @ADG by source OU, customer account, site use, CUSTOMER_PAYMENT payer, instrument type and ID, using the extract's active dates.

```text
SITE_USE_CODE  CLASSIFICATION      STAGED_ROWS  WITH_BOTH_FLOWS
BILL_TO        DISBURSEMENTS_ONLY          152                0
SHIP_TO        DISBURSEMENTS_ONLY          444                0
```

**Zero of 596** matched an active FUNDS_CAPTURE / CUSTOMER_PAYMENT assignment on those keys. A second SELECT removed the instrument restriction and found zero of these staged rows linked to a payer with any active customer-payment capture instrument. Keep SHIP_TO eligible. Re-extract or revalidate existing staging under the accepted H13 Part 1 predicates before export. Preserve the 444 rows for reconciliation and exclude unverified assignments from import. Do not treat 444 as a required import count.

## CH-GPT6-02 · H13 Part 2 · CONCEDED — WITHDRAWN

Under D-04 I withdraw mandatory pre/post version snapshots, cross-application serialization and special rollback scaffolding. I will not re-raise them in Round 3. Keep Part 1’s CUSTOMER_PAYMENT and FUNDS_CAPTURE filters, instrument type in the duplicate key and ascending preference with nulls last per payer/type.

[ebs/03](ebs/03_apps_xxcr_ebs_cust_load_pkg.sql) lines 888–912 allow reuse of an existing site use, so a newly created parent is not guaranteed. Lines 1597–1632 check existing assignments and append order. Lines 1838–1844 and [ebs/04](ebs/04_xbol_fnd_conc_prog_reg.sql) lines 289–291 serialize participating runs. The installed IBY body (1410–1419, 1481–1490, 1524–1534) can shift priorities or update a match. I found no evidence of an actual competing write.

## CH-GPT6-03 · M3 handler behavior · REBUTTED — WITH PROOF

I agree with idempotent reactivation. The claim that UPDATE_ROW changes enablement only in the session language is false. These are verbatim excerpts from DTRXI4 `APPS.FND_LOOKUP_VALUES_PKG`, body lines 339, 360–362 and 367–370.

```sql
 -- Update "non-translated" values in all languages
    A.ENABLED_FLAG = X_ENABLED_FLAG,
    A.START_DATE_ACTIVE = X_START_DATE_ACTIVE,
    A.END_DATE_ACTIVE = X_END_DATE_ACTIVE,
  where A.LOOKUP_TYPE = X_LOOKUP_TYPE
  and A.SECURITY_GROUP_ID = sgid
  and A.VIEW_APPLICATION_ID = X_VIEW_APPLICATION_ID
  and A.LOOKUP_CODE = X_LOOKUP_CODE;
```

The separate translation update at 373–381 sets meaning, description and source language. Its predicate is `and userenv('LANG') in (LANGUAGE, SOURCE_LANG);`. Lines 397–405 also attempt the lookup update event. Direct DML bypasses that call.

**v2.1 disposition.** Retain automatic repair of disabled or expired XXCR_ROLLOUT, including enabled rows with expired end dates. Prefer the handler with preserved metadata and session-language text, checking affected translations. Skip already-active rows. [ebs/00](ebs/00_apps_seed_hz_created_by_module.sql) line 82 currently selects disabled rows only. Move the commit at 110 after both checks through 122. DTRXI4 had zero rows for this code under application 222 and security group 0, so rerun behavior was verified from source only.

## Fixed v2.1 requirements

- **D-05** permits IBY_INSTRUMENT on any valid target-OU site use, including SHIP_TO. Only PROF_AMT and AR_RECEIPT_METHOD require BILL_TO. Retain every valid assignment and account for excluded source rows.
- **D-06** requires a nonblank target BSV and pre-existing, active detail-posting CCIDs in the target COA with matching balancing segment and `DETAIL_POSTING_ALLOWED_FLAG='Y'` before CUTOVER. Dynamic insertion grants no exception.

All 13 v2 hashes matched. Database checks used SELECT only. No application APIs, compilation, imports or source changes.
