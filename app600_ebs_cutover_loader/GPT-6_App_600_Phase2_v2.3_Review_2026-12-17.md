# App 600 Phase 2 · v2.3 independent pre-cutover review

## 1. Audit Metadata & SHA-256 Verification

**GPT-6 · 2026-12-17 · Round 5 · App 600 / APEX 26.2 / EBS R12.2**

**35/35 SHA-256 digests, 35/35 byte sizes and 35/35 line counts match §2.** I read the complete brief first, checked the raw files before reviewing source, then inspected the six EBS deliverables, both SQL files and all 27 APEX overlays. Each ends in LF. Counts use LF bytes, equivalent to `wc -l`. Both SQL files and all 27 overlays match their parent copies byte for byte. The parent APEX metadata declares `26.2.0+3479` in `../applications/cust-rollout/cust-rollout/.apex/apexlang.json:2`.

**SQLcl follow-up · 2026-12-17.** I used saved connections and SELECT statements only. The identity samples were taken at 19:01:56–19:02:06 UTC. These are separate reads across databases. The query register below includes discovery and failed attempts. No loader, application package, compilation, job, import, browser, native Excel or mutation test was run. No other review files were consulted. D-01 through D-06 and the closed §4 items are accepted.

### Verified deployments and data

- **APEXQ_AWS.** QTRXAPX / GL_ACCOUNTS, APEX 26.2.0, workspace and parsing schema GL_ACCOUNTS, application 600, alias CUST-ROLLOUT, 13 pages. All 18 XXCR package specifications, bodies, functions and triggers are VALID (5 + 5 + 1 + 7). The package error count is zero. There are 20 EXPECTED_ columns. Public links return TMS → TTRXI, TMS_DTRXI4 → DTRXI4 and ADG → PTRXI via GLOBAL_NAME. The ADG dictionary exposes no loader package or staging table under APPS/BOLINF. This is limited to objects visible to that link.
- **EBS_TTRXI.** APPS on TTRXI 12.2.6. Loader specification, body, staging synonym and BOLINF table are VALID with zero loader compiler errors, 127 columns and three valid indexes. CK1 is ENABLED and VALIDATED with all six states including VALIDATING. Both concurrent programs are enabled. OU 45683 maps to ledger 29589. Both US lookup entries for responsibility 69421 and inventory OU 45683 are enabled and date effective. Server control-file installation, flex compilation, actual responsibility access and OAF rendering remain untested.
- **Project 81.** TMS, source 30210, target 45683, revision 12. Batch 6 is RECONCILED_PARTIAL with 31 validated and four error details. Batch 7 is a RECONCILED_OK DRY_RUN. Its 12,008-byte BLOB hashes to `f4875d293d202e36d8f527da8b204e4c656cbd0f3075d1c5184e600617864f7a`, matching the brief. Both request IDs 1867825320 and 1867825642 show C/C. The EBS header is LOADED. App 600 reports 31 VERIFIED_IN_EBS details. Independent EBS joins found five active accounts with matching party IDs, six active sites, twelve distinct active uses with matching code and primary flag, and eight currency rows on active profiles with zero overall or order-limit differences. The batch contains no contacts, relationships or payments.
- **DTRXI4 rehearsal dependency.** Direct APPS on DTRXI4 12.2.6 shows source OU 30210. Target 45683 is absent from both HR_OPERATING_UNITS and HR_ALL_ORGANIZATION_UNITS, with zero enabled OU classifications for that ID. Neither the loader objects nor the two registered programs are visible. Neither of the two TTRXI-specific lookup keys returned an effective US row. Verify an approved target mapping and its own setup before rehearsal. Do not copy the TTRXI target or responsibility IDs by assumption. All 14 EBS API routines used by E03 were visible with matching top-level argument counts on both clones. This checks presence and counts only.
- **Deployed source.** All **20,845 of 20,845** normalized lines match USER_SOURCE. The APEXQ_AWS rollout package has 330 specification and 15,443 body lines, cutover has 57 and 2,722, and the TTRXI loader has 10 and 2,283. I compared SHA-256 per line by unit, type and line number after removing the file-side CREATE OR REPLACE prefix, stripping trailing spaces, tabs and line breaks and appending a common sentinel to preserve blank lines. This comparison covers the three package definitions. It excludes installation wrappers and APEX page source.
- **APEX metadata.** All 17 grids are present with only the Page 50 grid editable. The Page 5 and 60 loaded-project items, batch selector and nonempty-OU switch are present. The live Page 60 process contains the supersession test, selection reset and second generation call in that order. This corroborates H3 at the metadata level. Cell copy behavior, exact column editability and two-session outcomes still require an authenticated browser.

### Read-only evidence for the verdict

| Finding | Live observation | Boundary of proof |
|---|---|---|
| B1 | All 31 Batch 7 detail sequences matched EBS staging by type, staging key, EBS ID and status. All **12 of 12** verified uses across five accounts are now exact VAL-313 matches on their own active target IDs. Ten are primary on both sides. Project 81 currently has zero stored validation findings. | These are newly evaluated conflict predicates against TTRXI following success. No revalidation was invoked. The PTRXI retry consequence follows from X:1600,1691–1699. |
| B2 | All six included BILL_TO uses have inline limits. The equality checks block **0 of 6** at baseline and **6 of 6** when a SELECT adds one unit to the matching Sheet 5 overall limit while keeping the order limit unchanged. | Counterfactual calculation only. No workbook was uploaded or row changed. |
| B3 | On TTRXI, both text and numeric one-null expressions fell through the negated comparison in a SQL CASE. All six Batch 7 sites have NULL staged UPS accounts, with zero UPS differences. | A real mismatch was absent from Batch 7. The SELECT demonstrates the null logic. It does not execute the loader. |
| M1 | Live MULTI_CURR_SUMMARY is 240 bytes. A SELECT using 21 synthetic three-character codes and the supplied number format returned 250 characters. | The expression exceeds the column limit. No failing write was attempted. |

### SQLcl query register

64 SELECT executions are listed below, including shared queries run on both clones. The first broad APEX column inventory hit ORA-01489. I repeated it by owner with relevant columns only. The exploratory DTRXI4 object search included a shortened profile package name. The final API inventory used HZ_CUSTOMER_PROFILE_V2PUB, as called in E03. The BLOB hash query uses SHA-256. No credentials or row-level customer details are included.

<details>
<summary>APEXQ_AWS · 30 SELECT statements per connection</summary>

