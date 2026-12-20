# App 600 · v2.7 independent pre-cutover review

Round 6 · Astra · Reviewed 2026-12-19 against the 2026-12-18 brief · **HOLD — BLOCKERS REMAIN**

## 1. Audit Metadata & SHA-256 Verification

**35/35 exact matches** before code inspection. Each file ends in LF. The files total 41,386 newline bytes across 1,741,694 bytes, with zero CRs. Both local HEAD and the local origin/main reference resolved to `e4d3f7738d604006ba839638e533102535eb7803`. I compared raw bytes against the §1 manifest, then directly compared all 27 APEX overlays with their matching files in the 57-file parent application and both SQL files with the parent SQL directory. **29/29 equal**. No Git fetch or deployment.

Scope follows D-01–D-10 and the settled ledger. The review covered the specified technical files and relevant parent context. It excluded other reviews, challenge material and customer workbooks. The only output is this report. No installation scripts, workbook generators, APEX submissions, jobs or EBS APIs were run.

| Evidence | Independent result |
|---|---|
| APEXQ_AWS | GL_ACCOUNTS, QTRXAPX, service qtrxapx, APEX 26.2.0, workspace and parsing schema GL_ACCOUNTS, App 600 CUST-ROLLOUT, 13 pages. No invalid XXCR objects or XXCR USER_ERRORS. XXCR_BG_PROGRESS exists. Parent `../applications/cust-rollout/cust-rollout/.apex/apexlang.json` declares 26.2.0+3479. |
| EBS_TTRXI | APPS, TTRXI, service ttrxi. Loader spec and body VALID, zero XXCR USER_ERRORS. Installed CREATE_EMAIL_CONTACT_POINT inputs and four outputs match the call. BOLINF staging columns 1, 18, 20, 80, 120 and 127 spot-checked. |
| Deployed PL/SQL | Zero mismatches. XXCR_ROLLOUT_PKG 399 spec + 18,186 body lines, XXCR_CUTOVER_PKG 57 + 2,821, XXCR_EBS_CUST_LOAD_PKG 10 + 2,417. Compared SHA-256 per USER_SOURCE line, excluding disk CREATE OR REPLACE prefix, SQLcl slash and line terminators, mapping empty lines to CHR(1). APEX used ordered 50-line digest groups after the individual fetch timed out. This covers stored units, excluding surrounding deployment blocks. |
| Live sample | Project 1, ADG, AUD, OUs 14474 → 45587, 2,129 customers and 8,050 sites. Project 81, TMS, EUR, OUs 30210 → 45683, 6 customers and 8 sites. Counts with invoice / statement / Excel statement emails were 2,228 / 2,207 / 8 and 6 / 5 / 1 respectively. No addresses or contact data were exported. |
| Validation limits | SQLcl SELECTs and static traces only. APEX metadata confirms selected components, not a byte comparison of a live application export. No new compilation, native Excel, authenticated browser, scheduler, load, rollback, timing or production execution. No direct DTRXI4 or PTRXI session. ADG was used for one aggregate comparison. The brief’s earlier runs are historical. |

<details>
<summary>All 35 verified files and the reference numbers used below</summary>

