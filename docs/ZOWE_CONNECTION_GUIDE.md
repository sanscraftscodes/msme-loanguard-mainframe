# MSME LoanGuard – Zowe Connection Guide
## Authenticating, Uploading, Compiling and Running on z/OS

> [!IMPORTANT]
> Identity for all operations: **USERHLQ**  
> Never use the stale HLQ **USERHLQ** that appears in old config files.  
> Both `integration/configs/user-config.json` and `.zos-config.json` have been updated to USERHLQ.

> [!CAUTION]
> Never overwrite existing M1/M2 source datasets or test evidence.  
> Always use an isolated test namespace and a new run ID.  
> Use `TYPRUN=HOLD` for new jobs until the JCL is reviewed.

---

## 1. Prerequisites

| Requirement | Minimum |
|---|---|
| Zowe CLI | 8.x installed (confirmed: 8.37.0 at `%APPDATA%\npm\zowe.ps1`) |
| z/OSMF host | `your-zosmf-host.example.com:10443` |
| z/OS user ID | USERHLQ (obtain current password from mainframe admin) |
| Node.js | 18+ (for Zowe CLI) |
| PowerShell | 5.1+ (Windows) |

---

## 2. Check Zowe Profile

```powershell
# Check current Zowe config
zowe config list

# Verify profile points to correct host
zowe config get zosmf.basePath
```

Expected output includes `your-zosmf-host.example.com:10443`.

---

## 3. Authenticate (Credentials Expired — HTTP 401)

The current session shows HTTP 401. To reauthenticate:

```powershell
# Update password in Zowe secure credential store
zowe config secure

# Or update specific profile credential
zowe auth login apiml --host your-zosmf-host.example.com --port 10443 --user USERHLQ --rejectUnauthorized false
```

After updating, verify:
```powershell
zowe zosmf check status
```

Expected: `{"zosmf_version":"...","zosmf_hostname":"..."}` with HTTP 200.

---

## 4. Allocate Datasets

Run the ALLOCALL REXX utility **after** reauthenticating:

```powershell
# Upload ALLOCALL.rexx to mainframe REXX PDS
zowe files upload file-to-data-set `
  "mainframe\rexx\ALLOCALL.rexx" `
  "USERHLQ.LNGUARD.REXX(ALLOCALL)" `
  --binary false --rejectUnauthorized false

