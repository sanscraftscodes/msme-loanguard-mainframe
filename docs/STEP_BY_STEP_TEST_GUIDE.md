# MSME LoanGuard – Step-by-Step Test Guide
## End-to-End Pipeline Test: M1 → M2 → M3 → M4 → M5 + Dashboard

> [!IMPORTANT]
> Prerequisites: Zowe CLI authenticated (HTTP 200 from `zowe zosmf check status`).  
> All source uploaded and compiled per `docs/ZOWE_CONNECTION_GUIDE.md`.  
> Identity: **USERHLQ**. Never use USERHLQ.  
> Do NOT overwrite existing M1/M2 datasets or test evidence from prior runs.

---

## Phase 0 — Baseline Verification

### 0.1 Confirm Repository State
```powershell
cd c:\Users\HP\Downloads\MSME-LoanGuard-M1-M2_integrated-M3-M4-pack\MSME-LoanGuard-M1-M2_integrated
git status
git log --oneline -5
```
Expected: branch `feature/option-b-connected`, baseline commit present.

### 0.2 Confirm Config Identity
```powershell
Get-Content integration\configs\user-config.json | Select-String "Z727"
Get-Content .zos-config.json | Select-String "Z727"
```
Expected: All entries show **USERHLQ** (not USERHLQ).

### 0.3 Confirm Zowe Auth
```powershell
zowe zosmf check status
```
Expected: HTTP 200 with z/OSMF version and hostname. If HTTP 401 — stop, reauthenticate per `docs/ZOWE_CONNECTION_GUIDE.md` Section 3.

---

## Phase 1 — Dataset Allocation

### 1.1 Run ALLOCALL
```powershell
# Upload ALLOCALL.rexx
zowe files upload file-to-data-set "mainframe\rexx\ALLOCALL.rexx" `
  "USERHLQ.LNGUARD.REXX(ALLOCALL)" --binary false --rejectUnauthorized false

# Execute
zowe zos-tso issue command "EXEC 'USERHLQ.LNGUARD.REXX(ALLOCALL)'"
```

### 1.2 Verify Datasets
```powershell
zowe files list data-set "USERHLQ.LNGUARD.**"
```
Expected: SOURCE, COPYLIB, JCL, REXX, LOAD, LOAN.ACCOUNT, LOAN.TXN, REPAY.SCHEDULE all catalogued.

**Evidence**: Save output to `evidence/member1/allocall-$(Get-Date -Format yyyyMMdd).txt`

---

## Phase 2 — M1 Compile and Run

### 2.1 Upload M1 Sources
Follow `docs/ZOWE_CONNECTION_GUIDE.md` Section 5 for LNAPPVAL, GSTINCHK, GSTINCKF, GSTINGST, UWSCORE (use IBM/ZOS variants — see SOURCE_ASSESSMENT.md).

### 2.2 Compile M1
```powershell
# Upload compile JCL (existing from repository)
zowe files upload file-to-data-set "mainframe\jcl\member1\<COMPILE_JCL>.jcl" `
  "USERHLQ.LNGUARD.JCL(M1COMP)" --binary false --rejectUnauthorized false
$jobId = (zowe jobs submit data-set "USERHLQ.LNGUARD.JCL(M1COMP)" --rfd | ConvertFrom-Json).jobid
Write-Host "M1 compile job: $jobId"
```

### 2.3 Verify Compile
```powershell
zowe jobs view job-status-by-jobid $jobId
zowe jobs view spool-file-by-id $jobId --spool-file-name SYSPRINT | Select-String "RETURN CODE|MNOTE|ERROR"
```
**Pass Criteria**: CC 0000 or CC 0004 (warning). CC 0008+ = FAIL — do not proceed.

### 2.4 Run M1 Pipeline
```powershell
$runJobId = (zowe jobs submit data-set "USERHLQ.LNGUARD.JCL(M1RUN)" --rfd | ConvertFrom-Json).jobid
```
**Expected output counts** (from member1_manifest.json baseline):
- Applications: 500 input, 500 valid, 0 rejected
- GSTIN rows: 6,000 valid
- UW decisions: 169 approved, 294 conditional, 37 referred, 0 declined, 0 errors

**Evidence**: Save full spool to `evidence/member1/m1run-$(run_id)-$(job_id).txt`

---

## Phase 3 — M2 Compile and Run

### 3.1 Upload and Compile M2
Upload: LNJOIN_ZOS, LNSCHED_ZOS, LNDISB_ZOS, LNREPAY_ZOS, DATEUTIL, RPT201_ZOS, RPT202_ZOS, LNAUDIT_ZOS.
Compile JCL: use existing M2 compile deck from repository.

