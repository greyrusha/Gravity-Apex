create or replace package body xxpdf_poc_pkg as

  c_max_pages        constant number := 25000;
  c_low_text_chars   constant number := 40;
  c_max_chunk_bytes  constant number := 3800;

  procedure assert_access is
    l_user   varchar2(255) := v('APP_USER');
    l_app_id number := to_number(v('APP_ID') default null on conversion error);
  begin
    if l_user is null or l_app_id is null then
      raise_application_error(-20880, 'APEX session context is required.');
    end if;
    if not nvl(xx_tms_security_pkg.can_access(l_user, l_app_id), false) then
      raise_application_error(-20880, 'You are not authorized to access the PDF extraction POC.');
    end if;
  end assert_access;

  function build_doc_url (
    p_doc_id   in number,
    p_page_num in number default null
  ) return varchar2 is
    l_url varchar2(4000);
  begin
    l_url := apex_page.get_url(
      p_page    => 88,
      p_request => 'STREAM_PDF',
      p_items   => 'P88_VIEW_DOC_ID',
      p_values  => to_char(p_doc_id)
    );
    if p_page_num is not null and p_page_num >= 1 then
      l_url := l_url || '#page=' || to_char(trunc(p_page_num));
    end if;
    return l_url;
  end build_doc_url;

  function init_doc (
    p_file_name          in varchar2,
    p_file_size_bytes    in number,
    p_page_count         in number,
    p_browser_extract_ms in number
  ) return number is
    l_name   varchar2(500);
    l_doc_id number;
  begin
    assert_access;

    l_name := substr(trim(p_file_name), 1, 500);
    if l_name is null then
      raise_application_error(-20881, 'A PDF filename is required.');
    end if;
    if p_page_count is null or p_page_count <> trunc(p_page_count) or p_page_count < 1 or p_page_count > c_max_pages then
      raise_application_error(-20881, 'Physical page count must be an integer between 1 and ' || to_char(c_max_pages) || '.');
    end if;
    if p_file_size_bytes is not null and p_file_size_bytes < 0 then
      raise_application_error(-20881, 'File size cannot be negative.');
    end if;
    if p_browser_extract_ms is not null and p_browser_extract_ms < 0 then
      raise_application_error(-20881, 'Extraction duration cannot be negative.');
    end if;

    insert into xxpdf_poc_docs (
      file_name,
      mime_type,
      file_size_bytes,
      page_count,
      browser_extract_ms,
      status
    ) values (
      l_name,
      'application/pdf',
      p_file_size_bytes,
      p_page_count,
      p_browser_extract_ms,
      'STAGING'
    )
    returning doc_id into l_doc_id;

    return l_doc_id;
  end init_doc;

  procedure save_pages_batch (
    p_doc_id      in number,
    p_pages_json  in clob,
    p_saved_count out number
  ) is
    l_status     varchar2(30);
    l_clean      clob;
    l_has_text   boolean;
    l_char_count number;
    l_is_blank   varchar2(1);
    l_is_low     varchar2(1);
    l_saved      number := 0;
  begin
    assert_access;

    if p_doc_id is null then
      raise_application_error(-20881, 'Document ID is required.');
    end if;

    begin
      select d.status
        into l_status
        from xxpdf_poc_docs d
       where d.doc_id=p_doc_id;
    exception
      when no_data_found then
        raise_application_error(-20881, 'Staging document was not found.');
    end;

    if l_status <> 'STAGING' then
      raise_application_error(-20881, 'Document is no longer in STAGING status.');
    end if;

    if p_pages_json is null or sys.dbms_lob.getlength(p_pages_json) = 0 then
      p_saved_count := 0;
      return;
    end if;

    for r in (
      select jt.page_num,
             jt.page_text
        from json_table(
               p_pages_json,
               '$[*]'
               columns (
                 page_num  number path '$.page',
                 page_text clob   path '$.text'
               )
             ) jt
       order by jt.page_num
    ) loop
      if r.page_num is null or r.page_num <> trunc(r.page_num) or r.page_num < 1 or r.page_num > c_max_pages then
        raise_application_error(-20881, 'Invalid physical page number in batch payload.');
      end if;

      l_clean := replace(replace(r.page_text, chr(13), ''), chr(0), '');
      l_has_text := l_clean is not null
        and sys.dbms_lob.getlength(l_clean) > 0
        and regexp_instr(l_clean, '[^[:space:]]') > 0;

      if not l_has_text then
        l_char_count := 0;
        l_is_blank   := 'Y';
        l_is_low     := 'N';
        l_clean      := null;
      else
        l_char_count := sys.dbms_lob.getlength(l_clean);
        l_is_blank   := 'N';
        l_is_low     := case when l_char_count <= c_low_text_chars then 'Y' else 'N' end;
      end if;

      merge into xxpdf_poc_pages pg
      using (
        select p_doc_id   as doc_id,
               r.page_num as page_num
          from dual
      ) s
      on (pg.doc_id=s.doc_id and pg.page_num=s.page_num)
      when matched then
        update set
          pg.char_count  = l_char_count,
          pg.is_blank    = l_is_blank,
          pg.is_low_text = l_is_low,
          pg.page_text   = l_clean
      when not matched then
        insert (
          doc_id,
          page_num,
          char_count,
          is_blank,
          is_low_text,
          page_text
        ) values (
          p_doc_id,
          r.page_num,
          l_char_count,
          l_is_blank,
          l_is_low,
          l_clean
        );

      l_saved := l_saved + 1;
    end loop;

    p_saved_count := l_saved;
  end save_pages_batch;

  procedure chunk_document (
    p_doc_id        in number,
    p_target_chars  in number default 1200,
    p_overlap_chars in number default 150
  ) is
    l_target     number;
    l_overlap    number;
    l_len        number;
    l_pos        number;
    l_next_pos   number;
    l_take       number;
    l_min_split  number;
    l_split      number;
    l_end        number;
    l_buf        varchar2(32767);
    l_chunk_raw  varchar2(32767);
    l_chunk      varchar2(32767);
    l_raw_len    number;
    l_seq        number;
    l_ws_chars   constant varchar2(10) := ' ' || chr(9) || chr(10);
  begin
    assert_access;

    if p_doc_id is null then
      raise_application_error(-20881, 'Document ID is required for chunking.');
    end if;

    l_target  := least(2500, greatest(200, trunc(nvl(p_target_chars, 1200))));
    l_overlap := least(floor(l_target / 2), greatest(0, trunc(nvl(p_overlap_chars, 150))));

    delete from xxpdf_poc_chunks c
     where c.doc_id=p_doc_id;

    -- Chunk strictly inside each physical page boundary so citations never cross pages.
    for p in (
      select pg.page_num,
             pg.page_text
        from xxpdf_poc_pages pg
       where pg.doc_id=p_doc_id
         and pg.is_blank='N'
       order by pg.page_num
    ) loop
      l_len := nvl(sys.dbms_lob.getlength(p.page_text), 0);
      l_pos := 1;
      l_seq := 0;

      while l_pos <= l_len loop
        l_take := least(l_target, l_len - l_pos + 1);
        l_buf  := sys.dbms_lob.substr(p.page_text, l_take, l_pos);

        if l_pos + l_take - 1 < l_len and l_take > 250 then
          l_min_split := greatest(1, l_take - 250);
          l_split := instr(l_buf, chr(10), -1);
          if l_split >= l_min_split then
            l_end := l_split;
          else
            l_split := greatest(
              instr(l_buf, '. ', -1),
              instr(l_buf, '? ', -1),
              instr(l_buf, '! ', -1),
              instr(l_buf, '; ', -1)
            );
            if l_split >= l_min_split then
              l_end := l_split + 1;
            else
              l_split := instr(l_buf, ' ', -1);
              if l_split >= l_min_split then
                l_end := l_split;
              else
                l_end := l_take;
              end if;
            end if;
          end if;
        else
          l_end := l_take;
        end if;

        l_chunk_raw := substr(l_buf, 1, l_end);
        l_raw_len   := nvl(length(l_chunk_raw), 0);
        l_chunk     := rtrim(ltrim(l_chunk_raw, l_ws_chars), l_ws_chars);

        -- Keep multibyte UTF-8 text strictly under varchar2(4000 byte) limit.
        while l_chunk is not null and lengthb(l_chunk) > c_max_chunk_bytes loop
          l_chunk := substr(l_chunk, 1, greatest(1, least(length(l_chunk) - 1, floor(length(l_chunk) * 3600 / lengthb(l_chunk)))));
        end loop;

        if l_chunk is not null and length(l_chunk) > 0 then
          l_seq := l_seq + 1;
          insert into xxpdf_poc_chunks (
            doc_id,
            page_num,
            chunk_seq,
            char_count,
            chunk_text
          ) values (
            p_doc_id,
            p.page_num,
            l_seq,
            length(l_chunk),
            l_chunk
          );
        end if;

        exit when l_pos + greatest(1, l_raw_len) - 1 >= l_len;

        if l_raw_len > l_overlap * 2 then
          l_next_pos := l_pos + l_raw_len - l_overlap;
        else
          l_next_pos := l_pos + greatest(1, l_raw_len);
        end if;

        if l_next_pos <= l_pos then
          l_next_pos := l_pos + greatest(1, l_raw_len);
        end if;
        l_pos := l_next_pos;
      end loop;
    end loop;
  end chunk_document;

  procedure finalize_doc (
    p_doc_id         in number,
    p_temp_file_name in varchar2
  ) is
    l_status        varchar2(30);
    l_blob          blob;
    l_mime_type     varchar2(255);
    l_t0            number;
    l_t1            number;
    l_chunk_ms      number;
    l_page_count    number;
    l_blank_count   number;
    l_low_count     number;
    l_total_chars   number;
    l_chunk_count   number;
  begin
    assert_access;

    if p_doc_id is null then
      raise_application_error(-20882, 'Active document session ID is missing. Please re-run extraction.');
    end if;

    begin
      select d.status
        into l_status
        from xxpdf_poc_docs d
       where d.doc_id=p_doc_id;
    exception
      when no_data_found then
        raise_application_error(-20882, 'Staging document was not found.');
    end;

    if l_status <> 'STAGING' then
      raise_application_error(-20882, 'Document has already been finalized.');
    end if;

    if trim(p_temp_file_name) is null then
      raise_application_error(-20882, 'Uploaded PDF temp file name is missing.');
    end if;

    begin
      select f.blob_content,
             f.mime_type
        into l_blob,
             l_mime_type
        from apex_application_temp_files f
       where f.name=p_temp_file_name;
    exception
      when no_data_found then
        raise_application_error(-20882, 'Uploaded PDF temp file was not found. Select the PDF file and retry.');
    end;

    update xxpdf_poc_docs d
       set d.pdf_blob        = l_blob,
           d.mime_type       = nvl(l_mime_type, 'application/pdf'),
           d.file_size_bytes = sys.dbms_lob.getlength(l_blob)
     where d.doc_id=p_doc_id;

    delete from apex_application_temp_files f
     where f.name=p_temp_file_name;

    l_t0 := sys.dbms_utility.get_time;
    chunk_document(p_doc_id => p_doc_id);
    l_t1 := sys.dbms_utility.get_time;
    l_chunk_ms := greatest(0, (l_t1 - l_t0) * 10);

    select count(*),
           count(case when pg.is_blank='Y' then 1 end),
           count(case when pg.is_low_text='Y' then 1 end),
           nvl(sum(pg.char_count), 0)
      into l_page_count,
           l_blank_count,
           l_low_count,
           l_total_chars
      from xxpdf_poc_pages pg
     where pg.doc_id=p_doc_id;

    select count(*)
      into l_chunk_count
      from xxpdf_poc_chunks c
     where c.doc_id=p_doc_id;

    update xxpdf_poc_docs d
       set d.page_count          = l_page_count,
           d.blank_page_count    = l_blank_count,
           d.low_text_page_count = l_low_count,
           d.chunk_count         = l_chunk_count,
           d.total_char_count    = l_total_chars,
           d.db_chunk_ms         = l_chunk_ms,
           d.status              = 'READY'
     where d.doc_id=p_doc_id;
  end finalize_doc;

  procedure stream_pdf (
    p_doc_id in number
  ) is
    l_file_name varchar2(512);
    l_mime_type varchar2(255);
    l_blob      blob;
    l_safe_name varchar2(512);
  begin
    assert_access;

    if p_doc_id is null then
      raise_application_error(-20884, 'Document ID is required to view PDF.');
    end if;

    begin
      select d.file_name,
             d.mime_type,
             d.pdf_blob
        into l_file_name,
             l_mime_type,
             l_blob
        from xxpdf_poc_docs d
       where d.doc_id=p_doc_id;
    exception
      when no_data_found then
        raise_application_error(-20884, 'PDF document was not found.');
    end;

    if l_blob is null or sys.dbms_lob.getlength(l_blob) = 0 then
      raise_application_error(-20884, 'Stored PDF binary is missing for this document.');
    end if;

    l_safe_name := regexp_replace(nvl(l_file_name, 'document.pdf'), '[^A-Za-z0-9._ -]', '_');

    sys.htp.init;
    sys.owa_util.mime_header(nvl(l_mime_type, 'application/pdf'), false);
    sys.htp.p('Content-Length: ' || sys.dbms_lob.getlength(l_blob));
    sys.htp.p('Content-Disposition: inline; filename="' || l_safe_name || '"');
    sys.htp.p('Cache-Control: private, max-age=300');
    sys.owa_util.http_header_close;
    sys.wpg_docload.download_file(l_blob);
    apex_application.stop_apex_engine;
  end stream_pdf;

  procedure delete_doc (
    p_doc_id in number
  ) is
  begin
    assert_access;

    if p_doc_id is null then
      raise_application_error(-20885, 'Document ID is required.');
    end if;

    delete from xxpdf_poc_docs d
     where d.doc_id=p_doc_id;
  end delete_doc;

  procedure write_docs_json is
  begin
    assert_access;

    apex_json.open_object;
    apex_json.write('ok', true);
    apex_json.open_array('docs');

    for r in (
      select d.doc_id,
             d.file_name,
             d.file_size_bytes,
             d.page_count,
             d.blank_page_count,
             d.low_text_page_count,
             d.chunk_count,
             d.total_char_count,
             d.browser_extract_ms,
             d.db_chunk_ms,
             d.status,
             d.created_by,
             to_char(d.created_on at time zone 'UTC', 'YYYY-MM-DD HH24:MI:SS "UTC"') as created_on_str
        from xxpdf_poc_docs d
       order by d.doc_id desc
    ) loop
      apex_json.open_object;
      apex_json.write('doc_id', r.doc_id);
      apex_json.write('file_name', r.file_name);
      apex_json.write('file_size_bytes', r.file_size_bytes);
      apex_json.write('page_count', r.page_count);
      apex_json.write('blank_page_count', r.blank_page_count);
      apex_json.write('low_text_page_count', r.low_text_page_count);
      apex_json.write('chunk_count', r.chunk_count);
      apex_json.write('total_char_count', r.total_char_count);
      apex_json.write('browser_extract_ms', r.browser_extract_ms);
      apex_json.write('db_chunk_ms', r.db_chunk_ms);
      apex_json.write('status', r.status);
      apex_json.write('created_by', r.created_by);
      apex_json.write('created_on', r.created_on_str);
      apex_json.write('open_url', build_doc_url(r.doc_id, null));
      apex_json.close_object;
    end loop;

    apex_json.close_array;
    apex_json.close_object;
  end write_docs_json;

  procedure write_search_json (
    p_doc_id   in number,
    p_query    in varchar2,
    p_max_rows in number default 50
  ) is
    type t_terms is table of varchar2(400);
    l_terms      t_terms := t_terms();
    l_full       varchar2(1000);
    l_t1         varchar2(400);
    l_t2         varchar2(400);
    l_t3         varchar2(400);
    l_t4         varchar2(400);
    l_t5         varchar2(400);
    l_t6         varchar2(400);
    l_limit      number;
    l_total      number := 0;
    l_hit_pos    number;
    l_start      number;
    l_snippet    varchar2(1200);
    l_token      varchar2(400);
  begin
    assert_access;

    l_full  := upper(trim(regexp_replace(nvl(p_query, ''), '[[:space:]]+', ' ')));
    l_limit := least(100, greatest(1, trunc(nvl(p_max_rows, 50))));

    if l_full is not null then
      for idx in 1 .. 6 loop
        l_token := regexp_substr(l_full, '[^ ]+', 1, idx);
        exit when l_token is null;
        l_terms.extend;
        l_terms(l_terms.count) := l_token;
      end loop;
    end if;

    if l_terms.count >= 1 then l_t1 := l_terms(1); end if;
    if l_terms.count >= 2 then l_t2 := l_terms(2); end if;
    if l_terms.count >= 3 then l_t3 := l_terms(3); end if;
    if l_terms.count >= 4 then l_t4 := l_terms(4); end if;
    if l_terms.count >= 5 then l_t5 := l_terms(5); end if;
    if l_terms.count >= 6 then l_t6 := l_terms(6); end if;

    apex_json.open_object;
    apex_json.write('ok', true);
    apex_json.open_array('rows');

    for r in (
      select sub.doc_id,
             sub.file_name,
             sub.page_count,
             sub.page_num,
             sub.chunk_id,
             sub.chunk_seq,
             sub.char_count,
             sub.chunk_text,
             sub.exact_rank,
             sub.total_matches
        from (
          select d.doc_id,
                 d.file_name,
                 d.page_count,
                 c.page_num,
                 c.chunk_id,
                 c.chunk_seq,
                 c.char_count,
                 c.chunk_text,
                 case
                   when l_full is not null and instr(upper(c.chunk_text), l_full) > 0 then 0
                   else 1
                 end as exact_rank,
                 count(*) over () as total_matches,
                 row_number() over (
                   order by
                     case when l_full is not null and instr(upper(c.chunk_text), l_full) > 0 then 0 else 1 end,
                     d.doc_id desc,
                     c.page_num asc,
                     c.chunk_seq asc
                 ) as rn
            from xxpdf_poc_chunks c
            join xxpdf_poc_docs d
              on d.doc_id=c.doc_id
           where d.status='READY'
             and (p_doc_id is null or c.doc_id=p_doc_id)
             and (l_t1 is null or instr(upper(c.chunk_text), l_t1) > 0)
             and (l_t2 is null or instr(upper(c.chunk_text), l_t2) > 0)
             and (l_t3 is null or instr(upper(c.chunk_text), l_t3) > 0)
             and (l_t4 is null or instr(upper(c.chunk_text), l_t4) > 0)
             and (l_t5 is null or instr(upper(c.chunk_text), l_t5) > 0)
             and (l_t6 is null or instr(upper(c.chunk_text), l_t6) > 0)
        ) sub
       where sub.rn <= l_limit
       order by sub.rn
    ) loop
      l_total := r.total_matches;

      l_hit_pos := 0;
      if l_full is not null then
        l_hit_pos := instr(upper(r.chunk_text), l_full);
      end if;
      if l_hit_pos = 0 and l_t1 is not null then
        l_hit_pos := instr(upper(r.chunk_text), l_t1);
      end if;

      if l_hit_pos > 0 then
        l_start := greatest(1, l_hit_pos - 120);
      else
        l_start := 1;
      end if;

      l_snippet :=
        case when l_start > 1 then '...' else '' end ||
        substr(r.chunk_text, l_start, 360) ||
        case when l_start + 359 < length(r.chunk_text) then '...' else '' end;

      apex_json.open_object;
      apex_json.write('doc_id', r.doc_id);
      apex_json.write('file_name', r.file_name);
      apex_json.write('page_count', r.page_count);
      apex_json.write('page_num', r.page_num);
      apex_json.write('chunk_id', r.chunk_id);
      apex_json.write('chunk_seq', r.chunk_seq);
      apex_json.write('char_count', r.char_count);
      apex_json.write('exact_phrase', r.exact_rank = 0);
      apex_json.write('snippet', l_snippet);
      apex_json.write('chunk_text', r.chunk_text);
      apex_json.write('open_page_url', build_doc_url(r.doc_id, r.page_num));
      apex_json.close_object;
    end loop;

    apex_json.close_array;
    apex_json.write('total', l_total);
    apex_json.close_object;
  end write_search_json;

  procedure write_pages_json (
    p_doc_id    in number,
    p_filter    in varchar2 default 'ALL',
    p_page_from in number default 1,
    p_page_to   in number default 100
  ) is
    l_filter    varchar2(20) := upper(trim(nvl(p_filter, 'ALL')));
    l_from      number := greatest(1, trunc(nvl(p_page_from, 1)));
    l_to        number;
    l_total     number := 0;
    l_preview   varchar2(500);
  begin
    assert_access;

    if p_doc_id is null then
      raise_application_error(-20886, 'Select a document to inspect pages.');
    end if;

    if l_filter not in ('ALL', 'BLANK', 'LOW_TEXT') then
      raise_application_error(-20886, 'Unsupported page filter.');
    end if;

    l_to := least(l_from + 199, greatest(l_from, trunc(nvl(p_page_to, l_from + 99))));

    select count(*)
      into l_total
      from xxpdf_poc_pages pg
     where pg.doc_id=p_doc_id
       and (
         l_filter='ALL'
         or (l_filter='BLANK' and pg.is_blank='Y')
         or (l_filter='LOW_TEXT' and pg.is_low_text='Y')
       );

    apex_json.open_object;
    apex_json.write('ok', true);
    apex_json.write('page_from', l_from);
    apex_json.write('page_to', l_to);
    apex_json.open_array('rows');

    for r in (
      select sub.page_num,
             sub.char_count,
             sub.is_blank,
             sub.is_low_text,
             sub.preview_raw,
             sub.chunk_count
        from (
          select pg.page_num,
                 pg.char_count,
                 pg.is_blank,
                 pg.is_low_text,
                 sys.dbms_lob.substr(pg.page_text, 400, 1) as preview_raw,
                 nvl((
                   select count(*)
                     from xxpdf_poc_chunks c
                    where c.doc_id=pg.doc_id
                      and c.page_num=pg.page_num
                 ), 0) as chunk_count,
                 row_number() over (order by pg.page_num) as rn
            from xxpdf_poc_pages pg
           where pg.doc_id=p_doc_id
             and (
               (l_filter='ALL' and pg.page_num between l_from and l_to)
               or (l_filter='BLANK' and pg.is_blank='Y' and pg.page_num >= l_from)
               or (l_filter='LOW_TEXT' and pg.is_low_text='Y' and pg.page_num >= l_from)
             )
        ) sub
       where sub.rn <= 200
       order by sub.page_num
    ) loop
      if r.is_blank = 'Y' then
        l_preview := '[Blank physical page - preserved for accurate page numbering]';
      else
        l_preview := r.preview_raw || case when r.char_count > 400 then '...' else '' end;
      end if;

      apex_json.open_object;
      apex_json.write('page_num', r.page_num);
      apex_json.write('char_count', r.char_count);
      apex_json.write('is_blank', r.is_blank);
      apex_json.write('is_low_text', r.is_low_text);
      apex_json.write('chunk_count', r.chunk_count);
      apex_json.write('preview', l_preview);
      apex_json.write('open_page_url', build_doc_url(p_doc_id, r.page_num));
      apex_json.close_object;
    end loop;

    apex_json.close_array;
    apex_json.write('total', l_total);
    apex_json.close_object;
  end write_pages_json;

end xxpdf_poc_pkg;
/
