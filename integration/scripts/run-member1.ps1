# MSME LoanGuard - Member 1 Execution Script
# Orchestrates Member 1 Application Ingestion, GST Validation, and Underwriting Pipeline
# Fully compatible with the full 500-application / 6,000-GST synthetic dataset.
param(
    [string]$IntegratedRoot = "",
    [switch]$PreflightOnly,
    [switch]$VerboseOutput
)

if ([string]::IsNullOrWhiteSpace($IntegratedRoot)) {
    $IntegratedRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}
$IntegratedRoot = [IO.Path]::GetFullPath($IntegratedRoot)

$syntheticInputDir = Join-Path $IntegratedRoot "data\member1\input"
if (-not (Test-Path $syntheticInputDir)) {
    $syntheticInputDir = Join-Path $IntegratedRoot "synthetic_input"
}
$fixturesUwDir    = Join-Path $syntheticInputDir ""
$outputM1Dir     = Join-Path $IntegratedRoot "outputs\member1"
$dataM1OutDir    = Join-Path $IntegratedRoot "data\member1\output"
$genDir          = Join-Path $outputM1Dir "generated"
$logsDir         = Join-Path $outputM1Dir "logs"
$member1SrcDir   = Join-Path $IntegratedRoot "mainframe\cobol\member1"
$workDir         = Join-Path $outputM1Dir "workspace"
$dataDir         = Join-Path $workDir "data"
$outputDir       = Join-Path $workDir "output"
$manifestPath    = Join-Path $genDir "member1_manifest.json"
$adaptersDir     = Join-Path $IntegratedRoot "integration\adapters"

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

# Full 500-application synthetic inputs from synthetic_input/
$appInPipe    = Join-Path $syntheticInputDir "APPIN-PIPE.txt"
$gstRawPipe   = Join-Path $syntheticInputDir "GSTRAW-PIPE.txt"
$gstEnrchPipe = Join-Path $syntheticInputDir "GSTENRCH-PIPE.txt"

$primaryInputs = [ordered]@{
    "APPIN-PIPE.txt"    = @{ Path = $appInPipe; ExpectedRows = 500 }
    "GSTRAW-PIPE.txt"   = @{ Path = $gstRawPipe; ExpectedRows = 6000 }
    "GSTENRCH-PIPE.txt" = @{ Path = $gstEnrchPipe; ExpectedRows = 6000 }
}

# Verify primary inputs exist and have expected record counts
foreach ($k in $primaryInputs.Keys) {
    $item = $primaryInputs[$k]
    $p = $item.Path
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) {
        throw "Required synthetic input missing: $p (Ensure the 500-application dataset is present in synthetic_input/)"
    }
    $actualCount = @(Get-Content -LiteralPath $p).Count
    if ($actualCount -ne $item.ExpectedRows) {
        throw "Synthetic input $k record count mismatch: observed $actualCount, expected $($item.ExpectedRows)"
    }
}

# Verify underwriting policy fixtures exist
$uwFixtures = @("uw-borrowers.txt", "uw-control.txt", "uw-product-caps.txt", "uw-relationship-history.txt", "uw-sma-history.txt")
foreach ($fix in $uwFixtures) {
    $p1 = Join-Path $syntheticInputDir $fix
    $p2 = Join-Path $fixturesUwDir $fix
    if ((-not (Test-Path -LiteralPath $p1 -PathType Leaf)) -and (-not (Test-Path -LiteralPath $p2 -PathType Leaf))) {
        throw "Required underwriting policy fixture missing: $fix"
    }
}

# Verify source programs exist
$m1Sources = @("LNAPPVAL.cbl", "GSTINCHK.cbl", "GSTINGST.cbl", "UWSCORE.cbl")
foreach ($src in $m1Sources) {
    $srcPath = Join-Path $member1SrcDir $src
    if (-not (Test-Path -LiteralPath $srcPath -PathType Leaf)) {
        throw "Required Member 1 source missing: $srcPath"
    }
}

if ($PreflightOnly) {
    Write-Host "  [PREFLIGHT] Verified full 500-application dataset in synthetic_input/ (APPIN-PIPE: 500, GSTRAW-PIPE: 6000, GSTENRCH-PIPE: 6000, 5 Underwriting Fixtures)"
    exit 0
}

