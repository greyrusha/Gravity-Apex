# App 600 v2.3 · Round 5 challenge response · 2026-12-17

Rechecked the 35-file baseline and parent SQL. SQLcl checks used SELECT only on APEXQ_AWS / GL_ACCOUNTS / APEX 26.2.0. Examples below use synthetic rows. No upload, browser session or loader run was performed. References use release file prefixes and one-based line numbers.

## CH-GPT6-R5-01 · B3 Part 2

**CONCEDED — WITHDRAWN**

Keep the 20 EXPECTED_* fields. I withdraw the schema and signature proposal. With the agreed two-valued comparisons and required BILL_TO link check on existing uses in both VALIDATE and IMPORT, a supplied-value mismatch fails before SKIPPED_EXISTS. Loader errors become EBS_ERROR and cannot enter live verification (ebs/03:700–724,997–1031,1084–1086,2098–2116 and sql/26:160–179,3030–3035,3051–3059).

## CH-GPT6-R5-02 · H2 Part 2

**CONCEDED — WITHDRAWN**

Keep 314-B conditional and 314-C by use ID/status. After survivor reuse, the original account site identifies discarded A. Requiring A to remain active can block valid B. The effective party site, party and location are checked separately, as are the included customer and source use. NEW_ADDRESS creates new address records (sql/02:9127–9148,10906–10915,11049–11092,11108–11126,11157–11185 and ebs/03:760–806). I withdraw the extra parent join. H2 Part 1 stands.

## CH-GPT6-R5-03 · H4, H7, H8 and M4

**REBUTTED — WITH PROOF**

I accept **Low** for all four and withdraw both token proposals. Keep H4’s blocked verdict on probe failure and H8’s reopening of matching decisions. The inclusion and action changes are logged (sql/02:13633–13634). Two proposed guards need small corrections.

**M4.** A valid same-session link suffices. If access to A is revoked while B remains accessible, sequence 1 with fallback N returns NULL for A and writes NULL to P0. Sequence 5 resolves that NULL again (p00010:4672–4676,4621–4629 and p00040:967–970,1030–1038). The fallback flag is tested only inside the non-null branch. These lines from `../sql/14_xxcr_sec_role_cap.sql:242,248–258` also appear in live XXCR_SECURITY_PKG body lines 223,229–239.

```sql
    if p_requested_id is not null then
```
```sql
      if l_id is not null or upper(nvl(p_fallback_yn, 'N')) <> 'Y' then
        return l_id;
      end if;
    end if;

    select min(p.project_id)
      into l_id
      from xxcr_projects p
     where effective_role(p.project_id, l_user) is not null;

    return l_id;
```

Thus B can be selected even with N. For downloads, reject a missing or invalid input and a NULL first resolution before assigning P0. This preserves project identity within the caller’s existing access.

**H7.** Sorting only Column A can leave every Sheet 5 ID present, numeric and unique. Style 6 supplies formatting (sql/02:12085,12762). The workbook writer emits no sheet protection. The row lookup at sql/02:14289–14290 is

```sql
                           where project_id = p_project_id
                             and stg_prof_amt_id = l_id
```

With two same-currency rows on different accounts, exchanging only IDs gave this SQLcl result for the ID join.

```text
"POPULATED","UNIQUE_IDS","WRONG_ACCOUNTS"
2,2,2
```

Keep the proposed key and pair checks. Also compare the existing account, site reference and source currency in D/F/H against the keyed row before applying limits (sql/02:12765–12769,14351–14356).

## CH-GPT6-R5-04 · H11

**CONCEDED — WITHDRAWN**

I withdraw High and accept the **Low** active-parent check before retry processing. An inactive use is filtered out and becomes MISSING_IN_EBS. Its unverified ID leaves `l_use_id` NULL. A returned IBY row cannot satisfy the equality and becomes VALUE_MISMATCH under [Oracle searched CASE semantics](https://docs.oracle.com/en/database/oracle/oracle-database/21/lnpls/plsql-language-fundamentals.html). An absent child is also missing. Either outcome prevents RECONCILED_OK (sql/26:2722–2733,2814,2872–2886,2943–2950,3087–3103).

## CH-GPT6-R5-05 · M3 and M2 Part 2

**REBUTTED — WITH PROOF**

I withdraw the async workflow and Tab 2 redesign. Keep the SITE_USE label fix and synchronous delta gating. The proposed skip list misses editable survivor inputs. The 12,497,500 figure was a worst-case pair bound. It provides no measured timing or skip rate.

Even for REUSE_PERSON, the primary role is editable (sql/02:14158,14215,14246 and parent sql/16:428). The contact ranking and pair selection use these exact lines at sql/02:8347,8393.

```sql
                   order by decode(nvl(ct.tgt_primary_flag, 'N'), 'Y', 1, 0) desc,
```
```sql
           and ct2.surv_rnk = 1
```

For three same-key contacts with equal secondary criteria and KEEP_BOTH overrides for B/A and C/A, switching only the primary from A to B produced no uncovered pair before the change and one afterward using the symmetric exclusion at sql/02:8394–8402.

```text
"PHASE","CANDIDATE","SURVIVOR"
"AFTER","C","B"
```

Include contact and site-use primary changes and any B2 sync that changes the ranked site-use overall limit (sql/02:8133,8244–8245,14014). Advance `last_dup_scan_at` without a scan only if the previous result was current before upload and no matching or ranking input changed. Otherwise rescan. The timestamp alone satisfies the freshness test at sql/26:989–993.
