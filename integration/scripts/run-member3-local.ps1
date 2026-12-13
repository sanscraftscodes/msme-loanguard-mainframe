[CmdletBinding()]
param(
    [string]$IntegratedRoot = "",
    [string]$LoanMasterPath = "",
    [string]$TransactionPath = "",
    [string]$SchedulePath = "",
    [string]$DisbursementExceptionPath = "",
    [string]$OutputDirectory = ""
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($IntegratedRoot)) {
    $IntegratedRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}

try {
    Import-Module (Join-Path $PSScriptRoot 'LoanGuard.Member3.psm1') -Force
    $result = Invoke-LgMember3 -IntegratedRoot $IntegratedRoot -LoanMasterPath $LoanMasterPath -TransactionPath $TransactionPath -SchedulePath $SchedulePath -DisbursementExceptionPath $DisbursementExceptionPath -OutputDirectory $OutputDirectory
    Write-Output "Member 3 validation: $($result.Status); exceptions: $($result.ExceptionCount)"
    Write-Output "Financial reconciliation: $($result.Summary.financialReconciliation)"
    Write-Output "Evidence: $($result.OutputDirectory)"
    if ($result.Status -eq 'FAIL') { exit 4 }
    if ($result.Summary.financialReconciliation -like 'BLOCKED*') { exit 4 }
    exit 0
} catch {
    [Console]::Error.WriteLine("Member 3 failed: $($_.Exception.Message)")
    exit 8
}
