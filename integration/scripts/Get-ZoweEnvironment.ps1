# MSME LoanGuard - Portable z/OS Environment Configuration Module
# Provides dynamic resolution and validation of z/OS User ID (Z ID) and Shared Project HLQ.
# Eliminates personal hardcoded user IDs across all pipeline scripts.
# DOES NOT store passwords, API tokens, or secrets.
[CmdletBinding()]
param()

function Test-ValidZId {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$false)]
        [string]$ZId
    )

    if ([string]::IsNullOrWhiteSpace($ZId)) {
        return $false
    }
    $trimmed = $ZId.Trim().ToUpper()
    # z/OS qualifier rules: 1-8 chars, starts with A-Z or national (@, #, $), followed by alphanumeric or national
    if ($trimmed -match '^[A-Z@#$][A-Z0-9@#$]{0,7}$') {
        return $true
    }
    return $false
}

function Get-ZoweConfig {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$false)]
        [string]$ExplicitHlq = "",
        [Parameter(Mandatory=$false)]
        [string]$ExplicitSharedHlq = "",
        [Parameter(Mandatory=$false)]
        [string]$IntegratedRoot = "",
        [switch]$NonInteractive
    )

    if ([string]::IsNullOrWhiteSpace($IntegratedRoot)) {
        # Determine root from PSScriptRoot or current location
        if ($PSScriptRoot) {
            $IntegratedRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
        } else {
            $IntegratedRoot = Get-Location
        }
    }
    $IntegratedRoot = [System.IO.Path]::GetFullPath($IntegratedRoot)

    $resolvedId = ""
    $resolvedShared = ""
    $source = ""

    # Priority 1: Explicit parameters passed by caller
    if (-not [string]::IsNullOrWhiteSpace($ExplicitHlq)) {
        $candidate = $ExplicitHlq.Trim().ToUpper()
        if (Test-ValidZId -ZId $candidate) {
            $resolvedId = $candidate
            $source = "CommandLineParameter"
        } else {
            throw "Invalid Z ID specified in parameter: '$ExplicitHlq'. A valid z/OS user ID must be 1-8 characters, start with A-Z or national (@,#,$), and contain only alphanumeric/national characters."
        }
    }
    if (-not [string]::IsNullOrWhiteSpace($ExplicitSharedHlq)) {
        $candidateShared = $ExplicitSharedHlq.Trim().ToUpper()
        if (Test-ValidZId -ZId $candidateShared) {
            $resolvedShared = $candidateShared
        } else {
            throw "Invalid Shared HLQ specified in parameter: '$ExplicitSharedHlq'."
        }
    }

    # Priority 2: Session environment variables
    if ([string]::IsNullOrWhiteSpace($resolvedId)) {
        $envId = if ($env:ZOWE_USER_ID) { $env:ZOWE_USER_ID } else { $env:ZOWE_HLQ }
        if (-not [string]::IsNullOrWhiteSpace($envId)) {
            $candidate = $envId.Trim().ToUpper()
            if (Test-ValidZId -ZId $candidate) {
                $resolvedId = $candidate
                $source = "EnvironmentVariable"
            }
        }
    }
    if ([string]::IsNullOrWhiteSpace($resolvedShared)) {
        $envShared = if ($env:ZOWE_SHARED_HLQ) { $env:ZOWE_SHARED_HLQ } else { $env:ZOWE_SHARED }
        if (-not [string]::IsNullOrWhiteSpace($envShared)) {
            $candidateShared = $envShared.Trim().ToUpper()
            if (Test-ValidZId -ZId $candidateShared) {
                $resolvedShared = $candidateShared
            }
        }
    }

    # Priority 3: Local configuration files (user-config.json or .zos-config.json)
    $candidateFiles = @(
        (Join-Path $IntegratedRoot "integration\configs\user-config.json"),
        (Join-Path $IntegratedRoot ".zos-config.json"),
        (Join-Path (Split-Path -Parent $IntegratedRoot) ".zos-config.json")
    )
    if ([string]::IsNullOrWhiteSpace($resolvedId) -or [string]::IsNullOrWhiteSpace($resolvedShared)) {
        foreach ($cfgFile in $candidateFiles) {
            if (Test-Path -LiteralPath $cfgFile -PathType Leaf) {
                try {
                    $json = Get-Content -LiteralPath $cfgFile -Raw | ConvertFrom-Json
                    if ([string]::IsNullOrWhiteSpace($resolvedId) -and $json.zowe_user_id -and (Test-ValidZId -ZId $json.zowe_user_id)) {
                        $resolvedId = $json.zowe_user_id.Trim().ToUpper()
                        if ([string]::IsNullOrWhiteSpace($source)) {
                            $source = "ConfigFile ($cfgFile)"
                        }
                    }
                    if ([string]::IsNullOrWhiteSpace($resolvedShared) -and $json.shared_hlq -and (Test-ValidZId -ZId $json.shared_hlq)) {
                        $resolvedShared = $json.shared_hlq.Trim().ToUpper()
                    }
                    if ($resolvedId -and $resolvedShared) {
                        break
                    }
                } catch {
                    # Ignore malformed config and continue
                }
            }
        }
    }

    # Priority 4: Interactive console prompt (if not NonInteractive and host supports UI)
    if ([string]::IsNullOrWhiteSpace($resolvedId)) {
        $isInteractive = [Environment]::UserInteractive -and (-not $NonInteractive)
        if ($isInteractive -and ($Host.UI.RawUI)) {
            Write-Host "`n[ZOWE CONFIGURATION] No active z/OS User ID configured." -ForegroundColor Yellow
            $inputVal = Read-Host "Enter your z/OS User ID (e.g., USERHLQ)"
            if (-not [string]::IsNullOrWhiteSpace($inputVal)) {
                $candidate = $inputVal.Trim().ToUpper()
                if (Test-ValidZId -ZId $candidate) {
                    $resolvedId = $candidate
                    $source = "InteractivePrompt"

                    # Automatically persist so the user is only asked once
                    $autoSavePath = Join-Path $IntegratedRoot "integration\configs\user-config.json"
                    $cfgObj = [ordered]@{
                        zowe_user_id  = $resolvedId
                        shared_hlq    = if (-not [string]::IsNullOrWhiteSpace($ExplicitSharedHlq)) { $ExplicitSharedHlq.Trim().ToUpper() } else { $resolvedId }
                        configured_at = (Get-Date).ToString("o")
                        note          = "Portable z/OS configuration. Do not store passwords or secrets here."
                    }
                    $cfgDir = Split-Path -Parent $autoSavePath
                    if (-not (Test-Path $cfgDir)) { New-Item -ItemType Directory -Path $cfgDir -Force | Out-Null }
                    $cfgObj | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $autoSavePath -Encoding utf8
                    Write-Host "  -> Saved configuration to $autoSavePath (Prompted once).`n" -ForegroundColor Green
                } else {
                    throw "Invalid z/OS User ID entered: '$inputVal'. Must be 1-8 characters starting with A-Z, @, #, or $."
                }
            }
        }
    }

    # Final verification: If still unresolved, fail fast with actionable guidance
    if ([string]::IsNullOrWhiteSpace($resolvedId)) {
        throw ("No z/OS User ID (Z ID) configured. Please do one of the following:`n" +
               "  1. Run 'Configure-ZoweEnvironment.ps1 -ZoweUserId <YOUR_ZID>' to save your configuration once.`n" +
               "  2. Set `$env:ZOWE_USER_ID = '<YOUR_ZID>' in your PowerShell session.`n" +
               "  3. Pass the '-Hlq <YOUR_ZID>' parameter to this script.")
    }

    # Resolve Shared Project HLQ (defaults to resolved User ID if not specified)
    if ([string]::IsNullOrWhiteSpace($resolvedShared)) {
        $resolvedShared = $resolvedId
    }

    # Export to current session environment for seamless sub-script inheritance
    $env:ZOWE_USER_ID    = $resolvedId
    $env:ZOWE_SHARED_HLQ = $resolvedShared

    return [PSCustomObject]@{
        ZoweUserId   = $resolvedId
        SharedHlq    = $resolvedShared
        ConfigSource = $source
        DsnPrefix    = "$resolvedId.LNGUARD"
        SharedPrefix = "$resolvedShared.LNGUARD"
        LoadLib      = "$resolvedId.LOAD"
        SourcePds    = "$resolvedId.SOURCE"
        RexxPds      = "$resolvedId.LNGUARD.REXX"
        JclPds       = "$resolvedId.JCL"
    }
}
