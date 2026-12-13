# MSME LoanGuard – Deployment, Rollback, and Restart Runbooks
## Standard Operating Procedures for Mainframe & Option B Components

> [!IMPORTANT]
> **Controlling Identity**: `USERHLQ`  
> Do **NOT** use `USERHLQ` (stale legacy identifier).  
> All commands assume active Zowe profile authenticated against `your-zosmf-host.example.com:10443`.

---

## 1. Deployment Runbook

### 1.1 Architecture & Environments
- **Host LPAR**: z/OS 2.x
- **Storage Subsystems**: VSAM KSDS / Non-VSAM Sequential (FB)
- **Compiler**: IBM Enterprise COBOL for z/OS 6.3+ (`IGYWCL`)
- **Presentation Layer**: React 18 TypeScript SPA (served via enterprise static HTTP server or CICS Liberty)

### 1.2 Step-by-Step Deployment Sequence

#### Step 1: Pre-Deployment Verification
1. Verify z/OSMF connectivity:
   ```bash
   zowe zosmf check status
   ```
2. Verify user catalog space and permissions for `USERHLQ.LNGUARD.**`.
3. Check status of open architecture gates in `docs/DECISIONS_REQUIRED.md` (`DEC-ARC-01`, `DEC-M3-01`).

#### Step 2: Mainframe Target Library Provisioning
Upload and execute `mainframe/rexx/ALLOCALL.rexx` to allocate all project datasets:
```bash
zowe zos-tso issue command "EXEC 'USERHLQ.LNGUARD.REXX(ALLOCALL)'"
```

#### Step 3: Copybooks & Source Members Upload
Upload all approved copybooks and COBOL programs in dependency order:
```bash
# Upload copybooks first
zowe files upload dir-to-pds mainframe/copybooks USERHLQ.LNGUARD.COPYLIB

# Upload member COBOL sources (approved z/OS variants)
zowe files upload file-to-data-set mainframe/cobol/member1/LNAPPVAL-IBM.cbl "USERHLQ.LNGUARD.SOURCE(LNAPPVAL)"
zowe files upload file-to-data-set mainframe/cobol/member1/GSTINCKF.cbl "USERHLQ.LNGUARD.SOURCE(GSTINCKF)"
zowe files upload file-to-data-set mainframe/cobol/member1/GSTINGST-IBM.cbl "USERHLQ.LNGUARD.SOURCE(GSTINGST)"
zowe files upload file-to-data-set mainframe/cobol/member1/UWSCORE_ZOS.cbl "USERHLQ.LNGUARD.SOURCE(UWSCORE)"
# (Continue for Member 2, 3, 4, 5 programs per ZOWE_CONNECTION_GUIDE.md)
```

#### Step 4: Batch Program Compilation
Submit compilation jobs by member tier:
1. **Member 1 Compile**: Submit M1 compile JCL -> Verify `MAXCC <= 4`
2. **Member 2 Compile**: Submit M2 compile JCL -> Verify `MAXCC <= 4`
3. **Member 3 Compile**: Submit `PRCM3K.jcl` -> Verify `MAXCC <= 4`
4. **Member 4 Compile**: Submit `PRCM4D.jcl`, `PRCM4P.jcl`, etc. -> Verify `MAXCC <= 4`
5. **Member 5 Compile**: Submit `PRCM5C.jcl` -> Verify `MAXCC <= 4`

#### Step 5: CICS Online Service Registration (When DEC-ARC-01 Approved)
1. Install CEDA definitions for TCPIPSERVICE (`LNGHTTPS`) and URIMAPs (`LNGINQ01`, `LNGRPY01`, `LNGAPP01`, `LNGALR01`).
2. Perform `CEMT SET PROG(LNON*) NEWCOPY` in the active CICS test region.

#### Step 6: Frontend Build & Asset Deployment
Build production dashboard bundle:
```bash
cd dashboard
npm ci
npm run build
```
Deploy the contents of `dashboard/dist/` to the approved static content hosting tier or Liberty server.

---

## 2. Rollback Runbook

### 2.1 Batch Pipeline Rollback