Paths are relative to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\`. The table reports the matched values. The last column is direct parent-file comparison.

| # | File | LF | Bytes | CR | SHA-256 | Twin |
|---:|---|---:|---:|---:|---|---|
| 1 | `ebs/00_apps_seed_hz_created_by_module.sql` | 240 | 7,636 | 0 | `8bdc1eeef009a9df9db28821d0530b25e72624e835f13a968de8985a286dd73b` | — |
| 2 | `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | 307 | 12,614 | 0 | `f952e61419fa8adad9d218a2cbf5c2ddf0a907cec20633eb530d308dcc549656` | — |
| 3 | `ebs/02_xxcr_ebs_cust_load.ctl` | 141 | 6,056 | 0 | `8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c` | — |
| 4 | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | 2,461 | 100,632 | 0 | `25d9299ee62b8dcbe2611b9f4d9214f65e0d0dff97998f7e10c41606e20a0b49` | — |
| 5 | `ebs/04_xbol_fnd_conc_prog_reg.sql` | 313 | 13,308 | 0 | `125b74fb81fe33683e7c59e600b7f7dd2a496272d048d027ecd9ec94177a7e43` | — |
| 6 | `ebs/README_EBS_CUTOVER_DEPLOY.md` | 77 | 10,737 | 0 | `40b73e11056edd898e1886b50ea42542bc6c65ad9ee7b3654a42fe52d096d516` | — |
| 7 | `sql/02_xxcr_packages.sql` | 18,744 | 897,589 | 0 | `1d971fb520a922f76281312a469e37fe689c08d004bed3d82393658f6c435c0c` | Equal |
| 8 | `sql/26_xxcr_phase2_cutover_recon.sql` | 3,370 | 161,018 | 0 | `cdab33bf95f95ee6fc1d8412cf836fced06928bb3355021c587761635430b8d4` | Equal |
| 9 | `apexlang/cust-rollout/pages/p00000-global-page.apx` | 605 | 30,583 | 0 | `d9a08050560ba74410b77ee6fac0f1325975a11bd49660ab3625ff408988125a` | Equal |
| 10 | `apexlang/cust-rollout/pages/p00001-home.apx` | 1,933 | 61,684 | 0 | `db2fbb08bea9dc2097f3fdb3a00217f734e38f78a8d76733b64f42cd87b70dfd` | Equal |
| 11 | `apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx` | 626 | 20,295 | 0 | `d7b9ec5712f1f7c27f05bc64a64d71fe810f499c80936efdad321f8a785c11cf` | Equal |
| 12 | `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | 4,949 | 125,149 | 0 | `2727b33b5c626dd50ccd9b59666c44924a26afe2e8d583e1c55a37812a886a28` | Equal |
| 13 | `apexlang/cust-rollout/pages/p00040-find-duplicates.apx` | 1,320 | 37,688 | 0 | `289c4bb88c3f6cfa2012add6ad4a4dcf02efe89a229adf2fb74a40c5daeeeec2` | Equal |
| 14 | `apexlang/cust-rollout/pages/p00050-validation-phase.apx` | 951 | 28,191 | 0 | `1de699cf50bdf93a51b42650562b2a290b56f99fc9ef6ab4a878b3a08d9ba3a9` | Equal |
| 15 | `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | 1,530 | 45,357 | 0 | `5a0bd2c40dff3516dde660ee322079f9c49d6cc198ab39bb650a9c8b924b15c5` | Equal |
| 16 | `apexlang/cust-rollout/pages/p00080-security-admin.apx` | 1,867 | 58,749 | 0 | `c53aa4e1bbfdd0dc85b64790770cb2794993071124d1af865547aba69b5fc1d7` | Equal |
| 17 | `apexlang/cust-rollout/pages/p00090-about.apx` | 1,438 | 110,380 | 0 | `972b077ac25f4e15d2741cc3b725511a00c38c9c76314e09be7b2ed9d42e2967` | Equal |
| 18 | `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | 127 | 2,342 | 0 | `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` | Equal |
| 19 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx` | 21 | 621 | 0 | `dc4b0b74e858e6df12603c0d82554d6043a2b80272aa45c175cd4df4ff41134f` | Equal |
| 20 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx` | 21 | 612 | 0 | `a9c654864f6b1f3fbb5b608d87580044a40eba14bbc69bb30bc2bf17de94aaa7` | Equal |
| 21 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx` | 21 | 609 | 0 | `6b306775ed21714627ede2ba2045719eb655156a87c7fc03475d94a56e2bf69f` | Equal |
| 22 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx` | 21 | 615 | 0 | `f38e5fc482613f9f28ced2898a9e27f98405db5e18e78cdf7c8e1a6523f8f20b` | Equal |
| 23 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx` | 21 | 626 | 0 | `7f10c35eea080f040ed1076349a12855e5830c2cf484bdb12e79c7065c45c6af` | Equal |
| 24 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx` | 21 | 615 | 0 | `685abfc08166cd64018fdd53356fd65a1162d17c270739a99a11733203f90683` | Equal |
| 25 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx` | 21 | 595 | 0 | `4792b36a2169976cdb4db342c94fca480c3ceec1d0e9b891c6de8ffa92b3fbcf` | Equal |
| 26 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx` | 21 | 618 | 0 | `74660bc7d96824261bb584145b2c8c96b2a06c22128be2b5c83d4bb92abcbd90` | Equal |
| 27 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx` | 21 | 621 | 0 | `892ef9daf4eea02e31f693434c3175ffa65b92a5f165cdea23077955db62aa0e` | Equal |
| 28 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx` | 31 | 1,023 | 0 | `6988e980ce3ed4a433dc3f2c2d5aa3608a5db27e7ff48085ee4ca72ef525e4ca` | Equal |
| 29 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx` | 21 | 618 | 0 | `3b505835c909838e1b3ff3ca57d8689082d8a9e2d6c241a7f6ebb115c811da59` | Equal |
| 30 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx` | 21 | 612 | 0 | `34a662ee21162b1da93183f56b0c187553cdc4474331a3a9561225b370950eab` | Equal |
| 31 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx` | 21 | 623 | 0 | `b96b430f1cbace499de0cc09cf4854585a409fc1d930e1a11a0fde9962b28df2` | Equal |
| 32 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx` | 31 | 1,035 | 0 | `6931398ff6e07544fb0dd80a8e7d03819898f59f289e83779af781f61c36f86b` | Equal |
| 33 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx` | 21 | 617 | 0 | `dfa6fbc6b3efbdb7f1153d4baaed80e6f51ae0bf6712ef0ae22c09761eee338b` | Equal |
| 34 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx` | 31 | 1,017 | 0 | `d5f4f9916a48c92f4a2e0b83b4b0b056751a1e026a2c8c7797b844f624fff80a` | Equal |
| 35 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx` | 21 | 609 | 0 | `5b33666cd4c3a2c8f428e925747c3d7a6b7ea95aec2ebba7498eb9636e29f74c` | Equal |

</details>

<details>
<summary>SQLcl SELECT log, including unsuccessful probes</summary>

These are the statements submitted, grouped by saved connection. The first unbounded dictionary LISTAGG returned ORA-01489 and was narrowed. The initial TARGET_ORG_ID probe returned ORA-00904 and was corrected to TGT_ORG_ID. The ungrouped APEX source fetch timed out after 100 seconds. The grouped comparison completed. No conclusion relies on those failed attempts.

**1 · APEXQ_AWS**

```sql
select user,sys_context('USERENV','DB_NAME'),sys_context('USERENV','SERVICE_NAME'),sys_context('USERENV','CON_NAME') from dual;
select o.object_name,o.object_type,o.status from user_objects o where o.object_name like 'XXCR%PKG%' order by 1,2;
select count(*) from user_errors e where e.name like 'XXCR%';
select version_no from apex_release;
select a.application_id,a.alias,a.workspace,a.owner,a.pages from apex_applications a where a.application_id=600;
select c.table_name,listagg(c.column_name,',') within group(order by c.column_id) from all_tab_columns c where c.table_name in ('APEX_APPLICATION_PAGES','APEX_APPLICATION_PAGE_PROC','APEX_APPL_PAGE_IG_COLUMNS','APEX_APPL_PAGE_IGS') and c.owner like 'APEX_2%' group by c.table_name;
```

**2 · EBS_TTRXI**

```sql
select user,sys_context('USERENV','DB_NAME'),sys_context('USERENV','SERVICE_NAME'),sys_context('USERENV','CON_NAME') from dual;
select o.object_name,o.object_type,o.status from user_objects o where o.object_name like 'XXCR%PKG%' order by 1,2;
select count(*) from user_errors e where e.name like 'XXCR%';
select a.overload,a.position,a.argument_name,a.in_out from all_arguments a where a.owner='APPS' and a.package_name='HZ_CONTACT_POINT_V2PUB' and a.object_name='CREATE_EMAIL_CONTACT_POINT' order by 1,2;
```

**3 · APEXQ_AWS**