```sql
select user db_user,
  sys_context('USERENV','DB_NAME') db_name,
  sys_context('USERENV','CON_NAME') con_name,
  regexp_substr(sys_context('USERENV','SERVICE_NAME'),'^[^.]+') service,
  to_char(systimestamp,'YYYY-MM-DD HH24:MI:SS TZH:TZM') as checked_at
from dual;

select version_no
from apex_release;

select db_link
from user_db_links
where regexp_substr(db_link,'^[^.]+') in ('TMS','TMS_DTRXI4','ADG');

select object_name,object_type,status
from user_objects
where object_name like 'XXCR%PKG'
order by 1,2;

select workspace,application_id,alias,owner,pages
from apex_applications
where application_id=600;

select owner,
  regexp_substr(db_link,'^[^.]+') linkname
from all_db_links
where regexp_substr(db_link,'^[^.]+') in ('TMS','TMS_DTRXI4','ADG');

select regexp_substr(global_name,'^[^.]+') tms_db
from global_name@tms;

select regexp_substr(global_name,'^[^.]+') dtrxi4_db
from global_name@tms_dtrxi4;

select regexp_substr(global_name,'^[^.]+') adg_db
from global_name@adg;

select object_type,status,
  count(*) cnt
from user_objects
where substr(object_name,1,5)='XXCR_'
group by object_type,status;

select count(*) pkg_errors
from user_errors
where name like 'XXCR%PKG' and
  attribute='ERROR';

select project_id,db_link_name,src_org_id,tgt_org_id,snapshot_revision, status
from xxcr_projects
where project_id=81;

select batch_id,export_mode,status,total_rows,snapshot_revision,dbms_lob.getlength(file_blob) bytes,
  lower(rawtohex(dbms_crypto.hash(file_blob,4))) digest
from xxcr_export_batches
where project_id=81 and
  batch_id in (6,7);

select batch_id,record_type,recon_status,
  count(*) cnt
from xxcr_export_lines
where project_id=81 and
  batch_id in (6,7)
group by batch_id,record_type,recon_status
order by 1,2;

select error_code,entity_level,severity,ack_yn,
  count(*) cnt
from xxcr_val_errors
where project_id=81
group by error_code,entity_level,severity,ack_yn;

select column_name,data_length,char_length
from user_tab_columns
where table_name='XXCR_STG_SITE_USES' and
  column_name='MULTI_CURR_SUMMARY';

select table_name,listagg(column_name,',') within group (order by column_id) cols
from all_tab_columns
where owner like 'APEX\_%' escape '\' and
  table_name in ('APEX_APPLICATION_PAGE_PROC','APEX_APPL_PAGE_IGS','APEX_APPL_PAGE_IG_COLUMNS')
group by table_name;

select name,type,line,rawtohex(standard_hash(rtrim(text,chr(10)||chr(13)||chr(9)||' ')||'#','SHA256')) h
from user_source
where name in ('XXCR_ROLLOUT_PKG','XXCR_CUTOVER_PKG') and
  type in ('PACKAGE','PACKAGE BODY')
order by name,type,line;

select owner,table_name,listagg(column_name,',') within group (order by column_id) cols
from all_tab_columns
where owner like 'APEX%26%' and
  table_name in ('APEX_APPLICATION_PAGE_PROC','APEX_APPL_PAGE_IGS','APEX_APPL_PAGE_IG_COLUMNS','APEX_APPLICATION_PAGE_ITEMS') and
  regexp_like(column_name,'EDIT|CLIP|CELL|PROCESS|SOURCE|ITEM_NAME|PAGE_ID|REGION_ID')
group by owner,table_name;

select count(*) uses_in_b7,
  count(distinct su.stg_site_use_id) eligible_conflicts,
  count(distinct s.src_cust_account_id) accts,
  sum(case when nvl(su.tgt_primary_flag,'N')='Y' and
  u.primary_flag='Y' then 1 else 0 end) primaries
from xxcr_export_lines l,xxcr_stg_site_uses su,xxcr_stg_sites ss,xxcr_stg_customers s,apps.hz_cust_acct_sites_all@tms a,apps.hz_cust_site_uses_all@tms u
where l.batch_id=7 and
  l.record_type='SITE_USE' and
  l.recon_status='VERIFIED_IN_EBS' and
  su.stg_site_use_id=l.stg_row_id and
  su.stg_site_id=ss.stg_site_id and
  su.stg_cust_id=s.stg_cust_id and
  su.include_yn='Y' and
  ss.include_yn='Y' and
  s.include_yn='Y' and
  nvl(ss.addr_changed_yn,'N')<>'Y' and
  a.cust_account_id=s.src_cust_account_id and
  a.party_site_id=ss.src_party_site_id and
  a.org_id=45683 and
  a.status='A' and
  u.cust_acct_site_id=a.cust_acct_site_id and
  u.org_id=a.org_id and
  u.status='A' and
  u.site_use_id=l.ebs_primary_id and
  u.site_use_code=su.tgt_site_use_code;

select su.stg_site_use_id,s.stg_site_id,su.src_site_use_id,s.src_cust_acct_site_id,s.src_party_site_id,su.include_yn,su.auto_excluded_by
from xxcr_stg_site_uses su,xxcr_stg_sites s
where su.stg_site_id=s.stg_site_id and
  su.project_id=81 and
  s.stg_site_id=74037;

select count(*) included_billtos,
  sum(case when su.tgt_overall_credit_limit is not null or su.tgt_trx_credit_limit is not null then 1 else 0 end) inline_nonnull
from xxcr_stg_site_uses su
where su.project_id=81 and
  su.include_yn='Y' and
  su.tgt_site_use_code='BILL_TO';

select count(*) expected_cols
from user_tab_columns
where table_name='XXCR_EXPORT_LINES' and
  substr(column_name,1,9)='EXPECTED_';

select count(*) stg_objects
from all_objects@adg
where owner in ('BOLINF','APPS') and
  object_name in ('XXCR_EBS_CUST_LOAD_PKG','XXCR_EBS_CUST_LOAD_STG');

select count(*) uses_tested,
  sum(case when baseline=0 then 1 else 0 end) blocked_before,
  sum(case when edited=0 then 1 else 0 end) blocked_after
from (select su.stg_site_use_id,
  sum(decode(pa.tgt_overall_credit_limit,su.tgt_overall_credit_limit,1,0)*decode(pa.tgt_trx_credit_limit,su.tgt_trx_credit_limit,1,0)) baseline,
  sum(decode(pa.tgt_overall_credit_limit+1,su.tgt_overall_credit_limit,1,0)*decode(pa.tgt_trx_credit_limit,su.tgt_trx_credit_limit,1,0)) edited
from xxcr_stg_site_uses su,xxcr_stg_sites s,xxcr_stg_customers c,xxcr_stg_profile_amts pa
where su.project_id=81 and
  s.stg_site_id=su.stg_site_id and
  c.stg_cust_id=su.stg_cust_id and
  su.include_yn='Y' and
  s.include_yn='Y' and
  c.include_yn='Y' and
  c.action_code='EXTEND_OU' and
  su.tgt_site_use_code='BILL_TO' and
  su.tgt_overall_credit_limit is not null and
  pa.project_id=su.project_id and
  pa.stg_site_use_id=su.stg_site_use_id and
  pa.include_yn='Y' and
  (su.tgt_credit_currency is null or upper(trim(pa.tgt_currency_code))=upper(trim(su.tgt_credit_currency))) and
  pa.tgt_overall_credit_limit+1<1e18 and
  nvl(pa.tgt_trx_credit_limit,0)<=pa.tgt_overall_credit_limit+1
group by su.stg_site_use_id);

select page_id,is_editable,
  count(*) grids
from apex_appl_page_igs
where application_id=600
group by page_id,is_editable
order by 1;

select page_id,item_name
from apex_application_page_items
where application_id=600 and
  item_name in ('P5_LOADED_PROJECT_ID','P60_ALLOW_NONEMPTY_OU_YN','P60_LOADED_PROJECT_ID','P60_BATCH_ID');

select page_id,process_name,
  instr(upper(process_source),'SUPERSEDED') supersede_pos,
  instr(upper(process_source),'L_BATCH_ID := NULL') clear_pos,
  instr(upper(process_source),'GENERATE_EXPORT_BATCH',1,2) generate_pos
from apex_application_page_proc
where application_id=600 and
  page_id=60 and
  instr(upper(process_source),'PREPARE_DOWNLOAD_DAT')>0;

select count(*) rows_matched,
  count(distinct l.seq_no) distinct_sequences
from xxcr_export_lines l,apps.xxcr_ebs_cust_load_stg@tms t
where l.batch_id=7 and
  l.project_id=81 and
  t.batch_id=l.batch_id and
  t.record_type=l.record_type and
  t.seq_no=l.seq_no and
  t.stg_row_id=l.stg_row_id and
  t.ebs_primary_id=l.ebs_primary_id and
  t.load_status=l.ebs_stg_status;

select length(listagg(lpad(level,3,'A')||':'||to_char(100000,'FM999999999990'),chr(59)||' ') within group(order by level)) simulated_length
from dual
connect by level<=21;
```

