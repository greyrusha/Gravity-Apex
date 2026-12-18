set define off
set sqlblanklines on
set serveroutput on size unlimited
whenever sqlerror exit failure rollback

-- Run as APPS on the target EBS R12.2 instance.
declare
l_lookup_type constant varchar2(30):='HZ_CREATED_BY_MODULES';
l_lookup_code constant varchar2(30):='XXCR_ROLLOUT';
l_view_appl_id constant number:=222;
l_security_group_id constant number:=0;
l_today constant date:=trunc(sysdate);
l_user_id constant number:=nvl(fnd_global.user_id,-1);
l_login_id constant number:=nvl(fnd_global.login_id,-1);
l_rowid varchar2(30);
l_count number;
l_tag fnd_lookup_values.tag%type;
l_start_date fnd_lookup_values.start_date_active%type;
l_end_date fnd_lookup_values.end_date_active%type;
l_territory_code fnd_lookup_values.territory_code%type;
l_attr_cat fnd_lookup_values.attribute_category%type;
l_attr1 fnd_lookup_values.attribute1%type;
l_attr2 fnd_lookup_values.attribute2%type;
l_attr3 fnd_lookup_values.attribute3%type;
l_attr4 fnd_lookup_values.attribute4%type;
l_attr5 fnd_lookup_values.attribute5%type;
l_attr6 fnd_lookup_values.attribute6%type;
l_attr7 fnd_lookup_values.attribute7%type;
l_attr8 fnd_lookup_values.attribute8%type;
l_attr9 fnd_lookup_values.attribute9%type;
l_attr10 fnd_lookup_values.attribute10%type;
l_attr11 fnd_lookup_values.attribute11%type;
l_attr12 fnd_lookup_values.attribute12%type;
l_attr13 fnd_lookup_values.attribute13%type;
l_attr14 fnd_lookup_values.attribute14%type;
l_attr15 fnd_lookup_values.attribute15%type;
l_meaning fnd_lookup_values.meaning%type:='XXCR Customer OU Rollout Loader';
l_description fnd_lookup_values.description%type:='App 600 EBS Customer OU Rollout Loader';
begin
  select count(*)
  into l_count
  from fnd_languages fl
  where fl.installed_flag in ('I','B') and
  not exists (
    select null
    from fnd_lookup_values flv
    where flv.lookup_type=l_lookup_type and
    flv.lookup_code=l_lookup_code and
    flv.view_application_id=l_view_appl_id and
    flv.security_group_id=l_security_group_id and
    flv.language=fl.language_code
  );

  if l_count>0 then
    -- One INSERT_ROW call adds only the missing installed/base language rows.
    fnd_lookup_values_pkg.insert_row(
    x_rowid=>l_rowid,
    x_lookup_type=>l_lookup_type,
    x_security_group_id=>l_security_group_id,
    x_view_application_id=>l_view_appl_id,
    x_lookup_code=>l_lookup_code,
    x_tag=>null,
    x_attribute_category=>null,
    x_attribute1=>null,
    x_attribute2=>null,
    x_attribute3=>null,
    x_attribute4=>null,
    x_enabled_flag=>'Y',
    x_start_date_active=>l_today,
    x_end_date_active=>null,
    x_territory_code=>null,
    x_attribute5=>null,
    x_attribute6=>null,
    x_attribute7=>null,
    x_attribute8=>null,
    x_attribute9=>null,
    x_attribute10=>null,
    x_attribute11=>null,
    x_attribute12=>null,
    x_attribute13=>null,
    x_attribute14=>null,
    x_attribute15=>null,
    x_meaning=>l_meaning,
    x_description=>l_description,
    x_creation_date=>sysdate,
    x_created_by=>l_user_id,
    x_last_update_date=>sysdate,
    x_last_updated_by=>l_user_id,
    x_last_update_login=>l_login_id
    );
  end if;

  select count(*)
  into l_count
  from fnd_languages fl,
  fnd_lookup_values flv
  where fl.installed_flag in ('I','B') and
  flv.lookup_type=l_lookup_type and
  flv.lookup_code=l_lookup_code and
  flv.view_application_id=l_view_appl_id and
  flv.security_group_id=l_security_group_id and
  flv.language=fl.language_code and
  (nvl(flv.enabled_flag,'N')<>'Y' or
   not l_today between nvl(flv.start_date_active,l_today) and nvl(flv.end_date_active,l_today));

  if l_count>0 then
    for c in (
    select
    flv.tag,
    flv.start_date_active,
    flv.end_date_active,
    flv.territory_code,
    flv.attribute_category,
    flv.attribute1,
    flv.attribute2,
    flv.attribute3,
    flv.attribute4,
    flv.attribute5,
    flv.attribute6,
    flv.attribute7,
    flv.attribute8,
    flv.attribute9,
    flv.attribute10,
    flv.attribute11,
    flv.attribute12,
    flv.attribute13,
    flv.attribute14,
    flv.attribute15,
    flv.meaning,
    flv.description
    from
    fnd_lookup_values flv,
    fnd_languages fl
    where
    flv.lookup_type=l_lookup_type and
    flv.lookup_code=l_lookup_code and
    flv.view_application_id=l_view_appl_id and
    flv.security_group_id=l_security_group_id and
    flv.language=fl.language_code and
    fl.installed_flag in ('I','B')
    order by
    case when flv.language=userenv('lang') then 1 when fl.installed_flag='B' then 2 else 3 end,
    flv.language
    ) loop
      l_tag:=c.tag;
      l_start_date:=c.start_date_active;
      l_end_date:=c.end_date_active;
      l_territory_code:=c.territory_code;
      l_attr_cat:=c.attribute_category;
      l_attr1:=c.attribute1;
      l_attr2:=c.attribute2;
      l_attr3:=c.attribute3;
      l_attr4:=c.attribute4;
      l_attr5:=c.attribute5;
      l_attr6:=c.attribute6;
      l_attr7:=c.attribute7;
      l_attr8:=c.attribute8;
      l_attr9:=c.attribute9;
      l_attr10:=c.attribute10;
      l_attr11:=c.attribute11;
      l_attr12:=c.attribute12;
      l_attr13:=c.attribute13;
      l_attr14:=c.attribute14;
      l_attr15:=c.attribute15;
      l_meaning:=nvl(c.meaning,l_meaning);
      l_description:=nvl(c.description,l_description);
      exit;
    end loop;

    -- UPDATE_ROW updates enabled_flag and active dates across all languages while keeping translations scoped.
    fnd_lookup_values_pkg.update_row(
    x_lookup_type=>l_lookup_type,
    x_security_group_id=>l_security_group_id,
    x_view_application_id=>l_view_appl_id,
    x_lookup_code=>l_lookup_code,
    x_tag=>l_tag,
    x_attribute_category=>l_attr_cat,
    x_attribute1=>l_attr1,
    x_attribute2=>l_attr2,
    x_attribute3=>l_attr3,
    x_attribute4=>l_attr4,
    x_enabled_flag=>'Y',
    x_start_date_active=>least(nvl(l_start_date,l_today),l_today),
    x_end_date_active=>case when l_end_date>=l_today then l_end_date end,
    x_territory_code=>l_territory_code,
    x_attribute5=>l_attr5,
    x_attribute6=>l_attr6,
    x_attribute7=>l_attr7,
    x_attribute8=>l_attr8,
    x_attribute9=>l_attr9,
    x_attribute10=>l_attr10,
    x_attribute11=>l_attr11,
    x_attribute12=>l_attr12,
    x_attribute13=>l_attr13,
    x_attribute14=>l_attr14,
    x_attribute15=>l_attr15,
    x_meaning=>l_meaning,
    x_description=>l_description,
    x_last_update_date=>sysdate,
    x_last_updated_by=>l_user_id,
    x_last_update_login=>l_login_id
    );
  end if;

  select count(*)
  into l_count
  from fnd_languages fl
  where fl.installed_flag in ('I','B') and
  not exists (
    select null
    from fnd_lookup_values flv
    where flv.lookup_type=l_lookup_type and
    flv.lookup_code=l_lookup_code and
    flv.view_application_id=l_view_appl_id and
    flv.security_group_id=l_security_group_id and
    flv.language=fl.language_code and
    flv.enabled_flag='Y' and
    l_today between nvl(flv.start_date_active,l_today) and nvl(flv.end_date_active,l_today)
  );

  if l_count>0 then
    raise_application_error(-20900,l_lookup_type||'/'||l_lookup_code||' is missing or inactive in '||l_count||' installed language(s).');
  end if;

  select count(*)
  into l_count
  from ar_lookups al
  where al.lookup_type=l_lookup_type and
  al.lookup_code=l_lookup_code and
  al.enabled_flag='Y' and
  l_today between nvl(al.start_date_active,l_today) and nvl(al.end_date_active,l_today);

  if l_count<>1 then
    raise_application_error(-20900,l_lookup_type||'/'||l_lookup_code||' must have one active AR_LOOKUPS row in the session language.');
  end if;

  commit;
  dbms_output.put_line('Verified active AR lookup '||l_lookup_type||'/'||l_lookup_code||'.');
end;
/