```sql
select c.table_name,listagg(distinct c.column_name,',') within group(order by c.column_name) from all_tab_columns c where c.table_name in ('APEX_APPLICATION_PAGES','APEX_APPLICATION_PAGE_PROC','APEX_APPL_PAGE_IG_COLUMNS','APEX_APPL_PAGE_IGS','APEX_APPLICATION_PAGE_REGIONS') and c.owner like 'APEX_2%' and regexp_like(c.column_name,'^(PAGE_ID|PAGE_NAME|PROCESS.*|REGION_NAME|COLUMN_NAME|SOURCE.*|IS_.*|EDIT.*|AUTHORIZATION.*|PROCESS_POINT|REGION_SOURCE|REGION_ID|PROCESS_SOURCE|.*QUERY.*)$') group by c.table_name;
select c.column_name,c.char_used,c.data_length from user_tab_columns c where c.table_name='XXCR_STG_SITES' and c.column_name like 'SRC%EMAIL';
select p.project_id,p.db_link_name,p.src_currency_code,p.src_org_id,p.target_org_id from xxcr_projects p where p.project_id in (1,81);
select x.txt,xxcr_rollout_pkg.normalize_product_line_filter(x.txt) from (select column_value txt from table(sys.odcivarchar2list('4, ,5',',,,','4,,5','4'||chr(59)||'  '||chr(59)||'5','4%, 5%','4*','4010','4','4.','4.*','[4-5]','(4','4+','  '))) x;
select name,type,count(*),max(lengthb(text)) from user_source where name in ('XXCR_ROLLOUT_PKG','XXCR_CUTOVER_PKG') group by name,type;
```

**4 · APEXQ_AWS**

```sql
select s.name||'|'||s.type||'|'||s.line||'|'||rawtohex(standard_hash(nvl(rtrim(s.text,chr(10)||chr(13)),chr(1)),'SHA256')) from user_source s where s.name in ('XXCR_ROLLOUT_PKG','XXCR_CUTOVER_PKG') order by s.name,s.type,s.line;
```

**5 · EBS_TTRXI**

```sql
select s.name||'|'||s.type||'|'||s.line||'|'||rawtohex(standard_hash(nvl(rtrim(s.text,chr(10)||chr(13)),chr(1)),'SHA256')) from user_source s where s.name in ('XXCR_EBS_CUST_LOAD_PKG') order by s.name,s.type,s.line;
```

**6 · APEXQ_AWS**

```sql
select p.project_id,p.db_link_name,p.src_currency_code,p.src_org_id,p.tgt_org_id from xxcr_projects p where p.project_id in (1,81);
select p.page_id,p.page_name,p.authorization_scheme,p.processes from apex_application_pages p where p.application_id=600 order by 1;
select p.page_id,p.process_name,p.process_point,p.process_type,p.region_name,p.authorization_scheme from apex_application_page_proc p where p.application_id=600 and p.page_id in (0,1,5,10,40,50,60,90) order by 1,2;
select i.page_id,i.region_name,i.is_editable,i.edit_operations from apex_appl_page_igs i where i.application_id=600 order by 1,2;
select c.page_id,c.region_name,c.source_expression,c.is_primary_key,c.is_query_only from apex_appl_page_ig_columns c where c.application_id=600 and c.page_id in (10,40,50) and c.source_expression in ('ACK_YN','ERROR_ID','STG_ROW_ID','PARTY_NAME','SRC_INVOICE_EMAIL','SRC_STATEMENT_EMAIL','SRC_EXCEL_STMT_EMAIL','TGT_CREDIT_CHECKING') order by 1,2;
select r.page_id,r.region_name,r.query_type,r.source_type from apex_application_page_regions r where r.application_id=600 and r.page_id=50;
select s.project_id,s.tgt_site_use_code,count(*),count(s.tgt_credit_checking) from xxcr_stg_site_uses s where s.project_id in (1,81) and s.include_yn='Y' group by s.project_id,s.tgt_site_use_code;
select s.project_id,count(*),count(s.src_invoice_email),count(s.src_statement_email),count(s.src_excel_stmt_email) from xxcr_stg_sites s where s.project_id in (1,81) group by s.project_id;
select count(*) from user_objects o where o.object_name like 'XXCR%' and o.status<>'VALID';
```

**7 · EBS_TTRXI**

```sql
select count(*) duplicate_sets,sum(n-1) extra_rows from (select h.owner_table_id,upper(trim(h.contact_point_purpose)),lower(trim(h.email_address)),count(*) n from hz_contact_points h where h.owner_table_name='HZ_PARTY_SITES' and h.contact_point_type='EMAIL' and h.status='A' and upper(trim(h.contact_point_purpose)) in ('TX-CUS-INV','TX-CUS-STM','TX-EXL-STMT') and trim(h.email_address) is not null group by h.owner_table_id,upper(trim(h.contact_point_purpose)),lower(trim(h.email_address)) having count(*)>1);
select p.org_id,count(*),count(case when p.acctd_amount_due_remaining is null and p.amount_due_remaining<>0 and p.invoice_currency_code<>decode(p.org_id,14474,'AUD',30210,'EUR') then 1 end),count(case when p.acctd_amount_due_remaining<0 then 1 end) from ar_payment_schedules_all p where p.org_id in (14474,30210) and p.status='OP' group by p.org_id;
select s.parameter,s.value from nls_session_parameters s where s.parameter in ('NLS_SORT','NLS_COMP','NLS_LENGTH_SEMANTICS');
select c.column_name,c.column_id,c.data_length from all_tab_columns c where c.owner='BOLINF' and c.table_name='XXCR_EBS_CUST_LOAD_STG' and c.column_id in (1,18,20,80,120,127);
```

**8 · APEXQ_AWS**

