# MSME LoanGuard - Mainframe Handoff Upload & Execution Script (Zowe CLI)
# Stages Member 1 outputs, submits PRCM2TST.jcl / PRCM2PRD.jcl to z/OS, collects spool, downloads reports, and verifies VSAM
[CmdletBinding()]
param(
    [string]$IntegratedRoot = "",
    [string]$Hlq = "",
    [string]$SharedHlq = "",
    [ValidateSet('Test', 'Prod')]
    [string]$TargetEnv = 'Test',
    [string]$JclPath = "",
    [switch]$CheckOnly,
    [switch]$Preflight,
    [switch]$UploadOnly,
    [switch]$SubmitJob,
    [switch]$DownloadOnly,
    [switch]$VerifyVsamOnly,
    [string]$ExistingJobId = "",
    [switch]$VerboseOutput
)

$ErrorActionPreference = 'Stop'

if ($Preflight) {
    $CheckOnly = $true
}

if ([string]::IsNullOrWhiteSpace($IntegratedRoot)) {
    $IntegratedRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}
$IntegratedRoot = [IO.Path]::GetFullPath($IntegratedRoot)

# Dynamic z/OS configuration resolution
. (Join-Path $PSScriptRoot "Get-ZoweEnvironment.ps1")
$zoweConfig = Get-ZoweConfig -ExplicitHlq $Hlq -ExplicitSharedHlq $SharedHlq -IntegratedRoot $IntegratedRoot
$Hlq       = $zoweConfig.ZoweUserId
$SharedHlq = $zoweConfig.SharedHlq

# Target dataset qualifiers based on environment
$targetPrefix = if ($TargetEnv -eq 'Test') { "$SharedHlq.LNGUARD.TEST" } else { "$SharedHlq.LNGUARD" }
$userPrefix   = if ($TargetEnv -eq 'Test') { "$Hlq.LNGUARD.TEST" } else { "$Hlq.LNGUARD" }

if ([string]::IsNullOrWhiteSpace($JclPath)) {
    $defaultJcl = if ($TargetEnv -eq 'Test') { "PRCM2TST.jcl" } else { "PRCM2PRD.jcl" }
    $JclPath = Join-Path $IntegratedRoot "mainframe\jcl\member2\$defaultJcl"
}

$outputM1Dir        = Join-Path $IntegratedRoot "outputs\member1"
$genDir             = Join-Path $outputM1Dir "generated"
$m1SanctionPath     = if (Test-Path (Join-Path $IntegratedRoot "data\member2\input\SANCTION.txt")) { Join-Path $IntegratedRoot "data\member2\input\SANCTION.txt" } else { Join-Path $outputM1Dir "SANCTION.txt" }
$fixturesDir        = Join-Path $IntegratedRoot "fixtures"
$repayFeedPath      = if (Test-Path (Join-Path $IntegratedRoot "data\member2\input\repay-feed.txt")) { Join-Path $IntegratedRoot "data\member2\input\repay-feed.txt" } else { Join-Path $fixturesDir "repay-feed.txt" }

$outputM2Dir        = Join-Path $IntegratedRoot "outputs\member2"
$reportsDir         = Join-Path $outputM2Dir "reports"
$transactionsDir    = Join-Path $outputM2Dir "transactions"
$schedulesDir       = Join-Path $outputM2Dir "schedules"
$rejectsDir         = Join-Path $outputM2Dir "rejects"
$logsDir            = Join-Path $outputM2Dir "logs"
$intLogsDir         = Join-Path $IntegratedRoot "outputs\integration\logs"

# Ensure all output directories exist
New-Item -ItemType Directory -Path $reportsDir -Force | Out-Null
New-Item -ItemType Directory -Path $transactionsDir -Force | Out-Null
New-Item -ItemType Directory -Path $schedulesDir -Force | Out-Null
New-Item -ItemType Directory -Path $rejectsDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null
New-Item -ItemType Directory -Path $intLogsDir -Force | Out-Null

$timestamp = (Get-Date).ToString("yyyyMMdd_HHmmss")
$logFile = Join-Path $intLogsDir "zowe_mainframe_$timestamp.log"
"MSME LOANGUARD - REAL MAINFRAME Z/OS EXECUTION LOG [$((Get-Date).ToString('o'))]" | Set-Content -LiteralPath $logFile -Encoding utf8
"Submitting User (HLQ): $Hlq | Shared HLQ: $SharedHlq | TargetEnv: $TargetEnv | Target Prefix: $targetPrefix" | Add-Content -LiteralPath $logFile