# Ensure directories exist
New-Item -ItemType Directory -Path $outputM1Dir -Force | Out-Null
New-Item -ItemType Directory -Path $genDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null
New-Item -ItemType Directory -Path $workDir -Force | Out-Null
New-Item -ItemType Directory -Path $dataDir -Force | Out-Null
New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
New-Item -ItemType Directory -Path $dataM1OutDir -Force | Out-Null

$timestamp = (Get-Date).ToString("yyyyMMdd_HHmmss")
$logFile = Join-Path $logsDir "member1_execution_$timestamp.log"
"MSME LOANGUARD - MEMBER 1 EXECUTION LOG [$((Get-Date).ToString('o'))]" | Set-Content -LiteralPath $logFile -Encoding utf8

# Adapt application input monetary format from whole rupees to 11-digit zero-padded paise
$appAdapterScript = Join-Path $adaptersDir "Convert-AppInMonetaryFormat.ps1"
$adaptedAppPath = Join-Path $dataDir "applications.txt"
$savedAdaptedPath = Join-Path $genDir "APPIN-ADAPTED.txt"

"=== [ADAPT] Converting APPIN-PIPE.txt monetary format ===" | Add-Content -LiteralPath $logFile
& $appAdapterScript -InputPath $appInPipe -OutputPath $adaptedAppPath 2>&1 | Add-Content -LiteralPath $logFile
if ($LASTEXITCODE -ne 0) { throw "Application monetary format adaptation failed (RC=$LASTEXITCODE). Check log: $logFile" }
Copy-Item $adaptedAppPath $savedAdaptedPath -Force
Copy-Item $adaptedAppPath (Join-Path $dataM1OutDir "APPIN-ADAPTED.txt") -Force

# Stage GST inputs into workspace data/ directory
Copy-Item -LiteralPath $gstRawPipe -Destination (Join-Path $dataDir "gst-feed.txt") -Force
Copy-Item -LiteralPath $gstEnrchPipe -Destination (Join-Path $dataDir "gst-summary-enrichment.txt") -Force

# Stage underwriting fixtures
foreach ($fix in $uwFixtures) {
    $srcFix = Join-Path $syntheticInputDir $fix
    if (-not (Test-Path $srcFix)) {
        $srcFix = Join-Path $fixturesUwDir $fix
    }
    Copy-Item -LiteralPath $srcFix -Destination (Join-Path $dataDir $fix) -Force
}

$startTime = (Get-Date).ToString("o")
Push-Location $workDir

