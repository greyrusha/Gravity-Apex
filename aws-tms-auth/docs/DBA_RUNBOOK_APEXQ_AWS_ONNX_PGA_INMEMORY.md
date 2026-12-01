# DBA Runbook: PGA Sizing & In-Memory ONNX Setup (`APEXQ_AWS`)

**Target Database:** `APEXQ_AWS` (`QTRXAPX`) — Oracle AI Database `23.26.1.0.0`  
**Workspace / Schema / Model:** `GL_ACCOUNTS.BGE_LARGE_EN_V15`  
**Date:** 2026-11-25  

---

## Context & Observed Issue

- **`GL_ACCOUNTS.BGE_LARGE_EN_V15`** is loaded (`EXTERNAL_DATA = YES`, `1,274.46 MB` of unquantized FP32 weights, `MODEL_SIZE = 2,427.37 MB`), currently with **`INMEMORY = NO`**.
- Every `VECTOR_EMBEDDING(bge_large_en_v15 ...)` call currently fails with **`ORA-04036: PGA memory used by the instance or PDB exceeds PGA_AGGREGATE_LIMIT`**, and even routine dictionary queries in `GL_ACCOUNTS` are intermittently hitting `ORA-04036`.
- **Two changes are needed:**
  1. Check and raise **`PGA_AGGREGATE_LIMIT`** (and `PGA_AGGREGATE_TARGET`) at both CDB and PDB levels (if host RAM allows).
  2. Enable **ONNX in-memory weight sharing** (`DBMS_VECTOR.INMEMORY_ONNX_MODEL`) so concurrent APEX/ORDS sessions share **one** copy of the weights in the Managed Global Area (**MGA**) instead of loading a private ~`1.5–2.5 GB` copy per session.
- *Note:* `DBMS_VECTOR.INMEMORY_ONNX_MODEL` uses **MGA** (which is accounted under `PGA_AGGREGATE_LIMIT` and backed by shared memory / `/dev/shm` on Linux). It does **not** require `INMEMORY_SIZE` (IM Column Store). `VECTOR_MEMORY_SIZE` (SGA Vector Pool) is only needed later when HNSW vector indexes are created.

---

## Step 1 — Check OS Memory, Current CDB/PDB Limits & Top PGA Consumers (Read-Only)

Run as `SYSDBA` (or a DBA user) in the **CDB root** first, then in the **`GL_ACCOUNTS` PDB**:

```sql
-- 1A. Host physical RAM and CPU count
SELECT stat_name,
       CASE WHEN stat_name = 'PHYSICAL_MEMORY_BYTES'
            THEN ROUND(value / 1024 / 1024 / 1024, 2) || ' GB'
            ELSE TO_CHAR(value)
       END AS val
FROM v$osstat
WHERE stat_name IN ('PHYSICAL_MEMORY_BYTES', 'NUM_CPUS', 'NUM_CPU_CORES');

-- 1B. Current SGA / PGA / Vector parameters across CDB and PDBs
SELECT c.con_id,
       c.name AS container_name,
       p.name AS param_name,
       p.display_value,
       p.isdefault
FROM v$system_parameter p
JOIN v$containers c ON p.con_id = c.con_id
WHERE p.name IN (
  'memory_target', 'memory_max_target',
  'sga_target', 'sga_max_size',
  'pga_aggregate_target', 'pga_aggregate_limit',
  'vector_memory_size', 'inmemory_size'
)
ORDER BY p.name, c.con_id;

-- 1C. Live instance PGA & MGA consumption
SELECT con_id, name, ROUND(value / 1024 / 1024, 1) AS mb
FROM v$pgastat
WHERE name IN (
  'aggregate PGA target parameter',
  'aggregate PGA auto target',
  'total PGA inuse',
  'total PGA allocated',
  'maximum PGA allocated',
  'MGA allocated (under PGA)',
  'maximum MGA allocated'
)
ORDER BY con_id, name;

-- 1D. Top 15 current PGA consumers (check if a runaway session or ORDS pool is pinning PGA)
SELECT s.con_id,
       s.sid,
       s.serial#,
       s.username,
       s.status,
       s.program,
       ROUND(p.pga_used_mem  / 1024 / 1024, 1) AS used_mb,
       ROUND(p.pga_alloc_mem / 1024 / 1024, 1) AS alloc_mb,
       ROUND(p.pga_max_mem   / 1024 / 1024, 1) AS max_mb
FROM v$process p
LEFT JOIN v$session s ON s.paddr = p.addr
ORDER BY p.pga_alloc_mem DESC
FETCH FIRST 15 ROWS ONLY;
```

Also check Linux shared memory on the DB host (needed for MGA ONNX segments):

```bash
df -h /dev/shm
```

Ensure `/dev/shm` has at least **4 GB+ free** for the shared `BGE_LARGE_EN_V15` weights (`~1.3 GB` initializers + prepacked weights).

---

## Step 2 — Increase `PGA_AGGREGATE_TARGET` and `PGA_AGGREGATE_LIMIT`