</details>

<details>
<summary>EBS_TTRXI and DTRXI4 · executed on both · 7 SELECT statements per connection</summary>

```sql
select user db_user,
  sys_context('USERENV','DB_NAME') db_name,
  sys_context('USERENV','CON_NAME') con_name,
  regexp_substr(sys_context('USERENV','SERVICE_NAME'),'^[^.]+') service,
  to_char(systimestamp,'YYYY-MM-DD HH24:MI:SS TZH:TZM') as checked_at
from dual;

select release_name
from apps.fnd_product_groups;

select owner,object_type,object_name,status
from all_objects
where owner in ('APPS','BOLINF') and
  object_name in ('XXCR_EBS_CUST_LOAD_PKG','XXCR_EBS_CUST_LOAD_STG');

select a.package_name,a.object_name,
  count(*) arg_rows
from all_arguments a
where a.owner='APPS' and
  a.data_level=0 and
  a.package_name in ('HZ_LOCATION_V2PUB','HZ_PARTY_SITE_V2PUB','HZ_CUST_ACCOUNT_SITE_V2PUB','HZ_CUSTOMER_PROFILE_V2PUB','HZ_CONTACT_POINT_V2PUB','HZ_PARTY_V2PUB','HZ_PARTY_CONTACT_V2PUB','HZ_CUST_ACCOUNT_ROLE_V2PUB','HZ_CUST_ACCOUNT_V2PUB','HZ_PAYMENT_METHOD_PUB','IBY_FNDCPT_SETUP_PUB') and
  a.object_name in ('CREATE_LOCATION','CREATE_PARTY_SITE','CREATE_CUST_ACCT_SITE','CREATE_CUST_SITE_USE','CREATE_CUSTOMER_PROFILE','CREATE_CUST_PROFILE_AMT','CREATE_CONTACT_POINT','CREATE_PERSON','CREATE_ORG_CONTACT','CREATE_CUST_ACCOUNT_ROLE','CREATE_ROLE_RESPONSIBILITY','CREATE_CUST_ACCT_RELATE','CREATE_PAYMENT_METHOD','SET_PAYER_INSTR_ASSIGNMENT')
group by a.package_name,a.object_name
order by 1,2;

select organization_id,date_from,date_to
from apps.hr_all_organization_units
where organization_id in (30210,45683);

select count(*) target_ou
from apps.hr_organization_information
where organization_id=45683 and
  org_information_context='CLASS' and
  org_information1='OPERATING_UNIT' and
  org_information2='Y';

select count(*) active_tgt_lookup
from apps.fnd_lookup_values
where language='US' and
  enabled_flag='Y' and
  sysdate between start_date_active and
  nvl(end_date_active,sysdate+1) and
  ((lookup_type='TREX_BILL_TO_ENABLED_RESP' and
  lookup_code='69421') or (lookup_type='TREX_ARC_INV_ORG' and
  lookup_code='45683'));
```

</details>

<details>
<summary>EBS_TTRXI only · 16 SELECT statements per connection</summary>

```sql
select count(*) pkg_errors
from all_errors
where owner='APPS' and
  name='XXCR_EBS_CUST_LOAD_PKG' and
  attribute='ERROR';

select constraint_name,status,validated,search_condition_vc
from all_constraints
where owner='BOLINF' and
  constraint_name='XXCR_EBS_CUST_STG_CK1';

select count(*) stg_cols
from all_tab_columns
where owner='BOLINF' and
  table_name='XXCR_EBS_CUST_LOAD_STG';

select index_name,status
from all_indexes
where table_owner='BOLINF' and
  table_name='XXCR_EBS_CUST_LOAD_STG';

select batch_id,record_type,load_status,
  count(*) cnt
from apps.xxcr_ebs_cust_load_stg
where batch_id in (6,7)
group by batch_id,record_type,load_status
order by 1,2;

select request_id,phase_code,status_code
from apps.fnd_concurrent_requests
where request_id in (1867825320,1867825642);

select u.site_use_id,u.status su,s.status cas,p.status ps,c.status acct,h.status party
from apps.hz_cust_site_uses_all u,apps.hz_cust_acct_sites_all s,apps.hz_party_sites p,apps.hz_cust_accounts c,apps.hz_parties h
where u.cust_acct_site_id=s.cust_acct_site_id and
  s.party_site_id=p.party_site_id and
  s.cust_account_id=c.cust_account_id and
  c.party_id=h.party_id and
  s.org_id=30210 and
  (p.party_site_number='25717601' or s.cust_acct_site_id=25717601);

select name,type,line,rawtohex(standard_hash(rtrim(text,chr(10)||chr(13)||chr(9)||' ')||'#','SHA256')) h
from user_source
where name in ('XXCR_EBS_CUST_LOAD_PKG') and
  type in ('PACKAGE','PACKAGE BODY')
order by name,type,line;

select concurrent_program_name,enabled_flag
from apps.fnd_concurrent_programs
where concurrent_program_name in ('XXCR_EBS_CUST_ROLLOUT_IMP','XXCR_EBS_CUST_LOAD_LDR');

select organization_id,set_of_books_id
from apps.hr_operating_units
where organization_id in (30210,45683);

select lookup_type,lookup_code,enabled_flag,
  case when sysdate between start_date_active and
  nvl(end_date_active,sysdate+1) then 'Y' else 'N' end dated
from apps.fnd_lookup_values
where language='US' and
  ((lookup_type='TREX_BILL_TO_ENABLED_RESP' and
  lookup_code='69421') or (lookup_type='TREX_ARC_INV_ORG' and
  lookup_code='45683'));

select count(*) sites,
  sum(case when st.site_ups_acct_num is not null then 1 else 0 end) staged_ups,
  sum(decode(st.site_ups_acct_num,a.attribute8,0,1)) ups_diffs
from apps.xxcr_ebs_cust_load_stg st,apps.hz_cust_acct_sites_all a
where st.batch_id=7 and
  st.record_type='SITE' and
  a.cust_acct_site_id=st.ebs_primary_id and
  a.org_id=45683 and
  a.status='A';

select count(*) as active_uses,
  count(distinct u.site_use_id) distinct_uses,
  sum(decode(u.primary_flag,st.primary_flag,0,1)) primary_diffs
from apps.xxcr_ebs_cust_load_stg st,apps.hz_cust_site_uses_all u
where st.batch_id=7 and
  st.record_type='SITE_USE' and
  u.site_use_id=st.ebs_primary_id and
  u.org_id=45683 and
  u.status='A' and
  u.site_use_code=st.site_use_code;

select count(*) as profile_amts,
  sum(decode(pa.overall_credit_limit,st.overall_credit_limit,0,1)) overall_diffs,
  sum(decode(pa.trx_credit_limit,st.trx_credit_limit,0,1)) order_diffs
from apps.xxcr_ebs_cust_load_stg st,apps.hz_cust_profile_amts pa,apps.hz_customer_profiles p
where st.batch_id=7 and
  st.record_type='PROF_AMT' and
  pa.cust_acct_profile_amt_id=st.ebs_primary_id and
  p.cust_account_profile_id=pa.cust_account_profile_id and
  p.status='A' and
  pa.currency_code=st.currency_code;

select count(*) as active_customers
from apps.xxcr_ebs_cust_load_stg st,apps.hz_cust_accounts a,apps.hz_parties p
where st.batch_id=7 and
  st.record_type='CUSTOMER' and
  a.cust_account_id=st.ebs_primary_id and
  a.status='A' and
  p.party_id=a.party_id and
  p.status='A' and
  p.party_id=st.ebs_secondary_id;

select case when not (x=y or x is null and
  y is null) then 'FAIL' else 'FALL_THROUGH' end same_text_branch,
  case when not (n=m or n is null and
  m is null) then 'FAIL' else 'FALL_THROUGH' end same_num_branch
from (select cast(null as varchar2(2)) x,'A' y,cast(null as number) n,1 m
from dual);
```

