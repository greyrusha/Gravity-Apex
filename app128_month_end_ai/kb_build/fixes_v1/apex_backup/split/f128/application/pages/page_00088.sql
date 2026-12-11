prompt --application/pages/page_00088
begin
--   Manifest
--     PAGE: 00088
--   Manifest End
wwv_flow_imp.component_begin (
 p_version_yyyy_mm_dd=>'2026.04.07'
,p_release=>'26.2.0'
,p_default_workspace_id=>100789
,p_default_application_id=>128
,p_default_id_offset=>9401733729708713
,p_default_owner=>'GL_ACCOUNTS'
);
wwv_flow_imp_page.create_page(
 p_id=>88
,p_name=>'PDF Page Extraction POC'
,p_alias=>'PDF-PAGE-EXTRACTION-POC'
,p_step_title=>'PDF Page Extraction POC'
,p_warn_on_unsaved_changes=>'N'
,p_autocomplete_on_off=>'OFF'
,p_javascript_code=>wwv_flow_string.join(wwv_flow_t_varchar2(
'(function (apex, $) {',
'  "use strict";',
'',
'  var pdfjsLib = null;',
'  var workerSrcUrl = "";',
'  var activeBusy = false;',
'  var docsCache = [];',
'  var selectedInspectorDocId = "";',
'  var inspectorPageFrom = 1;',
'  var inspectorPageSize = 100;',
'',
'  function byId(id) {',
'    return document.getElementById(id);',
'  }',
'',
'  function esc(val) {',
'    return apex.util.escapeHTML(val == null ? "" : String(val));',
'  }',
'',
'  function getAppFilesBase() {',
'    var root = byId("p88-root");',
'    var raw = (root && root.getAttribute("data-app-files")) || "";',
'    if (!raw) {',
'      return "";',
'    }',
'    return raw.charAt(raw.length - 1) === "/" ? raw : raw + "/";',
'  }',
'',
'  function fmtNum(val) {',
'    if (val == null || val === "") {',
'      return "0";',
'    }',
'    var n = Number(val);',
'    return Number.isFinite(n) ? n.toLocaleString() : String(val);',
'  }',
'',
'  function fmtBytes(bytes) {',
'    var n = Number(bytes || 0);',
'    if (!Number.isFinite(n) || n <= 0) {',
'      return "0 B";',
'    }',
'    if (n < 1024) {',
'      return n + " B";',
'    }',
'    if (n < 1048576) {',
'      return (n / 1024).toFixed(1) + " KB";',
'    }',
'    return (n / 1048576).toFixed(2) + " MB";',
'  }',
'',
'  function highlightSnippet(text, query) {',
'    var raw = text == null ? "" : String(text);',
'    var tokens = String(query || "")',
'      .trim()',
'      .split(/\s+/)',
'      .filter(Boolean)',
'      .slice(0, 6);',
'    if (!tokens.length || !raw) {',
'      return esc(raw);',
'    }',
'    var pattern = tokens',
'      .map(function (t) {',
'        return t.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");',
'      })',
'      .join("|");',
'    if (!pattern) {',
'      return esc(raw);',
'    }',
'    var re = new RegExp("(" + pattern + ")", "gi");',
'    var out = [];',
'    var last = 0;',
'    var match;',
'    while ((match = re.exec(raw)) !== null) {',
'      if (match.index > last) {',
'        out.push(esc(raw.slice(last, match.index)));',
'      }',
'      out.push("<mark class=\"p88-mark\">" + esc(match[0]) + "</mark>");',
'      last = re.lastIndex;',
'      if (match[0].length === 0) {',
'        re.lastIndex++;',
'      }',
'    }',
'    if (last < raw.length) {',
'      out.push(esc(raw.slice(last)));',
'    }',
'    return out.join("");',
'  }',
'',
'  function setStatus(msg, isError) {',
'    var el = byId("p88-extract-status");',
'    if (!el) {',
'      return;',
'    }',
'    el.textContent = msg || "";',
'    el.classList.toggle("p88-status-error", Boolean(isError));',
'    el.hidden = !msg;',
'  }',
'',
'  function setProgress(pct, label) {',
'    var wrap = byId("p88-progress-wrap");',
'    var bar = byId("p88-progress-bar");',
'    var txt = byId("p88-progress-text");',
'    if (!wrap || !bar || !txt) {',
'      return;',
'    }',
'    if (pct == null) {',
'      wrap.hidden = true;',
'      return;',
'    }',
'    var clamped = Math.max(0, Math.min(100, Math.round(pct)));',
'    wrap.hidden = false;',
'    bar.style.width = clamped + "%";',
'    txt.textContent = label || (clamped + "%");',
'  }',
'',
'  async function probeStaticJs(url) {',
'    var res = await fetch(url, { method: "HEAD", credentials: "same-origin" });',
'    if (res.status === 405) {',
'      res = await fetch(url, { method: "GET", credentials: "same-origin" });',
'    }',
'    if (!res.ok) {',
'      return false;',
'    }',
'    var ct = (res.headers.get("content-type") || "").toLowerCase();',
'    if (ct.indexOf("text/html") !== -1) {',
'      return false;',
'    }',
'    return true;',
'  }',
'',
'  async function initPdfJs() {',
'    var banner = byId("p88-runtime-banner");',
'    var btn = byId("p88-ingest-btn");',
'    var base = getAppFilesBase();',
'',
'    if (!base) {',
'      banner.className = "p88-banner p88-banner-warn";',
'      banner.innerHTML = "<strong>&amp;APP_FILES. is empty.</strong> Unable to resolve local Static Application Files path.";',
'      return;',
'    }',
'',
'    var modUrl = new URL(base + "pdfjs/pdf.min.js", document.baseURI).href;',
'    var wrkUrl = new URL(base + "pdfjs/pdf.worker.min.js", document.baseURI).href;',
'',
'    try {',
'      var checks = await Promise.all([probeStaticJs(modUrl), probeStaticJs(wrkUrl)]);',
'      if (!checks[0] || !checks[1]) {',
'        banner.className = "p88-banner p88-banner-warn";',
'        banner.innerHTML =',
'          "<strong>Local PDF.js static files not found in App 128 yet.</strong>" +',
'          "<div class=\"p88-banner-detail\">Upload these two files from <code>pdfjs-dist@4.10.38</code> under <em>Shared Components &rarr; Static Application Files</em> with <strong>Directory = <code>pdfjs</code></strong> (renamed <code>.mjs</code> &'
||'rarr; <code>.js</code>):<ul>" +',
'          "<li><code>pdf.min.js</code> (from <code>build/pdf.min.mjs</code>) &mdash; " + (checks[0] ? "Found" : "<strong>Missing</strong>") + "</li>" +',
'          "<li><code>pdf.worker.min.js</code> (from <code>build/pdf.worker.min.mjs</code>) &mdash; " + (checks[1] ? "Found" : "<strong>Missing</strong>") + "</li>" +',
'          "</ul>Zero public internet calls are made at runtime.</div>";',
'        if (btn) {',
'          btn.disabled = true;',
'        }',
'        return;',
'      }',
'',
'      var mod = await import(modUrl);',
'      if (!mod || !mod.getDocument || !mod.GlobalWorkerOptions) {',
'        throw new Error("Loaded module does not expose pdfjs-dist getDocument API.");',
'      }',
'      mod.GlobalWorkerOptions.workerSrc = wrkUrl;',
'      pdfjsLib = mod;',
'      workerSrcUrl = wrkUrl;',
'',
'      banner.className = "p88-banner p88-banner-ok";',
'      banner.innerHTML =',
'        "<strong>PDF.js Ready (Local APEX Static Files)</strong> &mdash; Version <code>" +',
'        esc(mod.version || "4.x") +',
'        "</code> loaded directly from AWS ORDS/APEX with zero external internet access.";',
'      if (btn) {',
'        btn.disabled = false;',
'      }',
'    } catch (err) {',
'      banner.className = "p88-banner p88-banner-warn";',
'      banner.innerHTML =',
'        "<strong>PDF.js initialization warning:</strong> " + esc(err && err.message ? err.message : String(err));',
'      if (btn) {',
'        btn.disabled = true;',
'      }',
'    }',
'  }',
'',
'  function getSelectedPdfFile() {',
'    var container = byId("P88_PDF_FILE");',
'    var input = null;',
'    if (container && container.tagName === "INPUT") {',
'      input = container;',
'    } else if (container && container.querySelector) {',
'      input = container.querySelector("input[type=\"file\"]");',
'    }',
'    if (!input) {',
'      input = document.querySelector("#P88_PDF_FILE input[type=\"file\"], input#P88_PDF_FILE");',
'    }',
'    return input && input.files && input.files.length ? input.files[0] : null;',
'  }',
'',
'  async function extractTextFromPage(pdfDoc, pageNum) {',
'    var page = await pdfDoc.getPage(pageNum);',
'    var textContent = await page.getTextContent();',
'    var parts = [];',
'    var line = "";',
'    var items = (textContent && textContent.items) || [];',
'    for (var i = 0; i < items.length; i++) {',
'      var item = items[i];',
'      if (!item || typeof item.str !== "string") {',
'        continue;',
'      }',
'      if (item.str.length > 0) {',
'        if (line.length > 0 && line.charAt(line.length - 1) !== " " && item.str.charAt(0) !== " ") {',
'          line += " ";',
'        }',
'        line += item.str;',
'      }',
'      if (item.hasEOL) {',
'        parts.push(line.replace(/\s+$/g, ""));',
'        line = "";',
'      }',
'    }',
'    if (line.trim().length > 0) {',
'      parts.push(line.replace(/\s+$/g, ""));',
'    }',
'    if (typeof page.cleanup === "function") {',
'      page.cleanup();',
'    }',
'    return parts.join("\n").trim();',
'  }',
'',
'  async function ingestSelectedPdf() {',
'    if (activeBusy) {',
'      return;',
'    }',
'    if (!pdfjsLib || !workerSrcUrl) {',
'      setStatus("Local PDF.js static files are not loaded yet. See instructions above.", true);',
'      return;',
'    }',
'    var file = getSelectedPdfFile();',
'    if (!file) {',
'      setStatus("Choose a PDF file first.", true);',
'      return;',
'    }',
'    if (!/\.pdf$/i.test(file.name) && file.type !== "application/pdf") {',
'      setStatus("Selected file does not appear to be a PDF (.pdf).", true);',
'      return;',
'    }',
'',
'    var btn = byId("p88-ingest-btn");',
'    var pdfDoc = null;',
'    var createdDocId = null;',
'    activeBusy = true;',
'    if (btn) {',
'      btn.disabled = true;',
'    }',
'    apex.message.clearErrors();',
'    setStatus("Opening PDF in browser memory...", false);',
'    setProgress(2, "Reading " + file.name + " (" + fmtBytes(file.size) + ")...");',
'',
'    try {',
'      var t0 = performance.now();',
'      var buffer = await file.arrayBuffer();',
'      pdfjsLib.GlobalWorkerOptions.workerSrc = workerSrcUrl;',
'      var loadingTask = pdfjsLib.getDocument({ data: new Uint8Array(buffer) });',
'      pdfDoc = await loadingTask.promise;',
'',
'      var totalPages = pdfDoc.numPages;',
'      var pages = new Array(totalPages);',
'      for (var p = 1; p <= totalPages; p++) {',
'        var txt = await extractTextFromPage(pdfDoc, p);',
'        pages[p - 1] = { page: p, text: txt };',
'        if (p === 1 || p === totalPages || p % 20 === 0) {',
'          var extractPct = 5 + (p / totalPages) * 55;',
'          setProgress(',
'            extractPct,',
'            "Extracting physical pages in browser: " + fmtNum(p) + " / " + fmtNum(totalPages)',
'          );',
'        }',
'      }',
'      var browserMs = Math.max(1, Math.round(performance.now() - t0));',
'',
'      setStatus(',
'        "Extracted " + fmtNum(totalPages) + " physical pages in " + fmtNum(browserMs) +',
'        " ms. Initializing Oracle staging record...",',
'        false',
'      );',
'      setProgress(62, "Initializing Oracle document record...");',
'',
'      var initResp = await apex.server.process("P88_INIT_DOC", {',
'        x01: file.name,',
'        x02: String(file.size),',
'        x03: String(totalPages),',
'        x04: String(browserMs)',
'      }, { dataType: "json" });',
'',
'      if (!initResp || initResp.ok !== true || !initResp.doc_id) {',
'        throw new Error((initResp && initResp.message) || "Failed to initialize document record.");',
'      }',
'      createdDocId = initResp.doc_id;',
'',
'      var MAX_BATCH_PAGES = 40;',
'      var MAX_BATCH_CHARS = 180000;',
'      var batch = [];',
'      var batchChars = 0;',
'      var savedPages = 0;',
'',
'      async function flushBatch() {',
'        if (!batch.length) {',
'          return;',
'        }',
'        var payload = JSON.stringify(batch);',
'        var countInBatch = batch.length;',
'        batch = [];',
'        batchChars = 0;',
'        var saveResp = await apex.server.process("P88_SAVE_PAGES", {',
'          x01: String(createdDocId),',
'          p_clob_01: payload',
'        }, { dataType: "json" });',
'        if (!saveResp || saveResp.ok !== true) {',
'          throw new Error((saveResp && saveResp.message) || "Failed while saving page batch.");',
'        }',
'        savedPages += countInBatch;',
'        var uploadPct = 62 + (savedPages / totalPages) * 33;',
'        setProgress(',
'          uploadPct,',
'          "Saved page batch to Oracle: " + fmtNum(savedPages) + " / " + fmtNum(totalPages)',
'        );',
'      }',
'',
'      for (var i = 0; i < pages.length; i++) {',
'        var item = pages[i];',
'        var approxLen = (item.text ? item.text.length : 0) + 24;',
'        if (batch.length >= MAX_BATCH_PAGES || (batchChars + approxLen > MAX_BATCH_CHARS && batch.length > 0)) {',
'          await flushBatch();',
'        }',
'        batch.push(item);',
'        batchChars += approxLen;',
'      }',
'      await flushBatch();',
'',
'      setProgress(97, "Uploading PDF BLOB and building page-bounded chunks in Oracle...");',
'      setStatus(',
'        "All " + fmtNum(totalPages) + " pages saved. Uploading PDF binary and chunking...",',
'        false',
'      );',
'',
'      if (pdfDoc && typeof pdfDoc.destroy === "function") {',
'        await pdfDoc.destroy();',
'        pdfDoc = null;',
'      }',
'',
'      apex.submit({ request: "SAVE_PDF_BLOB", showWait: true });',
'    } catch (err) {',
'      if (createdDocId) {',
'        try {',
'          await apex.server.process("P88_DELETE_DOC", { x01: String(createdDocId) }, { dataType: "json" });',
'        } catch (ignoreErr) {',
'          /* ignore cleanup error */',
'        }',
'      }',
'      setStatus(err && err.message ? err.message : String(err), true);',
'      setProgress(null);',
'      activeBusy = false;',
'      if (btn) {',
'        btn.disabled = false;',
'      }',
'    } finally {',
'      if (pdfDoc && typeof pdfDoc.destroy === "function") {',
'        try {',
'          await pdfDoc.destroy();',
'        } catch (ignoreDestroy) {',
'          /* ignore */',
'        }',
'      }',
'    }',
'  }',
'',
'  function populateDocSelectors() {',
'    var readyDocs = docsCache.filter(function (d) {',
'      return d.status === "READY";',
'    });',
'    var searchSel = byId("p88-search-doc");',
'    var inspSel = byId("p88-insp-doc");',
'',
'    if (searchSel) {',
'      var prevSearch = searchSel.value;',
'      searchSel.innerHTML = "<option value=\"\">All Ready PDFs (" + readyDocs.length + ")</option>" +',
'        readyDocs.map(function (d) {',
'          return "<option value=\"" + esc(d.doc_id) + "\">" + esc(d.file_name) +',
'            " (" + fmtNum(d.page_count) + " pp)</option>";',
'        }).join("");',
'      if (prevSearch && readyDocs.some(function (d) { return String(d.doc_id) === String(prevSearch); })) {',
'        searchSel.value = prevSearch;',
'      }',
'    }',
'',
'    if (inspSel) {',
'      inspSel.innerHTML = readyDocs.length',
'        ? readyDocs.map(function (d) {',
'            return "<option value=\"" + esc(d.doc_id) + "\">" + esc(d.file_name) +',
'              " (" + fmtNum(d.page_count) + " pp)</option>";',
'          }).join("")',
'        : "<option value=\"\">No READY PDFs yet</option>";',
'',
'      if (selectedInspectorDocId && readyDocs.some(function (d) { return String(d.doc_id) === String(selectedInspectorDocId); })) {',
'        inspSel.value = selectedInspectorDocId;',
'      } else if (readyDocs.length) {',
'        selectedInspectorDocId = String(readyDocs[0].doc_id);',
'        inspSel.value = selectedInspectorDocId;',
'      } else {',
'        selectedInspectorDocId = "";',
'      }',
'    }',
'  }',
'',
'  function renderDocsTable(docs) {',
'    var box = byId("p88-docs-table");',
'    if (!box) {',
'      return;',
'    }',
'    if (!docs || !docs.length) {',
'      box.innerHTML = "<p class=\"p88-muted\">No PDFs uploaded in this POC yet. Select a PDF above and click <strong>Extract Pages &amp; Ingest PDF</strong>.</p>";',
'      return;',
'    }',
'    var rowsHtml = docs.map(function (d) {',
'      var pagesPerSec = (d.browser_extract_ms && d.browser_extract_ms > 0)',
'        ? ((d.page_count * 1000) / d.browser_extract_ms).toFixed(1) + " pp/s"',
unistr('        : "\2014";'),
'      var badgeCls = d.status === "READY" ? "p88-badge-ok" : "p88-badge-warn";',
'      var actions =',
'        "<button type=\"button\" class=\"t-Button t-Button--small\" data-p88-inspect=\"" + esc(d.doc_id) + "\">Inspect</button> " +',
'        (d.status === "READY"',
'          ? "<a class=\"t-Button t-Button--small\" target=\"_blank\" rel=\"noopener\" href=\"" + esc(d.open_url) + "\">Open PDF &#8599;</a> "',
'          : "") +',
'        "<button type=\"button\" class=\"t-Button t-Button--small t-Button--danger\" data-p88-delete=\"" + esc(d.doc_id) + "\">Delete</button>";',
'      return "<tr>" +',
'        "<td><strong>" + esc(d.file_name) + "</strong><div class=\"p88-sub\">" + fmtBytes(d.file_size_bytes) + " &middot; " + esc(d.created_on) + "</div></td>" +',
'        "<td><span class=\"p88-badge " + badgeCls + "\">" + esc(d.status) + "</span></td>" +',
'        "<td class=\"p88-num\">" + fmtNum(d.page_count) + "</td>" +',
'        "<td class=\"p88-num\">" + fmtNum(d.blank_page_count) + "</td>" +',
'        "<td class=\"p88-num\">" + fmtNum(d.low_text_page_count) + "</td>" +',
'        "<td class=\"p88-num\">" + fmtNum(d.chunk_count) + "</td>" +',
'        "<td class=\"p88-num\">" + fmtNum(d.browser_extract_ms) + " ms<div class=\"p88-sub\">" + esc(pagesPerSec) + "</div></td>" +',
'        "<td class=\"p88-num\">" + fmtNum(d.db_chunk_ms) + " ms</td>" +',
'        "<td class=\"p88-actions\">" + actions + "</td>" +',
'        "</tr>";',
'    }).join("");',
'',
'    box.innerHTML =',
'      "<div class=\"p88-table-scroll\"><table class=\"t-Report-report p88-table\">" +',
'      "<thead><tr>" +',
'      "<th>PDF Document</th><th>Status</th><th class=\"p88-num\">Pages</th>" +',
'      "<th class=\"p88-num\">Blank</th><th class=\"p88-num\">Low-Text (&le;40)</th>" +',
'      "<th class=\"p88-num\">Chunks</th><th class=\"p88-num\">Browser Extract</th>" +',
'      "<th class=\"p88-num\">DB Chunk</th><th>Actions</th>" +',
'      "</tr></thead><tbody>" + rowsHtml + "</tbody></table></div>";',
'  }',
'',
'  async function refreshDocs(loadInspectorAfter) {',
'    var resp = await apex.server.process("P88_LIST_DOCS", {}, { dataType: "json" });',
'    if (!resp || resp.ok !== true) {',
'      throw new Error((resp && resp.message) || "Failed to load documents.");',
'    }',
'    docsCache = resp.docs || [];',
'    renderDocsTable(docsCache);',
'    populateDocSelectors();',
'    if (loadInspectorAfter) {',
'      await Promise.all([runSearch(), loadPages(1)]);',
'    }',
'  }',
'',
'  async function runSearch() {',
'    var box = byId("p88-search-results");',
'    var meta = byId("p88-search-meta");',
'    var docEl = byId("p88-search-doc");',
'    var qEl = byId("p88-search-query");',
'    if (!box || !meta) {',
'      return;',
'    }',
'    var q = qEl ? qEl.value : "";',
'    var docId = docEl ? docEl.value : "";',
'    meta.textContent = "Searching...";',
'',
'    var resp = await apex.server.process("P88_SEARCH_CHUNKS", {',
'      x01: docId,',
'      x02: q,',
'      x03: "50"',
'    }, { dataType: "json" });',
'',
'    if (!resp || resp.ok !== true) {',
'      meta.textContent = (resp && resp.message) || "Search failed.";',
'      box.innerHTML = "";',
'      return;',
'    }',
'',
'    var rows = resp.rows || [];',
'    var total = Number(resp.total || 0);',
'    meta.textContent = total',
'      ? ("Showing " + rows.length + " of " + fmtNum(total) + " matching page-bounded chunks.")',
'      : "No matching chunks found.";',
'',
'    if (!rows.length) {',
'      box.innerHTML = "<p class=\"p88-muted\">No chunks matched your query.</p>";',
'      return;',
'    }',
'',
'    box.innerHTML = rows.map(function (r) {',
'      return "<div class=\"p88-result-card\">" +',
'        "<div class=\"p88-result-head\">" +',
'        "<span class=\"p88-badge p88-badge-page\">Physical Page " + fmtNum(r.page_num) + " / " + fmtNum(r.page_count) + "</span>" +',
'        "<span class=\"p88-result-doc\">" + esc(r.file_name) + " &middot; Chunk #" + esc(r.chunk_seq) + " (" + fmtNum(r.char_count) + " chars)</span>" +',
'        "<a class=\"t-Button t-Button--small t-Button--hot\" target=\"_blank\" rel=\"noopener\" href=\"" + esc(r.open_page_url) + "\">Open PDF at Page " + fmtNum(r.page_num) + " &#8599;</a>" +',
'        "</div>" +',
'        "<div class=\"p88-result-snippet\">" + highlightSnippet(r.snippet, q) + "</div>" +',
'        "</div>";',
'    }).join("");',
'  }',
'',
'  async function loadPages(startPage) {',
'    var box = byId("p88-pages-table");',
'    var meta = byId("p88-pages-meta");',
'    var docEl = byId("p88-insp-doc");',
'    var fltEl = byId("p88-insp-filter");',
'    var prevBtn = byId("p88-pages-prev");',
'    var nextBtn = byId("p88-pages-next");',
'    if (!box || !meta) {',
'      return;',
'    }',
'',
'    var docId = (docEl && docEl.value) || selectedInspectorDocId;',
'    if (!docId) {',
'      meta.textContent = "No READY document selected.";',
'      box.innerHTML = "";',
'      if (prevBtn) prevBtn.disabled = true;',
'      if (nextBtn) nextBtn.disabled = true;',
'      return;',
'    }',
'',
'    inspectorPageFrom = Math.max(1, Number(startPage || inspectorPageFrom || 1));',
'    var filter = (fltEl && fltEl.value) || "ALL";',
'    var pageTo = inspectorPageFrom + inspectorPageSize - 1;',
'    meta.textContent = "Loading pages...";',
'',
'    var resp = await apex.server.process("P88_LIST_PAGES", {',
'      x01: String(docId),',
'      x02: filter,',
'      x03: String(inspectorPageFrom),',
'      x04: String(pageTo)',
'    }, { dataType: "json" });',
'',
'    if (!resp || resp.ok !== true) {',
'      meta.textContent = (resp && resp.message) || "Unable to load pages.";',
'      box.innerHTML = "";',
'      return;',
'    }',
'',
'    var rows = resp.rows || [];',
'    var total = Number(resp.total || 0);',
'    meta.textContent = rows.length',
'      ? ("Showing " + rows.length + " matching page(s) (Filter: " + filter + ", Total matching in doc: " + fmtNum(total) + ").")',
'      : ("No pages matched filter " + filter + " from page " + inspectorPageFrom + " (Total matching in doc: " + fmtNum(total) + ").");',
'',
'    if (prevBtn) {',
'      prevBtn.disabled = inspectorPageFrom <= 1;',
'    }',
'    if (nextBtn) {',
'      nextBtn.disabled = (filter !== "ALL") || !rows.length || (rows[rows.length - 1].page_num >= total);',
'    }',
'',
'    if (!rows.length) {',
'      box.innerHTML = "<p class=\"p88-muted\">No pages match this filter/range.</p>";',
'      return;',
'    }',
'',
'    var html = rows.map(function (r) {',
'      var covBadge = r.is_blank === "Y"',
'        ? "<span class=\"p88-badge p88-badge-warn\">BLANK</span>"',
'        : (r.is_low_text === "Y"',
'          ? "<span class=\"p88-badge p88-badge-warn\">LOW TEXT (&le;40)</span>"',
'          : "<span class=\"p88-badge p88-badge-ok\">OK</span>");',
'      return "<tr>" +',
'        "<td class=\"p88-num\"><strong>" + fmtNum(r.page_num) + "</strong></td>" +',
'        "<td>" + covBadge + "</td>" +',
'        "<td class=\"p88-num\">" + fmtNum(r.char_count) + "</td>" +',
'        "<td class=\"p88-num\">" + fmtNum(r.chunk_count) + "</td>" +',
'        "<td class=\"p88-preview\">" + esc(r.preview) + "</td>" +',
'        "<td class=\"p88-actions\"><a class=\"t-Button t-Button--small\" target=\"_blank\" rel=\"noopener\" href=\"" + esc(r.open_page_url) + "\">Open Page " + fmtNum(r.page_num) + " &#8599;</a></td>" +',
'        "</tr>";',
'    }).join("");',
'',
'    box.innerHTML =',
'      "<div class=\"p88-table-scroll\"><table class=\"t-Report-report p88-table\">" +',
'      "<thead><tr>" +',
'      "<th class=\"p88-num\">Page #</th><th>Coverage</th><th class=\"p88-num\">Chars</th>" +',
'      "<th class=\"p88-num\">Chunks</th><th>Extracted Text Preview</th><th>PDF Link</th>" +',
'      "</tr></thead><tbody>" + html + "</tbody></table></div>";',
'  }',
'',
'  $(function () {',
'    initPdfJs();',
'    refreshDocs(true).catch(function (err) {',
'      setStatus(err && err.message ? err.message : String(err), true);',
'    });',
'',
'    $(document).off("click.p88Ingest", "#p88-ingest-btn").on("click.p88Ingest", "#p88-ingest-btn", function () {',
'      ingestSelectedPdf();',
'    });',
'',
'    $(document).off("click.p88Search", "#p88-search-btn").on("click.p88Search", "#p88-search-btn", function () {',
'      runSearch();',
'    });',
'',
'    $(document).off("keydown.p88SearchKey", "#p88-search-query").on("keydown.p88SearchKey", "#p88-search-query", function (ev) {',
'      if (ev.key === "Enter") {',
'        ev.preventDefault();',
'        runSearch();',
'      }',
'    });',
'',
'    $(document).off("change.p88SearchDoc", "#p88-search-doc").on("change.p88SearchDoc", "#p88-search-doc", function () {',
'      runSearch();',
'    });',
'',
'    $(document).off("change.p88InspDoc", "#p88-insp-doc, #p88-insp-filter").on("change.p88InspDoc", "#p88-insp-doc, #p88-insp-filter", function () {',
'      selectedInspectorDocId = byId("p88-insp-doc") ? byId("p88-insp-doc").value : "";',
'      loadPages(1);',
'    });',
'',
'    $(document).off("click.p88Prev", "#p88-pages-prev").on("click.p88Prev", "#p88-pages-prev", function () {',
'      loadPages(Math.max(1, inspectorPageFrom - inspectorPageSize));',
'    });',
'',
'    $(document).off("click.p88Next", "#p88-pages-next").on("click.p88Next", "#p88-pages-next", function () {',
'      loadPages(inspectorPageFrom + inspectorPageSize);',
'    });',
'',
'    $(document).off("click.p88InspectBtn", "[data-p88-inspect]").on("click.p88InspectBtn", "[data-p88-inspect]", function () {',
'      var docId = this.getAttribute("data-p88-inspect");',
'      selectedInspectorDocId = docId;',
'      if (byId("p88-insp-doc")) byId("p88-insp-doc").value = docId;',
'      if (byId("p88-search-doc")) byId("p88-search-doc").value = docId;',
'      Promise.all([runSearch(), loadPages(1)]);',
'    });',
'',
'    $(document).off("click.p88DelBtn", "[data-p88-delete]").on("click.p88DelBtn", "[data-p88-delete]", function () {',
'      var docId = this.getAttribute("data-p88-delete");',
'      apex.message.confirm("Delete this POC PDF and all extracted pages/chunks?", function (ok) {',
'        if (!ok) return;',
'        apex.server.process("P88_DELETE_DOC", { x01: String(docId) }, { dataType: "json" })',
'          .done(function (resp) {',
'            if (!resp || resp.ok !== true) {',
'              setStatus((resp && resp.message) || "Delete failed.", true);',
'              return;',
'            }',
'            if (String(selectedInspectorDocId) === String(docId)) {',
'              selectedInspectorDocId = "";',
'            }',
'            refreshDocs(true);',
'          })',
'          .fail(function (jq, status, err) {',
'            setStatus(err || status || "Delete failed.", true);',
'          });',
'      });',
'    });',
'  });',
'})(apex, apex.jQuery);'))
,p_inline_css=>wwv_flow_string.join(wwv_flow_t_varchar2(
'.p88-banner{padding:.75rem 1rem;border-radius:4px;margin:.75rem 0;border:1px solid #d1d5db;font-size:.9rem;line-height:1.45;}',
'.p88-banner-ok{background:#ecfdf5;border-color:#10b981;color:#065f46;}',
'.p88-banner-warn{background:#fffbeb;border-color:#f59e0b;color:#78350f;}',
'.p88-banner-detail{margin-top:.45rem;}',
'.p88-banner-detail ul{margin:.35rem 0 0 1.25rem;padding:0;}',
'.p88-toolbar{display:flex;flex-wrap:wrap;gap:.6rem;align-items:center;margin:.6rem 0;}',
'.p88-status{padding:.55rem .8rem;border-radius:4px;background:#f3f4f6;color:#1f2937;margin:.5rem 0;font-size:.9rem;}',
'.p88-status-error{background:#fef2f2;color:#991b1b;border:1px solid #ef4444;}',
'.p88-progress-wrap{margin:.6rem 0;}',
'.p88-progress-track{width:100%;height:12px;background:#e5e7eb;border-radius:999px;overflow:hidden;}',
'.p88-progress-bar{height:100%;background:#2563eb;transition:width .15s ease;}',
'.p88-progress-text{margin-top:.3rem;font-size:.85rem;color:#4b5563;}',
'.p88-table-scroll{overflow-x:auto;}',
'.p88-table{width:100%;}',
'.p88-table th,.p88-table td{vertical-align:top;}',
'.p88-num{text-align:right;white-space:nowrap;font-variant-numeric:tabular-nums;}',
'.p88-sub{font-size:.8rem;color:#6b7280;margin-top:.15rem;}',
'.p88-muted{color:#6b7280;margin:.5rem 0;}',
'.p88-actions{white-space:nowrap;}',
'.p88-badge{display:inline-block;padding:.15rem .5rem;border-radius:999px;font-size:.75rem;font-weight:600;white-space:nowrap;}',
'.p88-badge-ok{background:#dcfce7;color:#166534;}',
'.p88-badge-warn{background:#fef3c7;color:#92400e;}',
'.p88-badge-page{background:#dbeafe;color:#1e40af;}',
'.p88-control{padding:.42rem .65rem;border:1px solid #cbd5e1;border-radius:4px;min-height:2.15rem;}',
'.p88-control-grow{flex:1 1 18rem;min-width:14rem;}',
'.p88-result-card{border:1px solid #e5e7eb;border-radius:6px;padding:.75rem 1rem;margin:.6rem 0;background:#fff;}',
'.p88-result-head{display:flex;flex-wrap:wrap;gap:.6rem;align-items:center;justify-content:space-between;margin-bottom:.45rem;}',
'.p88-result-doc{flex:1 1 auto;font-size:.85rem;color:#4b5563;}',
'.p88-result-snippet{font-size:.9rem;line-height:1.5;color:#111827;white-space:pre-wrap;word-break:break-word;}',
'.p88-preview{max-width:44rem;font-size:.85rem;line-height:1.45;white-space:pre-wrap;word-break:break-word;}',
'.p88-mark{background:#fef08a;padding:0 .15rem;border-radius:2px;}'))
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_protection_level=>'C'
,p_page_component_map=>'16'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(12103621071897010)
,p_plug_name=>'2. Ingested PDFs'
,p_static_id=>'pdf-poc-docs'
,p_title=>'2. Ingested PDFs'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>20
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>'<div id="p88-docs-table"><p class="p88-muted">Loading ingested PDFs...</p></div>'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(12103861138897011)
,p_plug_name=>'4. Physical Page Inspector'
,p_static_id=>'pdf-poc-pages'
,p_title=>'4. Physical Page Inspector'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>40
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="p88-toolbar">',
'  <select id="p88-insp-doc" class="p88-control" aria-label="Document to inspect"></select>',
'  <select id="p88-insp-filter" class="p88-control" aria-label="Page coverage filter">',
'    <option value="ALL">All Physical Pages (100 per page)</option>',
'    <option value="BLANK">Blank Pages Only (0 chars)</option>',
'    <option value="LOW_TEXT">Low-Text Pages (&le; 40 chars)</option>',
'  </select>',
'  <button type="button" id="p88-pages-prev" class="t-Button t-Button--small">Previous 100</button>',
'  <button type="button" id="p88-pages-next" class="t-Button t-Button--small">Next 100</button>',
'</div>',
'<div id="p88-pages-meta" class="p88-sub"></div>',
'<div id="p88-pages-table"></div>'))
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(12103787370897011)
,p_plug_name=>'3. Search Passages and Verify #page=N Citations'
,p_static_id=>'pdf-poc-search'
,p_title=>'3. Search Passages and Verify #page=N Citations'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>30
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="p88-toolbar">',
'  <select id="p88-search-doc" class="p88-control" aria-label="Document filter"></select>',
'  <input type="text" id="p88-search-query" class="p88-control p88-control-grow" placeholder="Search phrase or keywords (leave blank to browse sample chunks)..." aria-label="Search query">',
'  <button type="button" id="p88-search-btn" class="t-Button t-Button--hot">Search Chunks</button>',
'</div>',
'<div id="p88-search-meta" class="p88-sub"></div>',
'<div id="p88-search-results"></div>'))
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(12103578759896932)
,p_plug_name=>'1. Upload and Browser-Side Extraction (Local PDF.js)'
,p_static_id=>'pdf-poc-upload'
,p_title=>'1. Upload and Browser-Side Extraction (Local PDF.js)'
,p_region_template_options=>'#DEFAULT#'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div id="p88-root" data-app-files="&APP_FILES.">',
'  <div id="p88-runtime-banner" class="p88-banner">Checking local <code>PDF.js</code> static files in App 128...</div>',
'  <div class="p88-toolbar">',
'    <button type="button" id="p88-ingest-btn" class="t-Button t-Button--hot">Extract Pages &amp; Ingest PDF</button>',
'    <span class="p88-sub">Extracts every physical page (1..N, including blank pages) inside your browser using local <code>PDF.js</code>, then stores the PDF BLOB and page-bounded chunks in Oracle 26ai.</span>',
'  </div>',
'  <div id="p88-extract-status" class="p88-status" hidden></div>',
'  <div id="p88-progress-wrap" class="p88-progress-wrap" hidden>',
'    <div class="p88-progress-track"><div id="p88-progress-bar" class="p88-progress-bar" style="width:0%"></div></div>',
'    <div id="p88-progress-text" class="p88-progress-text"></div>',
'  </div>',
'</div>'))
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(12103933697897011)
,p_name=>'P88_ACTIVE_DOC_ID'
,p_item_sequence=>100
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_display_when_type=>'NEVER'
,p_protection_level=>'I'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(12104004517897020)
,p_name=>'P88_PDF_FILE'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(12103578759896932)
,p_prompt=>'Select PDF File'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_FILE'
,p_colspan=>6
,p_field_template=>3034989309240569219
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'allow_copy_paste', 'N',
  'allow_multiple_files', 'N',
  'display_as', 'NATIVE',
  'file_types', '.pdf,application/pdf',
  'purge_file_at', 'REQUEST',
  'storage_type', 'APEX_APPLICATION_TEMP_FILES')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(12104111442897021)