### 3.2 Run M2 Pipeline
Expected output (member2_manifest.json baseline):
- Joined records: 500
- Schedule rows: 5,052
- Disbursed: 169
- Disbursement exceptions: 331 (**RC 4 expected** — verify spool)
- Repayment rejects: 0

> [!WARNING]
> M2 locally produced **RC 4** on LNSCHED and LNDISB. This is a warning return code.
> Review spool to confirm it is not a suppressible informational message vs a real data issue.
> Do NOT relabel RC 4 as PASS without reading the exception records.

**Evidence**: Save to `evidence/member2/m2run-$(run_id)-$(job_id).txt`

### 3.3 Run SCHDCHK REXX
```powershell
zowe zos-tso issue command "EXEC 'USERHLQ.LNGUARD.REXX(SCHDCHK)'"
```
Expected: schedule counts match M2 output. No mismatches.

---

## Phase 4 — M3 (BLOCKED — DEC-M3-01)

> [!CAUTION]
> M3 is BLOCKED pending DEC-M3-01 scope decision (PDF invoice reconciliation vs handoff ledger audit).  
> Do NOT run M3 programs until scope is approved.  
> When unblocked, test per `tests/member3/test-matrix-m3.json`.

### 4.1 When DEC-M3-01 is approved
```powershell
# Upload M3 sources: INVNORM, GSTRECON, ITCRISK, CIRCCHK
# Submit PRCM3K (key prep)
# Submit PRCM3R (reconciliation)
# Submit PRCM3S (supplier risk)
# Run RECONSUM.rexx for verification
zowe zos-tso issue command "EXEC 'USERHLQ.LNGUARD.REXX(RECONSUM)'"
```
**Pass Criteria** (from M3 test matrix M3-TC-012):
- `matched + pr_only + mismatch = total_pr_records`
- Zero unaccounted records

---

## Phase 5 — M4 (PARTIAL — policy decisions pending)

> [!WARNING]
> M4 programs are test-interface implementations. Production policies are BLOCKED per DEC-M4-01 through DEC-M4-05.  
> Run only against isolated test datasets. Do NOT apply M4 output to production loan master.

### 5.1 Upload M4 Sources
Upload: DPDCLS, PROVCALC, EWSENG, ALRTMGR.

### 5.2 Compile M4
```powershell
zowe files upload file-to-data-set "mainframe\jcl\member4\PRCM4D.jcl" "USERHLQ.LNGUARD.JCL(PRCM4D)" --binary false --rejectUnauthorized false
$jobId = (zowe jobs submit data-set "USERHLQ.LNGUARD.JCL(PRCM4D)" --rfd | ConvertFrom-Json).jobid
```
Repeat for PRCM4P, PRCM4E, PRCM4A.

### 5.3 Test M4 Against Test Matrix
Run test cases from `tests/member4/test-matrix-m4.json`:
- M4-TC-001 through M4-TC-007: DPD boundary classification
- M4-TC-008: NPA hold test
- M4-TC-009: PROVCALC secured provision
- M4-TC-010 through M4-TC-012: EWS banding and alert rejection

**Evidence**: Save each test run spool to `evidence/member4/`.

---

## Phase 6 — M5 Compile and Run

### 6.1 Upload M5 Sources
Upload: PARMLOAD, AUDITGEN, RPTGEN, CTRLCHK.

### 6.2 Compile M5
```powershell
zowe files upload file-to-data-set "mainframe\jcl\member5\PRCM5C.jcl" "USERHLQ.LNGUARD.JCL(PRCM5C)" --binary false --rejectUnauthorized false
$compileJob = (zowe jobs submit data-set "USERHLQ.LNGUARD.JCL(PRCM5C)" --rfd | ConvertFrom-Json).jobid
Write-Host "M5 compile: $compileJob"
# Wait for completion
Start-Sleep -Seconds 60
zowe jobs view job-status-by-jobid $compileJob
```

**Pass Criteria**: All four programs compile CC 0000 or CC 0004.

### 6.3 Run PRMLOAD (Business Date Load)
```powershell
zowe files upload file-to-data-set "mainframe\jcl\member5\PRCM5A.jcl" "USERHLQ.LNGUARD.JCL(PRCM5A)" --binary false --rejectUnauthorized false
$m5Job = (zowe jobs submit data-set "USERHLQ.LNGUARD.JCL(PRCM5A)" --rfd | ConvertFrom-Json).jobid
zowe jobs view job-status-by-jobid $m5Job
```

**M5 Pass Criteria** (from test matrix M5-TC-001 through M5-TC-012):
- PARMLOAD: S903 abend if same date, RC 00 if new date
- CTRLCHK C1: Loan count matches AUDITGEN total
- CTRLCHK C2: Balance equation holds for all loans
- CTRLCHK C3: No duplicate TXN_IDs
- CTRLCHK C10: Pipeline-wide max RC ≤ 4

