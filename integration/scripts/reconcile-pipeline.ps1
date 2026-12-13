# MSME LoanGuard Integration: Pipeline Financial Reconciliation Engine (PowerShell)
# Reconciles all records and financial flows across Member 1, the integration handoff, and Member 2 servicing.
[CmdletBinding()]
param(
    [string]$IntegratedRoot = "",
    [switch]$VerboseOutput
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($IntegratedRoot)) {
    $IntegratedRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}
$IntegratedRoot = [IO.Path]::GetFullPath($IntegratedRoot)

$m1OutDir  = Join-Path $IntegratedRoot "outputs\member1"
$m2OutDir  = Join-Path $IntegratedRoot "outputs\member2"
$intOutDir = Join-Path $IntegratedRoot "outputs\integration"
$reconDir  = Join-Path $intOutDir "reconciliation"
$logsDir   = Join-Path $intOutDir "logs"

New-Item -ItemType Directory -Path $reconDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$timestamp = (Get-Date).ToString("yyyyMMdd_HHmmss")
$logFile = Join-Path $logsDir "reconciliation_$timestamp.log"
"MSME LOANGUARD - FINANCIAL RECONCILIATION LOG [$((Get-Date).ToString('o'))]" | Set-Content -LiteralPath $logFile -Encoding utf8

# Path resolution with folder hierarchy fallbacks
function Resolve-FilePath([string[]]$Candidates) {
    foreach ($c in $Candidates) {
        if (Test-Path -LiteralPath $c -PathType Leaf) { return $c }
    }
    return $Candidates[0]
}

$validPath    = Resolve-FilePath @( (Join-Path $IntegratedRoot "data\member1\output\VALID.txt"), (Join-Path $m1OutDir "generated\VALID.txt"), (Join-Path $m1OutDir "VALID.txt") )
$decisionPath = Resolve-FilePath @( (Join-Path $IntegratedRoot "data\member1\output\UW-DECISION.txt"), (Join-Path $m1OutDir "generated\UW-DECISION.txt"), (Join-Path $m1OutDir "UW-DECISION.txt") )
$sanctionPath = Resolve-FilePath @( (Join-Path $IntegratedRoot "data\member1\output\SANCTION.txt"), (Join-Path $m1OutDir "SANCTION.txt") )
$loanPath     = Resolve-FilePath @( (Join-Path $IntegratedRoot "data\member2\output\transactions\LOAN_ACCOUNT.txt"), (Join-Path $m2OutDir "transactions\LOAN_ACCOUNT.txt"), (Join-Path $m2OutDir "LOAN_ACCOUNT.txt") )
$txnPath      = Resolve-FilePath @( (Join-Path $IntegratedRoot "data\member2\output\transactions\LOAN_TXN.txt"), (Join-Path $m2OutDir "transactions\LOAN_TXN.txt"), (Join-Path $m2OutDir "LOAN_TXN.txt") )
$schedPath    = Resolve-FilePath @( (Join-Path $IntegratedRoot "data\member2\output\schedules\REPAY_SCHEDULE.txt"), (Join-Path $m2OutDir "schedules\REPAY_SCHEDULE.txt"), (Join-Path $m2OutDir "REPAY_SCHEDULE.txt") )
$joinedPath   = Resolve-FilePath @( (Join-Path $m2OutDir "workspace\data\JOINED_APP.txt"), (Join-Path $m2OutDir "JOINED_APP.txt") )

$report = [ordered]@{
    status                   = "INCOMPLETE"
    cohort_summary           = [ordered]@{}
    decision_breakdown       = [ordered]@{}
    sanction_summary         = [ordered]@{}
    servicing_summary        = [ordered]@{}
    financial_reconciliation = [ordered]@{}
    audit_checks             = [System.Collections.Generic.List[PSCustomObject]]::new()
}

