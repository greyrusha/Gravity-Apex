-- AR Autoinvoice Interface Summary
-- Source: Blitz Report AR Autoinvoice Interface Summary (report_id 56)
-- Target: Oracle APEX App 128, executed on the APEX host via @ADG.
--
-- APEX page items (rename to the actual page-item names if needed):
--   P_ORG_ID     Optional operating-unit organization_id. NULL/blank/non-numeric = all OUs.
--   P_SHOW_AGE   'Y' = show Age and group by age; anything else = default Blitz summary.
--
-- APEX region settings:
--   Location: Local Database
--   Type: SQL Query
--   Page Items to Submit: P_ORG_ID, P_SHOW_AGE
--   Use the query below without a trailing semicolon.
--
-- Semantics retained from Blitz:
--   * &columns/&group_by were replaced by the two mutually exclusive branches below.
--   * Show Age=Y adds TRUNC(SYSDATE-RILA.CREATION_DATE) to SELECT and GROUP BY.
--   * Error granularity is unchanged: if a line has multiple errors, its line count
--     and amount appear once per error message.
--   * INTERFACE_STATUS was already a Blitz GROUP BY key; it is now also displayed.
--   * ORG_ID is included for APEX filtering and drilldowns.
--   * COUNT was renamed to LINE_COUNT because COUNT is a SQL keyword.

select *
from (
  -- Default Blitz output: Show Age is not Y.
  select /*+ DRIVING_SITE(rila) */
    rila.org_id,
    haouv.name operating_unit,
    count(*) line_count,
    count(distinct decode(rila.interface_line_context,'ORDER ENTRY',rila.interface_line_attribute1)) order_count,
    cast(null as number) age,
    sum(rila.amount) amount,
    rila.currency_code,
    riea.message_text,
    rila.batch_source_name,
    rila.interface_line_context,
    rila.request_id,
    rila.interface_status
  from
    apps.hr_all_organization_units_vl@adg haouv,
    apps.ra_interface_lines_all@adg rila,
    apps.ra_interface_errors_all@adg riea
  where
    haouv.organization_id=rila.org_id and
    rila.interface_line_id=riea.interface_line_id(+) and
    rila.org_id=nvl(to_number(trim(:P_ORG_ID) default null on conversion error),rila.org_id) and
    nvl(upper(trim(:P_SHOW_AGE)),'N')<>'Y'
  group by
    rila.org_id,
    haouv.name,
    rila.currency_code,
    riea.message_text,
    rila.interface_status,
    rila.batch_source_name,
    rila.interface_line_context,
    rila.request_id

  union all

  -- Blitz Show Age=Y output: age is both selected and part of the grouping.
  select /*+ DRIVING_SITE(rila) */
    rila.org_id,
    haouv.name operating_unit,
    count(*) line_count,
    count(distinct decode(rila.interface_line_context,'ORDER ENTRY',rila.interface_line_attribute1)) order_count,
    trunc(sysdate-rila.creation_date) age,
    sum(rila.amount) amount,
    rila.currency_code,
    riea.message_text,
    rila.batch_source_name,
    rila.interface_line_context,
    rila.request_id,
    rila.interface_status
  from
    apps.hr_all_organization_units_vl@adg haouv,
    apps.ra_interface_lines_all@adg rila,
    apps.ra_interface_errors_all@adg riea
  where
    haouv.organization_id=rila.org_id and
    rila.interface_line_id=riea.interface_line_id(+) and
    rila.org_id=nvl(to_number(trim(:P_ORG_ID) default null on conversion error),rila.org_id) and
    upper(trim(:P_SHOW_AGE))='Y'
  group by
    rila.org_id,
    haouv.name,
    trunc(sysdate-rila.creation_date),
    rila.currency_code,
    riea.message_text,
    rila.interface_status,
    rila.batch_source_name,
    rila.interface_line_context,
    rila.request_id
)
order by
  operating_unit,
  line_count desc

-- Optional APEX LOV for P_ORG_ID (only OUs present in the interface):
--
-- select /*+ DRIVING_SITE(haouv) */
--   haouv.name display_value,
--   haouv.organization_id return_value
-- from
--   apps.hr_all_organization_units_vl@adg haouv
-- where
--   exists (
--     select 1
--     from apps.ra_interface_lines_all@adg rila
--     where rila.org_id=haouv.organization_id
--   )
-- order by
--   haouv.name
--
-- P_SHOW_AGE can be a static LOV with N=No and Y=Yes (default N).