#### Scenario A: Compilation or Bind Failure
- Cause: Unresolved copybook references, syntax errors, or linkage editor abends.
- Procedure:
  1. Do not replace existing load module in `USERHLQ.LNGUARD.LOAD`.
  2. Restore prior known good source from `USERHLQ.LNGUARD.SOURCE.BACKUP`.
  3. Re-run prior clean compile deck.

#### Scenario B: Batch Processing Failure During Execution
- Cause: Mid-pipeline abend (e.g., S0C7 data exception, S903 rerun guard).
- Procedure:
  1. Uncatalog corrupt or partially written output datasets created during the failed step.
  2. Check output disposal: `DISP=(NEW,CATLG,DELETE)` ensures datasets are automatically deleted on step abend unless abnormal termination was bypassed.
  3. Inspect job log via `zowe jobs view all-spool-content <job-id>`.
  4. If business parameters were committed by `PARMLOAD`, restore previous `BUSPARM` member from backup before restarting.

### 2.2 CICS Online Rollback

#### Scenario: Defect Detected in Online Service Program (e.g. LNONRPY)
1. In CICS terminal / console:
   ```text
   CEMT SET PROG(LNONRPY) PHASEIN
   ```
   Or immediately revert to previous load copy:
   ```text
   CEMT SET URIMAP(LNGRPY01) DISABLED
   ```
2. Notify operations that financial write operations are temporarily routed to batch queue.
3. Review CICS system log and CICS trace tables for abend codes (e.g. `AECL`, `ASRA`).

### 2.3 Dashboard UI Rollback
1. In the hosting server / CDN, update symlink or router pointing to `dist/` to reference the previous deployment directory `dist_previous/`.
2. Clear cache headers if static cache invalidation is required.

---

## 3. Restart Runbook

### 3.1 Step Restart Procedures for MASTERJB
`MASTERJB` is designed with step restart capabilities using standard z/OS JCL restart mechanisms:

```jcl
//MASTERJB JOB (LNGUARD),'RESTART MASTER',CLASS=A,MSGCLASS=X,
//         RESTART=STEPNAME
```

Restart matrix by step:

| Step Name | Program | Idempotency / Restart Action |
|---|---|---|
| `STEP010` | `PARMLOAD` | If S903 abend occurs, date already exists. Verify if date advance is required or set override parameter `FORCE=YES` in `PARMFILE`. |
| `STEP020` | `LNAPPVAL` | Input sequential. Safe to re-run from start of step; intermediate files deleted on fail. |
| `STEP030` | `UWSCORE` | Consumes validated apps. Safe to re-run. |
| `STEP040` | `LNJOIN` | Safe to re-run. |
| `STEP050` | `LNSCHED` | Inspect `REPAY_SCHEDULE` disposition before restarting; uses `DISP=(NEW,CATLG,DELETE)`. |
| `STEP060` | `LNDISB` | Verifies disbursement eligibility; safe to restart with original inputs. |
| `STEP070` | `LNREPAY` | If failed mid-run, check `LOAN.TXN` for partial records. Clear today's batch batch-id before restart. |
| `STEP080` | `DPDCLS` | Test-mode run. Re-run does not alter permanent loan book until unblocked. |
| `STEP090` | `PROVCALC` | Re-run calculates provision amounts idempotently. |
| `STEP100` | `EWSENG` | Re-run bands scores idempotently. |
| `STEP110` | `ALRTMGR` | Verify duplicate alert IDs before restart. |
| `STEP120` | `AUDITGEN` | Multi-feed merge. Deletes partial audit output before merging from all member feeds. |
| `STEP130` | `RPTGEN` | Read-only presentation report generation. Completely safe to restart. |
| `STEP140` | `CTRLCHK` | Read-only control validation (C1–C10). Always runs (`COND=(0,LE)`) to report final health. |

### 3.2 Duplicate Payment / Idempotency Handling
If an online repayment or batch transaction fails or times out:
1. **Never immediately replay the transaction** from the client layer.
2. Query the transaction ledger by `payerReference` or `idempotencyKey`:
   ```bash
   GET /lnguard/v1/loans/{loanId}/transactions?ref={payerRef}
   ```
3. If the transaction exists with status `POSTED`, return the existing transaction record to client (return code `06`).
4. If transaction does not exist, submit with a fresh request identifier.