```sql
select x.txt,xxcr_rollout_pkg.normalize_product_line_filter(x.txt) pat,case when regexp_like('4010',xxcr_rollout_pkg.normalize_product_line_filter(x.txt)) then 1 else 0 end m4,case when regexp_like('5010',xxcr_rollout_pkg.normalize_product_line_filter(x.txt)) then 1 else 0 end m5 from (select column_value txt from table(sys.odcivarchar2list('.*','^.*$','%','4%,  ,5%','4%,5%','4.*','4[0-9]{3}','^a$','4%','4*','4010'))) x;
select d.project_id,d.entity_level,count(*) from xxcr_duplicates d where d.project_id in (1,81) and d.resolution_action='OPEN' group by d.project_id,d.entity_level;
select count(*) from xxcr_stg_sites s where s.project_id=81 and coalesce(s.tgt_reuse_party_site_id,s.src_party_site_id) in (select h.owner_table_id from apps.hz_contact_points@tms h where h.owner_table_name='HZ_PARTY_SITES' and h.contact_point_type='EMAIL' and h.status='A' and upper(trim(h.contact_point_purpose)) in ('TX-CUS-INV','TX-CUS-STM','TX-EXL-STMT') and trim(h.email_address) is not null group by h.owner_table_id,upper(trim(h.contact_point_purpose)),lower(trim(h.email_address)) having count(*)>1);
select s.parameter,s.value from nls_session_parameters s where s.parameter in ('NLS_SORT','NLS_COMP','NLS_LENGTH_SEMANTICS');
select c.table_name,c.column_name,c.data_length,c.char_used from user_tab_columns c where c.table_name in ('XXCR_PROJECTS','XXCR_DUPLICATES','XXCR_STG_CONTACTS') and c.column_name in ('FILTER_AWP_SEG7_RE','SOURCE_DISPLAY','MATCHED_DISPLAY','TGT_RESPONSIBILITIES');
select count(*) from user_tables t where t.table_name='XXCR_BG_PROGRESS';
```

**9 · APEXQ_AWS**

```sql
select s.name||'|'||s.type||'|'||trunc((s.line-1)/50)||'|'||count(*)||'|'||rawtohex(standard_hash(listagg(rawtohex(standard_hash(nvl(rtrim(s.text,chr(10)||chr(13)),chr(1)),'SHA256')),'') within group(order by s.line),'SHA256')) from user_source s where s.name in ('XXCR_ROLLOUT_PKG','XXCR_CUTOVER_PKG') group by s.name,s.type,trunc((s.line-1)/50);
```

**10 · APEXQ_AWS**

```sql
select c.column_name,c.data_length,c.char_used from user_tab_columns c where c.table_name='XXCR_STG_CONTACTS' and c.column_name in ('TGT_FIRST_NAME','TGT_LAST_NAME','TGT_EMAIL_ADDRESS','CONTACT_REF_CODE','SITE_REF_CODE');
select l.domain_code,l.db_link_name,count(distinct upper(l.return_value)) from xxcr_ebs_ref_lovs l where l.domain_code in ('CURRENCY','COUNTRY') and l.active_yn='Y' group by l.domain_code,l.db_link_name;
select s.line,trim(s.text) from user_source s where s.name='XXCR_SECURITY_PKG' and s.type='PACKAGE BODY' and regexp_like(s.text,'resolve_active_project|min\(.*project_id','i') order by s.line;
select s.project_id,count(*) from xxcr_stg_sites s where s.project_id=1 and coalesce(s.tgt_reuse_party_site_id,s.src_party_site_id) in (select h.owner_table_id from apps.hz_contact_points@adg h where h.owner_table_name='HZ_PARTY_SITES' and h.contact_point_type='EMAIL' and h.status='A' and upper(trim(h.contact_point_purpose)) in ('TX-CUS-INV','TX-CUS-STM','TX-EXL-STMT') and trim(h.email_address) is not null group by h.owner_table_id,upper(trim(h.contact_point_purpose)),lower(trim(h.email_address)) having count(*)>1) group by s.project_id;
select s.project_id,count(*),max(lengthb(s.src_invoice_email)),max(lengthb(s.src_statement_email)),max(lengthb(s.src_excel_stmt_email)) from xxcr_stg_sites s where s.project_id in (1,81) group by s.project_id;
select count(*) from xxcr_stg_sites s where s.project_id=1 and s.address_mode='NEW_ADDRESS' and s.include_yn='Y';
select p.page_id,p.item_name,p.label from apex_application_page_items p where p.application_id=600 and p.page_id=1 and p.item_name in ('P1_AWP_SEG7_RE','P1_NEW_SEG7_RE');
```

**11 · APEXQ_AWS**

```sql
select t.table_name,t.trigger_name,t.status from user_triggers t where t.table_name in ('XXCR_PROJECTS','XXCR_VAL_ERRORS','XXCR_EXPORT_BATCHES','XXCR_EXPORT_LINES');
select p.project_id,case when p.last_validate_at>=p.updated_at then 'CURRENT' else 'STALE' end stamp from xxcr_projects p where p.project_id in (1,81);
select count(*) from (select l.domain_code,upper(l.return_value) from xxcr_ebs_ref_lovs l where l.domain_code in ('CURRENCY','COUNTRY') and l.active_yn='Y' and l.db_link_name in ('TMS','ADG') group by l.domain_code,upper(l.return_value) having count(distinct l.db_link_name)=1);
select lengthb(rpad('X',24,'X')||' ('||rpad('S',16,'S')||'): '||rpad('F',80,'F')||' '||rpad('L',75,'L')||' <'||rpad('E',90,'E')||'> ['||rpad('R',210,'R')||']') display_bytes from dual;
select p.project_id,count(*) from xxcr_stg_customers p where p.project_id in (1,81) group by p.project_id;
select s.line,trim(s.text) from user_source s where s.name='XXCR_SECURITY_PKG' and s.type='PACKAGE BODY' and s.line between 216 and 240 order by s.line;
select s.name,s.line,trim(s.text) from user_source s where s.type='TRIGGER' and s.name in (select t.trigger_name from user_triggers t where t.table_name in ('XXCR_PROJECTS','XXCR_VAL_ERRORS','XXCR_EXPORT_BATCHES','XXCR_EXPORT_LINES')) and regexp_like(s.text,'updated_at|last_validate_at|snapshot_revision','i');
```

</details>

## 2. Overall `v2.7` Verdict

**HOLD — BLOCKERS REMAIN**

Do not use this build for the full-volume rehearsal or production cutover preparation. The documented all-products filter silently excludes numeric codes. A new party site can receive different delivery recipients from those reviewed. A production retry can still be downloaded after Finance withdraws a warning approval. These findings do not establish that an incorrect EBS write occurred.

Fix the release blockers first. Run focused clone tests before committing a full-volume run. Require evidence for both stored values and the sign-off decisions that released them. Keep the existing create-only boundary, manual EBS transfer and 120-field file.

## 3. Verification of `v2.4`–`v2.7` Claimed Changes (§4)