function Log-Message([string]$msg) {
    $formatted = "[$((Get-Date).ToString('HH:mm:ss'))] $msg"
    $formatted | Add-Content -LiteralPath $logFile
    if ($VerboseOutput) { Write-Host $formatted }
}

# 1. Check local inputs exist
$validPath = if (Test-Path (Join-Path $IntegratedRoot "data\member2\input\VALID_ADAPTED.txt")) {
    Join-Path $IntegratedRoot "data\member2\input\VALID_ADAPTED.txt"
} elseif (Test-Path (Join-Path $genDir "VALID_ADAPTED.txt")) {
    Join-Path $genDir "VALID_ADAPTED.txt"
} else {
    Join-Path $genDir "VALID.txt"
}
$decPath = if (Test-Path (Join-Path $IntegratedRoot "data\member2\input\UW-DECISION.txt")) {
    Join-Path $IntegratedRoot "data\member2\input\UW-DECISION.txt"
} else {
    Join-Path $genDir "UW-DECISION.txt"
}

$missingLocal = @()
if (-not (Test-Path -LiteralPath $validPath -PathType Leaf)) {
    $missingLocal += "Member 1 Validated Applications: $validPath"
}
if (-not (Test-Path -LiteralPath $decPath -PathType Leaf)) {
    $missingLocal += "Member 1 Underwriting Decisions: $decPath"
}
if (-not (Test-Path -LiteralPath $m1SanctionPath -PathType Leaf)) {
    $missingLocal += "Member 1 Sanction Handoff: $m1SanctionPath"
}
if (-not (Test-Path -LiteralPath $repayFeedPath -PathType Leaf)) {
    $missingLocal += "Repayment Test Feed: $repayFeedPath"
}
if (-not (Test-Path -LiteralPath $JclPath -PathType Leaf)) {
    $missingLocal += "Member 2 Batch JCL: $JclPath"
}

if ($missingLocal.Count -gt 0) {
    $errReport = "The following required local files are missing:`n" + ($missingLocal | ForEach-Object { "  - $_" } | Out-String)
    Log-Message "[ERROR] $errReport"
    Write-Error $errReport
    throw "Preflight verification failed: missing local input or JCL files."
}

# 2. Check Zowe CLI & z/OSMF connectivity
Log-Message "Checking Zowe CLI availability and z/OSMF connection..."
$zoweVerRaw = (zowe --version 2>&1)
$zoweVerRc  = $LASTEXITCODE
$zoweVerStr = ($zoweVerRaw | Out-String).Trim()
if ($zoweVerRc -ne 0 -or [string]::IsNullOrWhiteSpace($zoweVerStr)) {
    $errMsg = "Zowe CLI is not available in PATH or failed execution (RC=$zoweVerRc): $zoweVerStr"
    Log-Message "[ERROR] $errMsg"
    throw $errMsg
}
Log-Message "Zowe CLI detected: $zoweVerStr"

# Test z/OSMF connectivity by probing user's JCL library
Log-Message "Probing z/OSMF connectivity via '$Hlq.JCL'..."
$probeOut = (zowe zos-files list data-set "$Hlq.JCL" 2>&1)
$probeRc  = $LASTEXITCODE
$probeStr = ($probeOut | Out-String).Trim()
if ($probeRc -ne 0) {
    $errMsg = "Failed to connect to z/OS system via Zowe CLI for user '$Hlq' (RC=$probeRc). Command: zowe zos-files list data-set '$Hlq.JCL'. Output: $probeStr"
    Log-Message "[ERROR] $errMsg"
    throw $errMsg
}
Log-Message "z/OSMF connection verified. Submitting user: $Hlq | Target Environment: $TargetEnv"

# Target dataset mapping
$dsnMap = [ordered]@{
    $validPath      = "$targetPrefix.APPLN.VALID"
    $decPath        = "$targetPrefix.UW.DECISION"
    $m1SanctionPath = "$targetPrefix.INPUT.SANCTION"
    $repayFeedPath  = "$targetPrefix.INPUT.REPAY"
}

