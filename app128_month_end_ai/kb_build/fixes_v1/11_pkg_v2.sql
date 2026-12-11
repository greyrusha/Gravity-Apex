--------------------------------------------------------------------------------
-- 11_pkg_v2.sql - Gate H2 DDL: Package XXME_KB_PKG v2 for App 128 KB Fixes v1
-- Target: APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai 23.26.1.0.0)
-- Version notes (23ai/26ai): uses SQL VECTOR_EMBEDDING(BGE_LARGE_EN_V15) and
--   VECTOR_DISTANCE(..., COSINE); never declares PL/SQL VECTOR variables.
-- Rollback: restore APEX pages 96-99 first, then re-run @../02_pkg.sql
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on
set serveroutput on size unlimited

prompt ========================================================================
prompt 1. CREATE PACKAGE SPEC XXME_KB_PKG (V2)
prompt ========================================================================

create or replace package xxme_kb_pkg authid definer as
  c_model constant varchar2(128) := 'BGE_LARGE_EN_V15';

  -- Initial / bulk load. Idempotent: if the current version has the same hash and metadata, do nothing.
  -- New key -> version 1. Changed content or metadata -> new version (old one is_current = 'N'), review_status = 'DRAFT'.
  procedure load_item (
    p_item_key       varchar2,
    p_title          varchar2,
    p_module         varchar2,
    p_knowledge_type varchar2,
    p_source         varchar2,
    p_item_status    varchar2,
    p_mandatory      varchar2,
    p_excel_ids      varchar2,
    p_conflict_ids   varchar2,
    p_app120_item_id number,
    p_review_flag    varchar2,
    p_content        varchar2,
    p_corpus_version varchar2,
    p_change_note    varchar2
  );

  -- UI edits. Each creates a new version and re-embeds that item immediately (call embed_item).
  procedure update_item (
    p_item_key         varchar2,
    p_title            varchar2,
    p_content          varchar2,
    p_item_status      varchar2,
    p_change_note      varchar2,
    p_expected_item_id number default null
  );

  procedure create_item (
    p_item_key       varchar2,
    p_title          varchar2,
    p_module         varchar2,
    p_knowledge_type varchar2,
    p_item_status    varchar2,
    p_content        varchar2,
    p_change_note    varchar2
  );

  procedure retire_item (
    p_item_key    varchar2,
    p_change_note varchar2
  );

  procedure revert_item (
    p_item_key    varchar2,
    p_to_version  number,
    p_change_note varchar2
  );

  -- Review status only (no new version).
  procedure set_review (
    p_item_key      varchar2,
    p_review_status varchar2,
    p_comment       varchar2
  );

  procedure set_review_bulk (
    p_module             varchar2 default null,
    p_knowledge_type     varchar2 default null,
    p_source             varchar2 default null,
    p_item_status        varchar2 default null,
    p_from_review_status varchar2 default null,
    p_review_status      varchar2,
    p_comment            varchar2,
    p_updated            out number
  );

  -- Embedding.
  procedure embed_item (
    p_item_id number
  );

  procedure embed_pending (
    p_max_items number default null,
    p_embedded  out number
  );

  -- Retrieval. Scope CANDIDATE = current, non-retired items (published or not); PUBLISHED = is_published = 'Y' only.
  function search (
    p_question varchar2,
    p_top_k    number   default 5,
    p_scope    varchar2 default 'CANDIDATE',
    p_module   varchar2 default null
  ) return xxme_kb_search_tt pipelined;

  -- Tests and publishing.
  procedure run_tests (
    p_scope        varchar2 default 'CANDIDATE',
    p_run_batch_id out number,
    p_passed       out number,
    p_total        out number
  );

  function publish_gate_status (
    p_include_draft varchar2 default 'N'
  ) return varchar2;

  procedure publish (
    p_include_draft varchar2 default 'N',
    p_note          varchar2,
    p_force         varchar2 default 'N',
    p_published     out number
  );

  -- Helper for Page 98 test editor form (keeps DML/validation inside the package).
  procedure save_test (
    p_test_id             in out number,
    p_test_code           in varchar2,
    p_question            in varchar2,
    p_expected_item_keys  in varchar2,
    p_forbidden_item_keys in varchar2 default null,
    p_top_k               in number   default 5,
    p_test_type           in varchar2 default 'POSITIVE',
    p_module              in varchar2 default null,
    p_is_required         in varchar2 default 'Y',
    p_enabled_flag        in varchar2 default 'Y',
    p_note                in varchar2 default null
  );
end xxme_kb_pkg;
/

prompt ========================================================================
prompt 2. CREATE PACKAGE BODY XXME_KB_PKG (V2)
prompt ========================================================================

