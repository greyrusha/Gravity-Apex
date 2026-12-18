# App 600 Phase 2 · v2.1 independent Round 3 pre-deployment review

## 1. Audit Metadata & SHA-256 Verification

**GPT-6 · 2026-12-16 · App 600 CUST-ROLLOUT · Wave 2E decision**

I read the [Round 3 brief](Model_Review_Brief_v2.1_2026-12-16.md), then hashed the raw files before reviewing source. **31/31 SHA-256 matches, 31/31 line counts, 28,844 lines.** All 23 APEX overlays are included. S26 has exactly 2,800 lines. The table gives the actual digests and defines the file keys used with 1-based line numbers below.

The review used only the kit, relevant parent SQL and application sources, my own Round 2 [review](GPT-6_App_600_Phase2_v2_Review_2026-12-16.md) and [response](GPT-6_v2_Challenge_Response_2026-12-16.md), Oracle references and the SELECT evidence below. No peer reviews, challenges or consolidation were consulted. D-01 through D-06 and the withdrawn recommendations remain settled.

<details>
<summary>Verified inventory and file keys · all match §2</summary>

| # | Key | Source relative to the kit | Lines | SHA-256 on disk |
|---:|---|---|---:|---|
| 1 | E00 | [ebs/00_apps_seed_hz_created_by_module.sql](ebs/00_apps_seed_hz_created_by_module.sql) | 240 | `fa06d3dfd33dbf18105bc48f5172adbc2ec496c619b624190dccc84d75dc6ca1` |
| 2 | E01 | [ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql](ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql) | 255 | `68015be61ff9fe82215c60061f8443e48917b2fa02eed2a947d29d70969879eb` |
| 3 | E02 | [ebs/02_xxcr_ebs_cust_load.ctl](ebs/02_xxcr_ebs_cust_load.ctl) | 141 | `8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c` |
| 4 | E03 | [ebs/03_apps_xxcr_ebs_cust_load_pkg.sql](ebs/03_apps_xxcr_ebs_cust_load_pkg.sql) | 2095 | `4ab89e420cbd877a58657da3b94471a870202bec7c0cb96c9d2af3fd06d2e394` |
| 5 | E04 | [ebs/04_xbol_fnd_conc_prog_reg.sql](ebs/04_xbol_fnd_conc_prog_reg.sql) | 309 | `01fc4b31a82b12d9815720e6c38daf38a8ee7664298adacb9006629076e34971` |
| 6 | Runbook | [ebs/README_EBS_CUTOVER_DEPLOY.md](ebs/README_EBS_CUTOVER_DEPLOY.md) | 78 | `b1a1257de4876ff29c845b8356f848669fea217107ead752940978baab8ad2c4` |
| 7 | S02 | [sql/02_xxcr_packages.sql](sql/02_xxcr_packages.sql) | 13872 | `045268bd5ef2704a42de2036f1fd3f2a1e9d86880333c1f18574fa660091732e` |
| 8 | S26 | [sql/26_xxcr_phase2_cutover_recon.sql](sql/26_xxcr_phase2_cutover_recon.sql) | 2800 | `a2134fe4d35424a2a2edd7b0fb9e06646d62e8e2169ed7d81f3f14754aec0e26` |
| 9 | P0 | [apexlang/cust-rollout/pages/p00000-global-page.apx](apexlang/cust-rollout/pages/p00000-global-page.apx) | 104 | `14b0462c22f778c55de213592564eca9386ce24e7576d6d359f6fc1b37fcf56d` |
| 10 | P1 | [apexlang/cust-rollout/pages/p00001-home.apx](apexlang/cust-rollout/pages/p00001-home.apx) | 1751 | `5fed20a246f2c7a4331685f012be3910b5952b43da909f225b46b7f4f7b1bfdd` |
| 11 | P5 | [apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx](apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx) | 570 | `ca99894f73774aba7e538d98537f8e35e0de6a31f3211edec8bf9abfe691642c` |
| 12 | P10 | [apexlang/cust-rollout/pages/p00010-customers-sites.apx](apexlang/cust-rollout/pages/p00010-customers-sites.apx) | 4705 | `bfd4d051bf107a1993a0a3399c15b625a34ec300dad86a53545718e27ebbaeee` |
| 13 | P60 | [apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx](apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx) | 1410 | `fced893bb4c02950d2d7b405a42d1fa62fbf049becdd6d373110676f602c72b0` |
| 14 | Menu | [apexlang/cust-rollout/shared-components/lists/navigation-menu.apx](apexlang/cust-rollout/shared-components/lists/navigation-menu.apx) | 127 | `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` |
| 15 | LOV15 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx) | 21 | `dc4b0b74e858e6df12603c0d82554d6043a2b80272aa45c175cd4df4ff41134f` |
| 16 | LOV16 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx) | 21 | `a9c654864f6b1f3fbb5b608d87580044a40eba14bbc69bb30bc2bf17de94aaa7` |
| 17 | LOV17 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx) | 21 | `6b306775ed21714627ede2ba2045719eb655156a87c7fc03475d94a56e2bf69f` |
| 18 | LOV18 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx) | 21 | `f38e5fc482613f9f28ced2898a9e27f98405db5e18e78cdf7c8e1a6523f8f20b` |
| 19 | LOV19 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx) | 21 | `7f10c35eea080f040ed1076349a12855e5830c2cf484bdb12e79c7065c45c6af` |
| 20 | LOV20 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx) | 21 | `685abfc08166cd64018fdd53356fd65a1162d17c270739a99a11733203f90683` |
| 21 | LOV21 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx) | 21 | `4792b36a2169976cdb4db342c94fca480c3ceec1d0e9b891c6de8ffa92b3fbcf` |
| 22 | LOV22 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx) | 21 | `74660bc7d96824261bb584145b2c8c96b2a06c22128be2b5c83d4bb92abcbd90` |
| 23 | LOV23 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx) | 21 | `892ef9daf4eea02e31f693434c3175ffa65b92a5f165cdea23077955db62aa0e` |
| 24 | LOV24 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx) | 31 | `6988e980ce3ed4a433dc3f2c2d5aa3608a5db27e7ff48085ee4ca72ef525e4ca` |
| 25 | LOV25 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx) | 21 | `3b505835c909838e1b3ff3ca57d8689082d8a9e2d6c241a7f6ebb115c811da59` |
| 26 | LOV26 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx) | 21 | `34a662ee21162b1da93183f56b0c187553cdc4474331a3a9561225b370950eab` |
| 27 | LOV27 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx) | 21 | `b96b430f1cbace499de0cc09cf4854585a409fc1d930e1a11a0fde9962b28df2` |
| 28 | LOV28 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx) | 31 | `6931398ff6e07544fb0dd80a8e7d03819898f59f289e83779af781f61c36f86b` |
| 29 | LOV29 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx) | 21 | `dfa6fbc6b3efbdb7f1153d4baaed80e6f51ae0bf6712ef0ae22c09761eee338b` |
| 30 | LOV30 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx) | 31 | `d5f4f9916a48c92f4a2e0b83b4b0b056751a1e026a2c8c7797b844f624fff80a` |
| 31 | LOV31 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx) | 21 | `5b33666cd4c3a2c8f428e925747c3d7a6b7ea95aec2ebba7498eb9636e29f74c` |