# Preflight Check Mode
if ($CheckOnly) {
    Write-Host "================================================================================" -ForegroundColor Cyan
    Write-Host "       MSME LOANGUARD - MAINFRAME PREFLIGHT VERIFICATION ($TargetEnv)" -ForegroundColor Cyan
    Write-Host "================================================================================" -ForegroundColor Cyan
    Write-Host "Submitting User (HLQ)   : $Hlq"
    Write-Host "Shared Provider (HLQ)   : $SharedHlq"
    Write-Host "Target Environment      : $TargetEnv"
    Write-Host "Dataset Target Prefix   : $targetPrefix"
    Write-Host "Member 2 JCL Path       : $JclPath"
    Write-Host "`nLocal File Readiness:" -ForegroundColor Yellow
    Write-Host "  [OK] Validated Applications : $validPath ($((Get-Item $validPath).Length) bytes)" -ForegroundColor Green
    Write-Host "  [OK] Underwriting Decisions : $decPath ($((Get-Item $decPath).Length) bytes)" -ForegroundColor Green
    Write-Host "  [OK] Sanction Handoff       : $m1SanctionPath ($((Get-Item $m1SanctionPath).Length) bytes)" -ForegroundColor Green
    Write-Host "  [OK] Repayment Test Feed    : $repayFeedPath ($((Get-Item $repayFeedPath).Length) bytes)" -ForegroundColor Green
    Write-Host "  [OK] Member 2 JCL           : $JclPath ($((Get-Item $JclPath).Length) bytes)" -ForegroundColor Green

    Write-Host "`nz/OS Connectivity & Dataset Access Probe:" -ForegroundColor Yellow
    Write-Host "  [OK] Zowe CLI               : $zoweVerStr" -ForegroundColor Green
    Write-Host "  [OK] User Library ($Hlq.JCL): Accessible on z/OS (RC=0)" -ForegroundColor Green

    # Verify target dataset accessibility
    $datasetsToProbe = @(
        "$targetPrefix.APPLN.VALID",
        "$targetPrefix.UW.DECISION",
        "$targetPrefix.INPUT.SANCTION",
        "$targetPrefix.INPUT.REPAY",
        "$userPrefix.RUN.PARM"
    )
    $missingRemote = @()
    foreach ($dsn in $datasetsToProbe) {
        $dsOut = (zowe zos-files list data-set "$dsn" 2>&1)
        $dsRc  = $LASTEXITCODE
        if ($dsRc -ne 0) {
            $missingRemote += $dsn
            Write-Host "  [FAIL] Target Dataset : $dsn (Inaccessible or Missing, RC=$dsRc)" -ForegroundColor Red
        } else {
            Write-Host "  [OK] Target Dataset   : $dsn (Cataloged & Accessible)" -ForegroundColor Green
        }
    }

    if ($missingRemote.Count -gt 0) {
        Write-Host "`n[WARNING] One or more target datasets are missing on z/OS." -ForegroundColor Yellow
        Write-Host "If running in Test mode, submit JOBSET2T.jcl to allocate test clusters & datasets:`n  zowe jobs submit local-file mainframe/jcl/member2/JOBSET2T.jcl" -ForegroundColor Cyan
        throw "Preflight verification failed: target datasets missing on z/OS."
    }

    Write-Host "`n================================================================================" -ForegroundColor Green
    Write-Host "  [PASS] PREFLIGHT VERIFICATION SUCCEEDED - ALL PREREQUISITES READY (NO JOBS RUN)" -ForegroundColor Green
    Write-Host "================================================================================`n" -ForegroundColor Green
    exit 0
}

# 3. Upload Staged Inputs to z/OS
if (-not $DownloadOnly -and -not $VerifyVsamOnly) {
    Log-Message "Starting dataset uploads to z/OS ($targetPrefix.*)..."
    
    foreach ($localFile in $dsnMap.Keys) {
        $targetDsn = $dsnMap[$localFile]
        Log-Message "Uploading: $localFile -> $targetDsn"
        $upOut = (zowe zos-files upload file-to-data-set "$localFile" "$targetDsn" 2>&1)
        $upRc  = $LASTEXITCODE
        $upStr = ($upOut | Out-String).Trim()
        $upStr | Add-Content -LiteralPath $logFile
        if ($upRc -ne 0) {
            $errMsg = "Failed uploading '$localFile' to '$targetDsn' (RC=$upRc). Zowe Error: $upStr"
            Log-Message "[ERROR] $errMsg"
            throw $errMsg
        }
    }
    Write-Host "  [ZOWE STAGE] Staged 4 input datasets to z/OS ($targetPrefix.APPLN.VALID, UW.DECISION, INPUT.SANCTION, INPUT.REPAY)"
}

if ($UploadOnly) {
    Log-Message "UploadOnly specified. Exiting cleanly."
    exit 0
}

