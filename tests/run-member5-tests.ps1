[CmdletBinding()]
param([string]$IntegratedRoot = '')

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($IntegratedRoot)) {
    $IntegratedRoot = Split-Path -Parent $PSScriptRoot
}
Import-Module (Join-Path $IntegratedRoot 'integration\scripts\LoanGuard.Member5.psm1') -Force

$script:passed = 0
$script:failed = 0
$script:results = [System.Collections.Generic.List[object]]::new()
function Assert-M5 {
    param([bool]$Condition, [string]$Name)
    if ($Condition) {
        $script:passed++
        $script:results.Add([PSCustomObject]@{ test = $Name; result = 'PASS' })
        Write-Output "PASS $Name"
    } else {
        $script:failed++
        $script:results.Add([PSCustomObject]@{ test = $Name; result = 'FAIL' })
        Write-Output "FAIL $Name"
    }
}

$m3 = Join-Path $IntegratedRoot 'data\member3\output'
$m4 = Join-Path $IntegratedRoot 'data\member4\output'
$report = Get-LgMember5ControlReport -Member3OutputDirectory $m3 -Member4OutputDirectory $m4
Assert-M5 ($report.status -eq 'INTERIM_BLOCKED') 'Control preserves interim status'
Assert-M5 ($report.productionGateStatus -eq 'BLOCKED') 'Production gate cannot be promoted by control report'
Assert-M5 ($report.counts.M3LoanQuality -eq $report.counts.M4Classifications) 'Validated loans reconcile to classifications'
Assert-M5 ($report.member3FinancialReconciliation -like 'BLOCKED*') 'Financial reconciliation remains blocked'
Assert-M5 ($report.blockedGates.Count -gt 0) 'Unapproved business policies remain visible'

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('loanguard-m5-' + [guid]::NewGuid().ToString('N'))
try {
    $tempM3 = Join-Path $tempRoot 'm3'
    $tempM4 = Join-Path $tempRoot 'm4'
    New-Item -ItemType Directory -Path $tempM3 -Force | Out-Null
    New-Item -ItemType Directory -Path $tempM4 -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $m3 'M3-SUMMARY.json') -Destination $tempM3
    Copy-Item -LiteralPath (Join-Path $m4 'M4-SUMMARY.json') -Destination $tempM4
    Copy-Item -LiteralPath (Join-Path $m4 'M3-M4-INTEGRATION-SUMMARY.json') -Destination $tempM4
    foreach ($name in @('M3-LOAN-QUALITY.csv', 'M3-EXCEPTIONS.csv')) {
        Copy-Item -LiteralPath (Join-Path $m3 $name) -Destination $tempM3
    }
    foreach ($name in @('M4-CLASSIFICATION.csv', 'M4-PROVISIONS.csv', 'M4-EWS-SCORES.csv', 'M4-ALERTS.csv', 'M4-EXCEPTIONS.csv')) {
        Copy-Item -LiteralPath (Join-Path $m4 $name) -Destination $tempM4
    }
    [System.IO.File]::WriteAllText(
        (Join-Path $tempM4 'M4-CLASSIFICATION.csv'),
        '"LoanId","AsOfDate","Dpd","DpdBand","PriorClass","AssetClass","ClassificationStatus","CurePolicyVersion"' + "`r`n",
        [System.Text.UTF8Encoding]::new($false)
    )
    $mismatch = Get-LgMember5ControlReport -Member3OutputDirectory $tempM3 -Member4OutputDirectory $tempM4
    Assert-M5 ($mismatch.status -eq 'CONTROL_EXCEPTION') 'Classification mismatch raises control exception'
    Assert-M5 (@($mismatch.controlExceptions | Where-Object { $_.code -eq 'CLASSIFICATION_COUNT_MISMATCH' }).Count -eq 1) 'Mismatch exception is identifiable'
} finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}

Write-Output "Member 5 tests: passed=$script:passed; failed=$script:failed"
$evidence = [ordered]@{
    schemaVersion = '1.0'
    executedAt = [DateTimeOffset]::Now.ToString('o')
    passed = $script:passed
    failed = $script:failed
    status = if ($script:failed -eq 0) { 'PASS' } else { 'FAIL' }
    testResults = @($script:results)
}
$evidencePath = Join-Path $IntegratedRoot 'data\member5\output\M5-TEST-EVIDENCE.json'
New-Item -ItemType Directory -Path (Split-Path -Parent $evidencePath) -Force | Out-Null
[System.IO.File]::WriteAllText(
    $evidencePath,
    (ConvertTo-Json -InputObject $evidence -Depth 6) + "`r`n",
    [System.Text.UTF8Encoding]::new($false)
)
Write-Output "Evidence: $evidencePath"
if ($script:failed -gt 0) { exit 1 }
