# MSME LoanGuard Integration: Schedule Integrity Checker (PowerShell)
# Local simulation companion to SCHDCHK.rexx (Mainframe TSO batch audit).
# Performs a 5-point mathematical audit of reducing-balance amortization schedules.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$SchedulePath,
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'

function Test-AmortizationSchedule([string]$Path, [bool]$BeQuiet) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Schedule file not found: $Path"
    }

    $outLines = [System.Collections.Generic.List[string]]::new()
    $outLines.Add("==========================================================")
    $outLines.Add("MSME LOANGUARD - SCHEDULE INTEGRITY CHECKER (SCHDCHK)")
    $outLines.Add("INPUT FILE: $Path")
    $outLines.Add("==========================================================")

    $loans = @{}
    $loanOrder = [System.Collections.Generic.List[string]]::new()
    $lines = Get-Content -LiteralPath $Path -Encoding utf8
    $lineNo = 0

    foreach ($rawLine in $lines) {
        $lineNo++
        $line = $rawLine.Trim()
        if ([string]::IsNullOrWhiteSpace($line)) { continue }

        $parts = $line.Split([char]'|')
        if ($parts.Count -lt 11) {
            throw "Line $($lineNo): Invalid field count ($($parts.Count) < 11)"
        }

        $loanId = $parts[0].Trim()
        if (-not $loans.ContainsKey($loanId)) {
            $loans[$loanId] = [System.Collections.Generic.List[PSCustomObject]]::new()
            $loanOrder.Add($loanId)
        }

        $instalNo = [int]$parts[1].Trim()
        $openPrin  = [double]$parts[3].Trim()
        $emiAmt    = [double]$parts[4].Trim()
        $prinComp  = [double]$parts[5].Trim()
        $intComp   = [double]$parts[6].Trim()
        $paidAmt   = [double]$parts[7].Trim()
        $closePrin = [double]$parts[10].Trim()

        $loans[$loanId].Add([PSCustomObject]@{
            InstalNo  = $instalNo
            OpenPrin  = $openPrin
            EmiAmt    = $emiAmt
            PrinComp  = $prinComp
            IntComp   = $intComp
            PaidAmt   = $paidAmt
            ClosePrin = $closePrin
        })
    }

    $totalLoans = $loanOrder.Count
    $totalErrors = 0

    foreach ($lid in $loanOrder) {
        $instals = $loans[$lid]
        $outLines.Add("VERIFYING LOAN: $lid ($($instals.Count) installments)")

        $expectedInst = 1
        $prevClose = $instals[0].OpenPrin
        $sumPrin = [double]0
        $origPrin = $instals[0].OpenPrin

        foreach ($inst in $instals) {
            # Check 1: Sequence gap
            if ($inst.InstalNo -ne $expectedInst) {
                $outLines.Add("  [FAIL] Sequence gap: Expected $expectedInst, got $($inst.InstalNo)")
                $totalErrors++
            }
            $expectedInst++

            # Check 2: Row continuity
            $diffCont = [Math]::Abs($inst.OpenPrin - $prevClose)
            if ($diffCont -gt 0.02 -and $inst.InstalNo -gt 1) {
                $outLines.Add("  [FAIL] Continuity mismatch at inst $($inst.InstalNo): Prev close $prevClose != Open $($inst.OpenPrin)")
                $totalErrors++
            }

            # Check 3: Row balance equation (Open - Prin = Close)
            $expectedClose = [Math]::Round($inst.OpenPrin - $inst.PrinComp, 2)
            $diffEq = [Math]::Abs($inst.ClosePrin - $expectedClose)
            if ($diffEq -gt 0.02) {
                $outLines.Add("  [FAIL] Row balance math error at inst $($inst.InstalNo): $($inst.OpenPrin) - $($inst.PrinComp) != $($inst.ClosePrin)")
                $totalErrors++
            }

            $sumPrin += $inst.PrinComp
            $prevClose = $inst.ClosePrin
        }

        # Check 4: Final closing balance strictly zero
        $lastClose = $instals[$instals.Count - 1].ClosePrin
        if ([Math]::Abs($lastClose) -gt 0.01) {
            $outLines.Add("  [FAIL] Final closing balance is not zero: $lastClose")
            $totalErrors++
        } else {
            $outLines.Add("  [PASS] Final closing balance exactly 0.00")
        }

        # Check 5: Sum of principal equals original disbursed principal
        $diffSum = [Math]::Abs($sumPrin - $origPrin)
        if ($diffSum -gt 0.05) {
            $outLines.Add("  [FAIL] Principal sum mismatch: Sum $('{0:F2}' -f $sumPrin) != Orig $('{0:F2}' -f $origPrin)")
            $totalErrors++
        } else {
            $outLines.Add("  [PASS] Principal sum ($('{0:F2}' -f $sumPrin)) matches original principal ($('{0:F2}' -f $origPrin))")
        }
    }

    $outLines.Add("----------------------------------------------------------")
    if ($totalLoans -eq 0) {
        $outLines.Add("SCHDCHK SUMMARY: ZERO LOANS AUDITED (EMPTY OR INVALID DATASET)")
        $outLines.Add("RESULT: SCHEDULE INPUT IS EMPTY (FAIL - RC 8)")
        $totalErrors++
    } else {
        $outLines.Add("SCHDCHK SUMMARY: $totalLoans LOANS, ERRORS: $totalErrors")
        if ($totalErrors -eq 0) {
            $outLines.Add("RESULT: ALL SCHEDULES VERIFIED CLEAN (PASS - RC 0)")
        } else {
            $outLines.Add("RESULT: DETECTED $totalErrors INTEGRITY ERRORS (FAIL - RC 8)")
        }
    }
    $outLines.Add("==========================================================")

    if (-not $BeQuiet) {
        foreach ($line in $outLines) {
            Write-Output $line
        }
    }

    $script:AuditErrors = $totalErrors
}

$script:AuditErrors = 0
Test-AmortizationSchedule $SchedulePath $Quiet
if ($script:AuditErrors -eq 0) {
    exit 0
} else {
    exit 8
}