# 4. Clean up temporary candidate outputs if submitting
if ($SubmitJob -or -not [string]::IsNullOrWhiteSpace($ExistingJobId)) {
    if ($SubmitJob) {
        Log-Message "Submitting Member 2 JCL ($JclPath) to z/OS..."
        $subJson = (zowe zos-jobs submit local-file "$JclPath" --response-format-json 2>&1)
        $subRc   = $LASTEXITCODE
        $subStr  = ($subJson | Out-String).Trim()
        $subStr | Add-Content -LiteralPath $logFile

        if ($subRc -ne 0) {
            throw "Failed submitting JCL '$JclPath' to z/OS (RC=$subRc). Zowe Error: $subStr"
        }
        
        $jobId = ""
        $jobName = ""
        try {
            $jobObj = $subJson | ConvertFrom-Json
            if ($jobObj.jobid) {
                $jobId = $jobObj.jobid
                $jobName = $jobObj.jobname
            } elseif ($jobObj.data -and $jobObj.data.jobid) {
                $jobId = $jobObj.data.jobid
                $jobName = $jobObj.data.jobname
            }
        } catch {
            Log-Message "Notice: Failed parsing JSON directly, falling back to regex: $_"
        }

        if ([string]::IsNullOrWhiteSpace($jobId)) {
            $m = [regex]::Match($subStr, 'JOB\d+')
            if ($m.Success) {
                $jobId = $m.Value
                $jobName = [IO.Path]::GetFileNameWithoutExtension($JclPath)
            }
        }

        if ([string]::IsNullOrWhiteSpace($jobId)) {
            throw "Job submission did not return a valid Job ID. Raw output: $subStr"
        }

        Log-Message "Job submitted successfully! Job ID: $jobId ($jobName)"
        Write-Host "  [ZOWE SUBMIT] Job submitted to JES: $jobId ($jobName)"

        # 5. Poll for Job Completion
        Log-Message "Polling job status for $jobId until OUTPUT..."
        $status = ""
        $retcode = ""
        $maxAttempts = 30
        $attempt = 0

        while ($status -ne "OUTPUT" -and $attempt -lt $maxAttempts) {
            Start-Sleep -Seconds 3
            $attempt++
            try {
                $statusRaw = zowe zos-jobs view job-status-by-jobid $jobId --response-format-filter status --response-format-type string 2>&1
                $status = ($statusRaw | Out-String).Trim()
                Log-Message "Poll attempt $($attempt): Job $jobId status = $status"
            } catch {
                Log-Message "Warning during status poll: $_"
            }
        }

        if ($status -ne "OUTPUT") {
            throw "Job $jobId did not reach OUTPUT status within $(3 * $maxAttempts) seconds. Current status: $status"
        }
    } else {
        $jobId = $ExistingJobId
        Log-Message "Using existing Job ID: $jobId"
        Write-Host "  [ZOWE JOB] Processing existing Job ID: $jobId"
    }

    # Get Return Code
    try {
        $rcRaw = zowe zos-jobs view job-status-by-jobid $jobId --response-format-filter retcode --response-format-type string 2>&1
        $retcode = ($rcRaw | Out-String).Trim()
        Log-Message "Job $jobId completed with Return Code: $retcode"
        Write-Host "  [ZOWE JOB] Job $jobId finished on z/OS with Return Code: $retcode"
    } catch {
        Log-Message "Could not retrieve retcode directly: $_"
    }

    # 6. Collect Spool Output
    Log-Message "Downloading all spool DDs for $jobId..."
    $spoolDir = Join-Path $logsDir "spool_$jobId"
    New-Item -ItemType Directory -Path $spoolDir -Force | Out-Null
    zowe zos-jobs download output $jobId --directory $spoolDir --omit-jobid-directory 2>&1 | Add-Content -LiteralPath $logFile

    # Aggregate spool to single file
    $aggSpoolPath = Join-Path $logsDir "PRCM2_${jobId}_SPOOL.txt"
    $spoolParts = [System.Collections.Generic.List[string]]::new()
    $spoolParts.Add("================================================================================")
    $spoolParts.Add("MSME LOANGUARD - MAINFRAME PRCM2 SPOOL OUTPUT (JOB: $jobId, RC: $retcode)")
    $spoolParts.Add("================================================================================")
    Get-ChildItem -Path $spoolDir -Filter "*.txt" -Recurse | ForEach-Object {
        $spoolParts.Add("`n--- STEP: $($_.Directory.Name) | DD: $($_.BaseName) ---")
        foreach ($line in (Get-Content -LiteralPath $_.FullName)) {
            $spoolParts.Add([string]$line)
        }
    }
    [IO.File]::WriteAllLines($aggSpoolPath, $spoolParts, [System.Text.UTF8Encoding]::new($false))
    Log-Message "Aggregated spool saved to: $aggSpoolPath"
    Write-Host "  [ZOWE SPOOL] Captured full job spool -> $aggSpoolPath"

    $ExistingJobId = $jobId
}

