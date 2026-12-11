set define off
set sqlblanklines on
set serveroutput on size unlimited

@@02_xxcr_packages.sql

alter package xxcr_security_pkg compile body;
alter package xxcr_ai_pkg compile body;

show errors package xxcr_rollout_pkg
show errors package body xxcr_rollout_pkg

select uo.object_name, uo.object_type, uo.status
  from user_objects uo
 where uo.object_name like 'XXCR%' and
       uo.status='INVALID'
 order by uo.object_name, uo.object_type;

declare
  l_contact_count number;
begin
  for r in (
    select xp.project_id, xp.project_code
      from xxcr_projects xp
     where xp.status='EXTRACTED'
     order by xp.project_id
  ) loop
    xxcr_rollout_pkg.refresh_contact_responsibilities(r.project_id);
    commit;

    select count(*)
      into l_contact_count
      from xxcr_stg_contacts xsc
     where xsc.project_id=r.project_id and
           xsc.src_responsibilities is not null;

    dbms_output.put_line('Project ' || r.project_id || ' (' || r.project_code
      || ') contacts with refreshed source responsibilities: ' || l_contact_count);
  end loop;
end;
/

select nvl(xsc.src_responsibilities, '(NONE)') as responsibilities,
       count(*) as contact_count
  from xxcr_stg_contacts xsc
 where xsc.project_id=1
 group by nvl(xsc.src_responsibilities, '(NONE)')
 order by contact_count desc, responsibilities
 fetch first 10 rows only;
