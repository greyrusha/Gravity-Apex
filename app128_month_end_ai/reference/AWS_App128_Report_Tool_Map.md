# App 128 — Canonical Report / Tool Map

Canonical app-128 evidence sources for the combined knowledge corpus. Coverage status describes verification against Excel, not simply existence of a page.

| Tool | Page / region | Parameters | Scope | Coverage | Freshness | Source |
|---|---|---|---|---|---|---|
| `get_gl_readiness` | 10 — GL Readiness | period_name, db_link | Ledger + period | SUPPORTED | refresh_timestamp returned by tool | `TABLE(xxme_gl_summary_pkg.get_summary(:P10_PERIOD_NAME, :P10_DB_LINK))` |
| `get_gl_unposted_journals` | 11 — Unposted Journals | period_name, db_link | Ledger + period | SUPPORTED | refresh_timestamp returned by tool | `TABLE(xxme_gl_unposted_pkg.get_journals(...))` |
| `get_ap_accounting_exceptions` | 20 — Payables Exceptions | period_name, db_link, run_period, has_cache | OU/ledger + period | PARTIAL_VERIFY | d003 / refresh timestamp and cache status | `APEX collection P20_AP_EXC populated by xxme_exc_cache_pkg` |
| `get_current_ap_holds` | 21 — AP Active Holds | db_link | Current-state operating-unit holds | SUPPORTED | refresh_timestamp returned by tool | `TABLE(xxme_ap_holds_pkg.get_holds(:P21_DB_LINK))` |
| `get_ap_trial_balance` | 22 — AP Trial Balance | as_of_date, ledger_id, company_segment, db_link | Ledger + company + as-of date | SUPPORTED | snapshot loaded_on / loaded_by / as_of_date | `xx_ap_trial_balance_snap; loaded by xx_ap_trial_balance_pkg.populate_snapshot` |
| `get_ap_aging_summary` | 23 — Supplier Aging Summary / Invoice Aging Detail | ledger_id, as_of_date, company_segment, db_link, aging_as_of_date, selected_vendor_id | AP snapshot + supplier | SUPPORTED | selected AP snapshot | `xx_ap_trial_balance_pkg.get_ap_aging_by_supplier / get_ap_aging_by_year` |
| `get_ap_gl_reconciliation` | 24 — GL AP Reconciliation Report / Reconciliation Invoice Detail | ledger_id, snapshot_date, company_segment, db_link, gl_as_of_date | AP snapshot to GL period + company | SUPPORTED | AP snapshot and GL as-of period | `xx_ap_trial_balance_pkg.get_ap_gl_reconciliation` |
| `get_ar_accounting_exceptions` | 30 — Receivables Exceptions | period_name, db_link, run_period, has_cache | OU/ledger + period | PARTIAL_VERIFY | d003 / refresh timestamp and cache status | `APEX collection P30_AR_EXC populated by xxme_exc_cache_pkg` |
| `get_current_ar_unapplied` | 31 — AR Unapplied Receipts | db_link | Current-state receipts | SUPPORTED | refresh_timestamp returned by tool | `TABLE(xxme_ar_unapplied_pkg.get_receipts(:P31_DB_LINK))` |
| `get_ar_open_balance` | 32 — AR Open Balance | db_link, ledger_id, company_segment, period_name, aging_bucket_id | AR snapshot + customer/control account | SUPPORTED | snapshot as_of_date / loaded metadata | `xxme_ar_recon_v2_snap; loaded by xxme_ar_recon_v2_pkg.populate_snapshot` |
| `get_ar_aging_summary` | 33 — Customer Aging Summary / Customer Aging Detail | db_link, ledger_id, company_segment, period_name, aging_bucket_id, customer_id, bucket_sequence | AR snapshot + customer + bucket | SUPPORTED | selected AR snapshot | `xxme_ar_recon_v2_pkg.get_aging_by_customer / get_aging_detail` |
| `get_ar_gl_reconciliation` | 34 — GL AR Reconciliation Report / Receivable Account Detail | db_link, ledger_id, company_segment, period_name, aging_bucket_id | AR snapshot to GL + company + aging bucket | SUPPORTED | selected AR snapshot and GL period | `xxme_ar_recon_v2_pkg.get_gl_reconciliation` |
| `get_sla_accounting_exceptions` | 41 — Subledger Accounting | period_name, db_link, run_period, run_sla | Ledger + subledger + period | SUPPORTED | run period/SLA and cache timestamp | `xxme_exc_cache_pkg_v2.refresh_cm_sla_summary and APEX collection` |
| `get_sla_accounting_errors` | 42 — SLA Accounting Errors | period_name, application_id, ledger_id, org_id, entity_code, exception_type, db_link, force_refresh | SLA source transaction/accounting error | SUPPORTED | cache timestamp | `xxme_exc_cache_pkg_v2.load_sla_errors` |
| `get_period_close_status` | 60 — Period Status Matrix / Inventory Organization Details | month_offset, db_link, ledger_id | Ledger + period + inventory organization | SUPPORTED | period status query time / period dates | `xxme_period_status_pkg.get_period_matrix / get_inv_org_details` |
| `get_inventory_pending_transactions` | 61 — Pending Transactions by Inventory Organization | period_name, db_link, resolution | Inventory organization + period | SUPPORTED | analysis/snapshot timestamp | `xxme_inv_pending_ui_pkg_v2.summary_sql` |
| `get_inventory_pending_details` | 62 — Required Pending Transaction Details | snapshot_id, period_name, org_id, org_name, month_offset, ledger_id | Selected inventory organization + period | SUPPORTED | captured snapshot | `APEX collection populated by xxme_inv_pending_ui_pkg_v2.capture_p62_snapshot` |
| `get_inventory_gl_reconciliation` | 73 — Org & Subinventory Breakdown / GL & SLA Variance Bridge / Account Reconciliation / Org Close & Data Health | ledger_id, period_name, run_id, ou_id, org_id, ccid | Inventory organization/subinventory/account + period | SUPPORTED | reconciliation run_id and run status | `xxme_inv_recon_pkg and reconciliation snapshot tables` |
| `get_fa_close_status` | 71 — Fixed Assets Close Status | period_name, ledger_ids, book_class, book_type_code, db_link | Ledger + asset book + period | PARTIAL_VERIFY | close status query time | `TABLE(xxme_fa_close_pkg.get_close_status(:P71_PERIOD_NAME,:P71_LEDGER_IDS,:P71_BOOK_CLASS))` |
| `get_fa_gl_bridge` | 72 — FA to SLA to GL Bridge / Asset Details / Actual GL Journal Lines | ledger_id, book_type_code, period_name, db_link | Asset book + period + asset/CCID | SUPPORTED | selected FA period | `xxme_fa_close_pkg.render_bridge / get_asset_details / get_gl_lines` |
| `get_process_monitor` | 70 — Create Accounting Executions / Most Recent Revaluations / Most Recent Reversals | ledgers, applications, view, period_name, db_link | Ledger + process family | PARTIAL_VERIFY | execution timestamps returned by tool | `xxme_process_monitor_pkg.get_ca_executions / get_revaluations / get_reversals` |
| `get_dashboard_overview` | 1 — MONTH_END_OVERVIEW | period_name, db_link, application_id | Approved application scope | SUPPORTED | dashboard query time | `TABLE(xxme_dashboard_pkg.get_overview_cards(:P1_PERIOD_NAME,:P1_DB_LINK,:APP_ID))` |
| `get_ai_usage` | 75 — Usage by Page & User / AI Call History | days, application_id | AI operational monitoring | SUPPORTED | archived AI web-service log timestamps | `xxme_ai_usage_log and xxme_ai_usage_pkg` |

## Coverage codes

- `SUPPORTED`: a concrete app-128 report/package capability exists for the mapped scope; execute read-only tests before production use.
- `PARTIAL_VERIFY`: a related app-128 capability exists, but one or more Excel gates are unverified or missing.
- `SOURCE_SQL_AVAILABLE`: no confirmed app-128 tool yet, but candidate DTRXI4 SQL exists in the extraction folder.
- Missing/partial details are in `AWS_App128_Missing_Reports.md`.
