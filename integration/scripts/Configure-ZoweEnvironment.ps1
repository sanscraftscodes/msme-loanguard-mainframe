# MSME LoanGuard - One-Time z/OS User ID (Z ID) Configuration Tool
# Prompts team members once for their z/OS User ID and optional Shared HLQ.
# Trims whitespace, uppercases input, validates mainframe qualifier rules,
# and persists the settings to user-config.json for automatic project-wide use.
# DOES NOT store passwords, credentials, or secrets.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$false, Position=0)]
    [string]$ZoweUserId = "",

    [Parameter(Mandatory=$false, Position=1)]
    [string]$SharedHlq = "",

    [Parameter(Mandatory=$false)]
    [string]$IntegratedRoot = "",

    [switch]$NonInteractive,
    [switch]$ShowConfig,
    [switch]$Reset
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($IntegratedRoot)) {
    $IntegratedRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}
$IntegratedRoot = [System.IO.Path]::GetFullPath($IntegratedRoot)

# Import format validation function
. (Join-Path $PSScriptRoot "Get-ZoweEnvironment.ps1")

$configJsonPath = Join-Path $IntegratedRoot "integration\configs\user-config.json"
$rootConfigPath = Join-Path $IntegratedRoot ".zos-config.json"

if ($Reset) {
    if (Test-Path $configJsonPath) { Remove-Item $configJsonPath -Force }
    if (Test-Path $rootConfigPath) { Remove-Item $rootConfigPath -Force }
    Remove-Item Env:\ZOWE_USER_ID -ErrorAction SilentlyContinue
    Remove-Item Env:\ZOWE_SHARED_HLQ -ErrorAction SilentlyContinue
    Write-Host "[RESET] Cleared existing z/OS user configuration.`n" -ForegroundColor Yellow
}

if ($ShowConfig) {
    if (Test-Path $configJsonPath) {
        Write-Host "Current Configuration in ${configJsonPath}:" -ForegroundColor Cyan
        Get-Content $configJsonPath | Write-Host
    } else {
        Write-Host "No configuration file found at $configJsonPath." -ForegroundColor Yellow
    }
    return
}

Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "         MSME LOANGUARD - MAINFRAME ONE-TIME USER CONFIGURATION" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "This tool sets up your personal z/OS User ID (Z ID) for all LoanGuard scripts."
Write-Host "Settings are saved locally and used automatically. You only need to run this once."
Write-Host "NOTE: Passwords, tokens, and secrets are NEVER stored.`n"

# 1. Prompt for Z ID if not provided
if ([string]::IsNullOrWhiteSpace($ZoweUserId)) {
    $existing = ""
    if (Test-Path $configJsonPath) {
        try {
            $prev = Get-Content $configJsonPath -Raw | ConvertFrom-Json
            if ($prev.zowe_user_id) { $existing = $prev.zowe_user_id }
        } catch {}
    }
    $promptText = if ($existing) { "Enter your z/OS User ID [default: $existing]" } else { "Enter your z/OS User ID (e.g. USERHLQ)" }
    $rawInput = Read-Host $promptText
    if ([string]::IsNullOrWhiteSpace($rawInput) -and $existing) {
        $ZoweUserId = $existing
    } else {
        $ZoweUserId = $rawInput
    }
}

# Normalize: trim whitespace and convert to uppercase
$ZoweUserId = $ZoweUserId.Trim().ToUpper()

# 2. Validate Z ID format
if (-not (Test-ValidZId -ZId $ZoweUserId)) {
    Write-Host "[ERROR] Invalid z/OS User ID format: '$ZoweUserId'" -ForegroundColor Red
    Write-Host "A valid Z ID must:" -ForegroundColor Red
    Write-Host "  - Be between 1 and 8 characters in length." -ForegroundColor Red
    Write-Host "  - Begin with an alphabetic character (A-Z) or national character (@, #, $)." -ForegroundColor Red
    Write-Host "  - Contain only alphanumeric characters (A-Z, 0-9) or national characters (@, #, $)." -ForegroundColor Red
    throw "Format validation failed for z/OS User ID."
}

