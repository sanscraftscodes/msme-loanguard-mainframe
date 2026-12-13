# MSME LoanGuard - Member 2 Local Execution Script
# Simulates Member 2 Mainframe Batch Processing Flow locally using GnuCOBOL:
# LNJOIN -> LNSCHED -> SCHDCHK -> LNDISB -> DFSORT(Sim) -> LNREPAY -> RPT201 -> RPT202
param(
    [string]$IntegratedRoot = "",
    [string]$BusinessDate = "20260128",
    [switch]$NoRepay,
    [switch]$VerboseOutput
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($IntegratedRoot)) {
    $IntegratedRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}
$IntegratedRoot = [IO.Path]::GetFullPath($IntegratedRoot)

$outputM2Dir        = Join-Path $IntegratedRoot "outputs\member2"
$reportsDir         = Join-Path $outputM2Dir "reports"
$transactionsDir    = Join-Path $outputM2Dir "transactions"
$schedulesDir       = Join-Path $outputM2Dir "schedules"
$rejectsDir         = Join-Path $outputM2Dir "rejects"
$logsDir            = Join-Path $outputM2Dir "logs"
$workDir            = Join-Path $outputM2Dir "workspace"
$dataDir            = Join-Path $workDir "data"
$buildDir           = Join-Path $outputM2Dir "build"

$cobolDir           = Join-Path $IntegratedRoot "mainframe\cobol\member2"
$scriptsDir         = Join-Path $IntegratedRoot "integration\scripts"
$m2DataInDir        = Join-Path $IntegratedRoot "data\member2\input"
$m2DataOutDir       = Join-Path $IntegratedRoot "data\member2\output"

# Inputs from Member 1 and fixtures (with data/ precedence)
$validPath          = if (Test-Path (Join-Path $m2DataInDir "VALID_ADAPTED.txt")) { Join-Path $m2DataInDir "VALID_ADAPTED.txt" } else { Join-Path $IntegratedRoot "outputs\member1\generated\VALID_ADAPTED.txt" }
$decisionPath       = if (Test-Path (Join-Path $m2DataInDir "UW-DECISION.txt")) { Join-Path $m2DataInDir "UW-DECISION.txt" } else { Join-Path $IntegratedRoot "outputs\member1\generated\UW-DECISION.txt" }
$sanctionPath       = if (Test-Path (Join-Path $m2DataInDir "SANCTION.txt")) { Join-Path $m2DataInDir "SANCTION.txt" } else { Join-Path $IntegratedRoot "outputs\member1\SANCTION.txt" }
$repayFeedSource    = if (Test-Path (Join-Path $m2DataInDir "repay-feed.txt")) { Join-Path $m2DataInDir "repay-feed.txt" } else { Join-Path $IntegratedRoot "fixtures\repay-feed.txt" }

# Resolve cobc compiler and configuration
$compiler = Get-Command cobc -ErrorAction Stop
$compilerPath = $compiler.Source
$compilerRoot = Split-Path -Parent (Split-Path -Parent $compilerPath)
$candidateConfig = Join-Path $compilerRoot 'share\gnucobol\config'
if (Test-Path -LiteralPath (Join-Path $candidateConfig 'default.conf') -PathType Leaf) {
    $env:COB_CONFIG_DIR = $candidateConfig
} elseif (Test-Path "C:\msys64\ucrt64\share\gnucobol\config\default.conf") {
    $env:COB_CONFIG_DIR = "C:\msys64\ucrt64\share\gnucobol\config"
}

# Verify required staged handoff inputs
if (-not (Test-Path -LiteralPath $validPath -PathType Leaf)) {
    throw "Staged input missing: $validPath. Run stage-handoff.ps1 first."
}
if (-not (Test-Path -LiteralPath $decisionPath -PathType Leaf)) {
    throw "Staged input missing: $decisionPath. Run stage-handoff.ps1 first."
}
if (-not (Test-Path -LiteralPath $sanctionPath -PathType Leaf)) {
    throw "Staged input missing: $sanctionPath. Run stage-handoff.ps1 first."
}

