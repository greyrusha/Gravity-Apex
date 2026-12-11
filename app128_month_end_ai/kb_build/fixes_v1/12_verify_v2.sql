--------------------------------------------------------------------------------
-- 12_verify_v2.sql - Gate H4 Verification Script (Non-Mutating)
-- Proves all 6 requirements of AGENT_HANDOFF_App128_KB_Fixes_v1.md section 7:
--   1. Before & after: 137 current items, identical SHA-256 hashes, 0 published
--      chunks, 0 publish-log rows.
--   2. publish_gate_status('N') = 'STALE' (before H5); publish(N,'x','Y') raises
--      -20904 and writes nothing.
--   3. In one PL/SQL block ending with rollback: set_review_bulk(FA, APPROVED,
--      'verify') returns FA count, APPROVED count = FA count, after rollback all
--      items are DRAFT again.
--   4. update_item with unchanged values raises -20927; update_item on
--      EXCEL:GL-02 with p_expected_item_id => v1 item_id raises -20928; neither
--      creates a version.
--   5. Review comment of 4,001 bytes raises -20929 (both set_review and
--      set_review_bulk).
--   6. Page 99 publish-log query runs without error.
-- Note: SQLcl MCP uses JDBC autocommit, so every write test runs inside a single
-- PL/SQL block that executes ROLLBACK before returning.
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on
set serveroutput on size unlimited

prompt ========================================================================
prompt 1. BEFORE SNAPSHOT (COUNTS + AGGREGATE SHA-256 FINGERPRINT)
prompt ========================================================================

var g_before_sha256 varchar2(64)

declare
  l_cur_items   pls_integer;
  l_tot_items   pls_integer;
  l_draft_items pls_integer;
  l_pub_chunks  pls_integer;
  l_pub_logs    pls_integer;
  l_payload     clob;
  l_digest      varchar2(64);
begin
  select count(*),
         count(case when i.review_status='DRAFT' then 1 end)
  into l_cur_items,l_draft_items
  from xxme_kb_item i
  where
  i.is_current='Y';

  select count(*) into l_tot_items from xxme_kb_item;
  select count(*) into l_pub_chunks from xxme_kb_chunk c where c.is_published='Y';
  select count(*) into l_pub_logs from xxme_kb_publish_log;

  select json_arrayagg(
           json_object(
             'k' value i.item_key,
             'v' value i.version_no,
             'h' value i.content_hash,
             's' value i.item_status,
             'r' value i.review_status
           )
           order by i.item_key
           returning clob
         )
  into l_payload
  from xxme_kb_item i
  where
  i.is_current='Y';

  l_digest := rawtohex(dbms_crypto.hash(l_payload,dbms_crypto.hash_sh256));
  :g_before_sha256 := l_digest;

  dbms_output.put_line('BEFORE current_items='||l_cur_items||' total_item_rows='||l_tot_items||' draft='||l_draft_items||' pub_chunks='||l_pub_chunks||' pub_logs='||l_pub_logs);
  dbms_output.put_line('BEFORE_SHA256='||l_digest);

  if l_cur_items<>137 or l_draft_items<>137 or l_pub_chunks<>0 or l_pub_logs<>0 then
    raise_application_error(-20990,'FAIL: Unexpected BEFORE snapshot counts.');
  end if;
  dbms_output.put_line('CHECK 1a (Before Snapshot): PASS');
end;
/

prompt ========================================================================
prompt 2. CHECK publish_gate_status('N') = STALE AND publish -20904 (WITH FORCE=Y)
prompt ========================================================================

declare
  l_gate       varchar2(30);
  l_pub        number;
  l_code       number := 0;
  l_err        varchar2(4000);
  l_pub_chunks pls_integer;
  l_pub_logs   pls_integer;
begin
  l_gate := xxme_kb_pkg.publish_gate_status('N');
  dbms_output.put_line('publish_gate_status(N)='||l_gate);
  if l_gate<>'STALE' then
    raise_application_error(-20991,'FAIL: Expected STALE before H5, got '||l_gate);
  end if;

  begin
    xxme_kb_pkg.publish(
      p_include_draft => 'N',
      p_note          => 'x',
      p_force         => 'Y',
      p_published     => l_pub
    );
    rollback;
    raise_application_error(-20991,'FAIL: publish(N,x,Y) should have raised -20904.');
  exception
    when others then
      l_code := sqlcode;
      l_err  := sqlerrm;
      rollback;
  end;

  dbms_output.put_line('publish(N,x,Y) raised '||l_code||': '||l_err);
  if l_code<>-20904 then
    raise_application_error(-20991,'FAIL: Expected -20904, got '||l_code);
  end if;

  select count(*) into l_pub_chunks from xxme_kb_chunk c where c.is_published='Y';
  select count(*) into l_pub_logs from xxme_kb_publish_log;
  if l_pub_chunks<>0 or l_pub_logs<>0 then
    raise_application_error(-20991,'FAIL: publish wrote rows despite -20904.');
  end if;

  dbms_output.put_line('CHECK 2 (Gate STALE & publish -20904): PASS');