# 3. Prompt for Shared Project HLQ (optional, defaults to User ID)
if ([string]::IsNullOrWhiteSpace($SharedHlq)) {
    $existingShared = $ZoweUserId
    if (Test-Path $configJsonPath) {
        try {
            $prev = Get-Content $configJsonPath -Raw | ConvertFrom-Json
            if ($prev.shared_hlq) { $existingShared = $prev.shared_hlq }
        } catch {}
    }
    $isInteractive = [Environment]::UserInteractive -and (-not $NonInteractive) -and (-not $PSBoundParameters.ContainsKey('ZoweUserId'))
    if ($isInteractive) {
        Write-Host "`nShared Project HLQ (for cross-member integration datasets, e.g. APPLN.VALID):"
        Write-Host "Press ENTER to use your personal ID ($ZoweUserId) for single-developer mode,"
        Write-Host "or enter a team/shared HLQ if integrating across different mainframe IDs."
        $rawShared = Read-Host "Shared Project HLQ [default: $existingShared]"
        if ([string]::IsNullOrWhiteSpace($rawShared)) {
            $SharedHlq = $existingShared
        } else {
            $SharedHlq = $rawShared
        }
    } else {
        $SharedHlq = $existingShared
    }
}

$SharedHlq = $SharedHlq.Trim().ToUpper()
if (-not (Test-ValidZId -ZId $SharedHlq)) {
    Write-Host "[ERROR] Invalid Shared HLQ format: '$SharedHlq'" -ForegroundColor Red
    throw "Format validation failed for Shared HLQ."
}

# 4. Construct configuration payload
$configPayload = [ordered]@{
    zowe_user_id      = $ZoweUserId
    shared_hlq        = $SharedHlq
    dsn_prefix        = "$ZoweUserId.LNGUARD"
    shared_prefix     = "$SharedHlq.LNGUARD"
    load_library      = "$ZoweUserId.LOAD"
    source_pds        = "$ZoweUserId.SOURCE"
    rexx_pds          = "$ZoweUserId.LNGUARD.REXX"
    jcl_pds           = "$ZoweUserId.JCL"
    configured_at     = (Get-Date).ToString("o")
    configured_by     = $env:USERNAME
    machine           = $env:COMPUTERNAME
    note              = "Portable z/OS environment configuration. No passwords or secrets are stored here."
}

# Ensure directory exists and write JSON
$cfgDir = Split-Path -Parent $configJsonPath
if (-not (Test-Path $cfgDir)) { New-Item -ItemType Directory -Path $cfgDir -Force | Out-Null }
$configPayload | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $configJsonPath -Encoding utf8
$configPayload | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $rootConfigPath -Encoding utf8

# Set session environment variables
$env:ZOWE_USER_ID    = $ZoweUserId
$env:ZOWE_SHARED_HLQ = $SharedHlq

Write-Host "`n================================================================================" -ForegroundColor Green
Write-Host "               [SUCCESS] z/OS ENVIRONMENT CONFIGURED CLEANLY" -ForegroundColor Green
Write-Host "================================================================================" -ForegroundColor Green
Write-Host "Personal z/OS User ID (HLQ)  : $ZoweUserId" -ForegroundColor Yellow
Write-Host "Shared Project Prefix (Handoff): $SharedHlq.LNGUARD" -ForegroundColor Yellow
Write-Host "Load Module Library           : $ZoweUserId.LOAD" -ForegroundColor Yellow
Write-Host "Source PDS                    : $ZoweUserId.SOURCE" -ForegroundColor Yellow
Write-Host "Configuration Saved To        : $configJsonPath" -ForegroundColor Gray
Write-Host "                                $rootConfigPath" -ForegroundColor Gray
Write-Host "`nYou can now run any pipeline script without specifying your Z ID each time." -ForegroundColor Cyan
Write-Host "Example: .\run-integrated.ps1 -Mode Mainframe`n" -ForegroundColor Cyan