</details>

**Scope of proof.** Static review plus read-only checks against existing databases. E00 and E03 passed the installed Enginatics lint script again. I independently compared E01 fields, E02 input fields, S26 header, formal parameters and serialized arguments. All 120 names matched in order. All six decimal expressions specify the same NLS characters. The S02 remote SQL review matched 58 bind positions in 30 link templates and checked 24 bulk-collect projection widths. These checks do not compile embedded PL/SQL. The brief's 25 checks and assembled APEX validation are author-reported. I did not compile, install, import, run SQL*Loader, submit requests, invoke business APIs, exercise the browser or test recovery. No existing files changed.

**Transaction review.** S26:982–1005 starts the autonomous reader with `SET TRANSACTION READ ONLY`, reads the project and readiness in that transaction and ends it on each path. S26:1186–1241 starts the autonomous writer with `SET TRANSACTION ISOLATION LEVEL SERIALIZABLE` before authorization and the project lock at 1261–1266. Readiness, row selection, supersession, BLOB, counts and audit share the writer transaction through 2225. The parent [security package](../sql/14_xxcr_sec_role_cap.sql) at 89–99 inserts the audit without committing. S26:2227–2248 rolls back and translates -54 and -8177 to -20609. No flashback reference remains. The display and export are separate snapshots. Export recomputes eligibility and cannot see uncommitted caller edits. Its successful commit survives a later page rollback. This is consistent with Oracle's [transaction rules](https://docs.oracle.com/en/database/oracle/oracle-database/26/sqlrf/SET-TRANSACTION.html) and [autonomous transaction semantics](https://docs.oracle.com/en/database/oracle/oracle-database/26/lnpls/autonomous-transactions.html). Runtime contention, caller visibility and privileges still need rehearsal.

**Other §5 checks.** I traced the following changes through their callers. Exceptions and residual failures are in §§3–4.

- E00:55–91,93–203,205–237 uses the lookup handlers and commits after both assertions. E03:358–425,542–555,1590–1644 checks the environment, UUID, mode and customer account/party in wire order, and uses the six-argument relationship overload with the returned relationship ID. E04:289–291 retains the loader/importer incompatibilities.
- E03:256–280,461–508,895–904,1119–1135,1688–1716 enforces active profile lookup, duplicate-currency preflight and symmetric AR primary checks. Only AR receipt methods and profile amounts require BILL_TO. S02:6321–6327,6379–6387 filters customer capture and includes instrument type in deduplication. S02:9138–9161,9351–9372 and E03:151–198 require posting CCIDs on the resolved-COA path. S02:9431–9484 adds VAL-310 and VAL-311.
- S02:51–76,850–865,1085–1132,1175–1182,9946–9950 partitions refreshed caches, reads and workbook lists by link. All 17 LOV queries use the project link at lines 8–13. Order type, receipt method and tax also check OU. Warehouse has no OU filter. P5:123–127 and P1:717–725,770–778,848–856,1421–1425 scope OU lists and counts. P1:1373,1541–1550,1595–1604 uses TMS by default, delegates preparation and checks catch-up instance.
- P60:540–545,917–946,1020,1205–1217,1351–1366,1388–1392,1404–1407 implements the corrected filter, stage-validated view, switch handling, paired redirect items, project comparison and four-request condition. S26:2545–2648 reads the remote header and details together, checks count, sequence, type and staging key, then replaces evidence at 2650–2699. S26:1313–1431,2084–2148 rejects nonterminal parents, missing retry subjects and absent staged ancestors, including referenced BILL_TO sites. Runbook:68 needs a distinction between failed validation and partial import.

**Live evidence.** SQLcl saved connections resolved to QTRXAPX/GL_ACCOUNTS and DTRXI4/APPS. The APEX host listed ADG, TMS and TMS_DTRXI4. TMS returned global name TTRXI and version 19.0.0.0.0. I used ADG for source comparisons and DTRXI4 directly for signature checks. I did not query via TMS_DTRXI4. On TMS, UPDATE_ROW has 30 parameters and CREATE_CUST_ACCT_RELATE has five- and six-argument forms with the new OUT ID at position 3 in the latter. DTRXI4 confirmed the named arguments. The host had three EXTRACTED ADG projects, no XXCR_EXPORT_BATCHES object and neither new project provenance column. Counts below describe pre-upgrade data at query time and can include the same business entity in several projects. They do not predict the number of failed imports.

<details>
<summary>Read-only query log · SELECT statements grouped by connection, with repeated identity checks shown once</summary>

