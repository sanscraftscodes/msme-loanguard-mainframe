[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$AsOfDate,
    [string]$IntegratedRoot = "",
    [string]$Member3OutputDirectory = "",
    [string]$OutputDirectory = "",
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

try {
    Import-Module (Join-Path $PSScriptRoot 'LoanGuard.Member4.psm1') -Force
    $result = Invoke-LgMember4 -IntegratedRoot $IntegratedRoot -AsOfDate $AsOfDate -Member3OutputDirectory $Member3OutputDirectory -OutputDirectory $OutputDirectory -NpaClearancePath $NpaClearancePath -ProvisionPolicyPath $ProvisionPolicyPath -UnsecuredBalancesPath $UnsecuredBalancesPath -EwsScoresPath $EwsScoresPath -AlertEventsPath $AlertEventsPath -AlertPolicyPath $AlertPolicyPath
    Write-Output "Member 4 processing: $($result.Status); exceptions: $($result.ExceptionCount)"
    Write-Output "Classifications: $($result.Summary.classificationCount); provisions: $($result.Summary.provisionCount); EWS scores: $($result.Summary.ewsScoreCount); alert events: $($result.Summary.alertEventCount)"
    Write-Output "Evidence: $($result.OutputDirectory)"
    if ($result.Status -eq 'FAIL') { exit 4 }
    if ($result.Status -like '*BLOCKED*') { exit 4 }
    exit 0
} catch {
    [Console]::Error.WriteLine("Member 4 failed: $($_.Exception.Message)")
    exit 8
}