References use the manifest above. `R` = #7 sql/02, `C` = #8 sql/26, `E` = #4 ebs/03. P0–P90 refer to the matching page filenames in #9–17. Line numbers are one-based. VERIFIED describes the specific source or dictionary check in that row. Runtime acceptance remains separate.

| Area | Result | Evidence and boundary |
|---|---|---|
| v2.4 retry and validation | PARTIALLY CLOSED | R:11352,11424–52,11652–87,11730–66,11857,12036,12131,12308 implement 250-ID chunks, verified lineage and the non-BILL_TO VAL-203 gate. C:2773 uses 100-row chunks. P60:1451–86 preserves selected batches. F03, F06 and F14 cover remaining boundary cases. |
| v2.4 loader and credit limits | VERIFIED | E:54–75,1201–04,1545–55,1638–77,2354–56,2415–24 cover two-valued comparisons, matching BILL_TO IDs, person identity, raw phone checks and failed header reset. R:8388–8418,8455–62,16138–66 mirror Tab 5 values and bound summary aggregation. No alternate editable limit source identified. |
| v2.4 guardrails | VERIFIED | R:12610–19,12654–63 locks and checks individual ACK rows. C:241–61,343–60 gates cleanup. R:6937–46,11233–68, C:2927–32 and E:2108–14 scope IBY. E:217–31 checks existing postable CCIDs. See F10 for separate bulk approval behavior. |
| v2.5 mass exclusion | PARTIALLY CLOSED | P50:724–36,770–807,875–91 confirms and calls. R:12784–99,12850–95,12897–12979,12991–13041 targets only the two named ERROR types, performs downward cascade and touched-parent pruning, advances revision, validates and logs. No direct primary-only or warning exclusion. F06 covers stale inputs. |
| v2.5 Val Rules and results | PARTIALLY CLOSED | R:13140–64,13327–13467 builds grouped maps with overflow handling and 400-character child/final bounds. No per-row remote lookup in the rollup. P50:130–56,229–43 provides exports and row identity. End-to-end timing at 8,050 sites is unmeasured. See F21. |
| v2.6 progress and upload | PARTIALLY CLOSED | P0:232–67,293–337,494–513 handles modal, same-origin fetch, HTML error path, Blob and reset. P1:1907–29, P10:4923–44, P40:1295–1316 match live read-authorized callbacks. R:15084–15106,16737–68,17744–63,18208–37 checks project/revision and routes by total staged customers. 1,000 stays synchronous. F09, F12–F13, F19 and F22 cover failure paths. |
| v2.7 FIX-01 balances and headings | VERIFIED | R:3213–19,4638–44,4786–92,7261–77,7325–50,7361–83 consistently use accounted amounts first for open schedules, retaining credit signs and rounding sums to two decimals. Customer totals include unassigned items, sites roll up staged uses. Zero and both-null cases contribute no amount. P10:1261,3125,4137,4796–4803 and R:14002,15573 support currency headings and both tax captions. See boundary below. |
| v2.7 FIX-02 product scope | BROKEN / REGRESSED | R:779–843,2230–33,2912,4305,5897–5900 and P1:1785 normalize inputs. Both 15-position lists match their SQL at R:2969–3073,4393–4495. The six pattern positions are 1, 2, 6, 7, 9 and 10. Negative tests exclude null and 0000. F01 and F08 concern input meaning and persisted scope. |
| v2.7 FIX-03 mapping | VERIFIED | R:7546–88,7681–7734 limits the four business defaults to BILL_TO and warehouse to SHIP_TO. P5:301–26,464–68,595–605 defaults/resets cleanup to N. R:10482–90 tests missing BILL_TO terms. R:10582–10628 still validates populated legacy values. Excel at R:15752–77,15824–35 can repopulate them. D-07 locks mapping and bulk ownership, so opt-in cleanup is not a permanent Excel restriction. |
| v2.7 FIX-04/05 duplicate split | PARTIALLY CLOSED | R:8982–9134 ranks same-site contacts then shared inbox survivors. R:14563 and C:967–73,1049–51,1092–93 keep contacts informational. Project 1 returned 133 customer + 354 address + 318 use = 805 blocking and 4,058 contact rows. P40:57,83–91,320–29 exposes party name. F07, F15 and F16 remain. |
| v2.7 emails and new addresses | BROKEN / REGRESSED | R:7127,7397–7413,7434–49,7450–93 uses distinct effective sites, batches of 800, active EMAIL points and three purposes. E:662–723,894–904 calls the installed API after new party-site creation. F02, F05 and F20 explain differences between review and execution. |
| v2.7 workbook structure | VERIFIED | R:13477–13549 includes ten worksheet overrides and relationships 1–10, styles 11, hidden LOVs at 10. R:14536–68,14572–14621 produces 29 rules at A1:F30 and LOVs. R:15121–27 skips summary, rules and LOVs. WB2 tab widths 24/32/55/28/15/14/15 and validation counts 1/4/15/2/3/2/3. WB1 widths 23/24/24. This checks generator source, not a rendered XLSX. |
| v2.7 column mapping | PARTIALLY CLOSED | R:13860–65,13924–41 puts the three emails, status, notes and rules in AA:AF. R:13976,14002,14019–24,14116–54 puts scope in G, tax in AG, flags in AX:AZ and rules in BC. R:14204–06,14267–90 puts linked emails and rules in Z:AB. R:14827–47,15149–78,15229–58,15330–46,15405–18,15557–90 maps up to 60 columns, ignores dynamic Open AR labels and accepts both tax names. WB1 R:17087–91,17413–38,17460–83,17518–48,17906–46 aligns party names G/F, references, roles, V decisions and A:X filters. See F04, F15 and F17. |
| v2.7 Credit Check | BROKEN / REGRESSED | R:8435,8447,14116,15588,15697,15738,15799,15840 traces the delta and re-export. C:749,834,2043 emits field 80. E:273,307,1152–66,1240,1328–41 maps it to the BILL_TO profile. F04 and F18 identify the missing controls. |
| v2.7 approval grid | PARTIALLY CLOSED | P50:55–114,130–56,323–45,407–19,740–65,919–47 has a SQL query, submitted filters, warning ACK column, ERROR_ID key, refresh action and finance-authorized custom row processing. Live metadata confirms update-only, ACK_YN writable and the key. P50:897–902 handles a separate rollup. An authenticated toolbar save and refresh remain untested. |
| Other overlays and kit | VERIFIED | #18:4–125 routes the eight menu entries. P80:13,1792–1863 restricts administration. #19–35:7–13 scope all 17 LOVs to the active link and active values. #28,32,34:14–23 further filter OU. P90:71–215 lists 21 tables. #1:205–37 checks installed languages and AR lookup. #5:292–305 registers incompatibilities and groups. #6:45–74 covers transfer, staging, validation, import and retry. These are source checks only. |