**Sizing rule of thumb:**
- Keep `SGA_MAX_SIZE + PGA_AGGREGATE_LIMIT <= ~75–80%` of `PHYSICAL_MEMORY_BYTES` so the OS does not swap or OOM.
- For full FP32 `BGE_LARGE_EN_V15` (`~1.27 GB` raw weights -> `~2.5–3.0 GB` in MGA with prepacked weights) plus normal APEX/ORDS sessions:
  - **Recommended:** `pga_aggregate_target = 4G`, `pga_aggregate_limit = 8G` (minimum `6G` limit if RAM is tighter).
  - Remember: **`ORA-04036` fires if EITHER the CDB limit OR the PDB limit is exceeded.** Check Step 1B and raise both if a PDB-level override exists.

**On EC2 / self-managed Oracle DB (as `SYSDBA`):**

```sql
-- In CDB$ROOT:
ALTER SESSION SET CONTAINER = CDB$ROOT;
ALTER SYSTEM SET pga_aggregate_target = 4G SCOPE=BOTH;
ALTER SYSTEM SET pga_aggregate_limit  = 8G SCOPE=BOTH;

-- In the PDB hosting GL_ACCOUNTS (replace <PDB_NAME> with container_name from Step 1B):
ALTER SESSION SET CONTAINER = <PDB_NAME>;
-- If the PDB has a lower override set, either raise it or reset it to inherit from CDB:
ALTER SYSTEM SET pga_aggregate_target = 4G SCOPE=BOTH;
ALTER SYSTEM SET pga_aggregate_limit  = 8G SCOPE=BOTH;
-- (Or: ALTER SYSTEM RESET pga_aggregate_limit SCOPE=SPFILE; after raising dynamically)
```

> **If `APEXQ_AWS` is AWS RDS for Oracle:** `ALTER SYSTEM` on PGA parameters is not allowed; update `pga_aggregate_target` and `pga_aggregate_limit` in the attached **custom RDS DB Parameter Group** (note `pga_aggregate_limit` is dynamic in Oracle, though verify whether RDS marks it `Apply Immediately`).

*(Optional for later when HNSW vector indexes are created — not required to unblock `VECTOR_EMBEDDING` today: set `vector_memory_size = 512M` or `1G` inside SGA if currently `0`.)*

---

## Step 3 — Enable In-Memory Shared Weights for `BGE_LARGE_EN_V15`

Run in the **`GL_ACCOUNTS` PDB** (either as `SYSDBA`/`DBA` with the schema prefix, or connected as `GL_ACCOUNTS` without the prefix):

```sql
-- Verify eligibility first (EXTERNAL_DATA must be 'YES')
SELECT owner,
       model_name,
       ROUND(model_size / 1024 / 1024, 2) AS model_size_mb,
       external_data,
       inmemory
FROM dba_mining_models
WHERE owner = 'GL_ACCOUNTS'
  AND model_name = 'BGE_LARGE_EN_V15';

-- Enable shared in-memory ONNX weights (populates MGA once for all concurrent sessions)
BEGIN
  DBMS_VECTOR.INMEMORY_ONNX_MODEL(
    model_name => 'GL_ACCOUNTS.BGE_LARGE_EN_V15',
    enable     => TRUE
  );
END;
/
```

---

## Step 4 — Verify `INMEMORY` Status & Run 1-Row Smoke Test

```sql
-- 4A. Confirm INMEMORY = 'YES'
SELECT owner, model_name, external_data, inmemory
FROM dba_mining_models
WHERE owner = 'GL_ACCOUNTS'
  AND model_name = 'BGE_LARGE_EN_V15';

-- 4B. Trigger initial inference & verify vector output (1024 dims, FLOAT32, L2 norm ~1.0)
SELECT vector_dimension_count(v)       AS dims,
       vector_dimension_format(v)      AS fmt,
       ROUND(vector_norm(v), 6)        AS l2_norm
FROM (
  SELECT vector_embedding(
           gl_accounts.bge_large_en_v15
           USING 'How do I close a General Ledger period in Oracle EBS?' AS data
         ) AS v
  FROM dual
);

-- 4C. Confirm shared MGA segments are populated (expect POPULATE_STATUS = 'ENABLED')
SELECT owner,
       name,
       populate_status,
       ROUND(metadata_size    / 1024 / 1024, 1) AS meta_mb,
       ROUND(initializer_size / 1024 / 1024, 1) AS init_mb,
       ROUND(prepacked_size   / 1024 / 1024, 1) AS prepacked_mb,
       pin_count
FROM v$im_onnx_model
WHERE name = 'BGE_LARGE_EN_V15';

SELECT owner,
       name,
       type,
       populate_status,
       ROUND(seg_size / 1024 / 1024, 1) AS seg_mb
FROM v$im_onnx_segment
WHERE name = 'BGE_LARGE_EN_V15'
ORDER BY type;
```

### Expected Healthy Output

- **4A:** `EXTERNAL_DATA = YES`, `INMEMORY = YES`
- **4B:** `DIMS = 1024`, `FMT = FLOAT32`, `L2_NORM ≈ 1.000000` (no `ORA-04036`)
- **4C:** `POPULATE_STATUS = ENABLED` across `METADATA`, `INITIALIZER`, and `PREPACKED WEIGHTS`
