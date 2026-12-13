Set-StrictMode -Version Latest

function Read-LgJsonFile {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Required Member 5 input is missing: $Path"
    }

    return Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
}

function Read-LgCsvRows {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Required Member 5 input is missing: $Path"
    }

    $rows = @(Import-Csv -LiteralPath $Path)
    if ($rows.Count -eq 1 -and $rows[0].PSObject.Properties.Count -eq 0) {
        return @()
    }

    return $rows
}

function Get-LgMember5ControlReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Member3OutputDirectory,
        [Parameter(Mandatory = $true)][string]$Member4OutputDirectory
    )

    $m3 = Read-LgJsonFile -Path (Join-Path $Member3OutputDirectory 'M3-SUMMARY.json')
    $m4 = Read-LgJsonFile -Path (Join-Path $Member4OutputDirectory 'M4-SUMMARY.json')
    $integrationPath = Join-Path $Member4OutputDirectory 'M3-M4-INTEGRATION-SUMMARY.json'
    $integration = if (Test-Path -LiteralPath $integrationPath -PathType Leaf) {
        Read-LgJsonFile -Path $integrationPath
    } else {
        $null
    }

    $files = @{
        M3LoanQuality = Join-Path $Member3OutputDirectory 'M3-LOAN-QUALITY.csv'
        M3Exceptions = Join-Path $Member3OutputDirectory 'M3-EXCEPTIONS.csv'
        M4Classifications = Join-Path $Member4OutputDirectory 'M4-CLASSIFICATION.csv'
        M4ProvisionRows = Join-Path $Member4OutputDirectory 'M4-PROVISIONS.csv'
        M4EwsRows = Join-Path $Member4OutputDirectory 'M4-EWS-SCORES.csv'
        M4AlertRows = Join-Path $Member4OutputDirectory 'M4-ALERTS.csv'
        M4Exceptions = Join-Path $Member4OutputDirectory 'M4-EXCEPTIONS.csv'
    }
    $counts = @{}
    foreach ($name in $files.Keys) {
        $counts[$name] = @(Read-LgCsvRows -Path $files[$name]).Count
    }

    $controlExceptions = [System.Collections.Generic.List[object]]::new()
    $blockedGates = [System.Collections.Generic.List[string]]::new()
    if ($m3.validationStatus -ne 'PASS') {
        $controlExceptions.Add([PSCustomObject]@{
            code = 'M3_VALIDATION_NOT_PASS'
            detail = "Member 3 validation status is '$($m3.validationStatus)'."
        })
    }
    if ($counts.M3LoanQuality -ne $counts.M4Classifications) {
        $controlExceptions.Add([PSCustomObject]@{
            code = 'CLASSIFICATION_COUNT_MISMATCH'
            detail = "Validated loans=$($counts.M3LoanQuality); classifications=$($counts.M4Classifications)."
        })
    }
    if ($m3.exceptionCount -ne $counts.M3Exceptions) {
        $controlExceptions.Add([PSCustomObject]@{
            code = 'M3_EXCEPTION_COUNT_MISMATCH'
            detail = "M3 summary=$($m3.exceptionCount); M3 exception file=$($counts.M3Exceptions)."
        })
    }
    if ($counts.M3Exceptions -gt 0) {
        $controlExceptions.Add([PSCustomObject]@{
            code = 'M3_VALIDATION_EXCEPTIONS_PRESENT'
            detail = "$($counts.M3Exceptions) Member 3 validation exception row(s) require disposition."
        })
    }
    if ($m4.exceptionCount -ne $counts.M4Exceptions) {
        $controlExceptions.Add([PSCustomObject]@{
            code = 'M4_EXCEPTION_COUNT_MISMATCH'
            detail = "M4 summary=$($m4.exceptionCount); M4 exception file=$($counts.M4Exceptions)."
        })
    }
    if ($null -ne $integration -and $integration.member2InputsModified -ne $false) {
        $controlExceptions.Add([PSCustomObject]@{
            code = 'MEMBER2_INPUT_PRESERVATION_FAILED'
            detail = 'Integration evidence does not confirm Member 2 inputs remained unchanged.'
        })
    }

    if ($m3.financialReconciliation -like 'BLOCKED*') {
        $blockedGates.Add("Member 3 financial reconciliation: $($m3.financialReconciliation)")
    }
    if ($m3.disbursementExceptionLayout -like 'BLOCKED*') {
        $blockedGates.Add("Member 3 disbursement exception interpretation: $($m3.disbursementExceptionLayout)")
    }
    if ($m4.status -like '*BLOCKED*') {
        foreach ($gate in @($m4.blockedItems)) {
            $blockedGates.Add([string]$gate)
        }
        if (@($m4.blockedItems).Count -eq 0) {
            $blockedGates.Add("Member 4 status: $($m4.status)")
        }
    }
    if ($counts.M4ProvisionRows -gt 0 -and
        @(Read-LgCsvRows -Path $files.M4ProvisionRows |
            Where-Object { $_.Status -like 'BLOCKED*' }).Count -gt 0) {
        $blockedGates.Add('Member 4 provision rows are present but policy-blocked.')
    }
    if ($counts.M4EwsRows -eq 0) {
        $blockedGates.Add('No approved EWS scores are available.')
    }
    if ($counts.M4AlertRows -eq 0) {
        $blockedGates.Add('No alert events or persistent alert state are available.')
    }

    $status = if ($controlExceptions.Count -gt 0) {
        'CONTROL_EXCEPTION'
    } else {
        'INTERIM_BLOCKED'
    }
    return [PSCustomObject][ordered]@{
        schemaVersion = '1.0'
        member = '5'
        status = $status
        productionGateStatus = 'BLOCKED'
        asOfDate = $m4.asOfDate
        member3ValidationStatus = $m3.validationStatus
        member3FinancialReconciliation = $m3.financialReconciliation
        disbursementExceptionLayout = $m3.disbursementExceptionLayout
        counts = [PSCustomObject]$counts
        controlExceptionCount = $controlExceptions.Count
        controlExceptions = @($controlExceptions)
        blockedGateCount = $blockedGates.Count
        blockedGates = @($blockedGates | Select-Object -Unique)
        member2InputsModified = if ($null -eq $integration) { $null } else { $integration.member2InputsModified }
        localTests = 'See data/member4/output/M3-M4-TEST-EVIDENCE.json and data/member5/output/M5-TEST-EVIDENCE.json; local tests are not a z/OS result.'
        mainframeEvidence = 'See data/member3/output/zowe/T261109A/ and data/member5/output/zowe/.'
        alertPersistence = 'NOT_VERIFIED'
    }
}

