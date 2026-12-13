[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$AsOfDate,
    [string]$IntegratedRoot = "",
    [string]$M3OutputDirectory = "",
    [string]$M4OutputDirectory = "",
    [string]$NpaClearancePath = "",
    [string]$ProvisionPolicyPath = "",
    [string]$UnsecuredBalancesPath = "",
    [string]$EwsScoresPath = "",
    [string]$AlertEventsPath = "",
    [string]$AlertPolicyPath = ""
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($IntegratedRoot)) {
    $IntegratedRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}
if ([string]::IsNullOrWhiteSpace($M3OutputDirectory)) {
    $M3OutputDirectory = Join-Path $IntegratedRoot 'data\member3\output'
}
if ([string]::IsNullOrWhiteSpace($M4OutputDirectory)) {
    $M4OutputDirectory = Join-Path $IntegratedRoot 'data\member4\output'
}

try {
    Import-Module (Join-Path $PSScriptRoot 'LoanGuard.Member3.psm1') -Force
    Import-Module (Join-Path $PSScriptRoot 'LoanGuard.Member4.psm1') -Force
    $m3 = Invoke-LgMember3 -IntegratedRoot $IntegratedRoot -OutputDirectory $M3OutputDirectory
    $m4 = Invoke-LgMember4 -IntegratedRoot $IntegratedRoot -AsOfDate $AsOfDate -Member3OutputDirectory $M3OutputDirectory -OutputDirectory $M4OutputDirectory -NpaClearancePath $NpaClearancePath -ProvisionPolicyPath $ProvisionPolicyPath -UnsecuredBalancesPath $UnsecuredBalancesPath -EwsScoresPath $EwsScoresPath -AlertEventsPath $AlertEventsPath -AlertPolicyPath $AlertPolicyPath

    $integrationStatus = if ($m3.Status -eq 'FAIL' -or $m4.Status -eq 'FAIL') { 'FAIL' } elseif ($m3.Summary.financialReconciliation -like 'BLOCKED*' -or $m4.Status -like '*BLOCKED*') { 'PASS_WITH_BLOCKED_GATES' } else { 'PASS' }
    $integration = [ordered]@{
        schemaVersion = '1.1'
        asOfDate = $AsOfDate
        status = $integrationStatus
        member3ValidationStatus = $m3.ValidationStatus
        member3FinancialReconciliation = $m3.Summary.financialReconciliation
        member4Status = $m4.Status
        member3OutputDirectory = 'data/member3/output'
        member4OutputDirectory = 'data/member4/output'
        member2InputsModified = $false
        execution = [ordered]@{
            layer = 'LOCAL'
            submittedZosJobs = $false
        }
        mainframeEvidencePath = 'data/member3/output/zowe/T261109A/'
    }
    $integrationPath = Join-Path $M4OutputDirectory 'M3-M4-INTEGRATION-SUMMARY.json'
    $json = ConvertTo-Json -InputObject $integration -Depth 10
    $encoding = [System.Text.UTF8Encoding]::new($false)
    [System.IO.File]::WriteAllText($integrationPath, $json + "`r`n", $encoding)

    Write-Output "Member 3/4 local integration: $integrationStatus"
    Write-Output "M3 validation: $($m3.Status); reconciliation: $($m3.Summary.financialReconciliation)"
    Write-Output "M4: $($m4.Status); as-of date: $AsOfDate"
    Write-Output "Evidence: $M3OutputDirectory; $M4OutputDirectory"
    if ($integrationStatus -eq 'FAIL' -or $integrationStatus -eq 'PASS_WITH_BLOCKED_GATES') { exit 4 }
    exit 0
} catch {
    [Console]::Error.WriteLine("Member 3/4 integration failed: $($_.Exception.Message)")
    exit 8
}