end;
/

prompt ========================================================================
prompt 3. CHECK set_review_bulk IN ONE ROLLBACK BLOCK + VERIFY ALL DRAFT AFTER
prompt ========================================================================

declare
  l_fa_expected pls_integer;
  l_updated     number;
  l_approved    pls_integer;
begin
  select count(*)
  into l_fa_expected
  from xxme_kb_item i
  where
  i.is_current='Y' and
  i.item_status<>'RETIRED' and
  i.module='FA';

  xxme_kb_pkg.set_review_bulk(
    p_module        => 'FA',
    p_review_status => 'APPROVED',
    p_comment       => 'verify',
    p_updated       => l_updated
  );

  select count(*)
  into l_approved
  from xxme_kb_item i
  where
  i.is_current='Y' and
  i.review_status='APPROVED';

  rollback;

  dbms_output.put_line('set_review_bulk(FA,APPROVED): expected='||l_fa_expected||' returned='||l_updated||' approved_in_tx='||l_approved);
  if l_updated<>l_fa_expected or l_approved<>l_fa_expected then
    raise_application_error(-20992,'FAIL: Bulk review counts mismatch (expected='||l_fa_expected||', returned='||l_updated||', approved='||l_approved||').');
  end if;

  dbms_output.put_line('CHECK 3a (set_review_bulk inside tx + rollback): PASS');
end;
/

declare
  l_draft    pls_integer;
  l_approved pls_integer;
begin
  select count(case when i.review_status='DRAFT' then 1 end),
         count(case when i.review_status='APPROVED' then 1 end)
  into l_draft,l_approved
  from xxme_kb_item i
  where
  i.is_current='Y';

  dbms_output.put_line('POST-ROLLBACK current_draft='||l_draft||' current_approved='||l_approved);
  if l_draft<>137 or l_approved<>0 then
    raise_application_error(-20992,'FAIL: Rollback did not restore all 137 items to DRAFT.');
  end if;
  dbms_output.put_line('CHECK 3b (All 137 DRAFT after rollback): PASS');
end;
/

prompt ========================================================================
prompt 4. CHECK update_item NO-OP (-20927) AND STALE EDIT (-20928)
prompt ========================================================================

declare
  l_cur         xxme_kb_item%rowtype;
  l_v1_item_id  number;
  l_ver_before  pls_integer;
  l_ver_after   pls_integer;
  l_code1       number := 0;
  l_err1        varchar2(4000);
  l_code2       number := 0;
  l_err2        varchar2(4000);
begin
  select i.*
  into l_cur
  from xxme_kb_item i
  where
  i.item_key='EXCEL:GL-02' and
  i.is_current='Y';

  select i.item_id
  into l_v1_item_id
  from xxme_kb_item i
  where
  i.item_key='EXCEL:GL-02' and
  i.version_no=1;

  select count(*)
  into l_ver_before
  from xxme_kb_item i
  where
  i.item_key='EXCEL:GL-02';

  begin
    xxme_kb_pkg.update_item(
      p_item_key    => 'EXCEL:GL-02',
      p_title       => l_cur.title,
      p_content     => l_cur.content,
      p_item_status => l_cur.item_status,
      p_change_note => 'verify no-op'
    );
    rollback;
    raise_application_error(-20993,'FAIL: Unchanged update_item should have raised -20927.');
  exception
    when others then
      l_code1 := sqlcode;
      l_err1  := sqlerrm;
      rollback;
  end;

  begin
    xxme_kb_pkg.update_item(
      p_item_key         => 'EXCEL:GL-02',
      p_title            => l_cur.title||' (stale test)',
      p_content          => l_cur.content,
      p_item_status      => l_cur.item_status,
      p_change_note      => 'verify stale edit',
      p_expected_item_id => l_v1_item_id
    );
    rollback;
    raise_application_error(-20993,'FAIL: Stale update_item should have raised -20928.');
  exception
    when others then
      l_code2 := sqlcode;
      l_err2  := sqlerrm;
      rollback;
  end;

  select count(*)
  into l_ver_after
  from xxme_kb_item i
  where
  i.item_key='EXCEL:GL-02';

  dbms_output.put_line('No-op update_item raised '||l_code1||': '||l_err1);
  dbms_output.put_line('Stale update_item (expected v1 item_id='||l_v1_item_id||', current='||l_cur.item_id||') raised '||l_code2||': '||l_err2);
  dbms_output.put_line('EXCEL:GL-02 version count before='||l_ver_before||' after='||l_ver_after);

  if l_code1<>-20927 then
    raise_application_error(-20993,'FAIL: Expected -20927, got '||l_code1);
  end if;
  if l_code2<>-20928 then
    raise_application_error(-20993,'FAIL: Expected -20928, got '||l_code2);
  end if;
  if l_ver_after<>l_ver_before then
    raise_application_error(-20993,'FAIL: Version count changed from '||l_ver_before||' to '||l_ver_after);
  end if;

  dbms_output.put_line('CHECK 4 (No-op -20927 & Stale -20928, no version created): PASS');