</details>

<details>
<summary>DTRXI4 only · 4 SELECT statements per connection</summary>

```sql
select object_name,owner,status
from all_objects
where object_name like 'XXCR%EBS%CUST%' and
  owner in ('APPS','BOLINF');

select concurrent_program_name,enabled_flag
from apps.fnd_concurrent_programs
where concurrent_program_name in ('XXCR_EBS_CUST_ROLLOUT_IMP','XXCR_EBS_CUST_LOAD_LDR');

select organization_id,set_of_books_id
from apps.hr_operating_units
where organization_id in (30210,45683);

select object_name,status,
  count(*) cnt
from all_objects
where owner='APPS' and
  object_name in ('IBY_FNDCPT_SETUP_PUB','HZ_CUST_ACCOUNT_SITE_V2PUB','HZ_CUST_ACCOUNT_V2PUB','HZ_CUST_PROFILE_V2PUB')
group by object_name,status;
```

</details>

<details>
<summary>Measured file inventory and source reference key · 35 matches</summary>

Paths are relative to the release directory. A reference such as `R:10401–10423` identifies the file below and its one-based source lines.

| §2 | Key | File | LF | Bytes | SHA-256 |
|---:|---|---|---:|---:|---|
| 1 | E00 | [ebs/00_apps_seed_hz_created_by_module.sql](ebs/00_apps_seed_hz_created_by_module.sql) | 240 | 7636 | `8bdc1eeef009a9df9db28821d0530b25e72624e835f13a968de8985a286dd73b` |
| 2 | E01 | [ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql](ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql) | 307 | 12614 | `f952e61419fa8adad9d218a2cbf5c2ddf0a907cec20633eb530d308dcc549656` |
| 3 | CTL | [ebs/02_xxcr_ebs_cust_load.ctl](ebs/02_xxcr_ebs_cust_load.ctl) | 141 | 6056 | `8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c` |
| 4 | E03 | [ebs/03_apps_xxcr_ebs_cust_load_pkg.sql](ebs/03_apps_xxcr_ebs_cust_load_pkg.sql) | 2327 | 95311 | `6cd94192cb73b5f41aa8f48dbb553fa89d176e6ef8ad6e9c652081e98b7110d8` |
| 5 | E04 | [ebs/04_xbol_fnd_conc_prog_reg.sql](ebs/04_xbol_fnd_conc_prog_reg.sql) | 313 | 13308 | `125b74fb81fe33683e7c59e600b7f7dd2a496272d048d027ecd9ec94177a7e43` |
| 6 | Guide | [ebs/README_EBS_CUTOVER_DEPLOY.md](ebs/README_EBS_CUTOVER_DEPLOY.md) | 77 | 10737 | `40b73e11056edd898e1886b50ea42542bc6c65ad9ee7b3654a42fe52d096d516` |
| 7 | R | [sql/02_xxcr_packages.sql](sql/02_xxcr_packages.sql) | 15908 | 775007 | `045a9575d898fe2c3768a8f9757bc6c5294893159e038dd3d277fd298f773159` |
| 8 | X | [sql/26_xxcr_phase2_cutover_recon.sql](sql/26_xxcr_phase2_cutover_recon.sql) | 3218 | 154670 | `563d2f98c94def94f24ad370a1a7e29b45169c77d385a2a5ef3f48eaebf59d2e` |
| 9 | P0 | [apexlang/cust-rollout/pages/p00000-global-page.apx](apexlang/cust-rollout/pages/p00000-global-page.apx) | 111 | 3821 | `8fa32c0f9b5ecd8d200b883875c9c21d0b6f0e22e3ecb5d665375dd4b7c4660a` |
| 10 | P1 | [apexlang/cust-rollout/pages/p00001-home.apx](apexlang/cust-rollout/pages/p00001-home.apx) | 1903 | 60680 | `6850770625767ac220df095f9ae04bc0f014a3de42c29d6a8100c2a816f91723` |
| 11 | P5 | [apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx](apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx) | 591 | 18955 | `aa12593c57b3d59b81cf3c2cfd105f3f5b4778fdbf5a92a4ecdf2f23978230af` |
| 12 | P10 | [apexlang/cust-rollout/pages/p00010-customers-sites.apx](apexlang/cust-rollout/pages/p00010-customers-sites.apx) | 4807 | 121007 | `50edccf722899f8f2697db00e5da78850e6c3122eeac09ede17b3aca67f7b766` |
| 13 | P40 | [apexlang/cust-rollout/pages/p00040-find-duplicates.apx](apexlang/cust-rollout/pages/p00040-find-duplicates.apx) | 1246 | 35209 | `b8d86364426a4ecdb79735d29fadbbca2843671866844f1bc12e46404df30989` |
| 14 | P50 | [apexlang/cust-rollout/pages/p00050-validation-phase.apx](apexlang/cust-rollout/pages/p00050-validation-phase.apx) | 601 | 16191 | `3c5274a62808ce5ad8d185c66dc86237b2f8eca7e175576eb49bd2d74e3b6d3d` |
| 15 | P60 | [apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx](apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx) | 1553 | 46376 | `f41c9e1fe5cb5929063e84c1190a1effc19cb7e4c13d006831f7017cae21a9c3` |
| 16 | P80 | [apexlang/cust-rollout/pages/p00080-security-admin.apx](apexlang/cust-rollout/pages/p00080-security-admin.apx) | 1867 | 58749 | `c53aa4e1bbfdd0dc85b64790770cb2794993071124d1af865547aba69b5fc1d7` |
| 17 | P90 | [apexlang/cust-rollout/pages/p00090-about.apx](apexlang/cust-rollout/pages/p00090-about.apx) | 1396 | 98577 | `728b64d3961a49fd050a26b8d5554135942444b87822ea22174cb9450041ae1b` |
| 18 | Nav | [apexlang/cust-rollout/shared-components/lists/navigation-menu.apx](apexlang/cust-rollout/shared-components/lists/navigation-menu.apx) | 127 | 2342 | `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` |
| 19 | L1 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx) | 21 | 621 | `dc4b0b74e858e6df12603c0d82554d6043a2b80272aa45c175cd4df4ff41134f` |
| 20 | L2 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx) | 21 | 612 | `a9c654864f6b1f3fbb5b608d87580044a40eba14bbc69bb30bc2bf17de94aaa7` |
| 21 | L3 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx) | 21 | 609 | `6b306775ed21714627ede2ba2045719eb655156a87c7fc03475d94a56e2bf69f` |
| 22 | L4 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx) | 21 | 615 | `f38e5fc482613f9f28ced2898a9e27f98405db5e18e78cdf7c8e1a6523f8f20b` |
| 23 | L5 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx) | 21 | 626 | `7f10c35eea080f040ed1076349a12855e5830c2cf484bdb12e79c7065c45c6af` |
| 24 | L6 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx) | 21 | 615 | `685abfc08166cd64018fdd53356fd65a1162d17c270739a99a11733203f90683` |
| 25 | L7 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx) | 21 | 595 | `4792b36a2169976cdb4db342c94fca480c3ceec1d0e9b891c6de8ffa92b3fbcf` |
| 26 | L8 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx) | 21 | 618 | `74660bc7d96824261bb584145b2c8c96b2a06c22128be2b5c83d4bb92abcbd90` |
| 27 | L9 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx) | 21 | 621 | `892ef9daf4eea02e31f693434c3175ffa65b92a5f165cdea23077955db62aa0e` |
| 28 | L10 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx) | 31 | 1023 | `6988e980ce3ed4a433dc3f2c2d5aa3608a5db27e7ff48085ee4ca72ef525e4ca` |
| 29 | L11 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx) | 21 | 618 | `3b505835c909838e1b3ff3ca57d8689082d8a9e2d6c241a7f6ebb115c811da59` |
| 30 | L12 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx) | 21 | 612 | `34a662ee21162b1da93183f56b0c187553cdc4474331a3a9561225b370950eab` |
| 31 | L13 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx) | 21 | 623 | `b96b430f1cbace499de0cc09cf4854585a409fc1d930e1a11a0fde9962b28df2` |
| 32 | L14 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx) | 31 | 1035 | `6931398ff6e07544fb0dd80a8e7d03819898f59f289e83779af781f61c36f86b` |
| 33 | L15 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx) | 21 | 617 | `dfa6fbc6b3efbdb7f1153d4baaed80e6f51ae0bf6712ef0ae22c09761eee338b` |
| 34 | L16 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx) | 31 | 1017 | `d5f4f9916a48c92f4a2e0b83b4b0b056751a1e026a2c8c7797b844f624fff80a` |
| 35 | L17 | [apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx](apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx) | 21 | 609 | `5b33666cd4c3a2c8f428e925747c3d7a6b7ea95aec2ebba7498eb9636e29f74c` |