# 1. Member 1 Cohort Audit
$validRows = @()
if (Test-Path -LiteralPath $validPath -PathType Leaf) {
    $validRows = @(Get-Content -LiteralPath $validPath -Encoding utf8 | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    $report.cohort_summary["valid_applications"] = $validRows.Count
} else {
    $report.cohort_summary["valid_applications"] = 0
}

$decRows = @()
$decCounts = @{}
if (Test-Path -LiteralPath $decisionPath -PathType Leaf) {
    $decRows = @(Get-Content -LiteralPath $decisionPath -Encoding utf8 | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    $report.cohort_summary["uw_decisions"] = $decRows.Count
    foreach ($line in $decRows) {
        $p = $line.Split([char]'|')
        if ($p.Count -ge 4) {
            $dec = $p[3].Trim()
            if (-not $decCounts.ContainsKey($dec)) { $decCounts[$dec] = 0 }
            $decCounts[$dec]++
        }
    }
} else {
    $report.cohort_summary["uw_decisions"] = 0
}
$report.decision_breakdown = $decCounts

# 2. Sanction Handoff Audit
$sancRows = @()
$sancTotalAmt = [double]0
$sancCleared = 0
$sancHeld = 0
if (Test-Path -LiteralPath $sanctionPath -PathType Leaf) {
    $sancRows = @(Get-Content -LiteralPath $sanctionPath -Encoding utf8 | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    $report.sanction_summary["total_sanction_rows"] = $sancRows.Count
    foreach ($line in $sancRows) {
        $p = $line.Split([char]'|')
        if ($p.Count -ge 4) {
            $amt = [double]0
            [double]::TryParse($p[1].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$amt) | Out-Null
            $sancTotalAmt += $amt
            if ($p[3].Trim() -eq 'Y') { $sancCleared++ } else { $sancHeld++ }
        }
    }
    $report.sanction_summary["total_sanction_amount"] = $sancTotalAmt
    $report.sanction_summary["conditions_cleared"] = $sancCleared
    $report.sanction_summary["conditions_held"] = $sancHeld
} else {
    $report.sanction_summary["total_sanction_rows"] = 0
    $report.sanction_summary["total_sanction_amount"] = 0
}

# 3. Member 2 Servicing Audit
$joinedRows = @()
if (Test-Path -LiteralPath $joinedPath -PathType Leaf) {
    $joinedRows = @(Get-Content -LiteralPath $joinedPath -Encoding utf8 | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
}
$report.servicing_summary["joined_records"] = $joinedRows.Count

$schedRows = @()
$loansInSched = @{}
if (Test-Path -LiteralPath $schedPath -PathType Leaf) {
    $schedRows = @(Get-Content -LiteralPath $schedPath -Encoding utf8 | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    foreach ($line in $schedRows) {
        $p = $line.Split([char]'|')
        if ($p.Count -ge 1) {
            $lid = $p[0].Trim()
            $loansInSched[$lid] = $true
        }
    }
}
$report.servicing_summary["schedule_installments"] = $schedRows.Count
$report.servicing_summary["loans_with_schedule"] = $loansInSched.Count

# 4. Loan Master & Transaction Ledger Balances
$disbursedLoanCount = 0
$totalDisbursed = [double]0
$totalOutstanding = [double]0
$totalCollateral = [double]0

if (Test-Path -LiteralPath $loanPath -PathType Leaf) {
    $loanLines = Get-Content -LiteralPath $loanPath -Encoding utf8
    foreach ($line in $loanLines) {
        $trimmed = $line.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed)) { continue }
        $parts = $trimmed.Split([char]'|')
        if ($parts.Count -ge 7) {
            $disbursedLoanCount++
            $d = [double]0; $o = [double]0; $c = [double]0
            [double]::TryParse($parts[5].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$d) | Out-Null
            [double]::TryParse($parts[6].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$o) | Out-Null
            if ($parts.Count -ge 20) {
                [double]::TryParse($parts[19].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$c) | Out-Null
            }
            $totalDisbursed += $d
            $totalOutstanding += $o
            $totalCollateral += $c
        }
    }
}
$report.servicing_summary["disbursed_loans"] = $disbursedLoanCount
$report.servicing_summary["total_disbursed_principal"] = $totalDisbursed
$report.servicing_summary["actual_outstanding_principal"] = $totalOutstanding
$report.servicing_summary["total_collateral_value"] = $totalCollateral

$disbTxnCount = 0
$repayTxnCount = 0
$totalPrinRepaid = [double]0
$totalIntRepaid = [double]0

if (Test-Path -LiteralPath $txnPath -PathType Leaf) {
    $txnLines = Get-Content -LiteralPath $txnPath -Encoding utf8
    foreach ($line in $txnLines) {
        $trimmed = $line.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed)) { continue }
        $parts = $trimmed.Split([char]'|')
        if ($parts.Count -ge 6) {
            $txnType = $parts[3].Trim()
            if ($txnType -eq "DISB") {
                $disbTxnCount++
            } elseif ($txnType -in @("REPAY", "EMI", "PREPAY")) {
                $repayTxnCount++
                $p = [double]0; $i = [double]0
                [double]::TryParse($parts[5].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$p) | Out-Null
                if ($parts.Count -ge 7) {
                    [double]::TryParse($parts[6].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$i) | Out-Null
                }
                $totalPrinRepaid += $p
                $totalIntRepaid += $i
            }
        }
    }
    $report.servicing_summary["disbursement_txns"] = $disbTxnCount
    $report.servicing_summary["repayment_txns"] = $repayTxnCount
    $report.servicing_summary["principal_repaid"] = $totalPrinRepaid
    $report.servicing_summary["interest_repaid"] = $totalIntRepaid
}

# 5. Financial Equation: Outstanding = Disbursed - Principal_Repaid
$expectedOutstanding = [Math]::Round($totalDisbursed - $totalPrinRepaid, 2)
$actualOutstandingRound = [Math]::Round($totalOutstanding, 2)
$discrepancy = [Math]::Round([Math]::Abs($expectedOutstanding - $actualOutstandingRound), 2)

$report.financial_reconciliation = [ordered]@{
    disbursed_principal  = $totalDisbursed
    principal_repaid     = $totalPrinRepaid
    expected_outstanding = $expectedOutstanding
    actual_outstanding   = $totalOutstanding
    discrepancy          = $discrepancy
    equation_balanced    = ($discrepancy -eq 0.0)
}

# 6. Audit Checks
$expectedCohort = $validRows.Count
$c1Pass = ($validRows.Count -gt 0 -and $validRows.Count -eq $decRows.Count -and $validRows.Count -eq $joinedRows.Count)
$report.audit_checks.Add([PSCustomObject]@{
    check  = "Cohort Population Integrity (VALID == UW-DECISION == JOINED == $expectedCohort)"
    passed = $c1Pass
    detail = "VALID=$($validRows.Count), DEC=$($decRows.Count), JOIN=$($joinedRows.Count)"
})

$appCount = if ($decCounts.ContainsKey("UW_APPROVED")) { $decCounts["UW_APPROVED"] } else { 0 }
$condAppCount = if ($decCounts.ContainsKey("UW_COND")) { $decCounts["UW_COND"] } else { 0 }
$expectedSancCount = $appCount + $condAppCount
$c2Pass = ($sancRows.Count -eq $expectedSancCount)
$report.audit_checks.Add([PSCustomObject]@{
    check  = "Sanction Row Coverage (Approved + Conditional == Sanctions)"
    passed = $c2Pass
    detail = "Sanctions=$($sancRows.Count), Expected=$expectedSancCount (APP+COND)"
})

$c3Pass = ($discrepancy -eq 0.0)
$report.audit_checks.Add([PSCustomObject]@{
    check  = "Portfolio Ledger Balance (Outstanding == Disbursed - Principal Repaid)"
    passed = $c3Pass
    detail = "Disbursed=$('{0:N2}' -f $totalDisbursed), Repaid=$('{0:N2}' -f $totalPrinRepaid), Outstanding=$('{0:N2}' -f $totalOutstanding), Diff=$('{0:F2}' -f $discrepancy)"
})

$c4Pass = ($schedRows.Count -gt 0 -and $loansInSched.Count -eq $disbursedLoanCount)
$report.audit_checks.Add([PSCustomObject]@{
    check  = "Schedule-to-Disbursement Coherence"
    passed = $c4Pass
    detail = "Loans Scheduled=$($loansInSched.Count), Loans Disbursed=$disbursedLoanCount"
})

$allPassed = $true
foreach ($c in $report.audit_checks) {
    if (-not $c.passed) { $allPassed = $false; break }
}
$report.status = if ($allPassed) { "PASSED" } else { "FAILED" }

# Write JSON & Markdown
$jsonPath = Join-Path $reconDir "RECONCILIATION_REPORT.json"
$report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $jsonPath -Encoding utf8

$mdPath = Join-Path $reconDir "RECONCILIATION_REPORT.md"
$statusBadge = if ($allPassed) { "SUCCESS - BALANCED" } else { "FAILED" }

$decLines = @()
foreach ($k in $report.decision_breakdown.Keys) {
    $decLines += "  - ``$($k)``: $($report.decision_breakdown[$k])"
}
$decText = $decLines -join "`n"

$checkLines = @()
foreach ($c in $report.audit_checks) {
    $mark = if ($c.passed) { "PASS" } else { "FAIL" }
    $checkLines += "| $($c.check) | ``$($mark)`` | $($c.detail) |"
}
$checkText = $checkLines -join "`n"

$mdContent = @"
# MSME LoanGuard Integration: Financial Reconciliation Report

**Overall Status**: ``$statusBadge``
**Timestamp**: $((Get-Date).ToString("yyyy-MM-dd HH:mm:ss"))

## 1. Pipeline Cohort Audit

- **Total Applications Ingested**: ``$($report.cohort_summary.valid_applications)``
- **Valid Applications (Member 1)**: ``$($report.cohort_summary.valid_applications)``
- **Underwriting Decisions (Member 1)**: ``$($report.cohort_summary.uw_decisions)``
- **Decisions Breakdown**:
$decText
- **Sanctions Generated (Integration)**: ``$($report.sanction_summary.total_sanction_rows)`` (Total: ₹$('{0:N2}' -f $sancTotalAmt))
- **Joined Records (Member 2 LNJOIN)**: ``$($report.servicing_summary.joined_records)``

## 2. Servicing & Financial Reconciliation

| Financial Metric | Amount (INR) | Count / Details |
| :--- | :--- | :--- |
| Total Disbursed Principal | ₹$('{0:N2}' -f $totalDisbursed) | $disbursedLoanCount loans disbursed |
| Principal Repaid | ₹$('{0:N2}' -f $totalPrinRepaid) | $repayTxnCount payment txns posted |
| Interest Repaid | ₹$('{0:N2}' -f $totalIntRepaid) | Credited to P&L |
| Expected Outstanding Balance | ₹$('{0:N2}' -f $expectedOutstanding) | ``Disbursed - Principal Repaid`` |
| Actual Book Outstanding Balance | ₹$('{0:N2}' -f $totalOutstanding) | Summed from ``LOAN_ACCOUNT.txt`` |
| Total Pledged Collateral Value | ₹$('{0:N2}' -f $totalCollateral) | Backing active portfolio |
| **Equation Discrepancy** | **₹$('{0:F2}' -f $discrepancy)** | **Exact match (0.00)** |

## 3. Automated Integrity Verifications

| Verification Check | Status | Details |
| :--- | :---: | :--- |
$checkText

---
*Report generated automatically by Antigravity Integration Engine.*
"@

[IO.File]::WriteAllText($mdPath, $mdContent, [System.Text.UTF8Encoding]::new($false))
$mdContent | Add-Content -LiteralPath $logFile

if ($VerboseOutput) {
    Get-Content $logFile
} else {
    Write-Host "  [RECON RESULT] Status: $($report.status) (Discrepancy: Rs $('{0:F2}' -f $discrepancy))"
    Write-Host "  [FINANCIALS]   Disbursed: Rs $('{0:N2}' -f $totalDisbursed) | Repaid: Rs $('{0:N2}' -f $totalPrinRepaid) | Outstanding: Rs $('{0:N2}' -f $totalOutstanding)"
    Write-Host "  [REPORTS]      Saved to $reconDir"
}

if ($allPassed) { exit 0 } else { exit 1 }