end;
/

prompt ========================================================================
prompt 5. CHECK REVIEW COMMENT LENGTH > 4000 BYTES (-20929)
prompt ========================================================================

declare
  l_long    varchar2(5000) := rpad('x',4001,'x');
  l_updated number;
  l_code1   number := 0;
  l_err1    varchar2(4000);
  l_code2   number := 0;
  l_err2    varchar2(4000);
begin
  begin
    xxme_kb_pkg.set_review('EXCEL:GL-02','IN_REVIEW',l_long);
    rollback;
    raise_application_error(-20994,'FAIL: set_review with 4001-byte comment should raise -20929.');
  exception
    when others then
      l_code1 := sqlcode;
      l_err1  := sqlerrm;
      rollback;
  end;

  begin
    xxme_kb_pkg.set_review_bulk(
      p_module        => 'FA',
      p_review_status => 'IN_REVIEW',
      p_comment       => l_long,
      p_updated       => l_updated
    );
    rollback;
    raise_application_error(-20994,'FAIL: set_review_bulk with 4001-byte comment should raise -20929.');
  exception
    when others then
      l_code2 := sqlcode;
      l_err2  := sqlerrm;
      rollback;
  end;

  dbms_output.put_line('set_review(4001 bytes) raised '||l_code1||': '||l_err1);
  dbms_output.put_line('set_review_bulk(4001 bytes) raised '||l_code2||': '||l_err2);

  if l_code1<>-20929 or l_code2<>-20929 then
    raise_application_error(-20994,'FAIL: Expected -20929 on both calls, got '||l_code1||' and '||l_code2);
  end if;

  dbms_output.put_line('CHECK 5 (Review comment > 4,000 bytes -> -20929): PASS');
end;
/

prompt ========================================================================
prompt 6. CHECK PAGE 99 PUBLISH LOG QUERY RUNS WITHOUT ERROR
prompt ========================================================================

select pl.publish_id,
       pl.published_at,
       pl.published_by,
       pl.items_published,
       pl.include_draft,
       pl.run_batch_id,
       pl.tests_passed,
       pl.tests_total,
       pl.forced_flag,
       pl.note
from xxme_kb_publish_log pl
order by pl.published_at desc,pl.publish_id desc;

prompt ========================================================================
prompt 7. AFTER SNAPSHOT (PROVE COUNTS AND SHA-256 FINGERPRINT UNCHANGED)
prompt ========================================================================

declare
  l_cur_items   pls_integer;
  l_tot_items   pls_integer;
  l_draft_items pls_integer;
  l_pub_chunks  pls_integer;
  l_pub_logs    pls_integer;
  l_payload     clob;
  l_digest      varchar2(64);
begin
  select count(*),
         count(case when i.review_status='DRAFT' then 1 end)
  into l_cur_items,l_draft_items
  from xxme_kb_item i
  where
  i.is_current='Y';

  select count(*) into l_tot_items from xxme_kb_item;
  select count(*) into l_pub_chunks from xxme_kb_chunk c where c.is_published='Y';
  select count(*) into l_pub_logs from xxme_kb_publish_log;

  select json_arrayagg(
           json_object(
             'k' value i.item_key,
             'v' value i.version_no,
             'h' value i.content_hash,
             's' value i.item_status,
             'r' value i.review_status
           )
           order by i.item_key
           returning clob
         )
  into l_payload
  from xxme_kb_item i
  where
  i.is_current='Y';

  l_digest := rawtohex(dbms_crypto.hash(l_payload,dbms_crypto.hash_sh256));

  dbms_output.put_line('AFTER  current_items='||l_cur_items||' total_item_rows='||l_tot_items||' draft='||l_draft_items||' pub_chunks='||l_pub_chunks||' pub_logs='||l_pub_logs);
  dbms_output.put_line('AFTER_SHA256='||l_digest);
  dbms_output.put_line('BEFORE_SHA256='||:g_before_sha256);

  if l_cur_items<>137 or l_draft_items<>137 or l_tot_items<>140 or l_pub_chunks<>0 or l_pub_logs<>0 then
    raise_application_error(-20995,'FAIL: AFTER counts changed.');
  end if;
  if l_digest<>:g_before_sha256 then
    raise_application_error(-20995,'FAIL: AFTER SHA-256 digest does not match BEFORE SHA-256 digest.');
  end if;

  dbms_output.put_line('CHECK 1b (After Snapshot & SHA-256 Parity): PASS');
  dbms_output.put_line('ALL 6 VERIFICATION CHECKS PASSED WITH ZERO DATA MUTATION.');
end;
/

prompt ========================================================================
prompt END OF 12_verify_v2.sql
prompt ========================================================================
