# MSME LoanGuard Integration: Synthetic Sanction Fixture Generator (PowerShell)
# Generates reproducible, auditable synthetic sanction records matching Member 2's LNJOIN contract.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [Alias("valid")]
    [string]$ValidPath,

    [Parameter(Mandatory = $true)]
    [Alias("decision")]
    [string]$DecisionPath,

    [Parameter(Mandatory = $true)]
    [Alias("output")]
    [string]$OutputPath,

    [string]$BusinessDate = "20260128",

    [ValidateSet("none", "all")]
    [string]$ClearConditional = "none",

    [int]$CohortLimit = 0
)

$ErrorActionPreference = 'Stop'

try {
    if (-not (Test-Path -LiteralPath $ValidPath -PathType Leaf)) {
        throw "VALID file not found: $ValidPath"
    }
    if (-not (Test-Path -LiteralPath $DecisionPath -PathType Leaf)) {
        throw "UW-DECISION file not found: $DecisionPath"
    }

    # 1. Read VALID applications
    $validApps = @{}
    $validAppOrder = [System.Collections.Generic.List[string]]::new()
    $validLines = Get-Content -LiteralPath $ValidPath -Encoding utf8
    $lineNo = 0
    foreach ($rawLine in $validLines) {
        $lineNo++
        $line = $rawLine.Trim()
        if ([string]::IsNullOrWhiteSpace($line)) { continue }

        $parts = $line.Split([char]'|')
        if ($parts.Count -ne 15) {
            throw "Line $($lineNo): VALID.txt field count $($parts.Count) != 15"
        }
        $appId = $parts[0].Trim()
        if ($validApps.ContainsKey($appId)) {
            throw "Line $($lineNo): Duplicate APP_ID $appId in VALID.txt"
        }
        $reqAmt = [double]0
        if (-not [double]::TryParse($parts[9].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$reqAmt)) {
            throw "Line $($lineNo) [$appId]: Invalid REQ_AMOUNT '$($parts[9])'"
        }

        $validApps[$appId] = [PSCustomObject]@{
            BorrowerId = $parts[1].Trim()
            ReqAmt     = $reqAmt
            Tenure     = $parts[10].Trim()
            Purpose    = $parts[11].Trim()
        }
        $validAppOrder.Add($appId)

        if ($CohortLimit -gt 0 -and $validApps.Count -ge $CohortLimit) {
            break
        }
    }

    # 2. Read UW-DECISION applications
    $decisions = @{}
    $decLines = Get-Content -LiteralPath $DecisionPath -Encoding utf8
    $lineNo = 0
    foreach ($rawLine in $decLines) {
        $lineNo++
        $line = $rawLine.Trim()
        if ([string]::IsNullOrWhiteSpace($line)) { continue }

        $parts = $line.Split([char]'|')
        if ($parts.Count -ne 8) {
            throw "Line $($lineNo): UW-DECISION.txt field count $($parts.Count) != 8"
        }
        $appId = $parts[0].Trim()
        if (-not $validApps.ContainsKey($appId)) {
            continue
        }
        if ($decisions.ContainsKey($appId)) {
            throw "Line $($lineNo): Duplicate APP_ID $appId in UW-DECISION.txt"
        }

        $eligLimit = [double]0
        if (-not [double]::TryParse($parts[4].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$eligLimit)) {
            throw "Line $($lineNo) [$appId]: Non-numeric ELIGIBLE_LIMIT '$($parts[4])'"
        }

        $decisions[$appId] = [PSCustomObject]@{
            Score     = $parts[1].Trim()
            Band      = $parts[2].Trim()
            Decision  = $parts[3].Trim()
            EligLimit = $eligLimit
        }
    }

    # 3. Generate Sanction Rows
    $sanctionRows = [System.Collections.Generic.List[string]]::new()
    $approvedCount = 0
    $condCount = 0
    $condClearedCount = 0
    $condHeldCount = 0
    $referCount = 0
    $declinedCount = 0
    $totalAmount = [double]0

    foreach ($appId in $validAppOrder) {
        if (-not $decisions.ContainsKey($appId)) {
            throw "Application $appId exists in VALID.txt but missing in UW-DECISION.txt"
        }

        $v = $validApps[$appId]
        $d = $decisions[$appId]
        $decision = $d.Decision

        if ($decision -eq 'UW_APPROVED') {
            $approvedCount++
            $sancAmt = [Math]::Min($v.ReqAmt, $d.EligLimit)
            $condFlag = 'Y'
            $amtStr = ("{0:F2}" -f $sancAmt)
            $sanctionRows.Add("$appId|$amtStr|$BusinessDate|$condFlag")
            $totalAmount += $sancAmt
        }
        elseif ($decision -eq 'UW_COND') {
            $condCount++
            $sancAmt = [Math]::Min($v.ReqAmt, $d.EligLimit)
            if ($ClearConditional -eq 'all') {
                $condFlag = 'Y'
                $condClearedCount++
            } else {
                $condFlag = 'N'
                $condHeldCount++
            }
            $amtStr = ("{0:F2}" -f $sancAmt)
            $sanctionRows.Add("$appId|$amtStr|$BusinessDate|$condFlag")
            $totalAmount += $sancAmt
        }
        elseif ($decision -eq 'UW_REFER') {
            $referCount++
            # Contract: No sanction row generated for referred applications
        }
        elseif ($decision -eq 'UW_DECLINED') {
            $declinedCount++
            # Contract: No sanction row generated for declined applications
        }
        else {
            throw "Unknown decision '$decision' for application $appId"
        }
    }

    $outFull = [IO.Path]::GetFullPath($OutputPath)
    $outDir = Split-Path -Parent $outFull
    if ($outDir -and (-not (Test-Path $outDir))) {
        New-Item -ItemType Directory -Path $outDir -Force | Out-Null
    }

    [IO.File]::WriteAllLines($outFull, $sanctionRows, [System.Text.UTF8Encoding]::new($false))

    Write-Host "=========================================================="
    Write-Host "MSME LOANGUARD - SYNTHETIC SANCTION FIXTURE GENERATED"
    Write-Host "=========================================================="
    Write-Host "Cohort Size         : $($validApps.Count)"
    Write-Host "Approved (UW_APP)   : $approvedCount (Condition: Y)"
    Write-Host "Conditional(UW_COND): $condCount (Cleared: $condClearedCount, Held: $condHeldCount)"
    Write-Host "Referred (UW_REFER) : $referCount (No sanction row generated)"
    Write-Host "Declined (UW_DECL)  : $declinedCount (No sanction row generated)"
    Write-Host "Total Sanction Rows : $($sanctionRows.Count)"
    Write-Host "Total Sanctioned Rs : $('{0:N2}' -f $totalAmount)"
    Write-Host "Output File         : $OutputPath"
    Write-Host "=========================================================="
    exit 0
} catch {
    Write-Error "[ERROR] Sanction generation failed: $($_.Exception.Message)"
    exit 1
}