```sql
-- First query in each SQLcl session
select sys_context('USERENV','DB_NAME')||'/'||sys_context('USERENV','SESSION_USER') from dual;

-- DTRXI4 / A
select lower(package_name||'.'||object_name)||'/'||subprogram_id||' '||listagg(lower(argument_name)||':'||lower(nvl(type_subname,data_type))||case when defaulted='Y' then '?' end,',') within group(order by position)
  from all_arguments where owner='APPS' and package_name in ('FND_LOOKUP_VALUES_PKG','FND_MSG_PUB','MO_GLOBAL','FND_FILE','HZ_LOCATION_V2PUB','HZ_PARTY_SITE_V2PUB','HZ_CUST_ACCOUNT_SITE_V2PUB','HZ_CUSTOMER_PROFILE_V2PUB','HZ_CONTACT_POINT_V2PUB','HZ_PARTY_V2PUB','HZ_PARTY_CONTACT_V2PUB','HZ_CUST_ACCOUNT_ROLE_V2PUB','HZ_CUST_ACCOUNT_V2PUB','HZ_PAYMENT_METHOD_PUB','IBY_FNDCPT_SETUP_PUB','FND_PROGRAM','FND_FLEX_DSC_API')
  and object_name in ('UPDATE_ROW','INSERT_ROW','GET','INIT','CHECK_ACCESS','SET_POLICY_CONTEXT','PUT_LINE','CREATE_LOCATION','CREATE_PARTY_SITE','CREATE_CUST_ACCT_SITE','CREATE_CUST_SITE_USE','CREATE_CUSTOMER_PROFILE','CREATE_CUST_PROFILE_AMT','CREATE_CONTACT_POINT','CREATE_PERSON','CREATE_ORG_CONTACT','CREATE_CUST_ACCOUNT_ROLE','CREATE_ROLE_RESPONSIBILITY','CREATE_CUST_ACCT_RELATE','CREATE_PAYMENT_METHOD','SET_PAYER_INSTR_ASSIGNMENT','PROGRAM_IN_GROUP','ADD_TO_GROUP','DELETE_INCOMPATIBILITY','INCOMPATIBILITY','EXECUTABLE_EXISTS','EXECUTABLE','PROGRAM_EXISTS','REGISTER','PARAMETER_EXISTS','PARAMETER','SET_SESSION_MODE','MODIFY_SEGMENT','REQUEST_GROUP_EXISTS')
  and data_level=0 group by package_name,object_name,subprogram_id order by 1;
select table_name||' '||listagg(column_name,',') within group(order by column_id) from all_tab_columns where owner in ('AR','APPLSYS')
  and table_name in ('HZ_CUST_ACCT_RELATE_ALL','FND_CONCURRENT_PROGRAM_SERIAL','HZ_CUST_PROFILE_AMTS')
  group by table_name;

-- APEXQ_AWS / B
select table_name||'.'||column_name||' '||data_type||' '||data_length from user_tab_columns where table_name like 'XXCR%'
  order by 1;
select table_name||' '||constraint_name||' '||search_condition_vc from user_constraints where table_name in ('XXCR_PROJECTS','XXCR_EBS_OU_CACHE','XXCR_STG_PAYMENT_INSTR')
  and constraint_type='C';
select db_link from all_db_links where regexp_like(db_link,'^(ADG|TMS|TMS_DTRXI4)([.]|$)');
select db_link_name,status,count(*),count(last_extract_at) from xxcr_projects group by db_link_name,status;
select assignment_source,count(*),count(user_updated_at),count(stg_site_use_id) from xxcr_stg_payment_instr
  group by assignment_source;
select trigger_name,table_name,status from user_triggers where table_name like 'XXCR%';
select global_name from global_name@tms;
select version from v$instance@tms;

-- APEXQ_AWS / C
select name||':'||line||' '||rtrim(text) from all_source@tms where owner='APPS' and type='PACKAGE BODY'
  and name='HZ_CUST_ACCOUNT_SITE_V2PUB' and line between 1380 and 1430 order by line;
select package_name,object_name,subprogram_id,count(*),max(case when argument_name='X_CUST_ACCT_RELATE_ID' then position end)
  from all_arguments@tms where owner='APPS' and package_name in ('FND_LOOKUP_VALUES_PKG','HZ_CUST_ACCOUNT_V2PUB')
  and object_name in ('UPDATE_ROW','CREATE_CUST_ACCT_RELATE') and data_level=0 group by package_name,object_name,subprogram_id;
select count(*) uses_without_credit, count(case when su.tgt_overall_credit_limit is null and su.tgt_trx_credit_limit is null then 1 end) parent_only
  from xxcr_stg_site_uses su, xxcr_stg_customers c where su.project_id=c.project_id and su.stg_cust_id=c.stg_cust_id and su.include_yn='Y'
  and su.tgt_site_use_code='BILL_TO' and (su.tgt_overall_credit_limit is not null or su.tgt_trx_credit_limit is not null or c.tgt_overall_credit_limit is not null or c.tgt_trx_credit_limit is not null)
  and not exists (select 1 from xxcr_stg_profile_amts pa where pa.project_id=su.project_id and pa.stg_site_use_id=su.stg_site_use_id
  and pa.include_yn='Y' and (pa.tgt_overall_credit_limit is not null or pa.tgt_trx_credit_limit is not null));
select count(*) from xxcr_stg_contacts ct where ct.include_yn='Y' and ct.src_person_party_id is not null
  and decode(lower(trim(ct.tgt_email_address)),lower(trim(ct.src_email_address)),0,1)=1;
select count(*),count(case when tgt_primary_flag='N' then 1 end) from (select su.project_id,su.stg_cust_id,su.tgt_site_use_code,max(su.tgt_primary_flag) tgt_primary_flag
  from xxcr_stg_site_uses su where su.include_yn='Y' group by su.project_id,su.stg_cust_id,su.tgt_site_use_code);
select count(*) from xxcr_stg_payment_instr pm,xxcr_projects p where pm.project_id=p.project_id and p.db_link_name='ADG'
  and pm.assignment_source='IBY_INSTRUMENT' and pm.include_yn='Y' and not exists (select 1 from apps.iby_pmt_instr_uses_all@adg piu,apps.iby_external_payers_all@adg ep
  where ep.ext_payer_id=piu.ext_pmt_party_id and piu.payment_flow='FUNDS_CAPTURE' and ep.payment_function='CUSTOMER_PAYMENT'
  and ep.org_type='OPERATING_UNIT' and ep.acct_site_use_id=pm.src_site_use_id and ep.cust_account_id=pm.src_cust_account_id
  and ep.org_id=p.src_org_id and piu.instrument_id=pm.src_instrument_id and piu.instrument_type=pm.instrument_type);

-- APEXQ_AWS / D
select n, nvl(to_char(to_number(n default null on conversion error,'9999999999999999999999999999D9999999999','NLS_NUMERIC_CHARACTERS=''.,'''),'TM9'),'INVALID')
  from (select '1.12345678901' n from dual union all select '12345678901234567890123456789' from dual union all select '12.34'
  from dual);
select count(*) from xxcr_stg_contacts ct where ct.include_yn='Y' and ct.src_person_party_id is not null
  and decode(lower(trim(ct.tgt_email_address)),lower(trim(ct.src_email_address)),0,1)=1;
select table_name,column_name,data_precision,data_scale from user_tab_columns where table_name='XXCR_STG_PROFILE_AMTS'
  and column_name in ('TGT_OVERALL_CREDIT_LIMIT','TGT_TRX_CREDIT_LIMIT');
select count(*) from xxcr_projects where last_validate_at>=updated_at and last_dup_scan_at is not null;
select name,line,trim(text) from user_source where name='XXCR_STG_SU_BIU_TRG' and regexp_like(text,'updated_at|is_system_update','i')
  order by line;
select table_name,column_name from all_tab_columns@tms where owner='AR' and table_name in ('HZ_CUST_ACCOUNT_ROLES','HZ_CUST_SITE_USES_ALL','HZ_CUST_ACCT_SITES_ALL')
  and column_name in ('ATTRIBUTE11','PRIMARY_FLAG','ECE_TP_LOCATION_CODE','GL_ID_FREIGHT','GL_ID_TAX','PARTY_ID');
select count(*) from xxcr_stg_site_uses where include_yn='Y' and src_salesrep_id is not null
  and tgt_salesrep_name is null;

-- APEXQ_AWS / E
select line||' '||rtrim(text) from all_source@tms where owner='APPS' and type='PACKAGE BODY' and name='HZ_CUST_ACCOUNT_SITE_V2PUB'
  and line between 1305 and 1379 order by line;
select count(*) from xxcr_stg_site_uses su, xxcr_stg_customers c where su.project_id=c.project_id and su.stg_cust_id=c.stg_cust_id
  and su.include_yn='Y' and c.include_yn='Y' and su.tgt_site_use_code='BILL_TO' and su.tgt_overall_credit_limit is null
  and su.tgt_trx_credit_limit is null and (c.tgt_overall_credit_limit is not null or c.tgt_trx_credit_limit is not null) and not exists (select 1
  from xxcr_stg_profile_amts pa where pa.project_id=su.project_id and pa.stg_site_use_id=su.stg_site_use_id);
select count(*),count(case when p.src_org_id=p.tgt_org_id then 1 end) from xxcr_projects p;
select count(*) from xxcr_stg_acct_relates r,apps.hz_cust_accounts@adg a,apps.hz_parties@adg h where r.include_yn='Y'
  and a.cust_account_id=r.src_related_cust_acct_id and a.party_id=h.party_id and (a.status<>'A' or h.status<>'A');
select count(*) from xxcr_stg_site_uses where include_yn='Y' and src_salesrep_id is not null
  and tgt_salesrep_name is null;

-- APEXQ_AWS / F
select count(*),count(nvl(jrs.name,jre.resource_name)),count(case when su.src_salesrep_id=-3 then 1 end)
  from xxcr_stg_site_uses su, xxcr_projects p, apps.jtf_rs_salesreps@adg jrs, apps.jtf_rs_resource_extns_vl@adg jre
  where su.project_id=p.project_id and p.db_link_name='ADG' and su.include_yn='Y' and su.src_salesrep_id is not null
  and su.tgt_salesrep_name is null and jrs.salesrep_id(+)=su.src_salesrep_id and jrs.org_id(+)=p.src_org_id
  and jre.resource_id(+)=jrs.resource_id;
select count(*) from xxcr_stg_site_uses su,xxcr_projects p where su.project_id=p.project_id and su.include_yn='Y'
  and su.src_salesrep_id is not null and su.tgt_salesrep_name is null and su.src_salesrep_id>0;
select db_link_name,count(*),count(tgt_coa_id),count(tgt_org_id),count(tgt_bsv) from xxcr_projects
  group by db_link_name;
select count(*) from user_objects where object_name='XXCR_EXPORT_BATCHES';
select count(*) from user_tab_columns where table_name='XXCR_PROJECTS' and column_name in ('EXTRACTED_DB_LINK_NAME','EXTRACTED_SRC_ORG_ID');
select count(*),count(distinct org_id) from xxcr_ebs_ou_cache;
select count(*) from xxcr_ebs_ref_lovs;

-- APEXQ_AWS / G
select su.tgt_site_use_code,count(*) from xxcr_stg_profile_amts pa,xxcr_stg_site_uses su where su.stg_site_use_id=pa.stg_site_use_id
  and pa.include_yn='Y' and su.include_yn='Y' group by su.tgt_site_use_code;
select count(*) from xxcr_stg_contacts where include_yn='Y' and src_person_party_id is not null and trim(tgt_email_address) is not null
  and not regexp_like(trim(tgt_email_address),'^[^@\s]+@[^@\s]+\.[^@\s]+$');
select count(*),count(case when r.related_stg_cust_id is null then 1 end) from xxcr_stg_acct_relates r,xxcr_stg_customers c,apps.hz_cust_accounts@adg a,apps.hz_parties@adg h
  where r.include_yn='Y' and c.stg_cust_id=r.stg_cust_id and c.include_yn='Y' and c.action_code='EXTEND_OU'
  and a.cust_account_id=r.src_related_cust_acct_id and a.party_id=h.party_id and (a.status<>'A' or h.status<>'A');
select count(*) from xxcr_stg_payment_instr pm,xxcr_stg_site_uses su,xxcr_stg_sites s,xxcr_stg_customers c where pm.include_yn='Y'
  and c.include_yn='Y' and c.action_code='EXTEND_OU' and su.include_yn='Y' and s.include_yn='Y' and c.stg_cust_id=pm.stg_cust_id
  and su.stg_site_use_id=pm.stg_site_use_id and su.stg_site_id=s.stg_site_id and pm.assignment_source='IBY_INSTRUMENT';

-- APEXQ_AWS / H
select count(*),count(case when not regexp_like(trim(tgt_email_address),'^[^@\s]+@[^@\s]+\.[^@\s]+$') then 1 end),count(case when not regexp_like(trim(tgt_email_address),'^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$') then 1 end)
  from xxcr_stg_contacts where include_yn='Y' and src_person_party_id is not null and trim(tgt_email_address) is not null;
select case when regexp_like('sales@example.invalid','^[^@\s]+@[^@\s]+\.[^@\s]+$') then 'PASS' else 'FAIL' end sales_test,case when regexp_like('abc@example.invalid','^[^@\s]+@[^@\s]+\.[^@\s]+$') then 'PASS' else 'FAIL' end abc_test
  from dual;
```