**Wire contract.** Programmatically compared the ordered names in #2:29–154, #3:19–138 and C:570–638,670–789,793–854. All 120 names, parameter positions and serialized arguments align, with 119 separators and matching declared character widths. E:20 consumes the staging row type. #2:155–162 adds seven processing columns. No file-format change is needed for the reconciliation fix.

**Bounds and currency.** R:13320,13470,14119–31,14269–80 matches child E against parent A and returns AA/AB. Row endpoints are 500 for zero sites, 1,001 for 501 and 8,550 for 8,050. There is no 500-site cap. Contacts check numeric E. Test blank matched email cells after native recalculation. The TTRXI snapshot had 7,402 and 13 open schedules in OUs 14474 and 30210, including 1,016 negative accounted balances in 14474. Neither OU showed a nonzero foreign amount with null accounted value. Such a row would mix currencies under the fallback. No such misstatement was observed. The code assumes two decimals. The TTRXI sample does not establish current PTRXI balances.

**Lint.** The installed Enginatics linter exited 0 on #4. On #7 it flagged six legacy identifier-length checks at 326,381,421,985,7134,9910, assignment spacing at 520 and blank lines at 18703. #8:285 flagged assignment spacing. These diagnostics did not prevent valid deployed packages. Existing ANSI joins such as R:3043–66 also differ from the local EBS comma-join convention. No style edits were made.

## 4. New or Remaining Findings (Ranked `Blocker` / `High` / `Medium` / `Low`)

Three blockers, eight high, eight medium and three low. “Live” refers to SELECT results. Other reproductions trace explicit branches or a stated sequence of sessions. They do not claim a browser event, API rejection or committed load was observed.

### Blocker

**F01 · The advertised all-products filter selects no numeric product lines.** Live SELECT plus source trace. P1:694,1455–76 and P90:628 advertise `.*`. R:791–823 escapes the dot and expands the star, producing `^\..*$`. Both 4010 and 5010 failed live, while `^.*$` and `%` matched both. The expression is syntactically valid at R:834–842. R:2912–36 clears existing staging before discovery, R:3041 requires a match and R:3118–38 accepts zero customers as EXTRACTED. An all-numeric rollout can replace prior work with an empty extract. Also, `4%,  ,5%` stopped at the blank token and omitted 5010. Bare separators defaulted to the 1xxx pattern. Recognize explicit regex forms before wildcard conversion, reject or skip interior blank tokens consistently and flag an unexpected empty replacement before clearing prior work. Use `^.*$` for the all-products test until corrected.

**F02 · A new address can inherit a different delivery list from the one reviewed.** R:9841–89 copies survivor B’s three email fields to candidate A while retaining A’s original party-site ID. Reverse reuse to KEEP_BOTH. R:9788–9810 restores A’s address and clears reuse IDs, leaving B’s email fields. R:9898–9907,17994–18009 sync and validate without reloading email. Change A’s postcode so R:8286–8314 makes it NEW_ADDRESS. R:13924–26 still displays B. C:1915–17 sends original A in field 20 and E:903 prefers 20 over 18. With distinct active delivery lists and a genuinely new location, A’s recipients are copied. E:748–72 checks donor ownership only on the reuse branch. A stale or wrong donor ID on the new branch is read by bare ID at E:675–82. Define one donor for each mode, restore its displayed values on reversal, and verify its active party relationship before creating anything. Require a fresh review if the effective recipient set changes. No incorrect delivery was observed.

**F03 · Unapproved production retries remain downloadable.** Generate a PTRXI DELTA_RETRY while ready. C:1615–31,1722–29 requires a CUTOVER ancestor and current readiness. Withdraw a warning via P50:919–34 and R:12672–94. The revision is unchanged but C:957–65,1043–51 now fails readiness. P60:1451–86 still accepts the batch. C:2682–2714 runs the fresh readiness check only for literal CUTOVER with no previous reconciliation. E:433–41 permits PTRXI retry IMPORT. An authorized user can therefore release the same previously generated retry after withdrawal. Apply the same readiness rule to every unreconciled importable PTRXI download. Keep any historical retrieval clearly distinguishable from release authorization. This finding concerns a fresh download, not revocation of a previously transferred file.

### High

**F04 · Credit Check can disappear or drift while reconciliation succeeds.** Two independent cases. On an included SHIP_TO enter Y in AX. R:14116–53,15588,15697,15738,15752–77,15799,15840 accepts and re-exports it. C:2043 sends field 80. E:1152–66,1229–40,1328–41 only maps and creates profiles for BILL_TO. The edit has no effect on a SHIP_TO profile. Live Project 1 has 7,313 included SHIP_TO rows, all with blank checking. Separately, import BILL_TO Y and let only the active profile’s credit_checking differ before reconciliation. C:2072–91,2768,2874–86,3001–12,3221 persists and compares credit_hold but omits credit_checking. A false VERIFIED_IN_EBS is possible. Reject AX changes outside BILL_TO and limit the editable range. Persist the expected flag locally and compare each specified value null-safely against the active profile. Keep field 80 unchanged.

**F05 · Duplicate source emails cause repeated create attempts.** R:7469–79 collapses active rows on site, normalized purpose and normalized address. E:675–94 does not. On an empty new party site, two equivalent source points both pass the target anti-join in the same open cursor. E:702–21 limits requested primaries but calls the API twice. Live TTRXI returned 5,550 duplicate groups with 7,208 excess rows across the instance. Zero Project 81 sites matched via TMS. Five Project 1 sites matched via ADG, with zero included NEW_ADDRESS rows in that project. These counts establish exposure, not duplicate creations. Rank source rows by primary flag and point ID within each normalized key and copy one. Verify the resulting set. The API’s actual response to a repeated call still needs a clone test.

