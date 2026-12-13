[CmdletBinding()]
param(
    [string]$IntegratedRoot = '',
    [string]$Member3OutputDirectory = '',
    [string]$Member4OutputDirectory = '',
    [string]$OutputDirectory = ''
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($IntegratedRoot)) {
    $IntegratedRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}
if ([string]::IsNullOrWhiteSpace($Member3OutputDirectory)) {
    $Member3OutputDirectory = Join-Path $IntegratedRoot 'data\member3\output'
}
if ([string]::IsNullOrWhiteSpace($Member4OutputDirectory)) {
    $Member4OutputDirectory = Join-Path $IntegratedRoot 'data\member4\output'
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path $IntegratedRoot 'data\member5\output'
}

try {
    Import-Module (Join-Path $PSScriptRoot 'LoanGuard.Member5.psm1') -Force
    $report = Write-LgMember5ControlReport `
        -Member3OutputDirectory $Member3OutputDirectory `
        -Member4OutputDirectory $Member4OutputDirectory `
        -OutputDirectory $OutputDirectory
    Write-Output "Member 5 control status: $($report.status)"
    Write-Output "Production gate: $($report.productionGateStatus)"
    Write-Output "Control exceptions: $($report.controlExceptionCount)"
    Write-Output "Blocked gates: $($report.blockedGateCount)"
    Write-Output "Evidence: $OutputDirectory"
    if ($report.status -eq 'CONTROL_EXCEPTION' -or $report.productionGateStatus -eq 'BLOCKED') {
        exit 4
    }
    exit 0
} catch {
    [Console]::Error.WriteLine("Member 5 control failed: $($_.Exception.Message)")
    exit 8
}