</details>

## 2. Overall `v2.1` Verdict

**HOLD — BLOCKERS REMAIN**

The review found 14 unresolved Round 2 items and 15 additional findings, including one compile blocker.

E03 cannot compile as written on the TTRXI 19c target. Fix N01 first. Before permitting any clone import, close the interrupted-validation path, prove cleanup completeness and prevent unintended primary and relationship choices. A clean lint result cannot establish these properties. No production authorization is implied by a future clone pass.

## 3. Round 2 Closure Audit

Only accepted items with remaining defects appear below. Severity reflects the remaining failure. Section 4 lists separate findings.

### B3 · PARTIALLY CLOSED · High — Legacy staging inherits unproven provenance

**S02:75–86,5347–5356,5378–5416 · S26:805–809,934–977.** The new full-extract path guards a staged change and records successful provenance. The upgrade, however, fills a missing extract identity from the **current** link and source OU if a timestamp or even one staged customer exists. A previously mislabelled but EXTRACTED project therefore passes the new equality test. No validation timestamp is invalidated by that backfill. S26:318–321 only touches projects with counted cleanup deletions. Prior validation can predate the new rules. Current projects all report ADG. I found no evidence that one was actually mislabelled.

**Fix.** Backfill only from trustworthy successful-extract evidence. Leave unknown scope blocked until a fresh extract, and invalidate old validation once on migration. Never use an inferred link to delete inherited rows.