**F06 · Mass exclusion can remove a newly verified parent needed for retry.** After a partial import, validate before reconciling. A just-created use on a reused party site has no verified lineage yet, so R:11652–84 raises VAL-313. Next reconcile successfully for that use with a failed dependent payment. C:3199–3209,3228–39 changes export lines and batch only. R:10244–50 sets equal validation/project timestamps. R:12808–40 tests local timestamps only, so mass exclusion can reuse the old error. R:12871–12979 removes the use and children, potentially pruning both parents. A fresh check would exempt the match at R:11424–52,11652–60. C:2422–34 then refuses a retry missing the failed child. Revalidate under the project lock immediately before exclusion and compare the affected IDs with those confirmed. Stop for review on a changed set.

**F07 · A responsibility-only edit leaves an unsafe contact recommendation current.** With a fresh scan, give matching contacts the same BILL_TO role and make the survivor primary. Add STMTS only to the candidate on Tab 4 Y. R:15965–70,16000,16031 records the change. R:8989–9019,9056–71 would switch EXCLUDE_DUPLICATE to KEEP_BOTH_OVERRIDE on rescan. R:15096–98,16498–16529 omits TGT_RESPONSIBILITIES from the rescan list and advances last_dup_scan_at. R:17495–17501,17525–38 now presents current roles beside an obsolete recommendation. Accepting it at R:17885–92,9833–38 loses the unique role. Add the field to rescan dependencies and modified status at R:8475–81. Keep the decision manual and retest adding and removing a role.

**F08 · Product Scope can be stale or depend on fetch order.** Under 4%, let an existing 4-only use gain 5 activity. Catch-up recomputes other counts at R:4379–4446 but skips existing customer/use scope assignment at R:4504–17,4529–33. R:4820–29 updates activity without scope. R:13775,14063 can still show AERIALS_ONLY instead of SHARED. Full extract has a second path. If an exclusively 4 SHIP_TO is fetched before its independently SHARED BILL_TO, R:3102–11 seeds the latter with the former’s class. R:3097–3101 never replaces it. R:3068–73 does not order the rows. Derive each use from its own activity first, apply fallback only to dependency-only uses, and refresh derived scope on catch-up without touching user edits.

**F09 · A second submission can remove a job still being configured.** In two sessions submit the same type of current workbook on a project over 1,000 customers. R:16838–55 and 18296–18312 commit before creating a disabled job and setting arguments. Between creation and enable, the second session passes R:963–82 because DISABLED is absent. R:16812–24 or 18270–82 treats that same project job as stale and drops it. The first caller can fail configuring or enabling its job. A double-click guard does not coordinate two sessions. Persist an import claim under the project lock before release, tie the job to its import ID, and allow cleanup only by its owner or verified recovery. This is a scheduling interleaving, not an observed concurrent run.

**F10 · Bulk approval can report success on obsolete warning IDs.** Session A revalidates and deletes old warnings under the project lock at R:10286–10303. Before A commits, B uses Approve All at P50:859–73. R:12711–30 reads the earlier warnings without the corresponding project lock. B’s update waits for A, then affects zero deleted rows. R:12735–49 nevertheless increments and logs the count. The UI can claim all warnings approved while replacements remain open. Lock and recheck upload state before maker and eligibility checks. Update only current open project warnings and count actual affected rows. Readiness still queries the real warnings.

**F11 · Finance approval survives a change to the physical address.** Approve VAL-401 for NEW_ADDRESS, then change only the postcode in Tab 2. R:15507,15530 writes the new value and R:8286–8314 includes it in the address fingerprint. R:10290–10303,12374–88,12475–93 restores the old ACK because its invalid value contains only line 1 and city. Revalidation at R:16529 can carry the earlier approver and date to a different address sent via C:1930 and E:873. The warning asks whether the new site is intended. Invalidate that ACK when physical location or donor changes, or bind it to their complete fingerprint. Preserve unrelated approvals.

### Medium

**F12 · A cleanup failure can mark a committed workbook FAILED.** R:16651–76 and 18122–47 commit before deleting the APEX session. If session deletion raises, the rollback cannot undo the merge. The autonomous updates at R:14707–11,16915–19 overwrite the final status by ID alone. An operator can retry a successful import. Separate cleanup errors from processing failures and update only nonterminal headers. No cleanup exception was induced.

**F13 · Two background validators can read the wrong project cache.** R:16602–37 creates a fresh session and passes the project to the core. Country and currency checks at R:15488–96,16138–43,1740–44,1874–75 omit that ID. R:1522–39,1558–65 falls back from an unset P0_PROJECT_ID to the lowest accessible project, confirmed by deployed XXCR_SECURITY_PKG body:216–240 and `../sql/14_xxcr_sec_role_cap.sql:235–259`. With two authorized projects on different links, a currency active only on the submitted link can be rejected. Pass the explicit project through both validators as at R:15774. ADG and TMS currently had identical active country/currency sets, so no wrong rejection was observed.

**F14 · VAL-203 can pass a Bill-To reference that the loader cannot resolve.** Use BILL_TO location ABC and enter abc for the SHIP_TO Bill-To reference with no exact lowercase alternative. R:15559–61,15659,15824–26 preserves spelling. R:11544,11740–54 folds case on both match paths. C:2019,2504–23 and E:1126,1139,1146–47 use exact values. Both SELECT sessions reported BINARY comparison and sorting. The later exact search fails under those settings. Match on the same cleaned, case-preserving key throughout or resolve a unique canonical location before export. Test both a staged and an existing target parent.

**F15 · Workbook 1 offers a decision its parser rejects.** R:17400–02,17428–38 applies the same B2:B5 list to ADDRESS_SITE and SITE_USE. Pick REUSE_SURVIVOR_ADDRESS from R:17571 on a SITE_USE row. R:17877–82 raises -20542 and aborts the merge. There are 318 open use candidates on Project 1. Use the existing A2:A4 list for uses, keeping B2:B5 only for address rows. Preserve the server rejection.

