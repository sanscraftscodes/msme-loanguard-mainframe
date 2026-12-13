# MSME LoanGuard Integration: Sanction Fixture Validator (PowerShell)
# Validates SANCTION.txt against Member 2 LNJOIN interface contract.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [Alias("sanction")]
    [string]$SanctionPath,

    [Parameter(Mandatory = $true)]
    [Alias("valid")]
    [string]$ValidPath,

    [Parameter(Mandatory = $true)]
    [Alias("decision")]
    [string]$DecisionPath
)

$ErrorActionPreference = 'Stop'

function Test-SanctionFileCore([string]$SancFile, [string]$ValFile, [string]$DecFile) {
    if (-not (Test-Path -LiteralPath $SancFile -PathType Leaf)) {
        throw "Sanction file not found: $SancFile"
    }
    if (-not (Test-Path -LiteralPath $ValFile -PathType Leaf)) {
        throw "VALID file not found: $ValFile"
    }
    if (-not (Test-Path -LiteralPath $DecFile -PathType Leaf)) {
        throw "UW-DECISION file not found: $DecFile"
    }

    # 1. Read VALID application IDs
    $validIds = [System.Collections.Generic.HashSet[string]]::new()
    foreach ($line in (Get-Content -LiteralPath $ValFile -Encoding utf8)) {
        $trimmed = $line.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed)) { continue }
        $parts = $trimmed.Split([char]'|')
        $validIds.Add($parts[0].Trim()) | Out-Null
    }

    # 2. Read UW-DECISION mapping
    $decisionMap = @{}
    foreach ($line in (Get-Content -LiteralPath $DecFile -Encoding utf8)) {
        $trimmed = $line.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed)) { continue }
        $parts = $trimmed.Split([char]'|')
        if ($parts.Count -ge 5) {
            $elig = [double]0
            [double]::TryParse($parts[4].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$elig) | Out-Null
            $decisionMap[$parts[0].Trim()] = [PSCustomObject]@{
                Decision  = $parts[3].Trim()
                EligLimit = $elig
            }
        }
    }

    # 3. Validate Sanction File
    $errors = [System.Collections.Generic.List[string]]::new()
    $warnings = [System.Collections.Generic.List[string]]::new()
    $seenIds = [System.Collections.Generic.HashSet[string]]::new()
    $clearedCount = 0
    $heldCount = 0
    $totalAmount = [double]0
    $lineNo = 0

    $sancLines = Get-Content -LiteralPath $SancFile -Encoding utf8
    foreach ($rawLine in $sancLines) {
        $lineNo++
        $line = $rawLine.Trim()
        if ([string]::IsNullOrWhiteSpace($line)) {
            $warnings.Add("Line $($lineNo): Empty line encountered")
            continue
        }

        $parts = $line.Split([char]'|')
        if ($parts.Count -ne 4) {
            $errors.Add("Line $($lineNo): Field count $($parts.Count) != 4")
            continue
        }

        $appId = $parts[0].Trim()
        $amtStr = $parts[1].Trim()
        $dateStr = $parts[2].Trim()
        $condStr = $parts[3].Trim()

        # 1. APP_ID format
        if ($appId -notmatch '^APP\d{7}$') {
            $errors.Add("Line $($lineNo): Malformed APP_ID '$appId'")
        }
        if ($seenIds.Contains($appId)) {
            $errors.Add("Line $($lineNo): Duplicate APP_ID '$appId'")
        }
        $seenIds.Add($appId) | Out-Null

        # 2. Cross-check against VALID
        if (-not $validIds.Contains($appId)) {
            $errors.Add("Line $($lineNo): Orphan APP_ID '$appId' not found in VALID.txt")
        }

        # 3. Decision eligibility
        if ($decisionMap.ContainsKey($appId)) {
            $d = $decisionMap[$appId]
            if ($d.Decision -in @('UW_REFER', 'UW_DECLINED')) {
                $errors.Add("Line $($lineNo): Ineligible decision '$($d.Decision)' for APP_ID '$appId' must not have sanction row")
            }

            # 4. Amount parsing and ceiling check
            $amt = [double]0
            if (-not [double]::TryParse($amtStr, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$amt)) {
                $errors.Add("Line $($lineNo): Non-numeric amount '$amtStr'")
            } else {
                if ($amt -le 0) {
                    $errors.Add("Line $($lineNo): Non-positive sanction amount $amt")
                }
                if ($amt -gt $d.EligLimit) {
                    $errors.Add("Line $($lineNo): Sanction amount $('{0:F2}' -f $amt) exceeds ELIGIBLE_LIMIT $('{0:F2}' -f $d.EligLimit)")
                }
                $totalAmount += $amt
            }
        } else {
            $errors.Add("Line $($lineNo): APP_ID '$appId' not found in UW-DECISION.txt")
        }

        # 5. Date validation
        if ($dateStr -notmatch '^\d{8}$') {
            $errors.Add("Line $($lineNo): Invalid date format '$dateStr' (expected YYYYMMDD)")
        }

        # 6. Condition cleared flag
        if ($condStr -eq 'Y') {
            $clearedCount++
        } elseif ($condStr -eq 'N') {
            $heldCount++
        } else {
            $errors.Add("Line $($lineNo): Invalid CONDITION_CLEARED '$condStr' (must be Y or N)")
        }
    }

    return [PSCustomObject]@{
        TotalRows    = $seenIds.Count
        ClearedRows  = $clearedCount
        HeldRows     = $heldCount
        TotalAmount  = $totalAmount
        Errors       = @($errors)
        Warnings     = @($warnings)
        IsValid      = ($errors.Count -eq 0)
    }
}

try {
    $res = Test-SanctionFileCore $SanctionPath $ValidPath $DecisionPath

    Write-Host "=========================================================="
    Write-Host "MSME LOANGUARD - SANCTION FIXTURE VALIDATION REPORT"
    Write-Host "=========================================================="
    Write-Host "Total Rows Checked : $($res.TotalRows)"
    Write-Host "Cleared (Y)        : $($res.ClearedRows)"
    Write-Host "Held (N)           : $($res.HeldRows)"
    Write-Host "Total Amount       : Rs $('{0:N2}' -f $res.TotalAmount)"
    Write-Host "Warnings           : $($res.Warnings.Count)"
    Write-Host "Errors             : $($res.Errors.Count)"
    $verdict = if ($res.IsValid) { "PASS (100% COMPLIANT)" } else { "FAIL" }
    Write-Host "Verdict            : $verdict"
    Write-Host "=========================================================="

    if (-not $res.IsValid) {
        Write-Host "ERROR DETAILS:" -ForegroundColor Red
        foreach ($err in $res.Errors) {
            Write-Host "  - $err" -ForegroundColor Red
        }
        exit 1
    }
    exit 0
} catch {
    Write-Error "[ERROR] Validation failed: $($_.Exception.Message)"
    exit 1
}