### B5 · PARTIALLY CLOSED · High — A failed revalidation can inherit the previous clean header

**E03:323–324,415–425,1845–1857,1885–1903,2017–2051,2064–2073 · Runbook:56–67.** Begin with a clean VALIDATED header. Rerun VALIDATE/N. Row A commits ERROR. A lock on B raises outside the per-row handler, so the final header update never runs. Rollback cannot undo A's commit. The old header remains VALIDATED with zero NEW and one ERROR, exactly the conditions for IMPORT/Y. Normal completion of a failed validation does set ERROR. Interruption is the gap.

**Fix.** Persist a non-importable header before processing a validation pass under the processor lock. Publish VALIDATED only after clean completion. Preserve the valid partial-import retry path and keep completed batches terminal.

### H1 · PARTIALLY CLOSED · High — Retired production files remain operational

**S26:1139–1145,1313–1341,1444–1449,2273–2294,2557–2570 · P1:1673–1677 · S02:2052–2114,5347–5356,5378–5393 · P60:983–992.** A new CUTOVER supersedes earlier CUTOVER roots only. An already generated production DELTA_RETRY below one still downloads and displays import instructions, even though its root cannot qualify another retry. Separately, explicit Clear removes customers without retiring batches. A subsequent repoint sees zero customers, skips retirement and still serves the old instance's file. Reconciliation then rejects the link. The direct SUPERSEDED checks work for rows actually marked.

**Fix.** Retire production descendants with the root. Retire affected exports on clear or scope replacement regardless of remaining customer count. Check current lineage and frozen environment/source/target/BSV before operational use. Keep history visible.

### H3 · PARTIALLY CLOSED · High — A different contact or primary role can verify

**S26:1886–1891,1910–1921,2335–2346,2427–2431,2512–2513 · E03:1298–1326,1402–1422,1520–1542.** The export freezes the relationship party, person and requested primary flag. An existing primary role requested as N bypasses the Y-only check. The importer can attach responsibilities and reconciliation verifies any active CONTACT role ID on the account/site without comparing its party or flag. A wrong role on the same site therefore also passes.

**Fix.** Compare both primary directions before reuse. Verify role party against the returned secondary ID, and for REUSE_PERSON verify the frozen relationship party and person through the active relationship. Compare the stored flag to the frozen flag.

### H4 · PARTIALLY CLOSED · High — The first N can still become Y

**S02:8823–8844 · E03:427–442,779–809,1053–1063,1080–1092,1903 · S26:2503–2506.** The failed-Y sibling guard works. An all-N group on an empty target passes. TTRXI `APPS.HZ_CUST_ACCOUNT_SITE_V2PUB` body lines 1352–1366,1391–1421 promote the first active use to Y when no primary exists on an active account site. The loader's live count also omits the account-site status. The mismatch is discovered after commit, and replay fails at E03:1016–1018. Of 8,790 included project/customer/use-code groups, 1,437 have maximum flag N. This measures exposure, not absent target primaries.

**Fix.** Match TCA's active-site predicate. Require a live or planned primary at validation, a live primary before creating N, and read the actual flag before row commit. Roll back any unexpected promotion.

### H7 · PARTIALLY CLOSED · High — Tax and freight can differ on a successful skip

**E03:907–914,991–1046 · S26:1719–1722,2416–2420,2503–2506.** All four submitted combinations are resolved. Existing uses compare receivable and revenue only. A matching location with a different tax or freight CCID can return SKIPPED_EXISTS and then VERIFIED_IN_EBS. The live lookup checks parent, OU, code and primary flag only. A different requested collector on an existing active BILL_TO profile has the same problem at E03:984–985,1031–1043.

**Fix.** Compare each supplied accounting field and requested profile setting before skipping, especially tax, freight and collector. Freeze the intended values needed for verification and report a difference without updating EBS.

### H8 · PARTIALLY CLOSED · High — No-email replay can attach responsibilities to a namesake

**E03:1334–1389,1420–1423,1500–1542 · S26:1892–1903.** Two loader-created people at one site can share names, blank email, title and department, have no general phone and have different mobile numbers. The second matches the first because blank general phone satisfies the alternative. Mobile, fax and extension cannot distinguish them. One match suffices to add responsibilities to the wrong role.

