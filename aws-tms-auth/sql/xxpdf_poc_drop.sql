-- Browser PDF.js Page-Aware Extraction POC - Clean Rollback Script
-- Removes all XXPDF_POC_* objects from GL_ACCOUNTS.

drop package xxpdf_poc_pkg;
drop table xxpdf_poc_chunks purge;
drop table xxpdf_poc_pages purge;
drop table xxpdf_poc_docs purge;