try {
    $ErrorActionPreference = 'Continue'

    # 1. Compile and run LNAPPVAL
    $lnappvalSrc = Join-Path $member1SrcDir "LNAPPVAL.cbl"
    $gstinchkSrc = Join-Path $member1SrcDir "GSTINCHK.cbl"
    
    "=== [STEP 1] Compiling LNAPPVAL ===" | Add-Content -LiteralPath $logFile
    $cOut = & $compilerPath -x -O2 -Wall -o (Join-Path $workDir "LNAPPVAL.exe") $lnappvalSrc $gstinchkSrc 2>&1
    $cOut | Add-Content -LiteralPath $logFile
    if ($LASTEXITCODE -ne 0) { throw "LNAPPVAL compilation failed (RC=$LASTEXITCODE). Check log: $logFile" }

    "=== [STEP 1] Executing LNAPPVAL ===" | Add-Content -LiteralPath $logFile
    $rOut = & (Join-Path $workDir "LNAPPVAL.exe") 2>&1
    $rOut | Add-Content -LiteralPath $logFile
    if ($LASTEXITCODE -ne 0) { throw "LNAPPVAL execution failed (RC=$LASTEXITCODE). Check log: $logFile" }

    $validRows = if (Test-Path (Join-Path $outputDir "VALID.txt")) { @(Get-Content (Join-Path $outputDir "VALID.txt")) } else { @() }
    $rejectRows = if (Test-Path (Join-Path $outputDir "REJECT.txt")) { @(Get-Content (Join-Path $outputDir "REJECT.txt")) } else { @() }
    $totalAppRows = $validRows.Count + $rejectRows.Count
    if ($totalAppRows -ne 500) { throw "Expected 500 total application rows (VALID + REJECT), got $totalAppRows" }

    # Stage VALID.txt as uw-applications.txt for UWSCORE
    Copy-Item (Join-Path $outputDir "VALID.txt") (Join-Path $dataDir "uw-applications.txt") -Force

    # 2. Compile and run GSTINGST
    $gstingstSrc = Join-Path $member1SrcDir "GSTINGST.cbl"
    "=== [STEP 2] Compiling GSTINGST ===" | Add-Content -LiteralPath $logFile
    $cOut = & $compilerPath -x -O2 -Wall -o (Join-Path $workDir "GSTINGST.exe") $gstingstSrc 2>&1
    $cOut | Add-Content -LiteralPath $logFile
    if ($LASTEXITCODE -ne 0) { throw "GSTINGST compilation failed (RC=$LASTEXITCODE). Check log: $logFile" }

    "=== [STEP 2] Executing GSTINGST ===" | Add-Content -LiteralPath $logFile
    $rOut = & (Join-Path $workDir "GSTINGST.exe") 2>&1
    $rOut | Add-Content -LiteralPath $logFile
    if ($LASTEXITCODE -ne 0) { throw "GSTINGST execution failed (RC=$LASTEXITCODE). Check log: $logFile" }

    $gstValidRows = if (Test-Path (Join-Path $outputDir "GST-VALID.txt")) { @(Get-Content (Join-Path $outputDir "GST-VALID.txt")) } else { @() }
    $gstRejectRows = if (Test-Path (Join-Path $outputDir "GST-REJECT.txt")) { @(Get-Content (Join-Path $outputDir "GST-REJECT.txt")) } else { @() }
    $gstSummaryRows = if (Test-Path (Join-Path $outputDir "GST-SUMMARY.txt")) { @(Get-Content (Join-Path $outputDir "GST-SUMMARY.txt")) } else { @() }
    $gstSummaryRejectRows = if (Test-Path (Join-Path $outputDir "GST-SUMMARY-REJECT.txt")) { @(Get-Content (Join-Path $outputDir "GST-SUMMARY-REJECT.txt")) } else { @() }

    $totalGstRows = $gstValidRows.Count + $gstRejectRows.Count
    if ($totalGstRows -ne 6000) { throw "Expected 6000 total GST feed rows (VALID + REJECT), got $totalGstRows" }

    # Stage GST-SUMMARY.txt as uw-gst-summary.txt for UWSCORE
    Copy-Item (Join-Path $outputDir "GST-SUMMARY.txt") (Join-Path $dataDir "uw-gst-summary.txt") -Force

    # 3. Compile and run UWSCORE
    $uwscoreSrc = Join-Path $member1SrcDir "UWSCORE.cbl"
    "=== [STEP 3] Compiling UWSCORE ===" | Add-Content -LiteralPath $logFile
    $cOut = & $compilerPath -x -O2 -Wall -o (Join-Path $workDir "UWSCORE.exe") $uwscoreSrc 2>&1
    $cOut | Add-Content -LiteralPath $logFile
    if ($LASTEXITCODE -ne 0) { throw "UWSCORE compilation failed (RC=$LASTEXITCODE). Check log: $logFile" }

    "=== [STEP 3] Executing UWSCORE ===" | Add-Content -LiteralPath $logFile
    $rOut = & (Join-Path $workDir "UWSCORE.exe") 2>&1
    $rOut | Add-Content -LiteralPath $logFile
    if ($LASTEXITCODE -ne 0) { throw "UWSCORE execution failed (RC=$LASTEXITCODE). Check log: $logFile" }

    $uwDecisionRows = if (Test-Path (Join-Path $outputDir "UW-DECISION.txt")) { @(Get-Content (Join-Path $outputDir "UW-DECISION.txt")) } else { @() }
    $uwErrorRows = if (Test-Path (Join-Path $outputDir "UW-ERROR.txt")) { @(Get-Content (Join-Path $outputDir "UW-ERROR.txt")) } else { @() }
    $uwScoreAuditRows = if (Test-Path (Join-Path $outputDir "UW-SCORE-AUDIT.txt")) { @(Get-Content (Join-Path $outputDir "UW-SCORE-AUDIT.txt")) } else { @() }

    if ($uwDecisionRows.Count -ne $validRows.Count) { 
        throw "Decision count mismatch: got $($uwDecisionRows.Count) UW-DECISION rows for $($validRows.Count) VALID applications" 
    }

    # Copy final outputs to outputs/member1/generated/ and data/member1/output/
    $m1Outputs = @("VALID.txt", "REJECT.txt", "GST-VALID.txt", "GST-REJECT.txt",
                   "GST-SUMMARY.txt", "GST-SUMMARY-REJECT.txt",
                   "UW-DECISION.txt", "UW-ERROR.txt", "UW-SCORE-AUDIT.txt")
    foreach ($out in $m1Outputs) {
        $srcOut = Join-Path $outputDir $out
        if (Test-Path $srcOut) {
            Copy-Item $srcOut (Join-Path $genDir $out) -Force
            Copy-Item $srcOut (Join-Path $dataM1OutDir $out) -Force
        }
    }

    # Also copy VALID.txt, UW-DECISION.txt, GST-SUMMARY.txt to outputs/member1/ root
    Copy-Item (Join-Path $genDir "VALID.txt") (Join-Path $outputM1Dir "VALID.txt") -Force
    Copy-Item (Join-Path $genDir "UW-DECISION.txt") (Join-Path $outputM1Dir "UW-DECISION.txt") -Force
    Copy-Item (Join-Path $genDir "GST-SUMMARY.txt") (Join-Path $outputM1Dir "GST-SUMMARY.txt") -Force

    # Count decisions
    $approvedCount = ($uwDecisionRows | Where-Object { $_ -match '\|UW_APPROVED\|' }).Count
    $condCount     = ($uwDecisionRows | Where-Object { $_ -match '\|UW_COND\|' }).Count
    $referCount    = ($uwDecisionRows | Where-Object { $_ -match '\|UW_REFER\|' }).Count
    $declCount     = ($uwDecisionRows | Where-Object { $_ -match '\|UW_DECLINED\|' }).Count

    # Generate Manifest
    $manifest = [ordered]@{
        pipeline = "Member 1 Ingestion and Underwriting"
        status = "SUCCEEDED"
        timestamp = $startTime
        completed = (Get-Date).ToString("o")
        compiler = $compilerPath
        log_file = $logFile
        counts = [ordered]@{
            "applications_input"    = 500
            "valid_applications"    = $validRows.Count
            "rejected_applications" = $rejectRows.Count
            "gst_feed_input"        = 6000
            "gst_valid_rows"        = $gstValidRows.Count
            "gst_reject_rows"       = $gstRejectRows.Count
            "gst_summary_rows"      = $gstSummaryRows.Count
            "gst_summary_rejects"   = $gstSummaryRejectRows.Count
            "uw_decisions_total"    = $uwDecisionRows.Count
            "uw_approved"           = $approvedCount
            "uw_conditional"        = $condCount
            "uw_referred"           = $referCount
            "uw_declined"           = $declCount
            "uw_errors"             = $uwErrorRows.Count
        }
    }
    $manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $manifestPath -Encoding utf8
    $manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $dataM1OutDir "member1_manifest.json") -Encoding utf8

    if ($VerboseOutput) {
        Get-Content $logFile
    } else {
        Write-Host "  [M1 STEP 1] LNAPPVAL (Ingestion & Validation) - TOTAL: $totalAppRows, VALID: $($validRows.Count), REJECT: $($rejectRows.Count)"
        Write-Host "  [M1 STEP 2] GSTINGST (GST Returns Processing) - TOTAL: $totalGstRows, VALID: $($gstValidRows.Count), SUMMARY: $($gstSummaryRows.Count)"
        Write-Host "  [M1 STEP 3] UWSCORE  (Underwriting Scorecard) - DECISION: $($uwDecisionRows.Count) ($approvedCount Approved, $condCount Conditional, $referCount Referred, $declCount Declined)"
        Write-Host "  [M1 OUTPUT] Captured in $genDir (Log: $logFile)"
    }
}
finally {
    Pop-Location
}
exit 0