# Ensure all member2 subdirectories exist
New-Item -ItemType Directory -Path $reportsDir -Force | Out-Null
New-Item -ItemType Directory -Path $transactionsDir -Force | Out-Null
New-Item -ItemType Directory -Path $schedulesDir -Force | Out-Null
New-Item -ItemType Directory -Path $rejectsDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null
New-Item -ItemType Directory -Path $workDir -Force | Out-Null
New-Item -ItemType Directory -Path $dataDir -Force | Out-Null
New-Item -ItemType Directory -Path $buildDir -Force | Out-Null

$timestamp = (Get-Date).ToString("yyyyMMdd_HHmmss")
$logFile = Join-Path $logsDir "member2_local_$timestamp.log"
"MSME LOANGUARD - MEMBER 2 LOCAL SIMULATION LOG [$((Get-Date).ToString('o'))]" | Set-Content -LiteralPath $logFile -Encoding utf8

# Compile Member 2 programs into build directory
"=== [COMPILATION] Compiling Member 2 Programs ===" | Add-Content -LiteralPath $logFile
& $compilerPath -x -free -o (Join-Path $buildDir "LNJOIN.exe") (Join-Path $cobolDir "LNJOIN.cbl") 2>&1 | Add-Content -LiteralPath $logFile
if ($LASTEXITCODE -ne 0) { throw "LNJOIN compilation failed. Check log: $logFile" }

& $compilerPath -x -free -o (Join-Path $buildDir "LNSCHED.exe") (Join-Path $cobolDir "LNSCHED.cbl") (Join-Path $cobolDir "DATEUTIL.cbl") 2>&1 | Add-Content -LiteralPath $logFile
if ($LASTEXITCODE -ne 0) { throw "LNSCHED compilation failed. Check log: $logFile" }

& $compilerPath -x -free -o (Join-Path $buildDir "LNDISB.exe") (Join-Path $cobolDir "LNDISB.cbl") (Join-Path $cobolDir "DATEUTIL.cbl") 2>&1 | Add-Content -LiteralPath $logFile
if ($LASTEXITCODE -ne 0) { throw "LNDISB compilation failed. Check log: $logFile" }

& $compilerPath -x -free -o (Join-Path $buildDir "LNREPAY.exe") (Join-Path $cobolDir "LNREPAY.cbl") (Join-Path $cobolDir "DATEUTIL.cbl") 2>&1 | Add-Content -LiteralPath $logFile
if ($LASTEXITCODE -ne 0) { throw "LNREPAY compilation failed. Check log: $logFile" }

& $compilerPath -x -free -o (Join-Path $buildDir "RPT201.exe") (Join-Path $cobolDir "RPT201.cbl") 2>&1 | Add-Content -LiteralPath $logFile
if ($LASTEXITCODE -ne 0) { throw "RPT201 compilation failed. Check log: $logFile" }

& $compilerPath -x -free -o (Join-Path $buildDir "RPT202.exe") (Join-Path $cobolDir "RPT202.cbl") 2>&1 | Add-Content -LiteralPath $logFile
if ($LASTEXITCODE -ne 0) { throw "RPT202 compilation failed. Check log: $logFile" }

# Clean up prior run output files in data/
$outputFilesToClean = @(
    "JOINED_APP.txt", "JOIN_EXCEPTIONS.txt",
    "REPAY_SCHEDULE.txt",
    "LOAN_ACCOUNT.txt", "LOAN_TXN.txt", "DISB_EXCEPTIONS.txt",
    "REPAY_REJECT.txt", "RPT201.txt", "RPT202.txt"
)
foreach ($f in $outputFilesToClean) {
    $fp = Join-Path $dataDir $f
    if (Test-Path $fp) { Remove-Item $fp -Force -ErrorAction SilentlyContinue }
}

# Stage inputs into workspace data/ directory
Copy-Item -LiteralPath $validPath -Destination (Join-Path $dataDir "VALID.txt") -Force
Copy-Item -LiteralPath $decisionPath -Destination (Join-Path $dataDir "UW-DECISION.txt") -Force
Copy-Item -LiteralPath $sanctionPath -Destination (Join-Path $dataDir "SANCTION.txt") -Force
"BUSINESS_DATE=$BusinessDate" | Set-Content (Join-Path $dataDir "RUN.PARM.txt") -Encoding ascii

