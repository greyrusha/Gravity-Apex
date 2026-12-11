# App 128 — AI Month-End Control Tower

This folder holds the work to make app 115/128 on AWS (`APEXQ_AWS`, schema `GL_ACCOUNTS`) an AI-enabled month-end close control tower. It covers the close procedure defined in the two Excel workbooks. The build happens in app 128 first; app 115 is updated only after acceptance.

It moved here from `C:\Ergo` on 2026-12-06.

## Start here

1. `roadmap\AWS_App128_AI_Roadmap_v1.md`: the plan (phases 1–7) and every decision made so far.
2. `phase2_mapping\AWS_App128_Coverage_Matrix_v1.md`: what app 128 can check today, for each of the 52 Excel close events (tested read-only on 6 Dec 2026).
3. `phase1_knowledge\AWS_App128_Knowledge_Corpus_v2.md`: the 137 knowledge items to embed, the conflict log (Excel wins), and what happened to each app 120 item.
4. `handoffs\AGENT_HANDOFF_App128_KB_Build_v1.md`: instructions for the agent building the knowledge base and the Knowledge Manager pages 96–99 (phase 4).

## Folders

| Folder | Contents |
|---|---|
| `requirements\` | `Period Close Blockers.xlsx`, `Period Close Sequence.xlsx`: the business requirements. They win over everything else. |
| `roadmap\` | The roadmap and decision log |
| `phase1_knowledge\` | Knowledge corpus v2 (`.md` to read, `.json` to load) |
| `phase2_mapping\` | Coverage matrix v1 (`.md` to read, `.json` for tools) |
| `handoffs\` | Agent handoffs: the KB build (current) and the earlier knowledge-review handoff (historical) |
| `kb_build\` | Working folder for the KB build agent: scripts, logs, APEX backups, `KB_BUILD_REPORT.md` |
| `tools\` | Node generators. `build_matrix.js` and `build_corpus.js` rebuild the matrix and corpus from the Excel files; `xlsx.js` is a read-only XLSX reader; `dump_xlsx.js` prints a workbook as text |
| `reference\` | Inputs and superseded material: the app 120 knowledge export (26AI), the earlier agent's combined knowledge, traceability, report map and missing-report files, and `blitz-excel-skill-reports\` (Blitz SQL candidates). These files still mention their old `C:\Ergo` paths. |

## Regenerating the matrix and corpus

```powershell
node tools\build_matrix.js
```
```powershell
node tools\build_corpus.js
```

Run the matrix first, because the corpus reads it. Both scripts overwrite their own output files in `phase2_mapping\` and `phase1_knowledge\`. The tested coverage data and the app 120 keep/revise/retire decisions are coded inside the scripts.

## Rules for anyone working here

- Follow the repo `AGENTS.md`. EBS is read-only, and no DDL or DML runs without the user's explicit go for that script.
- Only app 128 changes; app 115 stays untouched until promotion.
- Don't overwrite reviewed files. Write a new version (`_v2`, `_v3`, …) instead.