# Execute ALLOCALL on mainframe
zowe zos-tso issue command "EXEC 'USERHLQ.LNGUARD.REXX(ALLOCALL)'"
```

Datasets to be allocated (confirmed in ALLOCALL.rexx):

| Dataset | Type | RECFM | LRECL | Purpose |
|---|---|---|---|---|
| `USERHLQ.LNGUARD.SOURCE` | PDS | FB | 80 | COBOL source members |
| `USERHLQ.LNGUARD.COPYLIB` | PDS | FB | 80 | Copybooks |
| `USERHLQ.LNGUARD.JCL` | PDS | FB | 80 | JCL members |
| `USERHLQ.LNGUARD.REXX` | PDS | FB | 80 | REXX scripts |
| `USERHLQ.LNGUARD.LOAD` | PDSE | U | 0 | Load modules |
| `USERHLQ.LNGUARD.LOAN.ACCOUNT` | PS | FB | 400 | Loan master (input) |
| `USERHLQ.LNGUARD.LOAN.TXN` | PS | FB | 200 | Transactions (input) |
| `USERHLQ.LNGUARD.REPAY.SCHEDULE` | PS | FB | 200 | Repayment schedules |

---

## 5. Upload Source Files

### Upload all COBOL sources
```powershell
$SourceMap = @{
  # Member 1 — use IBM/ZOS variants (approved compile targets)
  "LNAPPVAL" = "mainframe\cobol\member1\LNAPPVAL-IBM.cbl"
  "GSTINCHK" = "mainframe\cobol\member1\GSTINCHK.cbl"
  "GSTINCKF" = "mainframe\cobol\member1\GSTINCKF.cbl"
  "GSTINGST" = "mainframe\cobol\member1\GSTINGST-IBM.cbl"
  "UWSCORE"  = "mainframe\cobol\member1\UWSCORE_ZOS.cbl"
  # Member 2
  "LNJOIN"   = "mainframe\cobol\member2\LNJOIN_ZOS.cbl"
  "LNSCHED"  = "mainframe\cobol\member2\LNSCHED_ZOS.cbl"
  "LNDISB"   = "mainframe\cobol\member2\LNDISB_ZOS.cbl"
  "LNREPAY"  = "mainframe\cobol\member2\LNREPAY_ZOS.cbl"
  "DATEUTIL" = "mainframe\cobol\member2\DATEUTIL.cbl"
  "RPT201"   = "mainframe\cobol\member2\RPT201_ZOS.cbl"
  "RPT202"   = "mainframe\cobol\member2\RPT202_ZOS.cbl"
  "LNAUDIT"  = "mainframe\cobol\member2\LNAUDIT_ZOS.cbl"
  # Member 3
  "INVNORM"  = "mainframe\cobol\member3\INVNORM.cbl"
  "GSTRECON" = "mainframe\cobol\member3\GSTRECON.cbl"
  "ITCRISK"  = "mainframe\cobol\member3\ITCRISK.cbl"
  "CIRCCHK"  = "mainframe\cobol\member3\CIRCCHK.cbl"
  # Member 4
  "DPDCLS"   = "mainframe\cobol\member4\DPDCLS.cbl"
  "PROVCALC" = "mainframe\cobol\member4\PROVCALC.cbl"
  "EWSENG"   = "mainframe\cobol\member4\EWSENG.cbl"
  "ALRTMGR"  = "mainframe\cobol\member4\ALRTMGR.cbl"
  # Member 5
  "PARMLOAD" = "mainframe\cobol\member5\PARMLOAD.cbl"
  "AUDITGEN" = "mainframe\cobol\member5\AUDITGEN.cbl"
  "RPTGEN"   = "mainframe\cobol\member5\RPTGEN.cbl"
  "CTRLCHK"  = "mainframe\cobol\member5\CTRLCHK.cbl"
}

foreach ($member in $SourceMap.Keys) {
  $localPath = $SourceMap[$member]
  Write-Host "Uploading $member from $localPath"
  zowe files upload file-to-data-set $localPath "USERHLQ.LNGUARD.SOURCE($member)" `
    --binary false --rejectUnauthorized false
}
```

### Upload copybooks
```powershell
$CopyMap = @{
  "CPYJOIN" = "mainframe\copybooks\member2\CPYJOIN.cpy"
  "CPYLMST" = "mainframe\copybooks\member2\CPYLMST.cpy"
  "CPYLTXN" = "mainframe\copybooks\member2\CPYLTXN.cpy"
  "CPYSCHD" = "mainframe\copybooks\member2\CPYSCHD.cpy"
  "CPYRECN" = "mainframe\copybooks\CPYRECN.cpy"
  "CPYSUPP" = "mainframe\copybooks\CPYSUPP.cpy"
  "CPYCLAS" = "mainframe\copybooks\CPYCLAS.cpy"
  "CPYPROV" = "mainframe\copybooks\CPYPROV.cpy"
  "CPYEWS"  = "mainframe\copybooks\CPYEWS.cpy"
  "CPYALRT" = "mainframe\copybooks\CPYALRT.cpy"
  "CPYPARM" = "mainframe\copybooks\CPYPARM.cpy"
  "CPYAUDT" = "mainframe\copybooks\CPYAUDT.cpy"
  "CPYCTRL" = "mainframe\copybooks\CPYCTRL.cpy"
}

foreach ($mbr in $CopyMap.Keys) {
  zowe files upload file-to-data-set $CopyMap[$mbr] "USERHLQ.LNGUARD.COPYLIB($mbr)" `
    --binary false --rejectUnauthorized false
}
```

---

## 6. Submit and Monitor Compile Jobs

```powershell
# Upload M5 compile JCL
zowe files upload file-to-data-set "mainframe\jcl\member5\PRCM5C.jcl" `
  "USERHLQ.LNGUARD.JCL(PRCM5C)" --binary false --rejectUnauthorized false

# Submit (remove TYPRUN=HOLD first if present)
$jobId = (zowe jobs submit data-set "USERHLQ.LNGUARD.JCL(PRCM5C)" --rfd | ConvertFrom-Json).jobid
Write-Host "Submitted as: $jobId"

# Wait for completion
Start-Sleep -Seconds 30
zowe jobs view job-status-by-jobid $jobId

# View JESMSGLG spool (compilation messages)
zowe jobs view spool-file-by-id $jobId --spool-file-name JESMSGLG
```

