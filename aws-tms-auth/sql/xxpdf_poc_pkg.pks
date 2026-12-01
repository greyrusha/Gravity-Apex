create or replace package xxpdf_poc_pkg as
  -- Browser PDF.js Page-Aware Extraction POC Package (No-ONNX Validation Phase)
  -- Security: All entrypoints enforce xx_tms_security_pkg.can_access for the active APEX user/app.

  procedure assert_access;

  function init_doc (
    p_file_name          in varchar2,
    p_file_size_bytes    in number,
    p_page_count         in number,
    p_browser_extract_ms in number
  ) return number;

  procedure save_pages_batch (
    p_doc_id      in number,
    p_pages_json  in clob,
    p_saved_count out number
  );

  procedure chunk_document (
    p_doc_id        in number,
    p_target_chars  in number default 1200,
    p_overlap_chars in number default 150
  );

  procedure finalize_doc (
    p_doc_id         in number,
    p_temp_file_name in varchar2
  );

  procedure stream_pdf (
    p_doc_id in number
  );

  procedure delete_doc (
    p_doc_id in number
  );

  procedure write_docs_json;

  procedure write_search_json (
    p_doc_id   in number,
    p_query    in varchar2,
    p_max_rows in number default 50
  );

  procedure write_pages_json (
    p_doc_id    in number,
    p_filter    in varchar2 default 'ALL',
    p_page_from in number default 1,
    p_page_to   in number default 100
  );

end xxpdf_poc_pkg;
/