**F16 · One long contact can abort the entire duplicate scan.** R:8970–80,9049–54,9104–09 concatenates unbounded displays into two live 500-byte columns. The logged synthetic SELECT returned 507 bytes using reference lengths 24 and 16, names 80 and 75, email 90 and responsibilities 210. Each fits its own live column. A same-site pair reaching either pass with that display cannot fit the insert. Bound the display by bytes at a complete character boundary, retain full structured data and test both sides of each pair. The SELECT tested length only.

**F17 · A populated row with a damaged ID can silently disappear.** Put text in A2 and N in B2 on Tab 3 or 4. R:15241 retains the row. R:15557,15624,15864–68,15873,15905,16050–54 converts the ID to null and skips both the work and the missing-row error. Other valid changes can commit with APPLIED at R:16538–44 while an intended exclusion is lost. Log missing and nonnumeric IDs before looking up any populated row, following R:16078–81.

**F18 · Inclusion labels are accepted as financial flags.** Paste EXCLUDE into AX on a currently checked BILL_TO. R:14972–89 treats any EXCL prefix as N. R:15697,15738,15840 changes checking while leaving Include unchanged, and C:2043 exports N. Restrict exclusion-specific display tokens to inclusion columns. Validate the financial flags against a dedicated documented value set and log invalid inputs. Test pasting, since the dropdown alone cannot enforce the server contract.

**F19 · The first lost poll can leave the page stale indefinitely.** P0:343,416–17,431–46,467–71,506–08 starts with wasRunning false. Fail the first callback. No retry is scheduled. Alternatively, finish between page rendering and the first successful callback. A first idle response neither proves a transition nor reloads the grid. Retry initial errors with bounded backoff and check the submitted run ID or a terminal revision. Prove a single reload on completion without an idle-page reload loop.

### Low

**F20 · Page 10 omits the Excel-statement recipient field.** R:7490,13862,13926 and P90:546,622 cover the third purpose. P10:3919–26,4104–37 and live grid metadata expose only invoice and statement email. Eight Project 1 and one Project 81 rows have the third field. Add the query-only SRC_EXCEL_STMT_EMAIL column and report entry. The current workbook provides the field.

**F21 · The rule guide omits two emitted errors and gives an unavailable fix.** The 29 entries at R:14536–64 omit VAL-310 and VAL-311 emitted at R:12315–72. Two included rows for the same use/currency produce VAL-310 in Tab 5 O at R:14346 with no guide entry. R:12460,14564 also suggests editing customer drift in Tab 1 even though R:15300–05,15330–46 protects shared attributes. Add the two entries, derive both bounds at R:13547,14566 from the actual row count, and give customer-specific read-only remediation.

**F22 · Workbook 2 passes the duplicate upload’s initial identity check.** Submit a current master workbook on Page 40 for a large project. R:13607,13633,13641 supplies matching B1/B2. R:17620–25,17654–76 accepts any summary. R:18315–17 can report a successful queue before R:17830,17987–91 rejects the wrong workbook. Require a duplicate-specific marker before scheduling. The core prevents a wrong-file merge.

## 5. Top 5 Pre-Cutover Rehearsal & Browser Verification Tests

The following are proposed acceptance tests for authorized nonproduction environments. Confirm the clone, its installed loader and the application’s actual link before testing. Keep production transfer and production jobs out of the rehearsal.

1. **Prove scope before scaling.** In an isolated project, compare a known independent customer/use list with extracts for 4, 4%, 4*, 4010, 4% plus 5%, an interior blank token, `.*`, `^.*$`, a malformed group and normalized lengths 60/61. Include 0000, null, mixed activity and a shared referenced BILL_TO. Add 5 activity after a 4-only extract and compare catch-up to fresh scope. Require unchanged user edits, exact membership and no silent empty substitution. Reconcile signed functional balances by schedule, use and customer, including a foreign invoice, credit memo, missing accounted value and an unassigned receipt.
2. **Trace actual recipients through NEW_ADDRESS.** Use same-party A and B with distinct recipient sets, duplicate normalized addresses, multiple purposes, inactive points and a multibyte list near 1,000 bytes. Exercise reuse, reversal, postcode edit and an unrelated donor negative case. Verify Page 10, Excel, field 18/20 selection, renewed Finance ACK and all resulting active points by purpose, normalized address and primary. Run an idempotent retry. Require one copy per intended key, unchanged source and no unreviewed recipient. R:7453–67 uses character SUBSTR after LISTAGG against live BYTE columns. The largest observed stored field was 89 bytes, so multibyte overflow remains a boundary test.
3. **Round-trip both workbooks in native Excel.** Cover zero, 501 and 8,050 sites and the first/last rows after sorting and recalculation. Require no repair prompt, correct blank email display, valid lists and zero changes on unchanged upload. Test both tax captions, ignored currency and rules columns, missing IDs, role-only changes, long contact displays, mixed address/use decisions and stale or swapped files. Check AX on BILL_TO and SHIP_TO, Tab 5-only limit edits, cleanup off/on and post-cleanup Excel edits. Compare row errors, deltas, new recommendations and re-exported values.
4. **Exercise two authenticated browser sessions.** Test 1,000 and 1,001 customers and the full project for both upload types. Compete for one project during queue setup, during execution and during cleanup. Verify one owner, one final status, correct project-specific LOVs, guarded mutations and downloads, four-second polling, first-request failure recovery, a fast finish and exactly one reload. Test a valid Blob and an expired session. On Page 50 filter, save, reopen and withdraw a warning, test maker denial, bulk approval during revalidation and the two permitted VAL-313 error classes. Confirm IDs, retained siblings, downward counts, revision and audit records.
5. **Rehearse the full clone load, reconciliation and retry.** After focused fixes, run a permitted clone DRY_RUN file through staging, VALIDATE, IMPORT and reconciliation. Record file digest, 120 positions, header, request IDs, counts and elapsed time. Include CONTACT, ACCT_RELATE, PROF_AMT, AR receipt methods, SHIP_TO IBY and a partial child failure. Compare actual active profiles including checking, simulate checking-only drift and require VALUE_MISMATCH. Validate before reconciling, reconcile, then attempt mass exclusion. Preserve verified parents through retry. In an isolated test harness exercise PTRXI-mode readiness with a withdrawn ACK and require release denial. Never send a production-directed file to a clone or start a production request for this test.