> [!NOTE]
> A return code of **CC 0000** = clean compile.  
> **CC 0004** = warning (informational messages) — review spool but may proceed.  
> **CC 0008** or higher = error — do NOT link-edit; fix COBOL source first.

---

## 7. Download and Preserve Evidence

```powershell
# Download compile spool to evidence directory
$runId = "T$(Get-Date -Format 'yyMMdd')A"
zowe jobs view all-spool-content $jobId > "evidence\member5\compile-$runId-$jobId.txt"

# Download job output for MASTERJB
zowe jobs view all-spool-content $masterJobId > "evidence\member5\masterjb-$runId-$masterJobId.txt"
```

---

## 8. Verify Dataset Contents After Upload

```powershell
# List members in SOURCE PDS
zowe files list members "USERHLQ.LNGUARD.SOURCE"

# Check a specific member exists
zowe files view data-set "USERHLQ.LNGUARD.SOURCE(PARMLOAD)" | Select-Object -First 5
```

---

## 9. Run MASTERJB (Daily Batch Pipeline)

```powershell
# Upload MASTERJB (remove TYPRUN=HOLD first — this is a full daily pipeline!)
# CAUTION: Review JCL and all dataset names before submitting
zowe files upload file-to-data-set "mainframe\jcl\member5\MASTERJB.jcl" `
  "USERHLQ.LNGUARD.JCL(MASTERJB)" --binary false --rejectUnauthorized false

# Submit
$masterJobId = (zowe jobs submit data-set "USERHLQ.LNGUARD.JCL(MASTERJB)" --rfd | ConvertFrom-Json).jobid

# Monitor steps
zowe jobs view job-status-by-jobid $masterJobId
zowe jobs view all-spool-content $masterJobId | Select-String "RC=|ABEND|STEP"
```

---

## 10. Run SCHDCHK REXX (M2 Schedule Verification)

```powershell
zowe files upload file-to-data-set "mainframe\rexx\SCHDCHK.rexx" `
  "USERHLQ.LNGUARD.REXX(SCHDCHK)" --binary false --rejectUnauthorized false
zowe zos-tso issue command "EXEC 'USERHLQ.LNGUARD.REXX(SCHDCHK)'"
```

---

## Troubleshooting

| Symptom | Cause | Resolution |
|---|---|---|
| HTTP 401 on any Zowe command | Credentials expired | `zowe auth login apiml` or `zowe config secure` |
| `BPXP014I` during upload | RACF permission on dataset | Contact mainframe admin for `USERHLQ.LNGUARD.**` ALTER authority |
| CC 0008 on compile | COBOL syntax or copybook error | View `SYSPRINT` DD in spool |
| `DFSORT ABEND` | Mismatch between SORT fields and RECFM/LRECL | Verify dataset DCB against DFSORT SYSIN |
| `S903` on PARMLOAD | Same-date rerun attempted | Change business date in PARM member or confirm rerun is intentional |
| Dataset already catalogued | Previous test run left output | Use `DISP=(NEW,CATLG,DELETE)` with a unique run-qualified DSN |