,p_name=>'P88_VIEW_DOC_ID'
,p_item_sequence=>110
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_protection_level=>'S'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(12104968931897027)
,p_process_sequence=>60
,p_process_point=>'ON_DEMAND'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'P88_DELETE_DOC'
,p_static_id=>'p88-delete-doc'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'begin',
'  xxpdf_poc_pkg.delete_doc(',
'    p_doc_id => to_number(apex_application.g_x01 default null on conversion error)',
'  );',
'  apex_json.open_object;',
'  apex_json.write(''ok'', true);',
'  apex_json.close_object;',
'exception',
'  when others then',
'    apex_json.open_object;',
'    apex_json.write(''ok'', false);',
'    apex_json.write(',
'      ''message'',',
'      case',
'        when sqlcode between -20999 and -20000 then substr(sqlerrm, 12)',
'        else ''Unable to delete document.''',
'      end',
'    );',
'    apex_json.close_object;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>88000202611230008
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(12104358924897026)
,p_process_sequence=>10
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'P88_FINALIZE_DOC'
,p_static_id=>'p88-finalize-doc'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_doc_id number := to_number(:P88_ACTIVE_DOC_ID default null on conversion error);',
'begin',
'  xxpdf_poc_pkg.finalize_doc(',
'    p_doc_id         => l_doc_id,',
'    p_temp_file_name => :P88_PDF_FILE',
'  );',
'  apex_util.set_session_state(''P88_ACTIVE_DOC_ID'', null, p_commit => false);',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when=>'SAVE_PDF_BLOB'
,p_process_when_type=>'REQUEST_EQUALS_CONDITION'
,p_process_success_message=>'PDF uploaded and chunked within physical page boundaries.'
,p_internal_uid=>88000202611230002
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(12104427990897027)
,p_process_sequence=>10
,p_process_point=>'ON_DEMAND'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'P88_INIT_DOC'
,p_static_id=>'p88-init-doc'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_doc_id number;',
'begin',
'  l_doc_id := xxpdf_poc_pkg.init_doc(',
'    p_file_name          => apex_application.g_x01,',
'    p_file_size_bytes    => to_number(apex_application.g_x02 default null on conversion error),',
'    p_page_count         => to_number(apex_application.g_x03 default null on conversion error),',
'    p_browser_extract_ms => to_number(apex_application.g_x04 default null on conversion error)',
'  );',
'  apex_util.set_session_state(''P88_ACTIVE_DOC_ID'', to_char(l_doc_id), p_commit => false);',
'  apex_json.open_object;',
'  apex_json.write(''ok'', true);',
'  apex_json.write(''doc_id'', l_doc_id);',
'  apex_json.close_object;',
'exception',
'  when others then',
'    apex_json.open_object;',
'    apex_json.write(''ok'', false);',
'    apex_json.write(',
'      ''message'',',
'      case',
'        when sqlcode between -20999 and -20000 then substr(sqlerrm, 12)',
'        else ''Unable to initialize PDF staging record.''',
'      end',
'    );',
'    apex_json.close_object;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>88000202611230003
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(12104670742897027)
,p_process_sequence=>30
,p_process_point=>'ON_DEMAND'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'P88_LIST_DOCS'
,p_static_id=>'p88-list-docs'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'begin',
'  xxpdf_poc_pkg.write_docs_json;',
'exception',
'  when others then',
'    apex_json.open_object;',
'    apex_json.write(''ok'', false);',
'    apex_json.write(',
'      ''message'',',
'      case',
'        when sqlcode between -20999 and -20000 then substr(sqlerrm, 12)',
'        else ''Unable to load POC documents.''',
'      end',
'    );',
'    apex_json.close_object;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>88000202611230005
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(12104815119897027)
,p_process_sequence=>50
,p_process_point=>'ON_DEMAND'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'P88_LIST_PAGES'
,p_static_id=>'p88-list-pages'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'begin',
'  xxpdf_poc_pkg.write_pages_json(',
'    p_doc_id    => to_number(apex_application.g_x01 default null on conversion error),',
'    p_filter    => apex_application.g_x02,',
'    p_page_from => to_number(apex_application.g_x03 default null on conversion error),',
'    p_page_to   => to_number(apex_application.g_x04 default null on conversion error)',
'  );',
'exception',
'  when others then',
'    apex_json.open_object;',
'    apex_json.write(''ok'', false);',
'    apex_json.write(',
'      ''message'',',
'      case',
'        when sqlcode between -20999 and -20000 then substr(sqlerrm, 12)',
'        else ''Unable to load physical page inspection data.''',
'      end',
'    );',
'    apex_json.close_object;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>88000202611230007
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(12104527772897027)
,p_process_sequence=>20
,p_process_point=>'ON_DEMAND'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'P88_SAVE_PAGES'
,p_static_id=>'p88-save-pages'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_req_doc_id  number := to_number(apex_application.g_x01 default null on conversion error);',
'  l_sess_doc_id number := to_number(:P88_ACTIVE_DOC_ID default null on conversion error);',
'  l_saved       number := 0;',
'begin',
'  if l_req_doc_id is null or l_sess_doc_id is null or l_req_doc_id <> l_sess_doc_id then',
'    raise_application_error(-20883, ''Document staging session mismatch. Please restart extraction.'');',
'  end if;',
'  xxpdf_poc_pkg.save_pages_batch(',
'    p_doc_id      => l_sess_doc_id,',
'    p_pages_json  => apex_application.g_clob_01,',
'    p_saved_count => l_saved',
'  );',
'  apex_json.open_object;',
'  apex_json.write(''ok'', true);',
'  apex_json.write(''saved'', l_saved);',
'  apex_json.close_object;',
'exception',
'  when others then',
'    apex_json.open_object;',
'    apex_json.write(''ok'', false);',
'    apex_json.write(',
'      ''message'',',
'      case',
'        when sqlcode between -20999 and -20000 then substr(sqlerrm, 12)',
'        else ''Unable to save extracted PDF page batch.''',
'      end',
'    );',
'    apex_json.close_object;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>88000202611230004
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(12104779293897027)
,p_process_sequence=>40
,p_process_point=>'ON_DEMAND'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'P88_SEARCH_CHUNKS'
,p_static_id=>'p88-search-chunks'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'begin',
'  xxpdf_poc_pkg.write_search_json(',
'    p_doc_id   => to_number(apex_application.g_x01 default null on conversion error),',
'    p_query    => apex_application.g_x02,',
'    p_max_rows => to_number(apex_application.g_x03 default null on conversion error)',
'  );',
'exception',
'  when others then',
'    apex_json.open_object;',
'    apex_json.write(''ok'', false);',
'    apex_json.write(',
'      ''message'',',
'      case',
'        when sqlcode between -20999 and -20000 then substr(sqlerrm, 12)',
'        else ''Unable to search PDF chunks.''',
'      end',
'    );',
'    apex_json.close_object;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>88000202611230006
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(12104205015897021)
,p_process_sequence=>5
,p_process_point=>'BEFORE_HEADER'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'P88_STREAM_PDF'
,p_static_id=>'p88-stream-pdf'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'begin',
'  xxpdf_poc_pkg.stream_pdf(',
'    p_doc_id => to_number(:P88_VIEW_DOC_ID default null on conversion error)',
'  );',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_process_when=>'STREAM_PDF'
,p_process_when_type=>'REQUEST_EQUALS_CONDITION'
,p_internal_uid=>88000202611230001
);
wwv_flow_imp.component_end;
end;
/
