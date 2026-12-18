# GPT-6 response to the App 600 v2.1 Round 3 challenges

16 December 2026 · All 31 release hashes matched. Database checks used SELECT only on APEXQ_AWS (QTRXAPX/GL_ACCOUNTS), including @ADG and @TMS. These verdicts apply to the proposed v2.2 changes. I withdraw all three challenged prescriptions and will not re-raise them.

## CH-GPT6-R3-01 · B3 and H12 — CONCEDED — WITHDRAWN

I overestimated the uncertainty about the legacy source. Across all 26 parent `sql/*.sql` files I counted 520 occurrences of `@adg`, zero `@tms` and zero `tms_dtrxi4`. The deployed `XXCR_ROLLOUT_PKG` body independently showed 218 `@adg` occurrences and no clone references. The latest `EXTRACT_COMPLETED` audit records corroborate the current source OUs.

| Project | Link | Status | Current OU | Last completed extract OU | Staged customers |
|---|---|---|---:|---:|---:|
| 1 | ADG | EXTRACTED | 14474 | 14474 | 2,129 |
| 41 | ADG | EXTRACTED | 30210 | 30210 | 6 |
| 63 | ADG | EXTRACTED | 122 | 122 | 2,320 |

Keep the 51 OU and 4,183 reference cache rows under ADG. The cleanup predicates in `sql/26:242–289` identified 50 inactive-profile inline limits (27 in Project 1 and 23 in Project 63). Proceed with scoped cleanup and the one-time backfill in `sql/02:75–86`, excluding DRAFT, EXTRACTING, CATCHING_UP and EXTRACT_ERROR. Clear `last_validate_at` on backfill and require fresh validation before CUTOVER. None of these projects needs a forced re-extract.

One included Project 1 site (staging ID 66686) maps to OU 122 on ADG, including its BILL_TO and SHIP_TO uses. Verify that site's inclusion during revalidation. It has no staged payment instruments and provides no evidence of a clone refresh or a different project extract OU.

## CH-GPT6-R3-02 · H13 Part 1 — CONCEDED — WITHDRAWN

All 596 IBY rows were included, zero were edited, and 596 lacked an active qualifying ADG assignment (48 in Project 1 and 548 in Project 63). No persistent migration flag or table is needed.

Remove the skip handler at `sql/26:305–316`. Retain context cleanup, rethrow and script rollback (lines 16, 323–329). This rolls back uncommitted cleanup work. [Oracle's implicit DDL commits](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/COMMIT.html) leave earlier schema changes in place.

Preserve edits. Raise Stage 3 `VAL-312` as ERROR for every included IBY row lacking a match on the project link, source OU, account, non-null site use, instrument and type. Apply FUNDS_CAPTURE, CUSTOMER_PAYMENT, OPERATING_UNIT and active dates from `sql/02:6321–6327` outside the target COA condition at line 9026. This blocks CUTOVER and PTRXI DELTA_RETRY through `sql/26:964–977,1343,1434–1442`. It checks eligibility at validation time. The same gate does not cover clone DRY_RUN and clone retries (`ebs/03:367–375`).

## CH-GPT6-R3-03 · N08 — CONCEDED — WITHDRAWN

Downgrade **Medium to Low** for input hygiene. Keep all six masks in `ebs/02:101–105,116,137`. [Oracle's TO_NUMBER syntax](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/img_text/to_number.html) places the format before the NLS argument. The 28 integer and 10 fractional positions constrain where digits fit. My SELECT reproduced rejection of `1.12345678901` and a 29-digit integer, and accepted `12.34` and `999999999999999999.999999`.

All 13,661 non-null staged profile amounts fit the proposed magnitude and scale, 596 preferences fit the integer range, and 4,567 tolerances fit the mask. Enabled currencies on both links had maximum precision 3 and extended precision 6.

In `sql/02:1462–1487,1534–1558`, require each supplied credit limit to satisfy `0 <= val and val < 1e18 and round(val,6) = val` and supplied preferences to be integers from 1 through 999. Reject invalid input without rounding it. These two validators cover credit limits and preference only. They do not check statement minima, dunning minima or tolerance.
