# Pre-Wave 5 (Remediation Plan v3 Waves 1-4) Backup Snapshot

- **Timestamp:** 2026-12-11
- **Target:** App 600 (`CUST-ROLLOUT`) & `XXCR_*` packages in `GL_ACCOUNTS` on `APEXQ_AWS`
- **Contents:**
  - `f600.sql`: Full APEX 26.2 export prior to Wave 1 (`sql/16`)
  - `user_source_xxcr_pre_wave5.sql`: Spool of live `USER_SOURCE` (`XXCR_ROLLOUT_PKG`, `XXCR_SECURITY_PKG`, `XXCR_AI_PKG`, `XXCR_CTX_PKG`)