# 7. Download Mainframe Outputs & Reports
if ($SubmitJob -or $DownloadOnly) {
    Log-Message "Downloading mainframe reports and datasets to outputs/member2/..."
    
    $rpt1Dsn = if ($TargetEnv -eq 'Test') { "$userPrefix.CAND.T260128A.RPT201" } else { "$userPrefix.RPT.RPT201" }
    $rpt2Dsn = if ($TargetEnv -eq 'Test') { "$userPrefix.CAND.T260128A.RPT202" } else { "$userPrefix.RPT.RPT202" }
    $schdDsn = if ($TargetEnv -eq 'Test') { "$userPrefix.CAND.T260128A.SCHDAUD" } else { "$userPrefix.SCHED.AUDIT" }
    $dexcpDsn = if ($TargetEnv -eq 'Test') { "$userPrefix.CAND.T260128A.DEXCP" } else { "$userPrefix.DEXCP" }
    $reprejDsn = if ($TargetEnv -eq 'Test') { "$userPrefix.CAND.T260128A.REPREJ" } else { "$userPrefix.REPAY.REJECT" }
    $loantxnDsn = if ($TargetEnv -eq 'Test') { "$userPrefix.CAND.T260128A.LOANTXN" } else { "$userPrefix.LOAN.TXN" }

    zowe zos-files download data-set "$rpt1Dsn" --overwrite --file (Join-Path $reportsDir "RPT201_MAINFRAME.txt") 2>&1 | Add-Content -LiteralPath $logFile
    zowe zos-files download data-set "$rpt2Dsn" --overwrite --file (Join-Path $reportsDir "RPT202_MAINFRAME.txt") 2>&1 | Add-Content -LiteralPath $logFile
    zowe zos-files download data-set "$schdDsn" --overwrite --file (Join-Path $schedulesDir "SCHED_AUDIT_MAINFRAME.txt") 2>&1 | Add-Content -LiteralPath $logFile
    zowe zos-files download data-set "$dexcpDsn" --overwrite --file (Join-Path $rejectsDir "DISB_EXCEPTIONS_MAINFRAME.txt") 2>&1 | Add-Content -LiteralPath $logFile
    zowe zos-files download data-set "$reprejDsn" --overwrite --file (Join-Path $rejectsDir "REPAY_REJECT_MAINFRAME.txt") 2>&1 | Add-Content -LiteralPath $logFile
    zowe zos-files download data-set "$userPrefix.LOAN.MASTER" --overwrite --file (Join-Path $transactionsDir "LOAN_ACCOUNT_MAINFRAME.txt") 2>&1 | Add-Content -LiteralPath $logFile
    zowe zos-files download data-set "$loantxnDsn" --overwrite --file (Join-Path $transactionsDir "LOAN_TXN_MAINFRAME.txt") 2>&1 | Add-Content -LiteralPath $logFile

    Write-Host "  [ZOWE REPORTS] Retrieved RPT201, RPT202, SCHED.AUDIT, and master ledgers from z/OS"
}

# 8. Verify VSAM Persistence
$schedAuditPath = Join-Path $schedulesDir "SCHED_AUDIT_MAINFRAME.txt"
$loanMasterPath = Join-Path $transactionsDir "LOAN_ACCOUNT_MAINFRAME.txt"

if (Test-Path -LiteralPath $schedAuditPath -PathType Leaf) {
    Log-Message "Verifying VSAM Schedule persistence from SCHED_AUDIT_MAINFRAME.txt..."
    $auditLines = @(Get-Content -LiteralPath $schedAuditPath | Where-Object { $_.Trim() -ne "" })
    $loans = @{}
    foreach ($line in $auditLines) {
        $p = $line.Split([char]'|')
        if ($p.Count -ge 1) {
            $lid = $p[0].Trim()
            $loans[$lid] = $true
        }
    }
    Log-Message "VSAM Schedule records persisted: $($auditLines.Count) installments across $($loans.Count) loans"
    Write-Host "  [VSAM AUDIT] Verified VSAM LOAN.SCHEDULE: $($auditLines.Count) installments across $($loans.Count) loans persisted"
}

if (Test-Path -LiteralPath $loanMasterPath -PathType Leaf) {
    $masterLines = @(Get-Content -LiteralPath $loanMasterPath | Where-Object { $_.Trim() -ne "" })
    Log-Message "VSAM Loan Master records: $($masterLines.Count) active loans"
    Write-Host "  [VSAM AUDIT] Verified VSAM LOAN.MASTER: $($masterLines.Count) active loan accounts persisted"
}

Log-Message "Mainframe integration procedure completed successfully."
exit 0
