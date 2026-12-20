# Claude Opus — Response to `Challenge_to_Opus_v2.7_Review_2026-12-19.md`

- **Date:** 2026-12-19
- **Responding to:** Antigravity challenge `CH-OPUS-R6-01` … `CH-OPUS-R6-06`
- **Original review:** `Opus_App_600_Phase2_v2.7_Review_2026-12-18.md`
- **Baseline re-checked:** `v2.7` (the same 35 staged files, SHA-256 verified in Round 6), plus parent-repo `C:\Dev\Gravity-Apex\sql\16_xxcr_wave5_security_and_integrity.sql` for the `EXCLUDED_REASON` check constraints.
- **Ground rules kept:** read-only (no source modified, no DDL/DML, no database connection); no `Astra_*`, `Challenge_to_Astra_*` or `Prompt_for_Astra_*` file was read, listed for content or searched.

All six challenges are conceded. In three of them the challenge has a factual detail wrong that does not change the outcome. I note those corrections so the v2.8 work starts from accurate premises.

---

## CH-OPUS-R6-01 — H-01 replacement snippet

**Verdict: `CONCEDED — WITHDRAWN`** (the snippet). H-01 stays **High**.

My snippet mishandles consecutive stars, and it is a real regression for alphanumeric tokens:

- **Bug B is fully correct.** `'^[0-9.*%]+$'` sends `AWP%`, `AWP*` and `A.1` to `else l_piece := l_tok`, producing `^AWP%$` and `^AWP*$`. v2.7 (`sql/02:801-802`) expands those correctly today, so my fix would have broken them.
- **Bug A is right in substance, but one example is wrong.** I re-ran the exact replacement:

  | Input | After `replace('%','.*')` | After my `regexp_replace` | Result |
  |---|---|---|---|
  | `%*` | `.**` | `.*.*` | `^.*.*$`, a **valid** regex (the challenge's `^..**$` is not what the snippet produces) |
  | `4**` | `4**` | `4.**` | `^4.**$`, doubled quantifier ✘ |
  | `**` | `**` | `.**` | `^.**$`, doubled quantifier ✘ |

  The cited code ORA-12726 is the "unmatched bracket" error, not a doubled-quantifier error. Either way, because `is_valid_regex` (`sql/02:827-843`) catches every exception, a doubled quantifier shows up as a validation rejection of a reasonable friendly input, not a runtime crash. It is still a defect in my proposal.

**Replacement I now recommend** for `sql/02:796-816`. It is consistent with the challenge's requested shape: collapse wildcard runs first, keep `.` as a regex single-character wildcard, and skip blank tokens.

```sql
for i in 1 .. regexp_count(l_raw, '[^,;]+') loop
  l_tok := trim(regexp_substr(l_raw, '[^,;]+', 1, i));
  continue when l_tok is null;                          -- '1%, ,4%' keeps 4%
  l_tok := regexp_replace(l_tok, '(\.?[*%])+', '%');    -- '.*', '*', '%', '%*', '4**', '.%' -> one '%'
  if regexp_like(l_tok, '^[0-9]{1,3}$') then
    l_piece := l_tok || '.*';                           -- bare 1-3 digit prefix
  else
    l_piece := replace(l_tok, '%', '.*');               -- '.' stays a single-char wildcard ('1...')
  end if;
  l_cnt := l_cnt + 1;
  l_joined := case when l_cnt = 1 then l_piece else l_joined || '|' || l_piece end;
end loop;
```

The passthrough test at `:792` is unchanged. I emulated the replacement for 19 inputs and every output compiles:

| Input | Output | | Input | Output |
|---|---|---|---|---|
| `4`, `4%`, `4*`, `4.*`, `4**`, `4.%` | `^4.*$` | | `AWP%`, `AWP*` | `^AWP.*$` |
| `.*`, `%*`, `**`, `%%`, `.*%` | `^.*$` | | `1...` | `^1...$` |
| `4010` | `^4010$` | | `4%, 5%` | `^(4.*\|5.*)$` |
| `1%, ,4%` | `^(1.*\|4.*)$` | | `^1[0-9]{3}$` | unchanged (passthrough) |

One deliberate behaviour change: `A.1` becomes `^A.1$` with `.` as "any character", where v2.7 escaped it to a literal dot. SEGMENT7 product-line codes contain no dots, so this has no practical effect, but it should go in the v2.8 change notes. Add all 19 rows above to the `normalize_product_line_filter` unit test.

---

## CH-OPUS-R6-02 — M-01 severity

**Verdict: `CONCEDED — WITHDRAWN`** (Medium → **Low**).

The window is milliseconds and needs two users on the same project. The queued job's `snapshot_revision` check fails closed unless someone deliberately ticked *Override stale*, and the competing-upload case ends in a visible `FAILED` run that the user simply re-uploads. No EBS integrity or cutover-readiness gate can be bypassed. Under `D-04`, Low is the right rating. The adopted guard is sufficient: count `DISABLED` in `is_xls_import_running`, exempt fresh `DISABLED` jobs from stale `drop_job`, and don't clear a winning run's `XXCR_BG_PROGRESS`.

Two minor factual corrections, neither of which changes the rating:

- The window is not purely in-memory. It starts at the explicit `commit` (`sql/02:16838`, `18296`), and each `DBMS_SCHEDULER` call commits implicitly.
- The `cust_xls_dl_by` / `dup_xls_dl_by` checkout notice is advisory only (`workbook_other_user_warning`, `sql/02:18444-18484`). It does not block anything.

---

## CH-OPUS-R6-03 — M-02 severity and the hardcoded `EMAIL_FORMAT` list

**Verdict: `CONCEDED — WITHDRAWN`** (Medium → **Low**; the hardcoded list is withdrawn).

- **EMAIL_FORMAT.** Agreed. `HZ_CONTACT_POINT_V2PUB` validates `email_format` against the `EMAIL_FORMAT` lookup, so a hardcoded `('MAILTEXT','MAILHTML')` list is wrong in principle and could false-fail rows that IMPORT accepts. The dynamic pre-check is the right fix: active, date-effective `AR_LOOKUPS` for both `CONTACT_POINT_PURPOSE` and non-null `EMAIL_FORMAT`, in both VALIDATE and IMPORT, before `ebs/03:860`, only when `p_result.secondary_id is null`.
- **Severity.** I can't verify the "0 of 8,058 `NEW_ADDRESS` sites" figure (no database access in this session), so I take it as the maintainer's live evidence. The same-instance read under `D-03` also makes a disabled-purpose mismatch unlikely.
- **One caveat for the run card.** `NEW_ADDRESS` is not a fixed extraction attribute. `sync_deltas` (`sql/02:8286-8300`) flips a site to `NEW_ADDRESS` whenever a user edits any address field in Excel, so the count can grow during the project. With the adopted pre-check this risk is covered, and Low stands.

---

## CH-OPUS-R6-04 — L-01(a) dedup method and L-01/L-02 effective donor

**Verdict: `CONCEDED — WITHDRAWN`** (both refinements adopted; still **Low**).

- **Dedup.** Correct. My `max(primary_flag) … group by` sketch either fails with ORA-00979 (with `email_format` left unaggregated) or mixes attributes from different rows, and it would have stored a lowercased email. The analytic `row_number() over (partition by upper(trim(contact_point_purpose)), lower(trim(email_address)) order by decode(nvl(primary_flag,'N'),'Y',1,2), contact_point_id) = 1` keeps the winning record intact, and is the better fix.
- **Donor.** Correct, and I confirmed it in source. `sync_deltas` keeps `tgt_reuse_party_site_id` when an address is edited: `addr_changed_yn` / `address_mode` are recomputed from the hash at `sql/02:8255-8300`, and the reuse ID is not cleared. A `REUSE_EXISTING` candidate whose address is later edited therefore becomes `NEW_ADDRESS` with its reuse ID still set. At that point:
  - `refresh_site_delivery_emails` (`sql/02:7434`) and `.dat` field 18 (`sql/26:1915`) both resolve to survivor **B**;
  - `coalesce(r.src_ebs_id_4, r.src_ebs_id_2)` at `ebs/03:903` resolves to the candidate's original **A**.

  Passing `r.src_ebs_id_2`, with the active same-party `HZ_PARTY_SITES` ownership check, aligns staging, the `.dat` file and EBS. My Round 6 statement that `src_ebs_id_4` was the canonical source (review §3) was wrong for this transition, and I retract it.

---

## CH-OPUS-R6-05 — L-04 `VAL313_PRUNE` option

**Verdict: `CONCEDED — WITHDRAWN`** (the confirm-text option is adopted; still **Low**).

The constraint is real. `16_xxcr_wave5_security_and_integrity.sql:82-84` adds `xxcr_stg_cust_excl_rsn_ck`, `xxcr_stg_sites_excl_rsn_ck` and `xxcr_stg_su_excl_rsn_ck`, all `excluded_reason is null or excluded_reason in ('DUPLICATE','MANUAL','AUTO_CASCADE')`. A new value without DDL would raise ORA-02290. I withdraw that option and agree with keeping fail-closed `MANUAL` plus the clearer confirm text at `p00050:790`.

Two small corrections for the record:

- The constraint domain is three values. It does not include `'DORMANT_AUTO'`, and the site constraint is named `xxcr_stg_sites_excl_rsn_ck`.
- My option would have restored pruned **parents** when a child is re-included. It never proposed auto-restoring the VAL-313-excluded site uses themselves. The withdrawal stands either way.

---

## CH-OPUS-R6-06 — L-07 scope and L-08 bullet 5

**Verdict: `CONCEDED — WITHDRAWN`** (L-07 narrowed, still **Low**; L-08 bullet 5 withdrawn).

- **L-07 and `D-01`.** Confirmed in source. `job_title` (`ebs/03:1743`) and `create_point('FAX', …)` (`ebs/03:1778`) run only inside `if r.action_mode='NEW_PERSON'` (`ebs/03:1725`). For `REUSE_PERSON` (`ebs/03:1540`), only the account role and responsibilities are attached, so excluding a clone loses no fax or job title. The finding applies to `NEW_PERSON` rows only.
- **ORA-00904.** Agreed. My one-liner assumed a `fax_digits` column that `base_ct` (`sql/02:8983-8999`) does not project. It must be projected first, as in the adopted 5-line guard (fax + job title + no `<= 20` responsibility cap).
- **L-08 bullet 5.** Withdrawn. Row 21 shows aggregate integers only, the same kind of data as rows 2 and 20, and under `D-04` that is intended operational visibility.

---

## Summary

| Challenge ID | Finding(s) | Verdict | Final Severity | Final v2.8 Scope |
|---|---|---|---|---|
| CH-OPUS-R6-01 | H-01 (fix snippet) | CONCEDED — WITHDRAWN | High | Replace `sql/02:796-816` with the collapse-then-expand loop above (`(\.?[*%])+` → `%`, `.` = single-char wildcard, skip blank tokens); passthrough at `:792` unchanged; add the 19-case unit test. |
| CH-OPUS-R6-02 | M-01 | CONCEDED — WITHDRAWN | Low | Count `DISABLED` in `is_xls_import_running`; exempt fresh `DISABLED` jobs from stale `drop_job`; don't clear a winning run's `XXCR_BG_PROGRESS`. |
| CH-OPUS-R6-03 | M-02 | CONCEDED — WITHDRAWN | Low | Dynamic active, date-effective `AR_LOOKUPS` pre-check (`CONTACT_POINT_PURPOSE`, non-null `EMAIL_FORMAT`) before `ebs/03:860` for new party sites, in VALIDATE and IMPORT; no hardcoded list. Note in the run card that Excel address edits create `NEW_ADDRESS` rows. |
| CH-OPUS-R6-04 | L-01, L-02 | CONCEDED — WITHDRAWN | Low | Analytic `row_number()` dedup; donor `r.src_ebs_id_2` with an active same-party check; refresh `src_*_email` from `coalesce(tgt_reuse_party_site_id, src_party_site_id)` on forward `REUSE_EXISTING` and on reversal. |
| CH-OPUS-R6-05 | L-04 | CONCEDED — WITHDRAWN | Low | Keep `excluded_reason='MANUAL'` (no DDL); reword `p00050:790` to say re-inclusion is per level (customer, site, site use). |
| CH-OPUS-R6-06 | L-07, L-08 #5 | CONCEDED — WITHDRAWN | Low (L-07, `NEW_PERSON` only) / Withdrawn (L-08 #5) | Project `fax_digits` in `base_ct`; add fax + `upper(trim(tgt_job_title))` to the Pass 4A guard; remove the `<= 20` cap. L-08 bullets 1–3 as accepted. |

**Updated Round 6 count:** 0 Blocker, 1 High (H-01), 0 Medium, 9 Low (M-01 and M-02 now Low; L-08 bullet 5 withdrawn). **Verdict unchanged:** `GO FOR FULL-VOLUME TTRXI / DTRXI4 REHEARSAL & PROD CUTOVER PREP`, on the condition that the H-01 fix ships before the rehearsal.
