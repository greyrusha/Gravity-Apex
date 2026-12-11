--------------------------------------------------------------------------------
-- 13_tests_v2.sql - Gate H5: Append factual tool keys to T-NEG-01 & T-NEG-03
-- Uses xxme_kb_pkg.save_test ONLY for T-NEG-01 and T-NEG-03, preserving all
-- other columns unchanged. Does NOT touch any knowledge item text.
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on
set serveroutput on size unlimited

prompt ========================================================================
prompt 1. BEFORE: CURRENT DEFINITIONS OF T-NEG-01 AND T-NEG-03
prompt ========================================================================

column test_code           format a12
column expected_item_keys  format a80
column updated_at_fmt      format a22

select kt.test_id,
       kt.test_code,
       kt.expected_item_keys,
       to_char(kt.updated_at,'YYYY-MM-DD HH24:MI:SS') as updated_at_fmt
from xxme_kb_test kt
where
kt.test_code in ('T-NEG-01','T-NEG-03')
order by kt.test_code;

prompt ========================================================================
prompt 2. UPDATE EXPECTED_ITEM_KEYS VIA XXME_KB_PKG.SAVE_TEST
prompt ========================================================================

declare
  procedure update_expected_keys (
    p_test_code     varchar2,
    p_new_expected  varchar2
  ) is
    l_row     xxme_kb_test%rowtype;
    l_test_id number;
  begin
    select kt.*
    into l_row
    from xxme_kb_test kt
    where
    kt.test_code=p_test_code;

    l_test_id := l_row.test_id;

    xxme_kb_pkg.save_test(
      p_test_id             => l_test_id,
      p_test_code           => l_row.test_code,
      p_question            => l_row.question,
      p_expected_item_keys  => p_new_expected,
      p_forbidden_item_keys => l_row.forbidden_item_keys,
      p_top_k               => l_row.top_k,
      p_test_type           => l_row.test_type,
      p_module              => l_row.module,
      p_is_required         => l_row.is_required,
      p_enabled_flag        => l_row.enabled_flag,
      p_note                => l_row.note
    );

    dbms_output.put_line('Updated '||p_test_code||' (test_id='||l_test_id||') -> '||p_new_expected);
  end update_expected_keys;
begin
  update_expected_keys(
    p_test_code    => 'T-NEG-01',
    p_new_expected => 'UAI:EVIDENCE_DISCIPLINE, TOOL:AP_SNAPSHOT, TOOL:AP_GL_RECON'
  );
  update_expected_keys(
    p_test_code    => 'T-NEG-03',
    p_new_expected => 'UAI:EVIDENCE_DISCIPLINE, UAI:SNAPSHOT_SCOPE, POLICY:NOT_ASSESSED, TOOL:INV_GL_RECON, COVERAGE:INV'
  );
  commit;
end;
/

prompt ========================================================================
prompt 3. AFTER: VERIFY UPDATED EXPECTED_ITEM_KEYS, UPDATED_AT AND GATE STATUS
prompt ========================================================================

select kt.test_id,
       kt.test_code,
       kt.expected_item_keys,
       to_char(kt.updated_at,'YYYY-MM-DD HH24:MI:SS') as updated_at_fmt
from xxme_kb_test kt
where
kt.test_code in ('T-NEG-01','T-NEG-03')
order by kt.test_code;

select xxme_kb_pkg.publish_gate_status('N') as gate_before_rerun_n,
       xxme_kb_pkg.publish_gate_status('Y') as gate_before_rerun_y
from dual;

prompt ========================================================================
prompt END OF 13_tests_v2.sql
prompt ========================================================================
