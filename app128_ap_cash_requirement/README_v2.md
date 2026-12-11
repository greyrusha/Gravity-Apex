# App 128 Page 25: AP Cash Requirement, v2 (one row per invoice)

v2 replaces the v1 files in this folder. v1 was never deployed. The v1 files are kept, unchanged, for reference.

v2 follows the grain and pay-through logic of the Terex report "Cash Requirement Reports all Entities", scoped to the GBS ledgers 1003, 5001 and 10001 and their OUs. The cash amount uses the Blitz #96 logic: the amount still open minus any early-payment discount, converted at the invoice rate.

## Files

| File | Purpose |
|---|---|
| `01_types_xxme_ap_cash_req_v2.sql` | Row and table types (46 columns) |
| `02_xxme_ap_cash_req_pkg_v2.pks` | Package spec |
| `03_xxme_ap_cash_req_pkg_v2.pkb` | Package body (pipelined; only active filters added; values bound with `DBMS_SQL`) |
| `04_apex_page25_sql_v2.sql` | Page 25 items, Interactive Report SQL, KPI SQL |
| `05_standalone_adg_query_v2.sql` | Toad version of the same SQL, with forgiving binds |
| `06_verify_readonly_and_rollback_v2.sql` | Pre-checks, read-only post-checks with expected values, rollback |

Deploy only after an explicit go: `06` section A, then `01`, `02`, `03`, then `06` section B.

## Differences from the Terex report

| | Terex | v2 |
|---|---|---|
| Rows | One per invoice. Uses `MAX(due_date)` and the sum over **all** installments. | One per invoice. The invoice is included if **any** open installment is due by the pay-through date. `due_date` = earliest such installment, `last_due_date` = latest. |
| Amount | Gross `invoice_amount`, and `base_amount` as the functional amount | Both of those (`invoice_amount`, `functional_amount`) **plus** `cash_required` / `cash_required_func` = amount remaining minus discount |
| Installments on hold (`apsa.hold_flag = 'Y'`) | Included | Excluded (Oracle/Blitz behaviour) |
| Site "hold all payments" flag | Only `= 'N'` counts as not on hold, so NULL is treated as on hold | `NVL(flag, 'N') = 'N'`, so NULL is treated as not on hold |
| Payment method | `aia.payment_method_lookup_code` (mostly NULL in R12) | `aia.payment_method_code` and its IBY name |
| Validated | Yes/No | The same Yes/No rule, plus a detailed status and workflow approval |
| Scope | All OUs | GBS ledgers; filter by ledger or OU |

## Live check against Terex logic (ledger 10001, pay-through today+30, 2026-12-08)

- Terex: 6,461 invoices. v2: 6,373. Both return 6,369.
- On those 6,369, **Validated and Functional Amount match 100%**.
- 92 appear only in Terex. All of them have a scheduled-payment hold on the installment (57.7K open in total).
- 4 appear only in v2. Each has two installments, one due by the pay-through date and one after it. Terex's `MAX(due_date)` drops them.
- Gross functional 13.50M vs cash required 14.45M. 421 credit memos and prepayments are partly applied: −5.21M gross, but only −4.10M still open.

## Data facts (live, will change)

- Open installments with a non-zero amount, GBS: about 35K due in the next 30 days and about 8.5K overdue. The roughly 394K "open" schedules counted in v1 are mostly zero-amount rows.
- Overdue items older than 12 months are mostly credits: −47.9M in ledger 10001, −9.9M in 1003. The page defaults to a 12-month due-from date for this reason.
- `ATTRIBUTE7` holds Location, a global segment of the AP invoice flexfield. It is empty on all GBS invoices from the last 3 months.
- `VOUCHER_NUM` is filled on about 11% of GBS invoices; `DOC_SEQUENCE_VALUE` on 100%. Both are shown.
- Use `dual@ADG`, not `apps.dual@ADG` (ORA-00942).

## Performance (live, all 3 GBS ledgers)

| Filter | Time |
|---|---|
| pay-through +30, due-from today | 25 s |
| pay-through +30, due-from −12 months | 52 s |
| pay-through +30, no due-from | 85 s |

ADG timings vary by 3–4× with load; the same v1 query took 14 s on one run and 58 s on another. The page runs the live query on every IR action, and the KPI region runs it again. **Open decision:** a snapshot table refreshed by a job, or an APEX collection loaded once per Run click.

## Not tested

- Compiling the types and package (DDL is not run without a go). The generated SQL was run read-only through SQLcl.
- The Page 25 wiring in APEX.
- The discount logic. Every test window had a total discount of 0.