</details>

## 2. Overall `v2.3` Verdict

**HOLD — BLOCKERS REMAIN**

**20 findings · 3 Blocker · 11 High · 5 Medium · 1 Low.** Three paths justify the hold. A corrected production retry can reject its own committed parents. A valid Sheet 5 change can fail both credit gates. A mismatched existing site can pass import and reconciliation. Fix B1–B3 first, then close the high-risk data and operator paths before treating a full-volume run as acceptance evidence. The tests in §5 are proposed for isolated clones.

## 3. `v2.3` Fix Verification

The inventory above maps R to `sql/02_xxcr_packages.sql`, X to `sql/26_xxcr_phase2_cutover_recon.sql`, E03 to `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` and P numbers to APEX pages.

**Closed** means the stated behavior is present in source. **Partially closed** identifies the specific remaining path. Runtime acceptance remains separate.

### §5A · Live hardening

| Claim | Source result |
|---|---|
| HEADER constraint | **Closed.** E01:164–166,175–201,294–305 cover create, upgrade and postcondition for the six states. E03:2232–2240 commits VALIDATING before the passes. |
| Active-only extract and catch-up | **Partially closed.** R:2646–2647,2737–2761,4046–4047,4134–4158 filter the driving use, account site, party site, account, party and optional BILL_TO chain. R:3204–3205,3236–3255,4768–4769,4800–4819 filter the referenced billing chain. R:3538–3563,5111–5136 check active role, forward dated CONTACT and active person. Later reads can still use previously staged parents without rechecking the chain (H2). |
| Enrich Step A | **Partially closed.** R:6048–6058,6083–6084,6091–6104,6115–6145 check use, account site, party site and account. The customer party status is absent from the sibling query. |
| VAL-313 | **Partially closed.** R:10547,10560–10664 use 100-ID slices with matching bind indices and advance past each high bound. R:10666–10765 covers inactive account sites, exact uses, primary conflicts and footprint. See B1 and H1 for lineage and effective keys. |
| VAL-314 | **Partially closed.** R:10807,10839–10927,10933–11102,11108–11193,11199–11290 cover account/party, effective party site/location, conditional source account site, use and reused contact in 100-ID chunks. R:11123–11126 reads only use ID/status. SQLcl confirmed that excluded staging uses 72530 and 72531 under site 74037 map to uses 17044048 and 17044049. Both uses, source account site 25717601 and the party site are inactive. This supports all three reported rows. H2 concerns a different case where a child stays active. |
| VAL-203 | **Closed.** R:9653–9672 requires included sites on both sides of the SHIP_TO to BILL_TO lookup. |
| Customer action | **Closed for the whitelist.** R:13581–13591,13610–13647 accept EXTEND_OU and SKIP, reject NEW_ACCT/unknown actions and derive the action from inclusion. See H8 on duplicate exclusions. |
| Automatic exclusions and audit | **Partially closed.** R:13249–13308 implements the three parent tests and clamp, called at R:13705,13887,14163,14299,14399,14498. The unchanged excluded-parent case is covered. For an import ID, RESTORE at R:7192,7224,7262,7310,7358,7406 and EXCLUDE at R:7455,7483,7514,7548,7579,7607 cover SITE, SITE_USE, CONTACT, MULTI_CURR, ACCT_RELATES and PAYMENT_INSTR respectively. R:14607–14615 recounts deltas. H9 and M2 cover missed children and misleading display. |
| Duplicate workbook | **Partially closed.** R:14799–14805,15408–15468,15563–15569,15602–15615 cover open decisions, project/revision and allowed actions. R:14907–14913 defines General style 6 with format ID 0, used at R:15070,15075,15081,15177,15183,15188,15270,15276,15280. No forced grouping. H7 covers inconsistent IDs. |
| Dynamic duplicate scan | **Closed for manual requests.** R:8833,8866–8874,8896–8938 count all staged customers and dispatch synchronously through 1,000 or schedule above it. Worker and status at R:8780–8787,8698–8751. P40:713–738,983–1004,1041,1090–1095 expose dispatch and Check Status. Uploads bypass this branch (M3). |
| Footprint and confirmation | **Closed in package, partially closed in UI.** X:1118–1230 counts all OU accounts/sites/uses and included overlap in 200-ID slices autonomously. X:1261–1283 renders counts. X:1396–1398,1523–1549 raises -20609 on probe failure or unconfirmed nonempty DRY_RUN/CUTOVER. DELTA_RETRY is exempt. P60:1014–1043,1285–1306,1361,1448–1452,1495–1500 display, forward and reset the switch. See H4. |
| Download and supersession | **Partially closed.** X:2623–2656 rejects SUPERSEDED and every revision mismatch with -20618. X:1716–1731 supersedes prior EXPORTED, unreconciled DRY_RUN files, preserving reconciled parents. P60:1317–1353 selects a current default. Explicit stale selection and same-revision readiness changes remain unsafe (H3, H5). |
| Instance routing | **Closed in source.** P1:81–94,185,403,713–748,848–882,1318–1367,1533–1559,1605–1625,1687–1696,1747–1754 show the indicator, TMS default, project pull selection and both cache refreshes. Mappings are TMS/TTRXI, TMS_DTRXI4/DTRXI4 and ADG/PTRXI. |
| 17 grids | **Closed in source.** Cell selection and copy pairs start at P1:152, P10:62,454,943,1575,1854,2246,2615,3695, P40:129, P50:85, P60:121,610, P80:84,364,964 and P90:245. Each next line completes the pair. Only P50:55–61,211–234,569–596 enables warning ACK edits. |
| About and Help | **Partially closed.** P90:779–817,1081–1082 includes the workflow and both checks. The version, scan instructions, confirmation and credit guidance remain inconsistent (L1). |

