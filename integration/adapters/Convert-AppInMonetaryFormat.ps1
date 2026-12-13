# MSME LoanGuard Integration: Application Input Monetary Format Adapter (PowerShell)
# Converts whole-rupee integers from synthetic_input/APPIN-PIPE.txt into
# the 11-digit zero-padded implied-cents format (PIC 9(9)V99 e.g. '00164000000')
# required by mainframe programs LNAPPVAL and LNAPPVAL-IBM.
#
# Preserves source data verbatim. Never overwrites InputPath.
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

function Format-MonetaryToImpliedPaise([string]$Val, [string]$FieldName, [int]$LineNo) {
    if ([string]::IsNullOrWhiteSpace($Val)) {
        throw "Line $($LineNo) [$FieldName]: Blank or empty monetary value"
    }

    $clean = $Val.Trim()

    # Case 1: Already exact 11-digit zero-padded implied-paise string (e.g. '00164000000')
    if ($clean -match '^\d{11}$') {
        return $clean
    }

    # Case 2: Explicit two-decimal format (e.g. '1640000.00')
    if ($clean -match '^\d+\.\d{2}$') {
        $parts = $clean.Split([char]'.')
        $rupees = [int64]$parts[0]
        $paise = [int64]$parts[1]
        if ($rupees -gt 999999999) {
            throw "Line $($LineNo) [$FieldName]: Monetary value '$clean' exceeds maximum 9(9)V99 capacity (Rs 999,999,999.99)"
        }
        $totalPaise = ($rupees * 100) + $paise
        return $totalPaise.ToString("D11")
    }

    # Case 3: Whole-rupee integer string (e.g. '1640000' -> Rs 1,640,000 -> 00164000000)
    if ($clean -match '^\d+$') {
        $rupees = [int64]$clean
        if ($rupees -gt 999999999) {
            throw "Line $($LineNo) [$FieldName]: Whole-rupee value '$clean' exceeds maximum 9(9)V99 capacity (Rs 999,999,999)"
        }
        $totalPaise = $rupees * 100
        return $totalPaise.ToString("D11")
    }

    # Validation errors: negative, non-numeric, decimal scale mismatch
    if ($clean -match '^-') {
        throw "Line $($LineNo) [$FieldName]: Negative monetary amount '$clean' is prohibited"
    }
    if ($clean -match '\.\d{1}$') {
        throw "Line $($LineNo) [$FieldName]: Incomplete single-decimal scale in '$clean' (expected 2 decimal places)"
    }
    if ($clean -match '\.\d{3,}$') {
        throw "Line $($LineNo) [$FieldName]: Fractional scale exceeds 2 decimal places in '$clean'"
    }

    throw "Line $($LineNo) [$FieldName]: Invalid non-numeric monetary format '$clean'"
}

try {
    $fullIn = [IO.Path]::GetFullPath($InputPath)
    if (-not (Test-Path -LiteralPath $fullIn -PathType Leaf)) {
        throw "Input file not found: $fullIn"
    }

    $fullOut = [IO.Path]::GetFullPath($OutputPath)
    if ($fullIn -eq $fullOut) {
        throw "OutputPath must not be identical to InputPath. Original source files must remain untouched."
    }

    $outDir = Split-Path -Parent $fullOut
    if ($outDir -and (-not (Test-Path $outDir))) {
        New-Item -ItemType Directory -Path $outDir -Force | Out-Null
    }

    $lines = Get-Content -LiteralPath $fullIn -Encoding utf8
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
        $fields[9] = Format-MonetaryToImpliedPaise $fields[9] "REQ_AMOUNT" $lineNo

        # Field 15: COLLATERAL_VALUE (index 14)
        $fields[14] = Format-MonetaryToImpliedPaise $fields[14] "COLLATERAL_VALUE" $lineNo

        $convertedLines.Add(($fields -join '|'))
    }

    [IO.File]::WriteAllLines($fullOut, $convertedLines, [System.Text.UTF8Encoding]::new($false))
    Write-Host "[SUCCESS] Adapted $($convertedLines.Count) application records to 11-digit implied-paise format: $OutputPath"
    exit 0
} catch {
    Write-Error "[ERROR] Application monetary format adaptation failed: $($_.Exception.Message)"
    exit 1
}