**Evidence**: Save full spool to `evidence/member5/prcm5a-$(date)-$(jobid).txt`

---

## Phase 7 — Full Daily Pipeline (MASTERJB)

> [!CAUTION]
> MASTERJB is submitted with **TYPRUN=HOLD**. Remove HOLD only after all individual member tests pass.  
> This job runs the entire M1 → M2 → M3(blocked) → M4(test) → M5 pipeline.

```powershell
# Remove TYPRUN=HOLD from MASTERJB.jcl, then:
zowe files upload file-to-data-set "mainframe\jcl\member5\MASTERJB.jcl" "USERHLQ.LNGUARD.JCL(MASTERJB)" --binary false --rejectUnauthorized false
$masterJob = (zowe jobs submit data-set "USERHLQ.LNGUARD.JCL(MASTERJB)" --rfd | ConvertFrom-Json).jobid
Write-Host "MASTERJB: $masterJob"

# Monitor all steps
Watch-Job:
  while ($true) {
    $status = zowe jobs view job-status-by-jobid $masterJob --rfd | ConvertFrom-Json
    Write-Host "$($status.status) @ $(Get-Date -Format HH:mm:ss)"
    if ($status.status -in @("OUTPUT","COMPLETED","FAILED")) { break }
    Start-Sleep -Seconds 30
  }
```

---

## Phase 8 — Dashboard Validation

### 8.1 Start Development Server
```powershell
cd dashboard
npm run dev
```
Open: `http://localhost:5173`

### 8.2 Verify All 15 Pages Load
Navigate to each route and confirm:
- [ ] `/` — Overview page shows KPI cards, online runtime blocker panel
- [ ] `/applications` — Baseline M1 summary (500/500/0) visible
- [ ] `/underwriting` — Decision bar chart (169/294/37/0) visible
- [ ] `/loan-book` — Loan inquiry form; in BATCH_SNAPSHOT mode returns error (expected until snapshot server is running)
- [ ] `/emi-schedules` — Schedule inquiry form
- [ ] `/collections` — Repayment form disabled with correct BATCH_SNAPSHOT warning
- [ ] `/disbursement` — 169 disbursed / 331 exceptions displayed
- [ ] `/gst-recon` — DEC-M3-01 blocker displayed
- [ ] `/supplier-risk` — Blocked message displayed
- [ ] `/asset-quality` — Classification table with DEC-M4-01 warning
- [ ] `/early-warning` — EWS band board
- [ ] `/alerts` — DEC-M4-04/M4-05/ARC-02 blockers displayed
- [ ] `/audit-trail` — Search form visible
- [ ] `/reports` — Report registry with 6 report cards
- [ ] `/job-console` — Zowe auth error displayed (expected — credentials expired)

### 8.3 Verify Zero Business Calculations in Browser
Inspect the built JavaScript bundle:
```powershell
# Search for any hardcoded EMI calculation or financial formula in JS bundle
Select-String -Path "dashboard\dist\assets\*.js" -Pattern "EMI|principal.*interest|overdue.*days" | Select-Object -First 10
```
Expected: No financial calculation formulas. All values come from API responses.

### 8.4 Verify DEMO DATA Banner
Every page must show the purple DemoDataBanner. If any page is missing it — that is a defect.

### 8.5 Build Production Bundle
```powershell
npm run build
# Check dist/ for output
Get-Item dashboard\dist\assets\*.js | Select-Object Name, Length
```
Expected: clean exit code 0, files in `dist/assets/`.

---

## Phase 9 — Evidence Capture and Completion Matrix

After all phases, update `docs/COMPLETION_MATRIX.md` with actual job IDs and return codes.

Evidence directory structure:
```
evidence/
  member1/   <- M1 compile + run spools
  member2/   <- M2 compile + run spools + SCHDCHK output
  member3/   <- (empty until DEC-M3-01 approved)
  member4/   <- M4 compile + test run spools
  member5/   <- M5 compile + PRCM5A + MASTERJB spools
  online/    <- (empty until DEC-ARC-01 approved)
```

---

## Phase 10 — Restart-After-Failure Protocol

If any step fails mid-run:
1. **Never resubmit a repayment** — query TXN by reference first
2. For batch ABEND: check SYSLOG for ABEND code, fix root cause, restart from the failed step (not from beginning)
3. For S903 on PARMLOAD: confirm business date in PARM member before releasing hold
4. For C1/C2 failure in CTRLCHK: investigate the balance discrepancy — do NOT suppress the control

```powershell
# Retrieve SYSLOG from job for ABEND investigation
zowe jobs view spool-file-by-id $failedJobId --spool-file-name SYSLOG
zowe jobs view spool-file-by-id $failedJobId --spool-file-name JESMSGLG
```