### §5B · Foundation checks relevant to this decision

- **Wire and install.** SQL error exits at E00:4, E01:14, E03:3, E04:11, R:2 and X:16. Lookup update at E00:171. Compared E01:29–154, CTL:19–138 and X:544–617,647–833. All 120 names align in order with the header and numbered builder arguments. Both builders contain 119 tab separators. CTL uses explicit numeric locale conversion. No procedural DECODE in E03 or flashback dependency found.
- **Loader.** E03:272–291,336–337,371–438,556–571,818–875,1200–1206,2064,2132–2145,2225,2251–2275 and E04:292–294 cover active profile checks, retry selection including ERROR and VALIDATED, primary handling, OU context, locking and incompatibility. Existing-row equivalence remains incomplete (B3). E03:1748–1750,1779–1814 and X:2829–2837,2930–2938 check the active related account, target OU, type and relationship flags.
- **Local controls.** R:711–768,1778,2212,2620,7098 and X:1044–1053,1396,1459 show project controls and transaction isolation. R:15874–15906 and X:3193–3205 check compilation. R:1328,1331–1368,1584–1593,1621,1668–1675,13429–13449,13511–13535 cover regex, numeric normalization, bounds and the 60-column parser. R:9749–9810,9833–9950,10101–10106,10337–10355,10384–10510,11301–11353 contain VAL-300, 204 and 304–312. E03:141–214 also checks the GL combination. R:6552–6565,10453–10510 and X:319–332,2850–2853,2943–2947 apply the IBY scope, with target site-use equality during reconciliation.
- **Reconciliation.** X:160–179,209–228 defines 20 expected fields, exceeding the brief’s 15. X:2698–2715,2787–2866,2963–3066 covers batch identity, header, detail counts, sequence and dynamic lookups. Static count across eight lookup shapes for seven entities, including both payment variants, gives 26 projected fields including the primary ID and 16 ID binds apiece. No positional mismatch found. This does not establish remote SQL compilation or semantic coverage.
- **APEX.** P0:51–66, Nav:88–89, P5:426–445, P10:2115,4672–4690, P60:1317–1353 and L1–L17 lines 7–13 show switcher, navigation, project state, location label and link filtering. L10, L14 and L16 also scope by OU. See M4 on download resolution. The assembled parent tree contains 50 APX files, two JSON files and five PNGs, 57 files total.

## 4. New or Remaining Findings

The scenarios below combine source traces with the read-only evidence in §1. Severity reflects the impact if the stated conditions occur. The proposed mutation and concurrency tests remain unexecuted.

### Blocker

#### B1 · Production rejects its own committed parents after an Excel correction

**Evidence.** Guide:61,67 and P90:868 prescribe a delta after partial import. R:14617–14628 reruns validation after a change. R:10645–10658,10695–10737 unconditionally records a target use or primary conflict. X:1018–1033,1569–1601,1608–1621,1691–1699 requires clear project readiness on PTRXI and carries the failed row’s ancestors.

**Failure.** An unchanged reused party site gains its BILL_TO, then a payment fails. Reconcile the successful use and failed payment, allow ADG to catch up, correct the payment in Excel and revalidate. VAL-313 now sees the committed BILL_TO. The error blocks export with -20603. Following the suggested exclusion also drops the payment (R:7617–7630), triggering the missing-row guard at X:2389–2400. Other successful uses in the project can block the same retry. A clone delta can pass because it skips that production gate.

**Fix.** Compute the retry set first. Evaluate conflicts for failed rows and dependencies against the authorized CUTOVER chain. Allow reuse only on exact, still-active verified IDs with matching account, OU, site, code and managed values. Keep unrelated collisions, unknown replication state and all applicable approval gates blocking. Test a second-generation delta too.

#### B2 · Sheet 5 cannot change a populated preferred limit

**Evidence.** R:3263–3281,3457–3459,4830–4837,5024–5026 populate site-use amounts. R:6385–6402 creates the currency row. R:13899–13911 protects inline values. R:14340–14356 updates the currency row. R:7789–7829 refreshes the summary only. The trigger in `../sql/16_xxcr_wave5_security_and_integrity.sql:449–485` does not mirror those amounts.

**Failure.** Start with one USD BILL_TO amount of 1,000. Change only Sheet 5 to 1,200. VAL-309 at R:10401–10423 still demands an included USD row matching 1,000 and the previous order limit. X:995–1016,1029 independently blocks readiness. Excluding the sole row has the same problem. X:2014–2016,2117–2118 already uses the intended Sheet 5 source.

**Fix.** Derive display values from the included currency rows. Replace both equality tests with the same coverage rule that separates a missing extraction from an intentional edit, clear or exclusion. Keep one editable source.

#### B3 · A missing managed value can pass both SKIPPED_EXISTS and live verification

**Evidence.** E03:54–63 returns equality OR both-null. With exactly one NULL, equality is UNKNOWN and both-null is false. The result and its negation are NULL. PL/SQL does not enter an IF on NULL.

**Failure.** Send a populated UPS account (X:1908) to an otherwise matching active site whose ATTRIBUTE8 is NULL. At E03:712–724 the mismatch branch can fall through to SKIPPED_EXISTS. X:2794–2800,2899–2905 never checks ATTRIBUTE8, so the line can become VERIFIED_IN_EBS. A missing required billing link has similar exposure at E03:997–1010,1084–1086,1103–1110,1139–1141 and X:2906–2917. Other callers include GL, profile amounts and IBY rank (E03:1069–1080,1300–1308,1995–2003). Some of those have a second check in reconciliation.

