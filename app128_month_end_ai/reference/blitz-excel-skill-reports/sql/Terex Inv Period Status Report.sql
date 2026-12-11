-- Report: Terex Inv Period Status Report
-- DTRXI4 report_id: 640
-- Requested by Excel skills as: INV Period Close Pending Transactions
-- Match status: Likely equivalent

SELECT
    h.name                                                                    entity_name,
    --o.organization_id ,
    o.organization_name,
    o.organization_code,
    :p_period period_name,--p.period_name,
    p.schedule_close_date,
    p.period_close_date,
    decode(p.open_flag,'','Never Opened','Y','Open',
           decode(p.summarized_flag, 'Y', 'Closed', 'Closed not Summerized')) period_status,
    (
        SELECT
            user_name
        FROM
            apps.fnd_user
        WHERE
            user_id = p.created_by
    )                                                                         opened_by,
    (
        SELECT
            user_name
        FROM
            apps.fnd_user
        WHERE
            user_id = p.last_updated_by
    )                                                                         updated_by,
    p.creation_date,
    p.last_update_date,
    (    SELECT
             decode(open_flag,'','Never Opened','Y','Open',
           decode(summarized_flag, 'Y', 'Closed', 'Closed not Summerized'))
        FROM
            apps.org_acct_periods
        WHERE
                period_set_name = 'CORP CALENDAR'
            AND organization_id = o.organization_id
            --AND acct_period_id < p.acct_period_id
			AND period_name =to_char(to_date(:p_period,'MON-YYYY')-1,'MON-YYYY')
            )                        last_period_status
FROM
    apps.org_acct_periods             p,
    apps.org_organization_definitions o,
    apps.hr_operating_units           h
WHERE
        1=1
--and h.name =nvl(:P_OU_NAME ,h.name)
and nvl(o.DISABLE_DATE,sysdate)>= sysdate
--and o.ORGANIZATION_code = nvl(:P_inv_org ,o.ORGANIZATION_code)
    AND nvl(p.period_name(+), :p_period) = :p_period
    AND h.organization_id = o.operating_unit
    AND p.organization_id (+) = o.organization_id
    AND nvl(p.period_set_name, 'CORP CALENDAR') = 'CORP CALENDAR'
    AND (  nvl(:P_val_Exclude,'N')='N'
	     or (:P_val_Exclude ='Y'
		 and NOT EXISTS (
          SELECT
            1
        FROM
            apps.oe_sys_parameters_all
        WHERE
            parameter_code LIKE 'MASTER_ORGANIZATION_ID'
            AND org_id = o.operating_unit
            AND parameter_value = o.organization_id
    )) )
 AND (  nvl(:P_exclude_Exp_Inv,'N')='N'
	     or (:P_exclude_Exp_Inv ='Y'
      AND NOT EXISTS (
        SELECT
            1
        FROM
            apps.fnd_lookup_values_vl
        WHERE
                lookup_type = 'TREX_INV_CLOSE_ORG_EXCP_LIST'
            AND enabled_flag = 'Y'
            AND attribute1 = o.operating_unit
            AND attribute2 = o.organization_id
    )))
ORDER BY
    1,2