**Fix.** Use a stable reference when available. Reject uncertain no-email matches for review before adding responsibilities. Never treat missing values as proof that two people are identical.

### H10 · PARTIALLY CLOSED · Medium — Successful checks can immediately appear stale

**S02:3485–3504,5049–5079,8698–8703,9610,9843,12605–12634,13662–13671 · S26:908–943.** Warning acknowledgment now avoids stamping validation. Full extract, catch-up and changed workbook processing still validate and then write a later project timestamp. Even an unchanged master upload advances it. The strict comparison can reject fresh validation until another Page 50 run. There is also a narrow logging gap. A literal `~NULL~` replacing null notes is different at S02:11250–11265,12014,12113–12114 but identical to the sentinel at 11132–11133, so the applied count can stay zero.

**Fix.** Finish material revision bookkeeping before validating, separate administrative timestamps from data freshness and use the same null-safe difference test for persistence and logging.

### H11 · PARTIALLY CLOSED · Medium — A populated salesrep ID can still disappear

**S02:3042,3108–3112,4580,4646–4650 · S26:1703 · E03:843–859.** The fallback is present in both extracts. Of 210 included rows with a positive source ID and blank target name, the same source join against ADG returned a name for 203. Seven still lacked a name. The wire passes only the target name, so a blank bypasses resolution. Existing rows do not acquire the new fallback automatically.

**Fix.** Flag a populated unresolved source ID when there is no explicit target mapping. Re-extract or resolve legacy rows before export and require an operator decision for unmapped IDs.

### H12 · PARTIALLY CLOSED · Medium — The cache upgrade assigns a link without checking the source

**S02:51–73,1095–1119 · P1:717–725,770–778 · P5:123–127.** New reads are link-scoped. Both legacy caches acquire ADG as their default. If the last unkeyed refresh used a clone, its rows now look like production and a recent timestamp suppresses refresh for up to a day. There are 51 OU and 4,183 reference rows on the current host. Their counts do not prove their origin.

**Fix.** On the first schema transition invalidate the unkeyed cache rows and repopulate from known links before enabling dependent lists. Preserve already keyed data on reruns.

### H13 · PARTIALLY CLOSED · High — Unverified legacy payments and incorrect priorities survive

**S02:6321–6327,6380–6387 · S26:220–224,291–316,1999–2013 · E03:1736–1784.** Fresh capture extraction is correctly filtered. Cleanup skips user-edited rows and treats selected link failures as a reason to continue. There is no persistent export block after a skip. The export can still send a legacy assignment. EBS checks ownership and existing target assignments, which do not prove source capture eligibility. All 596 included staged IBY rows failed the current ADG cleanup match. All have null user edit timestamps, so successful cleanup should remove them. This is a pre-upgrade count.

**S02:1547–1554,12501–12519 · S26:2053,2064–2080,2447–2453,2526–2529 · E03:1765–1803,1903,1925–1932.** Sorting works. Two new instruments requesting rank 1 can both validate against the same empty payer. The first commits, the second fails. A failed rank 1 followed by a committed rank 2 also blocks retry of 1. An existing assignment at rank 2 requested as 1 skips and verifies without comparison.

**Fix.** Preserve edited rows but block unresolved projects until source eligibility is confirmed. Reject duplicate or noninteger priorities before import. Stop later ranks for the affected payer/type after failure. Compare explicit preference on skip and store it with the export line for reconciliation.

### H14 · PARTIALLY CLOSED · High — A missing target COA skips the CCID gate

**P1:1541–1550 · P5:454–458 · S02:1599–1614,1639–1648,5369–5376,5395–5407,8888–8889,9026–9400 · S26:964–977,1277–1293,1444–1449.** Repointing verifies the new source OU while retaining the target ID. If that ID is absent on the new link, the left join writes a null target COA. The BSV check can use the source COA and the entire posting-CCID check is skipped. Readiness accepts a nonnull target ID without proving its COA. A new production file can displace the prior one before E03:512–525 rejects it. Separately, same-OU DRY_RUN passes generation despite S26:1089–1090 showing BLOCKED and E03:378–381 rejecting it.

**Fix.** Resolve the active target OU and COA on the selected link before export. Require distinct OUs for all loader files and current target-COA validation before CUTOVER. Keep incomplete drafts possible.

### M1 · STILL BROKEN · High — VAL-309 invents a second site's credit requirement

**S02:3295–3330,9402–9425,10276,12312–12317,12355–12371 · S26:945–962.** The primary BILL_TO limit rolls up to the customer. VAL-309 applies that customer value to every included BILL_TO. A second site with no credit now needs a Sheet 5 amount even when it has no editable row. The upload only updates existing IDs. The exact rule matched **83** staged uses, **33** from parent values alone. **25** had an included customer and no amount row at all. In the other direction, any included amount can satisfy VAL-309 while readiness requires a matching currency and amounts for a changed inline limit.

**Fix.** Apply one site-specific rule at validation and readiness. Treat the customer roll-up as display data. For legacy inline changes require the matching Sheet 5 row or a supported reset. Do not invent credit on a secondary site.

### M2 · PARTIALLY CLOSED · Medium — S02 can continue after an installation error

**S02:1–10,39–49,75–88,13858–13871 · S26:13–16,2775–2787.** S02 disables substitution and checks USER_ERRORS, but does not stop its own script on SQL errors. An index creation failure after a successful drop leaves a committed partial migration with no package compiler error. S26's exit directive starts too late when run second.

**Fix.** Set stop-on-error at S02 entry, verify both required package objects are present and VALID, and check the new key/index definitions before continuing.

## 4. New `v2.1` Findings

### Blocker

#### N01 — Two procedural DECODE calls invalidate the importer body