**Fix.** In both helpers explicitly return true for two nulls and false for one null before ordinary equality. Keep intentional optional-field guards. Persist and verify the managed site values and resolved billing link, using a comparison signature if preferable. Test both null directions, equal, unequal and both null through import and reconciliation.

### High

#### H1 · VAL-313 tests the original address after survivor reuse

R:9101–9148,7691–7706 can map candidate party site A to unchanged survivor B. X:1884–1886 and E03:637–640 use B. R:10669–10681,10699–10716 still build the inactive-site and exact-use keys from A. For two sites of the same party, a nonprimary conflict only at B escapes that check, while a conflict only at A can block a clean B. Resolve the effective party site once for validation and export, retaining A separately for source validation.

#### H2 · Active source and contact checks stop short of the full relationship

R:3995–4011,5083–5084,5111–5137 let catch-up revisit historical sites without proving the active parent chain or restricting the source account role to CONTACT. R:6091–6104 omits the customer party. R:10990–10992,11077,11123–11126 make source account-site testing conditional and look up a use by ID/status alone. R:11215–11230 groups active relationships by relationship party and object, without checking the original role or expected subject.

End the source role while leaving the relationship active, or inactivate the person after validation. The export carries source IDs (X:2189–2192), yet E03:1422–1456,1599–1602 can accept an active relationship and target role without checking the active person. X:2823–2828,2926–2929 verifies the target role against the returned party, missing the broken chain. Check source OU, account, site and use together. For REUSE_PERSON join the exact active source role, dated relationship and active subject, then recheck identity at import and live reconciliation. Preserve immutable person data.

#### H3 · Download of a stale selection can supersede another operator’s batch

P60:1045–1072 includes historical batches. P60:1457–1509 converts a superseded or stale pending selection to NULL and calls generation using the page mode. Operator B generates a new CUTOVER while A still has the old one selected. With CUTOVER retained, admin rights, clear readiness and an empty OU, A’s Download generates a third file. X:1701–1715 supersedes the newer CUTOVER and all current deltas. The stale ID never reaches -20618. Reject explicit stale or missing selections and refresh the list. Reserve generation for its explicit action.

#### H4 · Nonempty-OU confirmation can follow a different target

P60:1285–1306,1361,1429–1449 sends a project and a switch without the reviewed OU, instance, BSV or revision. A confirms OU X. B remaps the same project to nonempty OU Y (P5:475–479, R:1772–1788,1828–1829). X:1480–1493,1523–1549 locks the current row and accepts A’s old Y flag for the new target if other gates pass. Reproduce in DRY_RUN. Bind confirmation to the displayed scope and revision, compare under lock and require fresh review after changes. Also make an unavailable probe block the summary verdict at X:1272–1304, consistent with generation.

#### H5 · Warning withdrawal can be lost or leave a production file downloadable

P50:578–584 permits reversal. R:11584–11654 reads an error ID, updates it and logs success without locking the project or asserting one affected row. R:9539–9556,11456–11471 saves ACKs, deletes findings and restores them on new IDs. A concurrent withdrawal can wait for deletion, update zero rows and log WARNING_UNACK while the replacement remains acknowledged.

Even sequential withdrawal or a fresh validation error can leave the revision unchanged (R:9500–9507,11479,11638–11655). X:1024–1032 blocks new production generation, but X:2641–2656 can still return the previously generated pending file. Serialize on the project, reread the finding, require exactly one change before logging and invalidate pending importable downloads on readiness regression. Preserve reconciliation and retry ancestry.

#### H6 · CSV reaches master-data updates without workbook identity or freshness

P10:4392–4418,4454–4461,4754–4767 describe XLSX and pass the actual filename. R:13319–13380 only verifies B1/B2 for XLSX. R:13397–13402,13471–13498 explicitly parses CSV and infers the tab from headers. A stale Sheet 5 CSV with surviving IDs can overwrite a more recent secondary-currency correction even with stale override off (R:14340–14356). Require a validated XLSX and summary server-side before parsing any editable sheet. Reject unsupported formats before staging changes.

#### H7 · Valid but displaced IDs can redirect edits or duplicate decisions

R:12736–12757,12864–12894 prints account, site or location and source attributes. R:14271–14290,14340–14366,14471–14489,14534–14560 trusts a project-local ID without comparing the displayed identity. Swap the IDs of two secondary EUR rows on different accounts with equal exchange settings and different limits. Both updates can succeed against the opposite accounts. A nonnumeric ID can become NULL and bypass even the missing-row branch while R:14637–14643 reports APPLIED.

R:15592–15597,15617–15638 likewise prefers a valid Dup_ID over a contradictory candidate/survivor pair. Check immutable identity fields or a per-row token against the locked revision, require supplied IDs and pairs to agree, reject duplicate keys, and log every populated row with an unusable key.

#### H8 · Master upload can silently undo a resolved duplicate exclusion

R:9004–9011,9073–9080 records EXCLUDE_DUPLICATE and sets SKIP. On a freshly downloaded master, change Include to Y and leave SKIP intact. R:13581–13591,13610–13647 derives EXTEND_OU and clears the reason. R:7204–7216 can restore children. The rescan at R:14627 preserves resolved exclusions and suppresses rediscovery for that candidate (R:7870–7873,8094–8100). R:11371–11385 and X:945–949 count OPEN decisions. R:8449–8457,8472–8482 can even label this customer UNIQUE. A resolved exclusion and an included customer can coexist. Require reversal through duplicate review or reopen that decision atomically before inclusion.

#### H9 · Catch-up can strand new children under a temporarily excluded parent

Exclude a BILL_TO, add a new currency or payment in source, catch up and restore the parent. R:5236,6155–6165 still maps excluded uses. R:6385–6395,6605–6609,6628–6636 copies N without the automatic exclusion marker. R:6484–6493 does the same for relationships of excluded accounts. R:7566–7570,7594–7598,7625–7629 tags only included rows. R:7335–7337,7383–7385,7431–7433 restores only tagged rows. The new child stays omitted unless manually discovered. Record the inherited reason and parent at insertion as R:6132–6134 already does for sibling uses.

#### H10 · IBY primary edits can be accepted and verified without taking effect

R:6549 derives primary from rank 1, but R:12867–12893,12901 presents separate Primary and Preference fields. R:14504–14523,14545–14547 accepts independent changes and X:2352–2356,2367–2369 exports both. Swap Y and N between two IBY instruments of one type while leaving ranks 1 and 2 intact. E03:475–505 applies the flag consistency test only to AR. E03:524–554,1995–2003,2013–2026 uses IBY rank. X:2943–2950 can verify the original ordering despite the edit. For IBY, derive and display primary from rank and reject conflicting uploads. Keep the AR flag editable.

#### H11 · Same-batch payment retry trusts a previously committed inactive parent

E03:336–337,432–438,2132–2134 correctly leaves completed rows alone. E03:90–119,1236–1252,1853 resolves parents by staging status and IDs. After partial import, inactivate a committed SHIP_TO before retrying its IBY child. E03:1924–1951 checks instrument ownership. E03:1972–2003 can mark a matching assignment SKIPPED_EXISTS without checking the live use. Otherwise it can reach the API at E03:2018–2029. Whether the API rejects it is unverified. Recheck the active account, party, account site, party site, use, code and OU against the committed IDs before skip or creation. Keep all active site-use types eligible for IBY.