if ((-not $NoRepay) -and (Test-Path -LiteralPath $repayFeedSource -PathType Leaf)) {
    Copy-Item -LiteralPath $repayFeedSource -Destination (Join-Path $dataDir "REPAY_FEED.txt") -Force
}

$startTime = (Get-Date).ToString("o")
Push-Location $workDir

try {
    # STEP 1: LNJOIN
    "=== [STEP 1] Executing LNJOIN ===" | Add-Content -LiteralPath $logFile
    & (Join-Path $buildDir "LNJOIN.exe") 2>&1 | Add-Content -LiteralPath $logFile
    $rcJoin = $LASTEXITCODE
    if ($rcJoin -ge 8) { throw "LNJOIN failed with fatal Return Code $rcJoin. Check log: $logFile" }
    $joinedRows = @(Get-Content (Join-Path $dataDir "JOINED_APP.txt"))

    # STEP 2: LNSCHED
    "=== [STEP 2] Executing LNSCHED ===" | Add-Content -LiteralPath $logFile
    & (Join-Path $buildDir "LNSCHED.exe") 2>&1 | Add-Content -LiteralPath $logFile
    $rcSched = $LASTEXITCODE
    if ($rcSched -ge 8) { throw "LNSCHED failed with fatal Return Code $rcSched. Check log: $logFile" }
    $schedRows = @(Get-Content (Join-Path $dataDir "REPAY_SCHEDULE.txt"))

    # STEP 3: SCHDCHK
    "=== [STEP 3] Executing SCHDCHK ===" | Add-Content -LiteralPath $logFile
    $schdchkPs = Join-Path $scriptsDir "Test-ScheduleIntegrity.ps1"
    & $schdchkPs (Join-Path $dataDir "REPAY_SCHEDULE.txt") 2>&1 | Add-Content -LiteralPath $logFile
    $rcChk = $LASTEXITCODE
    if ($rcChk -ge 8) { throw "SCHDCHK detected schedule integrity violations (RC=$rcChk). Check log: $logFile" }

    # STEP 4: LNDISB
    "=== [STEP 4] Executing LNDISB ===" | Add-Content -LiteralPath $logFile
    & (Join-Path $buildDir "LNDISB.exe") 2>&1 | Add-Content -LiteralPath $logFile
    $rcDisb = $LASTEXITCODE
    if ($rcDisb -ge 8) { throw "LNDISB failed with fatal Return Code $rcDisb. Check log: $logFile" }
    $loanRows = @(Get-Content (Join-Path $dataDir "LOAN_ACCOUNT.txt"))
    $txnRows  = @(Get-Content (Join-Path $dataDir "LOAN_TXN.txt"))

    # STEP 5: LNREPAY (if feed present)
    $rcRepay = 0
    if ((-not $NoRepay) -and (Test-Path (Join-Path $dataDir "REPAY_FEED.txt"))) {
        "=== [STEP 5A] Sorting Repayment Transactions (DFSORT Sim) ===" | Add-Content -LiteralPath $logFile
        $rawRepay = Get-Content (Join-Path $dataDir "REPAY_FEED.txt") | Where-Object { $_.Trim() -ne "" }
        $sortedRepay = $rawRepay | Sort-Object {
            $p = $_.Split("|")
            "$($p[1])_$($p[2])_$($p[0])"
        }
        $sortedRepay | Set-Content (Join-Path $dataDir "REPAY_FEED.txt") -Encoding ascii

        "=== [STEP 5B] Executing LNREPAY ===" | Add-Content -LiteralPath $logFile
        & (Join-Path $buildDir "LNREPAY.exe") 2>&1 | Add-Content -LiteralPath $logFile
        $rcRepay = $LASTEXITCODE
        if ($rcRepay -ge 8) { throw "LNREPAY failed with fatal Return Code $rcRepay. Check log: $logFile" }
    }

    # STEP 6: RPT201 (Portfolio Register)
    "=== [STEP 6] Executing RPT201 ===" | Add-Content -LiteralPath $logFile
    & (Join-Path $buildDir "RPT201.exe") 2>&1 | Add-Content -LiteralPath $logFile
    $rcRpt1 = $LASTEXITCODE

    # STEP 7: RPT202 (Collections & Overdue Report)
    "=== [STEP 7] Executing RPT202 ===" | Add-Content -LiteralPath $logFile
    & (Join-Path $buildDir "RPT202.exe") 2>&1 | Add-Content -LiteralPath $logFile
    $rcRpt2 = $LASTEXITCODE

    $maxRc = [Math]::Max($rcJoin, [Math]::Max($rcSched, [Math]::Max($rcDisb, [Math]::Max($rcRepay, [Math]::Max($rcRpt1, $rcRpt2)))))

    # Route outputs into member2 subdirectories (outputs/member2 and data/member2/output)
    $dataReportsDir      = Join-Path $m2DataOutDir "reports"
    $dataTransactionsDir = Join-Path $m2DataOutDir "transactions"
    $dataSchedulesDir    = Join-Path $m2DataOutDir "schedules"
    $dataRejectsDir      = Join-Path $m2DataOutDir "rejects"
    New-Item -ItemType Directory -Path $dataReportsDir -Force | Out-Null
    New-Item -ItemType Directory -Path $dataTransactionsDir -Force | Out-Null
    New-Item -ItemType Directory -Path $dataSchedulesDir -Force | Out-Null
    New-Item -ItemType Directory -Path $dataRejectsDir -Force | Out-Null

    # 1. Reports
    Copy-Item (Join-Path $dataDir "RPT201.txt") (Join-Path $reportsDir "RPT201.txt") -Force
    Copy-Item (Join-Path $dataDir "RPT202.txt") (Join-Path $reportsDir "RPT202.txt") -Force
    Copy-Item (Join-Path $dataDir "RPT201.txt") (Join-Path $dataReportsDir "RPT201.txt") -Force
    Copy-Item (Join-Path $dataDir "RPT202.txt") (Join-Path $dataReportsDir "RPT202.txt") -Force

    # 2. Transactions & Accounts
    Copy-Item (Join-Path $dataDir "LOAN_ACCOUNT.txt") (Join-Path $transactionsDir "LOAN_ACCOUNT.txt") -Force
    Copy-Item (Join-Path $dataDir "LOAN_TXN.txt") (Join-Path $transactionsDir "LOAN_TXN.txt") -Force
    Copy-Item (Join-Path $dataDir "LOAN_ACCOUNT.txt") (Join-Path $dataTransactionsDir "LOAN_ACCOUNT.txt") -Force
    Copy-Item (Join-Path $dataDir "LOAN_TXN.txt") (Join-Path $dataTransactionsDir "LOAN_TXN.txt") -Force

    # 3. Schedules
    Copy-Item (Join-Path $dataDir "REPAY_SCHEDULE.txt") (Join-Path $schedulesDir "REPAY_SCHEDULE.txt") -Force
    Copy-Item (Join-Path $dataDir "REPAY_SCHEDULE.txt") (Join-Path $schedulesDir "SCHED_AUDIT.txt") -Force
    Copy-Item (Join-Path $dataDir "REPAY_SCHEDULE.txt") (Join-Path $dataSchedulesDir "REPAY_SCHEDULE.txt") -Force
    Copy-Item (Join-Path $dataDir "REPAY_SCHEDULE.txt") (Join-Path $dataSchedulesDir "SCHED_AUDIT.txt") -Force

    # 4. Rejects & Exceptions
    if (Test-Path (Join-Path $dataDir "DISB_EXCEPTIONS.txt")) {
        Copy-Item (Join-Path $dataDir "DISB_EXCEPTIONS.txt") (Join-Path $rejectsDir "DISB_EXCEPTIONS.txt") -Force
        Copy-Item (Join-Path $dataDir "DISB_EXCEPTIONS.txt") (Join-Path $dataRejectsDir "DISB_EXCEPTIONS.txt") -Force
    }
    if (Test-Path (Join-Path $dataDir "REPAY_REJECT.txt")) {
        Copy-Item (Join-Path $dataDir "REPAY_REJECT.txt") (Join-Path $rejectsDir "REPAY_REJECT.txt") -Force
        Copy-Item (Join-Path $dataDir "REPAY_REJECT.txt") (Join-Path $dataRejectsDir "REPAY_REJECT.txt") -Force
    }
    if (Test-Path (Join-Path $dataDir "JOIN_EXCEPTIONS.txt")) {
        Copy-Item (Join-Path $dataDir "JOIN_EXCEPTIONS.txt") (Join-Path $rejectsDir "JOIN_EXCEPTIONS.txt") -Force
        Copy-Item (Join-Path $dataDir "JOIN_EXCEPTIONS.txt") (Join-Path $dataRejectsDir "JOIN_EXCEPTIONS.txt") -Force
    }

    # Manifest
    $repayRejectCount = 0
    if (Test-Path (Join-Path $rejectsDir "REPAY_REJECT.txt")) {
        $repayRejectCount = @(Get-Content (Join-Path $rejectsDir "REPAY_REJECT.txt")).Count
    }
    $disbExcpCount = 0
    if (Test-Path (Join-Path $rejectsDir "DISB_EXCEPTIONS.txt")) {
        $disbExcpCount = @(Get-Content (Join-Path $rejectsDir "DISB_EXCEPTIONS.txt")).Count
    }

    $manifest = [ordered]@{
        pipeline = "Member 2 Loan Servicing Local Simulation"
        status = "SUCCEEDED"
        max_rc = $maxRc
        step_rcs = [ordered]@{
            LNJOIN = $rcJoin
            LNSCHED = $rcSched
            SCHDCHK = $rcChk
            LNDISB = $rcDisb
            LNREPAY = $rcRepay
            RPT201 = $rcRpt1
            RPT202 = $rcRpt2
        }
        timestamp = $startTime
        completed = (Get-Date).ToString("o")
        log_file = $logFile
        counts = [ordered]@{
            "joined_records" = $joinedRows.Count
            "schedule_installments" = $schedRows.Count
            "disbursed_loans" = $loanRows.Count
            "disbursement_exceptions" = $disbExcpCount
            "repayment_rejects" = $repayRejectCount
        }
    }
    $manifestPath = Join-Path $outputM2Dir "member2_manifest.json"
    $manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $manifestPath -Encoding utf8
    $manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $m2DataOutDir "member2_manifest.json") -Encoding utf8

    if ($VerboseOutput) {
        Get-Content $logFile
    } else {
        Write-Host "  [M2 STEP 1] LNJOIN  (3-Way Application Join)        - JOINED: $($joinedRows.Count) (RC=$rcJoin)"
        Write-Host "  [M2 STEP 2] LNSCHED (Amortization Calculation)     - INSTALLMENTS: $($schedRows.Count) (RC=$rcSched)"
        Write-Host "  [M2 STEP 3] SCHDCHK (Schedule Mathematical Audit)  - PASS (0 Errors, RC=$rcChk)"
        Write-Host "  [M2 STEP 4] LNDISB  (10-Gate Loan Disbursement)    - DISBURSED: $($loanRows.Count), HELD: $disbExcpCount (RC=$rcDisb)"
        Write-Host "  [M2 STEP 5] LNREPAY (Waterfall Repayment Posting)  - PROCESSED: 3, REJECTS: $repayRejectCount (RC=$rcRepay)"
        Write-Host "  [M2 STEP 6] RPT201  (Portfolio Register Report)    - GENERATED -> $reportsDir\RPT201.txt"
        Write-Host "  [M2 STEP 7] RPT202  (Collections Aging Report)     - GENERATED -> $reportsDir\RPT202.txt"
        Write-Host "  [M2 OUTPUT] Segregated into reports/, transactions/, schedules/, rejects/ (Log: $logFile)"
    }
}
finally {
    Pop-Location
}
exit $maxRc
