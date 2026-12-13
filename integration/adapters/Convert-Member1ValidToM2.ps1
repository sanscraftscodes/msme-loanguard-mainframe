# MSME LoanGuard Integration: Monetary Format Adapter (PowerShell)
# Converts Member 1's 11-digit implied-cents format (PIC 9(9)V99 e.g. '00164000000')
# into Member 2's explicit two-decimal text format ('1640000.00').
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [Alias("input")]
    [string]$InputPath,

    [Parameter(Mandatory = $true)]
    [Alias("output")]
    [string]$OutputPath
)

$ErrorActionPreference = 'Stop'

function Convert-MonetaryField([string]$Val, [string]$FieldName, [int]$LineNo) {
    $clean = $Val.Trim()

    # Case 1: Already formatted with explicit two-decimal format (e.g. '1640000.00')
    if ($clean -match '^\d+\.\d{2}$') {
        return $clean
    }

    # Case 2: Exact 11-digit implied-cents string (e.g. '00164000000' -> '1640000.00')
    if ($clean -match '^\d{11}$') {
        $rupees = [int64]$clean.Substring(0, 9)
        $paise = $clean.Substring(9, 2)
        return "$rupees.$paise"
    }

    # Case 3: Whole-rupee integer digits (e.g. '1640000' -> '1640000.00')
    if ($clean -match '^\d+$') {
        return "$([int64]$clean).00"
    }

    throw "Line $($LineNo) [$FieldName]: Invalid non-numeric monetary format '$clean'"
}

try {
    if (-not (Test-Path -LiteralPath $InputPath -PathType Leaf)) {
        throw "Input file not found: $InputPath"
    }

    $fullOut = [IO.Path]::GetFullPath($OutputPath)
    $outDir = Split-Path -Parent $fullOut
    if ($outDir -and (-not (Test-Path $outDir))) {
        New-Item -ItemType Directory -Path $outDir -Force | Out-Null
    }

    $lines = Get-Content -LiteralPath $InputPath -Encoding utf8
    $convertedLines = [System.Collections.Generic.List[string]]::new()
    $lineNo = 0

    foreach ($rawLine in $lines) {
        $lineNo++
        $line = $rawLine.Trim()
        if ([string]::IsNullOrWhiteSpace($line)) {
            continue
        }

        $fields = $line.Split([char]'|')
        if ($fields.Count -ne 15) {
            throw "Line $($lineNo): Field count $($fields.Count) != 15 (Expected 15 pipe-delimited fields)"
        }

        # Field 10: REQ_AMOUNT (index 9)
        $fields[9] = Convert-MonetaryField $fields[9] "REQ_AMOUNT" $lineNo

        # Field 15: COLLATERAL_VALUE (index 14)
        $fields[14] = Convert-MonetaryField $fields[14] "COLLATERAL_VALUE" $lineNo

        $convertedLines.Add(($fields -join '|'))
    }

    [IO.File]::WriteAllLines([IO.Path]::GetFullPath($OutputPath), $convertedLines, [System.Text.UTF8Encoding]::new($false))
    Write-Host "[SUCCESS] Converted $($convertedLines.Count) records to explicit decimal format: $OutputPath"
    exit 0
} catch {
    Write-Error "[ERROR] Monetary conversion failed: $($_.Exception.Message)"
    exit 1
}