### Medium

#### M1 · Currency display can abort a whole project update

`../sql/01_xxcr_tables.sql:339` and `../sql/06_xxcr_api_completeness_tier1_tier2.sql:104` define MULTI_CURR_SUMMARY as VARCHAR2(240). R:6412–6419 bounds the initial value. R:7819–7829 later assigns an unbounded LISTAGG. With 21 three-letter currencies and 100000 per currency, each entry occupies 10 characters and 20 separators add 40, totaling 250 ASCII characters. On the supplied schema this exceeds the column limit and can raise ORA-12899 outside row savepoints during extract, catch-up or unrelated uploads (R:3664,5251,7059,14617,15673). Bound the display aggregate safely before assignment and handle aggregate overflow. Keep every detail row.

#### M2 · The workbook can predict exclusion for rows that will export

R:7561–7563,7620–7622 writes SITE_USE as the automatic cause. R:11776–11781 handles only ACCOUNT and SITE, so Tabs 5 and 7 show EXCLUDED_MANUAL (R:12764,12883). Restoring the use can reactivate those rows (R:7330–7350,7426–7446). Likewise Tab 2 uses the stored N in column B to predict N in C after the account becomes Y (R:12360–12374), while R:7204–7216 restores it. Show explicit intent separately from inherited status and compute the same restoration preview as the server. Test a genuine manual N alongside each automatic N.

#### M3 · Both upload paths still run full fuzzy matching in the request

R:13317,14627–14628,15408,15682–15683 perform rescans and validation while holding the project lock. R:8002–8063 allows 5,000 non-intercompany customers with distinct normalized names sharing stream, country and initial to generate up to 12,497,500 candidate pairs before the similarity cutoff. The workload bound is calculated. Elapsed time remains unmeasured. Even a one-cell correction can stall the session and other operators. Dispatch large post-upload scans against a committed revision, keep readiness pending until scan and validation finish for that revision, and expose failures through Check Status.

#### M4 · Initial page resolution can replace an explicit workbook target

P10:4663–4696 and P40:960–976 run before header at sequence 1 with fallback Y. P10:4621–4649 and P40:1030–1061 apply fallback N at sequence 5 to the already rewritten project. See `../sql/14_xxcr_sec_role_cap.sql:235–258`. If a saved request for a revoked or deleted project reaches initialization, it can return a different authorized project’s workbook. This is a wrong-project risk, with no demonstrated unauthorized read. For download requests preserve the original ID, require it to be authorized and skip fallback. Verify with a valid saved URL and an authenticated session after access changes.

#### M5 · Clearing an AR method exports the display label as the lookup key

R:13109–13114,14506,14547 allows an explicit `#CLEAR#` on Sheet 7. R:1673–1676,9892 skips the method lookup when empty. X:2325–2326 falls back to the masked value built with a descriptive prefix at R:6574. E03:1851,1861–1872 looks up the resulting string as the exact AR method name. An ordinary enabled method then fails validation. Require an actual method name for included AR rows, keep the display label out of the wire field and resolve against the target OU.

### Low

#### L1 · Help leaves out actions required during cutover

P90:980 still says v2.2. P90:459–471,797 omits the 1,000 split and Check Status. P90:852–875 omits nonempty confirmation. P90:704 implies editable minima absent from R:12736–12749. P90:669,874 conflates revision invalidation with supersession (R:14619–14628,15675–15683 and X:1569–1581,2644–2654). Align the guide with the actual controls and explain why a reconciled parent can remain usable for retry after its file becomes stale.

## 5. Top 5 Full-Volume TTRXI / DTRXI4 Rehearsal Tests

**Prerequisites for a separately authorized rehearsal.** Resolve the missing DTRXI4 loader and target OU identified in §1 before using the Project 81 scenario. Independently verify the clone identity, link, OU, COA, BSV, installed object validity, MOAC responsibility and server copy of `$XBOL_TOP/bin/XXCR_EBS_CUST_LOAD.ctl` with mode 644. Check FDFCMPD completion for new flex segments, an effective TREX_BILL_TO_ENABLED_RESP entry with non-null start date for the AR responsibility, and TREX_ARC_INV_ORG where required. Compare direct EBS results with OAF visibility. Keep all tests off production.

1. **Volume and boundary integrity on both clones.** Use at least 5,000 customers plus a short tail. Seed known valid and invalid markers before, on and after the 16-row reconciliation split (X:2715,3054), 50 GL combinations (R:10086), 100 distinct source and target IDs, 200 overlap IDs, 500 extract/catch-up IDs (R:2840,3027,3192,3511,4246,4756,5084) and 800 enrichment IDs (R:5872,6751). Exercise 999, 1,000 and 1,001 customers separately, including excluded rows and skewed names. Use the server loader. Compare file hash, 120 fields per logical record, single header, UUID, sequence, rejected rows and per-type ID sets against an independent manifest. Require every marker once, correct findings at each boundary, no false verified tail and recorded elapsed time, locks and job status.
2. **Native Excel round-trip and catch-up.** Open, recalculate and save both workbooks. A no-op must produce zero applied deltas. Change the sole preferred credit, exclude and restore each parent, catch up while excluded, include a 21-currency site and reverse a duplicate through the correct workbook. Try mismatched IDs, repeated IDs, stale CSV and a copied decision pair. Compare Excel preview, inclusion, delta actor/count, revision, export and EBS amounts by account/site/currency. Require no silent omissions, cross-account changes or reversal of manual exclusions.
3. **All entity paths and false-positive reconciliation.** Exercise reused contacts with inactive roles, expired relationships and inactive people, active and inactive ACCT_RELATE targets in both directions with reciprocal flags, AR on BILL_TO and IBY on SHIP_TO with two ranks. Include a same-party survivor remap, a missing managed DFF, wrong billing link, wrong-OU lookalikes and inactive or wrong-BSV CCIDs. Independently compare actual IDs, OU, status, flags, priorities, amounts and managed values. Require exact existing matches to skip, all mismatches to remain unverified, and zero changes to shared account/person data or the other OU.
4. **Retry after commit and delayed visibility.** Contrast VALIDATE-only mixed statuses with a partial IMPORT failing late on a payment. Capture committed parents and simulate delayed read visibility in a test harness. Test same-batch setup retry, parent inactivation, corrected Excel delta and a second child delta. Exercise the PTRXI readiness predicate in an isolated test harness without changing clone identity or connecting to PTRXI. Require terminal ancestry, proven parent reuse, only unresolved details plus required parents, no duplicate writes and rejection of unrelated conflicts. Compare every request ID, batch UUID and independent before/after ID set.
5. **Two operators, stale browser state and target switching.** In authenticated APEX 26.2 sessions on distinct projects, switch TTRXI and DTRXI4 and verify LOV, cache, footprint and workbook identity. On the same project race ACK withdrawal against validation, Download against newer generation and confirmation against remap. Test inaccessible saved URLs and a failed probe. Require a clear rejection for stale actions, no implicit replacement, no spurious success audit, no wrong-target export and no pending production-equivalent file after withdrawal. Capture page requests, batch history, revision and audit outcomes. Check selection and copy on all 17 grids and sole ACK editability.