function Write-LgMember5ControlReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Member3OutputDirectory,
        [Parameter(Mandatory = $true)][string]$Member4OutputDirectory,
        [Parameter(Mandatory = $true)][string]$OutputDirectory
    )

    $report = Get-LgMember5ControlReport `
        -Member3OutputDirectory $Member3OutputDirectory `
        -Member4OutputDirectory $Member4OutputDirectory
    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    $encoding = [System.Text.UTF8Encoding]::new($false)
    $jsonPath = Join-Path $OutputDirectory 'M5-CONTROL-SUMMARY.json'
    [System.IO.File]::WriteAllText(
        $jsonPath,
        (ConvertTo-Json -InputObject $report -Depth 10) + "`r`n",
        $encoding
    )

    $controlRows = [System.Collections.Generic.List[object]]::new()
    $controlRows.Add([PSCustomObject]@{ Control = 'M5_STATUS'; Value = $report.status; Result = $report.status })
    $controlRows.Add([PSCustomObject]@{ Control = 'PRODUCTION_GATE'; Value = $report.productionGateStatus; Result = 'BLOCKED' })
    foreach ($property in $report.counts.PSObject.Properties) {
        $controlRows.Add([PSCustomObject]@{ Control = $property.Name; Value = $property.Value; Result = 'MEASURED' })
    }
    foreach ($gate in $report.blockedGates) {
        $controlRows.Add([PSCustomObject]@{ Control = 'BLOCKED_GATE'; Value = $gate; Result = 'BLOCKED' })
    }
    foreach ($exception in $report.controlExceptions) {
        $controlRows.Add([PSCustomObject]@{ Control = $exception.code; Value = $exception.detail; Result = 'FAIL' })
    }
    $csvPath = Join-Path $OutputDirectory 'M5-CONTROL-REGISTER.csv'
    $controlRows | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8
    return $report
}

Export-ModuleMember -Function Get-LgMember5ControlReport, Write-LgMember5ControlReport