**E03:645–650,655–660,2079–2094.** The SELECT ends at 650. Both the RPS and ECE comparisons invoke `DECODE` directly in PL/SQL IF expressions. Oracle 19c permits that function only within SQL. The expected compile diagnostic is [PLS-00204](https://docs.oracle.com/en/error-help/db/pls-00204/). The final USER_ERRORS guard should halt deployment. This is a source-based diagnosis, with no compile attempted.

**Fix.** Compute both mismatch flags inside the existing SELECT or use explicit PL/SQL null-safe comparisons. Treat two null holds as equal and compare ECE only when supplied. Require a VALID body and zero errors before registering or running the program.

### High

#### N02 — An inactive related account can pass validation and reconciliation

**S02:6213–6220,6234–6263 · S26:1964–1968,2433–2439,2514–2521 · E03:1561–1586,1590–1625.** Extraction filters the relationship's status only. The counterpart can be outside the exported CUSTOMER set. The importer resolves that side by number alone, ignoring frozen ID 2 and both account and party status. A matching existing relationship can skip and verify against that same unchecked number and returned ID. **77** included relationships with an included EXTEND_OU parent matched an inactive account or party on ADG, **64** with no related staging customer ID. A create API may reject them later. No API invocation is needed for the bad skip path.

**Fix.** Require the frozen counterpart ID, number and active account/party in preflight and verification. Report inactive or reassigned counterparts explicitly. Preserve valid out-of-scope active counterparts.

#### N03 — Forced instance changes commit destructive work before submission succeeds

**P1:1541–1550 · S02:2052–2114,5327–5339,5378–5416,5439–5441,5487–5529.** With approved forced discard, a scope change deletes staging and edit history, retires exports and commits before the submitter validates the username or creates and enables the job. A rejected submission leaves the deletions and new scope committed. The exception path restores at most the post-clear status. The savepoint no longer protects the original data.

**Fix.** Validate all submission inputs first. Reserve the project under its lock, pass the requested scope to the worker and commit replacement, scope and retirement together on success. A rejected submission should leave the last committed dataset and batch state intact.

#### N04 — Revalidation can certify a target it did not check

**[Parent Page 50](../applications/cust-rollout/cust-rollout/pages/p00050-validation-phase.apx):531–533 · P5:454–458 · S02:1639–1648,1654–1687,8735–8754,8888–8889,8948,9138–9161,9610,8698–8703 · S26:934–976,1261–1281.** Page 50 reads project A's target OU and COA without locking the project. Before its findings delete, Page 5 can commit a new target for that same project with the same BSV. Page 50 now deletes the newer findings, reads the changed staging with its old local OU/COA and stamps validation current. The independent duplicate freshness check may still block export, but Page 50 has already replaced the correct findings. The serializable export reads the committed result consistently.

**Fix.** Lock the project before capturing validation scope, as the workbook path already does at S02:11376. Use the same lock order across scope changes and validation or reject a changed revision before publishing results.

#### N05 — The generated workbook drops every AY-only edit

**S02:10627,10718,11204,11219–11235,11348–11349,11483–11509,11562–11588,11873,11967,12004,12063,12103 · S26:1734 · E03:247.** Dunning Letters is in column 51 of `3_Site_Uses`. Both projections, both constructors, the collection bound and header mapping stop at 50. The missing key returns null, which preserves the old flag. No delta or row error identifies the lost change. Wire field 92 remains stale.

**Fix.** Extend every bound through at least COL051 and assert all editable headers map to parsed columns. Test an AY-only change through the delta log, revision, export and profile record.

#### N06 — A frozen field can prevent exclusion of its own row

**S02:1175–1189,1314–1328,1497–1509,11634–11675,12173–12193,12211–12241.** Setting Include=N still validates the unchanged customer class, collector, term and currency. With a target OU, an inactive historical value fails. The frozen columns cannot be corrected in Excel. The same dead end exists for an unchanged REUSE_PERSON email rejected by the format check. The importer records ROW_VALIDATION and leaves the unwanted row included. This also blocks otherwise permitted responsibility, primary or note changes. On QTRXAPX the exact S02:1506 expression rejected **12,066 of 16,090** included contacts with a source person and nonblank target email. Replacing the bracketed `\s` with the POSIX whitespace class rejected **49**. The original expression failed the synthetic `sales@example.invalid` and passed `abc@example.invalid`. These are predicate results, not upload executions.

**Fix.** Permit a valid exclusion before business-field checks. Continue to reject actual changes to shared data. Apply contact-format validation to new contact data and use `^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$` for the intended whitespace test.

### Medium

#### N07 — A ready project can emit a non-BILL_TO profile amount

**S02:5923–5935,6109–6137,6144–6162 · S26:839–850,1772–1782 · E03:1120–1127.** The profile amount extract receives every mapped site-use ID. It filters active profiles but never tests the use code. Counts and export accept the same broad set. An active amount on a different use therefore reaches a deterministic rejection. The present included staging join returned 5,229 BILL_TO rows only. This is a conditional source defect.

**Fix.** Flag any included non-BILL_TO profile amount before generation and align the profile extract with supported scope. Leave IBY scope unchanged.

#### N08 — The decimal mask is narrower than accepted Sheet 5 values

**S02:1237–1271,1462–1487,12325–12344 · S26:476–482,754–756,1817–1819 · E02:11,101–105,116,137.** Staging limits are unscaled NUMBER columns. A positive `1.12345678901` can pass the numeric checks and TM9 sends 11 fractional digits. The six loader expressions allow 28 integral and 10 fractional digits. A local SELECT using that exact mask with conversion-error fallback rejected the example and a 29-digit integer, while 12.34 converted. ERRORS=0 makes the first rejected record operationally significant. This tested the expression only.

**Fix.** Validate the outbound representation against the agreed precision and scale before export, returning the offending field and row. Retain the explicit decimal locale and never silently round credit.

#### N09 — Two apparently editable workbook fields never reach staging

**S02:9998–10011,10276,10883,10909,10942,10965,12296–12303,12355–12371,12386–12391,12443–12459 · S26:1819,1968 · E03:1203,1625.** The workbook tells users to edit white cells. Sheet 5 M (Exchange Rate Type) and Sheet 6 I (Relationship Type) use the ordinary cell style. Neither is read or persisted on upload. Field 85 or 112 silently carries the old value.

**Fix.** Either validate and log the supported edits or style and label the columns as reference data and report attempted changes. Remove misleading dropdowns for frozen account values at S02:10420–10424 as well.

#### N10 — Workbook download can switch projects between tabs

**P0:13–18 · P10:4485–4493,4525–4545,4575–4583.** A user authorized in A and B opens A's workbook page. The cached link carries only the request. Switching another tab in the same session to B can make the old A link generate B's workbook with A's warning. This is a project-selection error within existing privileges.

**Fix.** Encode the rendered project in the download URL, recheck access without fallback and reject absent or stale context. Use the paired-item pattern at P60:1359–1366.

#### N11 — Switching elsewhere can carry production mode or bulk defaults into another project

**P1:371–378 · Menu:79–91 · P60:917–946,1200–1217,1330–1337 · P5:402–425,541–549 · S02:6895–6912.** An admin can select CUTOVER on A, open another eligible PTRXI project from Home and follow the menu to Page 60. That navigation has no SWITCH_PROJECT request and the eligibility check still succeeds. A retained CUTOVER choice can supersede B's prior batch on Generate. Page 5 similarly initializes only target OU/BSV. Retained bulk values valid in both projects can be applied to B. These are session-state paths to reproduce in the browser. Both require a user action.

**Fix.** Associate pending inputs with their originating project. On change, reset mode to DRY_RUN and clear notes and bulk items before display or application.

#### N12 — New-project OU lists can start empty on the selected link

**P1:717–725,770–778,967–974,1283–1298,1408–1425,1468–1482 · S02:1770–1773,1799–1805.** On an ADG-only cache the new-project default TMS has no source OU to select. Creation requires that selection before the package can warm a missing cache. The refresh button reads the existing-project selector, so refreshing while it remains ADG repopulates the wrong list for the new form. Manually switching that other selector is a workaround.

**Fix.** Give the new form an authorized refresh for its own link, then refresh both cascading items. Keep remote cache work out of LOV SQL.

### Low

#### N13 — Two operations still wait behind reconciliation

**S26:1261–1266,1303–1307,1444–1449,2229–2247,2545–2549,2574–2603,2701.** The project lock uses NOWAIT. Reconciliation holds a batch row across remote reads. A retry locks that parent with plain FOR UPDATE, and replacement CUTOVER updates earlier roots directly. Either can wait behind reconciliation while holding the project lock. The -20609 handler does not itself impose a timeout.

**Fix.** If the operation is busy, fail promptly by acquiring affected batch locks in a consistent order with NOWAIT before retirement or retry. Preserve the existing rollback and retry message.

#### N14 — Payment locations are labelled BILL_TO even for other uses

**P10:2052–2056 · S02:10998,11022 · Runbook:5.** A valid SHIP_TO capture appears under “Bill-To Location.” An operator can mistake the parent while reviewing payment scope.

**Fix.** Show “Site-use location” and the actual use code in both views.

#### N15 — The retry instructions send mixed validation results to a blocked action

**Runbook:67–68 · S26:1319–1325,2612–2616,2681–2685.** A validation pass with one ERROR and one VALIDATED row reconciles to EBS_ERROR plus STG_VALIDATED. The blanket Excel correction instruction to generate a delta then raises -20604. The parent still has unimported work.

**Fix.** Document a fresh full export for corrected files with outstanding validation-only rows. Reserve child exports for terminal parents. Reconcile each batch by its own ID and compare unresolved parent keys to child outcomes.

## 5. Top 5 Live `TTRXI` Dress-Rehearsal Tests (Wave 2E)

These are proposed tests for a separately authorized clone run after remediation. Use App 600 on APEXQ_AWS with TMS verified as TTRXI, and a disposable project with distinct OUs. Use DRY_RUN for the full files. Never route rehearsal imports to PTRXI. Retain the source hashes, batch UUIDs, request IDs, rejected-record counts and expected versus actual IDs for each case.

1. **Install twice and test migration failure.** On an approved test copy, cover disabled, missing-language and already-active lookup states. Verify the assertions precede commit, all package specs and bodies are VALID, no compiler errors remain, and the cache keys and status constraints survive rerun. Seed controlled legacy cases for capture, disbursement ID collision, inactive profile and edited rows. Simulate an unavailable source. Unverified rows must block export, verified rows must survive and operator edits must be recoverable.
2. **Prove snapshot and rollback behavior with two sessions.** Hold an uncommitted project change during readiness and generation. Expect the prior committed display and a prompt -20609 on lock conflict. Interleave a committed staging change between header and detail reads, an OU change during validation and a locked retry parent. Require one coherent file or complete rollback with no orphan lines, audit success or unintended supersession. Exercise the serialization-error path where reproducible. Confirm a committed export survives a later caller rollback and becomes visible on the next request.
3. **Run an authenticated two-project workbook round trip.** Start with a cold TMS cache and another authorized clone project with overlapping OU IDs. Switch by the global selector and Home, then download from an old tab. Verify all LOVs, warehouse scope and bulk values. Force an enqueue failure and check the prior data survives. Change AY alone, then collector, BILL_TO reference, role and Sheet 5 separately. Include two BILL_TO sites with credit on only one. Verify log, revision, freshness and wire values. Reject an unknown COA, blank BSV, absent or nonposting CCID, duplicate currency and unsupported precision before export.
4. **Exercise the loader and interrupted HEADER transitions.** Load a 120-field file with decimal values under both numeric locales. Require no lost columns or numeric changes. Check mismatched UUID shape, environment, OU, mode, sequence and count, both IMPORT retry settings after validation failure, and empty VALIDATE/Y. Interrupt a repeat validation after an error commit. Neither import path may run until clean validation. Cause a partial import and verify a legitimate retry imports only errors and never recreates completed rows.
5. **Reconcile actual business results and restart a failed subset.** Cover different account/party IDs, inactive counterpart, six-argument relationship ID and flags, all-N versus failed-primary uses, differing tax/freight, contact namesakes, duplicate IBY ranks, a genuine SHIP_TO capture and BILL_TO AR/credit. Exercise more than 16 rows per verification type. Reject wrong-project, incomplete, mismatched and retired evidence. Require STG_VALIDATED after clean validation, terminal parent states before delta and exact failed-subject coverage plus cross-site BILL_TO ancestry. Verify child results against the original outstanding keys, replay without duplicate creation and rehearse supported recovery for committed clone rows.