create or replace package body xxme_kb_pkg as

  function current_actor return varchar2 is
  begin
    return coalesce(
      sys_context('APEX$SESSION','APP_USER'),
      sys_context('USERENV','SESSION_USER')
    );
  end current_actor;

  procedure validate_item_status (
    p_item_status varchar2
  ) is
  begin
    if p_item_status is null or
       p_item_status not in ('ACTIVE','OUT_OF_SCOPE','NOT_APPLICABLE','PLANNED','RETIRED')
    then
      raise_application_error(
        -20917,
        'Invalid item status "'||nvl(p_item_status,'<null>')||'". Allowed values: ACTIVE, OUT_OF_SCOPE, NOT_APPLICABLE, PLANNED, RETIRED.'
      );
    end if;
  end validate_item_status;

  procedure validate_review_status (
    p_review_status varchar2
  ) is
  begin
    if p_review_status is null or
       p_review_status not in ('DRAFT','IN_REVIEW','APPROVED','CHANGES_REQUESTED','REJECTED')
    then
      raise_application_error(
        -20918,
        'Invalid review status "'||nvl(p_review_status,'<null>')||'". Allowed values: DRAFT, IN_REVIEW, APPROVED, CHANGES_REQUESTED, REJECTED.'
      );
    end if;
  end validate_review_status;

  procedure validate_review_comment (
    p_comment  varchar2,
    p_required boolean default false
  ) is
  begin
    if p_required and (p_comment is null or trim(p_comment) is null) then
      raise_application_error(-20926,'Review comment is required for bulk review.');
    end if;
    if p_comment is not null and (lengthb(p_comment)>4000 or lengthb(trim(p_comment))>4000) then
      raise_application_error(-20929,'Review comment cannot exceed 4,000 bytes.');
    end if;
  end validate_review_comment;

  procedure validate_title_and_content (
    p_title   varchar2,
    p_content varchar2
  ) is
  begin
    if p_title is null or trim(p_title) is null then
      raise_application_error(-20910,'Title is required.');
    end if;
    if lengthb(trim(p_title))>400 then
      raise_application_error(-20911,'Title cannot exceed 400 bytes.');
    end if;
    if p_content is null or trim(p_content) is null then
      raise_application_error(-20910,'Content is required.');
    end if;
    if length(p_content)>4000 then
      raise_application_error(-20911,'Content cannot exceed 4,000 characters.');
    end if;
    if lengthb(trim(p_title))+1+lengthb(p_content)>4000 then
      raise_application_error(-20912,'Combined title and content cannot exceed 4,000 bytes (chunk storage limit).');
    end if;
  end validate_title_and_content;

  procedure validate_change_note (
    p_change_note varchar2
  ) is
  begin
    if p_change_note is null or trim(p_change_note) is null then
      raise_application_error(-20916,'Change note is required.');
    end if;
    if lengthb(p_change_note)>4000 then
      raise_application_error(-20916,'Change note cannot exceed 4,000 bytes.');
    end if;
  end validate_change_note;

  function compute_hash (
    p_title   varchar2,
    p_content varchar2
  ) return varchar2 is
    l_hash varchar2(64);
  begin
    select rawtohex(standard_hash(p_title||chr(10)||p_content,'SHA256'))
    into l_hash
    from dual;
    return l_hash;
  end compute_hash;

  function key_in_csv (
    p_key varchar2,
    p_csv varchar2
  ) return boolean is
    l_key   varchar2(200) := upper(trim(p_key));
    l_csv   varchar2(4000) := trim(p_csv);
    l_pos   pls_integer := 1;
    l_next  pls_integer;
    l_token varchar2(400);
  begin
    if l_key is null or l_csv is null then
      return false;
    end if;
    loop
      l_next := instr(l_csv,',',l_pos);
      if l_next=0 then
        l_token := upper(trim(substr(l_csv,l_pos)));
        if l_token=l_key then
          return true;
        end if;
        exit;
      else
        l_token := upper(trim(substr(l_csv,l_pos,l_next-l_pos)));
        if l_token=l_key then
          return true;
        end if;
        l_pos := l_next+1;
      end if;
    end loop;
    return false;
  end key_in_csv;

  function count_eligible_chunks (
    p_include_draft varchar2
  ) return pls_integer is
    l_cnt pls_integer := 0;
  begin
    select count(*)
    into l_cnt
    from xxme_kb_chunk c
    where
    c.chunk_no=1 and
    c.embedding is not null and
    exists (
      select 1
      from xxme_kb_item i
      where
      i.item_id=c.item_id and
      i.content_hash=c.content_hash and
      i.is_current='Y' and
      i.item_status<>'RETIRED' and
      i.review_status<>'REJECTED' and
      (i.review_status='APPROVED' or
       (p_include_draft='Y' and i.review_status in ('DRAFT','IN_REVIEW','CHANGES_REQUESTED')))
    );
    return l_cnt;
  end count_eligible_chunks;

  procedure load_item (
    p_item_key       varchar2,
    p_title          varchar2,
    p_module         varchar2,
    p_knowledge_type varchar2,
    p_source         varchar2,
    p_item_status    varchar2,
    p_mandatory      varchar2,
    p_excel_ids      varchar2,
    p_conflict_ids   varchar2,
    p_app120_item_id number,
    p_review_flag    varchar2,
    p_content        varchar2,
    p_corpus_version varchar2,
    p_change_note    varchar2
  ) is
    l_item_key       varchar2(100) := trim(p_item_key);
    l_title          varchar2(400) := trim(p_title);
    l_module         varchar2(20)  := upper(trim(p_module));
    l_knowledge_type varchar2(40)  := upper(trim(p_knowledge_type));
    l_source         varchar2(40)  := upper(trim(p_source));
    l_item_status    varchar2(20)  := upper(trim(p_item_status));
    l_mandatory      varchar2(1)   := upper(trim(nvl(p_mandatory,'N')));
    l_excel_ids      varchar2(400) := trim(p_excel_ids);
    l_conflict_ids   varchar2(100) := trim(p_conflict_ids);
    l_review_flag    varchar2(200) := trim(p_review_flag);
    l_corpus_version varchar2(20)  := trim(p_corpus_version);
    l_change_note    varchar2(4000) := nvl(trim(p_change_note),'Bulk load');
    l_hash           varchar2(64);
    l_cur            xxme_kb_item%rowtype;
    l_has_cur        boolean := false;
    l_next_ver       number;
    l_actor          varchar2(255) := current_actor;
  begin
    if l_item_key is null or lengthb(l_item_key)>100 then
      raise_application_error(-20913,'Item key is required and must be 100 bytes or fewer.');
    end if;
    if l_module is null or l_knowledge_type is null or l_source is null then
      raise_application_error(-20922,'Module, knowledge type and source are required.');
    end if;
    validate_item_status(l_item_status);
    if l_mandatory not in ('Y','N') then
      raise_application_error(-20919,'Mandatory flag must be Y or N.');
    end if;
    validate_title_and_content(l_title,p_content);

    l_hash := compute_hash(l_title,p_content);

    begin
      select i.*
      into l_cur
      from xxme_kb_item i
      where
      i.item_key=l_item_key and
      i.is_current='Y'
      for update;
      l_has_cur := true;
    exception
      when no_data_found then
        l_has_cur := false;
    end;

    if l_has_cur then
      -- Idempotent: if hash and all metadata match the current version, do nothing.
      if l_cur.content_hash=l_hash and
         l_cur.title=l_title and
         l_cur.module=l_module and
         l_cur.knowledge_type=l_knowledge_type and
         l_cur.source=l_source and
         l_cur.item_status=l_item_status and
         nvl(l_cur.mandatory,'N')=l_mandatory and
         nvl(l_cur.excel_ids,chr(0))=nvl(l_excel_ids,chr(0)) and
         nvl(l_cur.conflict_ids,chr(0))=nvl(l_conflict_ids,chr(0)) and
         nvl(l_cur.app120_item_id,-1)=nvl(p_app120_item_id,-1) and
         nvl(l_cur.review_flag,chr(0))=nvl(l_review_flag,chr(0)) and
         nvl(l_cur.corpus_version,chr(0))=nvl(l_corpus_version,chr(0))
      then
        return;
      end if;

      update xxme_kb_item i
      set i.is_current='N'
      where
      i.item_id=l_cur.item_id;
    end if;

    select nvl(max(i.version_no),0)+1
    into l_next_ver
    from xxme_kb_item i
    where
    i.item_key=l_item_key;

    insert into xxme_kb_item (
      item_key,
      version_no,
      is_current,
      corpus_version,
      title,
      module,
      knowledge_type,
      source,
      item_status,
      mandatory,
      excel_ids,
      conflict_ids,
      app120_item_id,
      review_flag,
      content,
      content_hash,
      review_status,
      change_note,
      created_by,
      created_at
    ) values (
      l_item_key,
      l_next_ver,
      'Y',
      l_corpus_version,
      l_title,
      l_module,
      l_knowledge_type,
      l_source,
      l_item_status,
      l_mandatory,
      l_excel_ids,
      l_conflict_ids,
      p_app120_item_id,
      l_review_flag,
      p_content,
      l_hash,
      'DRAFT',
      l_change_note,
      l_actor,
      systimestamp
    );
  end load_item;

  procedure update_item (
    p_item_key         varchar2,
    p_title            varchar2,
    p_content          varchar2,
    p_item_status      varchar2,
    p_change_note      varchar2,
    p_expected_item_id number default null
  ) is
    l_item_key    varchar2(100)   := trim(p_item_key);
    l_title       varchar2(32767) := trim(p_title);
    l_item_status varchar2(20)    := upper(trim(p_item_status));
    l_change_note varchar2(32767) := trim(p_change_note);
    l_cur         xxme_kb_item%rowtype;
    l_next_ver    number;
    l_new_item_id number;
    l_hash        varchar2(64);
    l_actor       varchar2(255) := current_actor;
  begin
    if l_item_key is null then
      raise_application_error(-20913,'Item key is required.');
    end if;
    validate_item_status(l_item_status);
    validate_title_and_content(l_title,p_content);
    validate_change_note(l_change_note);

    begin
      select i.*
      into l_cur
      from xxme_kb_item i
      where
      i.item_key=l_item_key and
      i.is_current='Y'
      for update;
    exception
      when no_data_found then
        raise_application_error(-20920,'Knowledge item "'||l_item_key||'" was not found.');
    end;

    if p_expected_item_id is not null and p_expected_item_id<>l_cur.item_id then
      raise_application_error(
        -20928,
        'This item changed since you opened it (now version '||l_cur.version_no||'). Reload it and reapply your change.'
      );
    end if;

    if l_cur.title=l_title and
       l_cur.content=p_content and
       l_cur.item_status=l_item_status
    then
      raise_application_error(-20927,'No changes to save.');
    end if;

    l_hash := compute_hash(l_title,p_content);

    update xxme_kb_item i
    set i.is_current='N'
    where
    i.item_id=l_cur.item_id;

    select nvl(max(i.version_no),0)+1
    into l_next_ver
    from xxme_kb_item i
    where
    i.item_key=l_item_key;

    insert into xxme_kb_item (
      item_key,
      version_no,
      is_current,
      corpus_version,
      title,
      module,
      knowledge_type,
      source,
      item_status,
      mandatory,
      excel_ids,
      conflict_ids,
      app120_item_id,
      review_flag,
      content,
      content_hash,
      review_status,
      change_note,
      created_by,
      created_at
    ) values (
      l_cur.item_key,
      l_next_ver,
      'Y',
      l_cur.corpus_version,
      l_title,
      l_cur.module,
      l_cur.knowledge_type,
      l_cur.source,
      l_item_status,
      l_cur.mandatory,
      l_cur.excel_ids,
      l_cur.conflict_ids,
      l_cur.app120_item_id,
      l_cur.review_flag,
      p_content,
      l_hash,
      'DRAFT',
      l_change_note,
      l_actor,
      systimestamp
    )
    returning item_id into l_new_item_id;

    embed_item(l_new_item_id);
  end update_item;

  procedure create_item (
    p_item_key       varchar2,
    p_title          varchar2,
    p_module         varchar2,
    p_knowledge_type varchar2,
    p_item_status    varchar2,
    p_content        varchar2,
    p_change_note    varchar2
  ) is
    l_item_key       varchar2(100)   := upper(trim(p_item_key));
    l_title          varchar2(32767) := trim(p_title);
    l_module         varchar2(20)    := upper(trim(p_module));
    l_knowledge_type varchar2(40)    := upper(trim(p_knowledge_type));
    l_item_status    varchar2(20)    := upper(trim(p_item_status));
    l_change_note    varchar2(32767) := trim(p_change_note);
    l_exists         pls_integer;
    l_hash           varchar2(64);
    l_new_item_id    number;
    l_actor          varchar2(255) := current_actor;
  begin
    if l_item_key is null or lengthb(l_item_key)>100 then
      raise_application_error(-20913,'Item key is required and must be 100 bytes or fewer.');
    end if;
    if substr(l_item_key,1,5)<>'USER:' or length(l_item_key)<6 then
      raise_application_error(-20914,'New item keys created in the UI must start with "USER:" followed by an identifier.');
    end if;
    if l_module is null or l_knowledge_type is null then
      raise_application_error(-20922,'Module and knowledge type are required.');
    end if;
    validate_item_status(l_item_status);
    validate_title_and_content(l_title,p_content);
    validate_change_note(l_change_note);

    select count(*)
    into l_exists
    from xxme_kb_item i
    where
    i.item_key=l_item_key;

    if l_exists>0 then
      raise_application_error(-20915,'Knowledge item "'||l_item_key||'" already exists. Choose a different key or edit the existing item.');
    end if;

    l_hash := compute_hash(l_title,p_content);

    insert into xxme_kb_item (
      item_key,
      version_no,
      is_current,
      corpus_version,
      title,
      module,
      knowledge_type,
      source,
      item_status,
      mandatory,
      content,
      content_hash,
      review_status,
      change_note,
      created_by,
      created_at
    ) values (
      l_item_key,
      1,
      'Y',
      'USER',
      l_title,
      l_module,
      l_knowledge_type,
      'USER',
      l_item_status,
      'N',
      p_content,
      l_hash,
      'DRAFT',
      l_change_note,
      l_actor,
      systimestamp
    )
    returning item_id into l_new_item_id;

    embed_item(l_new_item_id);
  end create_item;

  procedure retire_item (
    p_item_key    varchar2,
    p_change_note varchar2
  ) is
    l_item_key    varchar2(100)   := trim(p_item_key);
    l_change_note varchar2(32767) := trim(p_change_note);
    l_cur         xxme_kb_item%rowtype;
    l_next_ver    number;
    l_new_item_id number;
    l_actor       varchar2(255) := current_actor;
  begin
    if l_item_key is null then
      raise_application_error(-20913,'Item key is required.');
    end if;
    validate_change_note(l_change_note);

    begin
      select i.*
      into l_cur
      from xxme_kb_item i
      where
      i.item_key=l_item_key and
      i.is_current='Y'
      for update;
    exception
      when no_data_found then
        raise_application_error(-20920,'Knowledge item "'||l_item_key||'" was not found.');
    end;

    if l_cur.item_status='RETIRED' then
      raise_application_error(-20925,'Knowledge item "'||l_item_key||'" is already retired.');
    end if;

    update xxme_kb_item i
    set i.is_current='N'
    where
    i.item_id=l_cur.item_id;

    select nvl(max(i.version_no),0)+1
    into l_next_ver
    from xxme_kb_item i
    where
    i.item_key=l_item_key;

    insert into xxme_kb_item (
      item_key,
      version_no,
      is_current,
      corpus_version,
      title,
      module,
      knowledge_type,
      source,
      item_status,
      mandatory,
      excel_ids,
      conflict_ids,
      app120_item_id,
      review_flag,
      content,
      content_hash,
      review_status,
      change_note,
      created_by,
      created_at
    ) values (
      l_cur.item_key,
      l_next_ver,
      'Y',
      l_cur.corpus_version,
      l_cur.title,
      l_cur.module,
      l_cur.knowledge_type,
      l_cur.source,
      'RETIRED',
      l_cur.mandatory,
      l_cur.excel_ids,
      l_cur.conflict_ids,
      l_cur.app120_item_id,
      l_cur.review_flag,
      l_cur.content,
      l_cur.content_hash,
      'DRAFT',
      l_change_note,
      l_actor,
      systimestamp
    )
    returning item_id into l_new_item_id;

    -- Marks any existing chunks for this key unpublished and skips embedding.
    embed_item(l_new_item_id);
  end retire_item;

  procedure revert_item (
    p_item_key    varchar2,
    p_to_version  number,
    p_change_note varchar2
  ) is
    l_item_key    varchar2(100)   := trim(p_item_key);
    l_change_note varchar2(32767) := trim(p_change_note);
    l_cur         xxme_kb_item%rowtype;
    l_target      xxme_kb_item%rowtype;
    l_next_ver    number;
    l_new_item_id number;
    l_hash        varchar2(64);
    l_actor       varchar2(255) := current_actor;
  begin
    if l_item_key is null then
      raise_application_error(-20913,'Item key is required.');
    end if;
    if p_to_version is null or p_to_version<1 then
      raise_application_error(-20921,'Target version number must be 1 or greater.');
    end if;
    validate_change_note(l_change_note);

    begin
      select i.*
      into l_cur
      from xxme_kb_item i
      where
      i.item_key=l_item_key and
      i.is_current='Y'
      for update;
    exception
      when no_data_found then
        raise_application_error(-20920,'Knowledge item "'||l_item_key||'" was not found.');
    end;

    begin
      select i.*
      into l_target
      from xxme_kb_item i
      where
      i.item_key=l_item_key and
      i.version_no=p_to_version;
    exception
      when no_data_found then
        raise_application_error(-20921,'Version '||p_to_version||' of "'||l_item_key||'" was not found.');
    end;

    l_hash := compute_hash(l_target.title,l_target.content);

    update xxme_kb_item i
    set i.is_current='N'
    where
    i.item_id=l_cur.item_id;

    select nvl(max(i.version_no),0)+1
    into l_next_ver
    from xxme_kb_item i
    where
    i.item_key=l_item_key;

    insert into xxme_kb_item (
      item_key,
      version_no,
      is_current,
      corpus_version,
      title,
      module,
      knowledge_type,
      source,
      item_status,
      mandatory,
      excel_ids,
      conflict_ids,
      app120_item_id,
      review_flag,
      content,
      content_hash,
      review_status,
      change_note,
      created_by,
      created_at
    ) values (
      l_target.item_key,
      l_next_ver,
      'Y',
      l_target.corpus_version,
      l_target.title,
      l_target.module,
      l_target.knowledge_type,
      l_target.source,
      l_target.item_status,
      l_target.mandatory,
      l_target.excel_ids,
      l_target.conflict_ids,
      l_target.app120_item_id,
      l_target.review_flag,
      l_target.content,
      l_hash,
      'DRAFT',
      l_change_note,
      l_actor,
      systimestamp
    )
    returning item_id into l_new_item_id;

    embed_item(l_new_item_id);
  end revert_item;

  procedure set_review (
    p_item_key      varchar2,
    p_review_status varchar2,
    p_comment       varchar2
  ) is
    l_item_key      varchar2(100) := trim(p_item_key);
    l_review_status varchar2(20)  := upper(trim(p_review_status));
    l_actor         varchar2(255) := current_actor;
  begin
    if l_item_key is null then
      raise_application_error(-20913,'Item key is required.');
    end if;
    validate_review_status(l_review_status);
    validate_review_comment(p_comment,false);

    update xxme_kb_item i
    set i.review_status=l_review_status,
        i.review_comment=trim(p_comment),
        i.reviewed_by=l_actor,
        i.reviewed_at=systimestamp
    where
    i.item_key=l_item_key and
    i.is_current='Y';

    if sql%rowcount=0 then
      raise_application_error(-20920,'Knowledge item "'||l_item_key||'" was not found.');
    end if;
  end set_review;

  procedure set_review_bulk (
    p_module             varchar2 default null,
    p_knowledge_type     varchar2 default null,
    p_source             varchar2 default null,
    p_item_status        varchar2 default null,
    p_from_review_status varchar2 default null,
    p_review_status      varchar2,
    p_comment            varchar2,
    p_updated            out number
  ) is
    l_module             varchar2(20)  := upper(trim(p_module));
    l_knowledge_type     varchar2(40)  := upper(trim(p_knowledge_type));
    l_source             varchar2(40)  := upper(trim(p_source));
    l_item_status        varchar2(20)  := upper(trim(p_item_status));
    l_from_review_status varchar2(20)  := upper(trim(p_from_review_status));
    l_review_status      varchar2(20)  := upper(trim(p_review_status));
    l_actor              varchar2(255) := current_actor;
  begin
    validate_review_status(l_review_status);
    validate_review_comment(p_comment,true);

    update xxme_kb_item i
    set i.review_status=l_review_status,
        i.review_comment=trim(p_comment),
        i.reviewed_by=l_actor,
        i.reviewed_at=systimestamp
    where
    i.is_current='Y' and
    i.item_status<>'RETIRED' and
    (l_module is null or i.module=l_module) and
    (l_knowledge_type is null or i.knowledge_type=l_knowledge_type) and
    (l_source is null or i.source=l_source) and
    (l_item_status is null or i.item_status=l_item_status) and
    (l_from_review_status is null or i.review_status=l_from_review_status);

    p_updated := sql%rowcount;
  end set_review_bulk;

  procedure embed_item (
    p_item_id number
  ) is
    l_item_key    xxme_kb_item.item_key%type;
    l_item_status xxme_kb_item.item_status%type;
  begin
    if p_item_id is null then
      raise_application_error(-20921,'Item ID is required.');
    end if;

    begin
      select i.item_key,
             i.item_status
      into l_item_key,
           l_item_status
      from xxme_kb_item i
      where
      i.item_id=p_item_id;
    exception
      when no_data_found then
        raise_application_error(-20921,'Knowledge item ID '||p_item_id||' was not found.');
    end;

    -- Retired items are never embedded and any published chunks for that key are unpublished.
    if l_item_status='RETIRED' then
      delete from xxme_kb_chunk c
      where
      c.item_id=p_item_id;

      update xxme_kb_chunk c
      set c.is_published='N'
      where
      c.is_published='Y' and
      c.item_id in (
        select i.item_id
        from xxme_kb_item i
        where
        i.item_key=l_item_key
      );
      return;
    end if;

    delete from xxme_kb_chunk c
    where
    c.item_id=p_item_id;

    -- Generate embedding purely in SQL (no PL/SQL VECTOR variable).
    insert into xxme_kb_chunk (
      item_id,
      chunk_no,
      chunk_text,
      content_hash,
      embedding,
      embedding_model,
      embedded_at,
      is_published
    )
    select i.item_id,
           1,
           i.title||chr(10)||i.content,
           i.content_hash,
           vector_embedding(bge_large_en_v15 using i.title||chr(10)||i.content as data),
           xxme_kb_pkg.c_model,
           systimestamp,
           'N'
    from xxme_kb_item i
    where
    i.item_id=p_item_id;
  end embed_item;

  procedure embed_pending (
    p_max_items number default null,
    p_embedded  out number
  ) is
    l_ids   sys.odcinumberlist;
    l_count pls_integer := 0;
  begin
    if p_max_items is not null and p_max_items<1 then
      raise_application_error(-20923,'Maximum items to embed must be 1 or greater.');
    end if;

    select i.item_id
    bulk collect into l_ids
    from xxme_kb_item i
    where
    i.is_current='Y' and
    i.item_status<>'RETIRED' and
    not exists (
      select 1
      from xxme_kb_chunk c
      where
      c.item_id=i.item_id and
      c.chunk_no=1 and
      c.content_hash=i.content_hash and
      c.embedding is not null and
      c.embedding_model=xxme_kb_pkg.c_model
    )
    order by i.item_id;

    for idx in 1..l_ids.count loop
      exit when p_max_items is not null and l_count>=p_max_items;
      embed_item(l_ids(idx));
      commit;
      l_count := l_count+1;
    end loop;

    p_embedded := l_count;
  end embed_pending;

  function search (
    p_question varchar2,
    p_top_k    number   default 5,
    p_scope    varchar2 default 'CANDIDATE',
    p_module   varchar2 default null
  ) return xxme_kb_search_tt pipelined is
    l_question varchar2(4000) := trim(p_question);
    l_top_k    pls_integer    := nvl(p_top_k,5);
    l_scope    varchar2(20)   := upper(trim(nvl(p_scope,'CANDIDATE')));
    l_module   varchar2(20)   := upper(trim(p_module));
  begin
    if l_question is null then
      return;
    end if;
    if l_top_k<1 then
      raise_application_error(-20923,'Top K must be 1 or greater.');
    end if;
    if l_scope not in ('CANDIDATE','PUBLISHED') then
      raise_application_error(-20923,'Invalid scope "'||l_scope||'". Allowed values: CANDIDATE, PUBLISHED.');
    end if;

    for r in (
      with q as (
        select /*+ no_merge */
               vector_embedding(bge_large_en_v15 using l_question as data) as qvec
        from dual
      )
      select rownum as rank_no,
             s.item_key,
             s.title,
             s.module,
             s.knowledge_type,
             s.item_status,
             s.review_status,
             s.is_published,
             s.distance,
             s.chunk_text
      from (
        select i.item_key,
               i.title,
               i.module,
               i.knowledge_type,
               i.item_status,
               i.review_status,
               c.is_published,
               vector_distance(c.embedding,q.qvec,cosine) as distance,
               c.chunk_text
        from xxme_kb_item i
        join xxme_kb_chunk c
          on c.item_id=i.item_id and
             c.chunk_no=1 and
             c.content_hash=i.content_hash and
             c.embedding is not null
        cross join q
        where
        i.is_current='Y' and
        i.item_status<>'RETIRED' and
        (l_scope='CANDIDATE' or c.is_published='Y') and
        (l_module is null or i.module in (l_module,'ALL'))
        order by vector_distance(c.embedding,q.qvec,cosine) asc,i.item_key asc
        fetch first l_top_k rows only
      ) s
    ) loop
      pipe row (xxme_kb_search_ot(
        r.rank_no,
        r.item_key,
        r.title,
        r.module,
        r.knowledge_type,
        r.item_status,
        r.review_status,
        r.is_published,
        r.distance,
        r.chunk_text
      ));
    end loop;

    return;
  exception
    when no_data_needed then
      return;
  end search;

  procedure run_tests (
    p_scope        varchar2 default 'CANDIDATE',
    p_run_batch_id out number,
    p_passed       out number,
    p_total        out number
  ) is
    l_scope         varchar2(20) := upper(trim(nvl(p_scope,'CANDIDATE')));
    l_batch_id      number;
    l_req_passed    pls_integer := 0;
    l_req_total     pls_integer := 0;
    l_top_keys      varchar2(4000);
    l_top_dists     varchar2(4000);
    l_dist_str      varchar2(30);
    l_has_expected  boolean;
    l_has_forbidden boolean;
    l_passed_flag   varchar2(1);
    l_actor         varchar2(255) := current_actor;
  begin
    if l_scope not in ('CANDIDATE','PUBLISHED') then
      raise_application_error(-20923,'Invalid scope "'||l_scope||'". Allowed values: CANDIDATE, PUBLISHED.');
    end if;

    select xxme_kb_run_batch_s.nextval
    into l_batch_id
    from dual;

    for t in (
      select kt.test_id,
             kt.test_code,
             kt.question,
             kt.expected_item_keys,
             kt.forbidden_item_keys,
             kt.top_k,
             kt.is_required
      from xxme_kb_test kt
      where
      kt.enabled_flag='Y'
      order by kt.test_code,kt.test_id
    ) loop
      l_top_keys      := null;
      l_top_dists     := null;
      l_has_expected  := false;
      l_has_forbidden := false;

      for r in (
        select s.rank_no,
               s.item_key,
               s.distance
        from table(xxme_kb_pkg.search(t.question,t.top_k,l_scope,null)) s
        order by s.rank_no
      ) loop
        l_dist_str := to_char(round(r.distance,4),'FM90.0000');

        if l_top_keys is null then
          l_top_keys := substr(r.item_key,1,4000);
        elsif lengthb(l_top_keys)+lengthb(r.item_key)+2<=4000 then
          l_top_keys := l_top_keys||', '||r.item_key;
        end if;

        if l_top_dists is null then
          l_top_dists := l_dist_str;
        elsif lengthb(l_top_dists)+lengthb(l_dist_str)+2<=4000 then
          l_top_dists := l_top_dists||', '||l_dist_str;
        end if;

        if key_in_csv(r.item_key,t.expected_item_keys) then
          l_has_expected := true;
        end if;

        if t.forbidden_item_keys is not null and key_in_csv(r.item_key,t.forbidden_item_keys) then
          l_has_forbidden := true;
        end if;
      end loop;

      l_passed_flag := case when l_has_expected and not l_has_forbidden then 'Y' else 'N' end;

      insert into xxme_kb_test_run (
        run_batch_id,
        test_id,
        scope,
        top_item_keys,
        top_distances,
        passed,
        run_by,
        run_at
      ) values (
        l_batch_id,
        t.test_id,
        l_scope,
        l_top_keys,
        l_top_dists,
        l_passed_flag,
        l_actor,
        systimestamp
      );

      if t.is_required='Y' then
        l_req_total := l_req_total+1;
        if l_passed_flag='Y' then
          l_req_passed := l_req_passed+1;
        end if;
      end if;
    end loop;

    p_run_batch_id := l_batch_id;
    p_passed       := l_req_passed;
    p_total        := l_req_total;
  end run_tests;

  function publish_gate_status (
    p_include_draft varchar2 default 'N'
  ) return varchar2 is
    l_include_draft varchar2(1) := upper(trim(nvl(p_include_draft,'N')));
    l_batch_id      number;
    l_missing_req   pls_integer := 0;
    l_min_run_at    timestamp;
    l_max_item_at   timestamp;
    l_max_test_at   timestamp;
    l_failed_req    pls_integer := 0;
  begin
    if l_include_draft not in ('Y','N') then
      raise_application_error(-20903,'Include draft flag must be Y or N.');
    end if;

    select max(tr.run_batch_id)
    into l_batch_id
    from xxme_kb_test_run tr
    where
    tr.scope='CANDIDATE';

    if l_batch_id is null then
      return 'NO_RUN';
    end if;

    select count(*)
    into l_missing_req
    from xxme_kb_test kt
    where
    kt.enabled_flag='Y' and
    kt.is_required='Y' and
    not exists (
      select 1
      from xxme_kb_test_run tr
      where
      tr.run_batch_id=l_batch_id and
      tr.scope='CANDIDATE' and
      tr.test_id=kt.test_id
    );

    if l_missing_req>0 then
      return 'INCOMPLETE';
    end if;

    select min(tr.run_at)
    into l_min_run_at
    from xxme_kb_test_run tr
    where
    tr.run_batch_id=l_batch_id and
    tr.scope='CANDIDATE';

    select nvl(max(i.created_at),timestamp '1970-01-01 00:00:00')
    into l_max_item_at
    from xxme_kb_item i;

    select greatest(
             nvl(max(kt.created_at),timestamp '1970-01-01 00:00:00'),
             nvl(max(kt.updated_at),timestamp '1970-01-01 00:00:00')
           )
    into l_max_test_at
    from xxme_kb_test kt;

    if l_min_run_at<greatest(l_max_item_at,l_max_test_at) then
      return 'STALE';
    end if;

    select count(*)
    into l_failed_req
    from xxme_kb_test_run tr
    join xxme_kb_test kt
      on kt.test_id=tr.test_id
    where
    tr.run_batch_id=l_batch_id and
    tr.scope='CANDIDATE' and
    kt.is_required='Y' and
    tr.passed<>'Y';

    if l_failed_req>0 then
      return 'FAILED';
    end if;

    if count_eligible_chunks(l_include_draft)=0 then
      return 'NOTHING_ELIGIBLE';
    end if;

    return 'READY';
  end publish_gate_status;

  procedure publish (
    p_include_draft varchar2 default 'N',
    p_note          varchar2,
    p_force         varchar2 default 'N',
    p_published     out number
  ) is
    l_include_draft   varchar2(1)     := upper(trim(nvl(p_include_draft,'N')));
    l_force           varchar2(1)     := upper(trim(nvl(p_force,'N')));
    l_note            varchar2(32767) := trim(p_note);
    l_eligible_count  pls_integer     := 0;
    l_gate_status     varchar2(30);
    l_latest_batch_id number;
    l_req_passed      pls_integer     := 0;
    l_req_total       pls_integer     := 0;
    l_pub_count       pls_integer     := 0;
    l_now             timestamp       := systimestamp;
    l_actor           varchar2(255)   := current_actor;
  begin
    if l_include_draft not in ('Y','N') then
      raise_application_error(-20903,'Include draft flag must be Y or N.');
    end if;
    if l_force not in ('Y','N') then
      raise_application_error(-20903,'Force flag must be Y or N.');
    end if;
    if l_note is null then
      raise_application_error(-20902,'A publish note is required.');
    end if;
    if lengthb(l_note)>4000 then
      raise_application_error(-20902,'Publish note cannot exceed 4,000 bytes.');
    end if;

    -- Always check eligible items BEFORE any update or gate check (applies even when p_force = 'Y').
    l_eligible_count := count_eligible_chunks(l_include_draft);
    if l_eligible_count=0 then
      raise_application_error(
        -20904,
        'Nothing to publish: no item is eligible. Approve items on page 97, or turn on Include draft.'
      );
    end if;

    l_gate_status := publish_gate_status(l_include_draft);

    select max(tr.run_batch_id)
    into l_latest_batch_id
    from xxme_kb_test_run tr
    where
    tr.scope='CANDIDATE';

    if l_latest_batch_id is not null then
      select count(case when kt.is_required='Y' and tr.passed='Y' then 1 end),
             count(case when kt.is_required='Y' then 1 end)
      into l_req_passed,
           l_req_total
      from xxme_kb_test_run tr
      join xxme_kb_test kt
        on kt.test_id=tr.test_id
      where
      tr.run_batch_id=l_latest_batch_id and
      tr.scope='CANDIDATE';
    end if;

    if l_force<>'Y' then
      if l_gate_status='NO_RUN' then
        raise_application_error(
          -20901,
          'Cannot publish (NO_RUN): no CANDIDATE test run exists yet. Run all retrieval tests on page 98 first.'
        );
      elsif l_gate_status='INCOMPLETE' then
        raise_application_error(
          -20901,
          'Cannot publish (INCOMPLETE): latest CANDIDATE test batch #'||l_latest_batch_id||' is missing one or more enabled required tests. Re-run all tests on page 98.'
        );
      elsif l_gate_status='STALE' then
        raise_application_error(
          -20901,
          'Cannot publish (STALE): latest CANDIDATE test batch #'||l_latest_batch_id||' is out of date because knowledge items or tests changed since it ran. Re-run all tests on page 98.'
        );
      elsif l_gate_status='FAILED' then
        raise_application_error(
          -20901,
          'Cannot publish (FAILED): latest CANDIDATE test batch #'||l_latest_batch_id||' passed '||l_req_passed||' of '||l_req_total||' required tests. All required tests must pass before publishing.'
        );
      end if;
    end if;

    -- Clear published flag on all chunks, then publish eligible current chunks only.
    update xxme_kb_chunk c
    set c.is_published='N'
    where
    c.is_published='Y';

    update xxme_kb_chunk c
    set c.is_published='Y',
        c.published_at=l_now,
        c.published_by=l_actor
    where
    c.chunk_no=1 and
    c.embedding is not null and
    exists (
      select 1
      from xxme_kb_item i
      where
      i.item_id=c.item_id and
      i.content_hash=c.content_hash and
      i.is_current='Y' and
      i.item_status<>'RETIRED' and
      i.review_status<>'REJECTED' and
      (i.review_status='APPROVED' or
       (l_include_draft='Y' and i.review_status in ('DRAFT','IN_REVIEW','CHANGES_REQUESTED')))
    );

    l_pub_count := sql%rowcount;

    insert into xxme_kb_publish_log (
      published_at,
      published_by,
      include_draft,
      items_published,
      run_batch_id,
      tests_passed,
      tests_total,
      forced_flag,
      note
    ) values (
      l_now,
      l_actor,
      l_include_draft,
      l_pub_count,
      l_latest_batch_id,
      l_req_passed,
      l_req_total,
      l_force,
      l_note
    );

    p_published := l_pub_count;
  end publish;

  procedure save_test (
    p_test_id             in out number,
    p_test_code           in varchar2,
    p_question            in varchar2,
    p_expected_item_keys  in varchar2,
    p_forbidden_item_keys in varchar2 default null,
    p_top_k               in number   default 5,
    p_test_type           in varchar2 default 'POSITIVE',
    p_module              in varchar2 default null,
    p_is_required         in varchar2 default 'Y',
    p_enabled_flag        in varchar2 default 'Y',
    p_note                in varchar2 default null
  ) is
    l_test_code   varchar2(40)   := upper(trim(p_test_code));
    l_question    varchar2(1000) := trim(p_question);
    l_expected    varchar2(1000) := trim(p_expected_item_keys);
    l_forbidden   varchar2(1000) := trim(p_forbidden_item_keys);
    l_top_k       number         := nvl(p_top_k,5);
    l_test_type   varchar2(20)   := upper(trim(p_test_type));
    l_module      varchar2(20)   := upper(trim(p_module));
    l_is_required varchar2(1)    := upper(trim(nvl(p_is_required,'Y')));
    l_enabled     varchar2(1)    := upper(trim(nvl(p_enabled_flag,'Y')));
    l_note        varchar2(1000) := trim(p_note);
    l_actor       varchar2(255)  := current_actor;
  begin
    if l_test_code is null then
      raise_application_error(-20924,'Test code is required.');
    end if;
    if l_question is null then
      raise_application_error(-20924,'Test question is required.');
    end if;
    if l_expected is null then
      raise_application_error(-20924,'Expected item keys are required.');
    end if;
    if l_top_k<1 or l_top_k>20 then
      raise_application_error(-20924,'Top K must be between 1 and 20.');
    end if;
    if l_test_type not in ('POSITIVE','POLICY','CONFLICT','NOT_ASSESSED','SCOPE','COVERAGE','NEGATIVE') then
      raise_application_error(-20924,'Invalid test type "'||nvl(l_test_type,'<null>')||'".');
    end if;
    if l_is_required not in ('Y','N') or l_enabled not in ('Y','N') then
      raise_application_error(-20924,'Required and Enabled flags must be Y or N.');
    end if;

    if p_test_id is null then
      insert into xxme_kb_test (
        test_code,
        question,
        expected_item_keys,
        forbidden_item_keys,
        top_k,
        test_type,
        module,
        is_required,
        enabled_flag,
        note,
        created_by,
        created_at,
        updated_at
      ) values (
        l_test_code,
        l_question,
        l_expected,
        l_forbidden,
        l_top_k,
        l_test_type,
        l_module,
        l_is_required,
        l_enabled,
        l_note,
        l_actor,
        systimestamp,
        systimestamp
      )
      returning test_id into p_test_id;
    else
      update xxme_kb_test kt
      set kt.test_code=l_test_code,
          kt.question=l_question,
          kt.expected_item_keys=l_expected,
          kt.forbidden_item_keys=l_forbidden,
          kt.top_k=l_top_k,
          kt.test_type=l_test_type,
          kt.module=l_module,
          kt.is_required=l_is_required,
          kt.enabled_flag=l_enabled,
          kt.note=l_note,
          kt.updated_at=systimestamp
      where
      kt.test_id=p_test_id;

      if sql%rowcount=0 then
        raise_application_error(-20924,'Saved test ID '||p_test_id||' was not found.');
      end if;
    end if;
  end save_test;

end xxme_kb_pkg;
/

prompt ========================================================================
prompt 3. POST-CHECK: VERIFY PACKAGE VALID, ZERO ERRORS, GATE STATUS = STALE
prompt ========================================================================

column name format a30
column type format a20
column text format a100

select ue.name,
       ue.type,
       ue.line,
       ue.position,
       ue.text
from user_errors ue
where
ue.name like 'XXME_KB%'
order by ue.name,ue.type,ue.sequence;

column object_name format a35
column object_type format a20
column status      format a12

select count(*) as xxme_kb_object_count,
       count(case when uo.status='VALID' then 1 end) as valid_count,
       count(case when uo.status<>'VALID' then 1 end) as invalid_count
from user_objects uo
where
uo.object_name like 'XXME_KB%';

select xxme_kb_pkg.publish_gate_status as gate_status_default,
       xxme_kb_pkg.publish_gate_status('N') as gate_status_n,
       xxme_kb_pkg.publish_gate_status('Y') as gate_status_y
from dual;

prompt ========================================================================
prompt END OF 11_pkg_v2.sql
prompt ========================================================================
