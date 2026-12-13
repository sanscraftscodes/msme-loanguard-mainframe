# MSME LoanGuard - Mainframe Source Backup & Safe Deployment Script
# Backs up remote z/OS members first. Verifies all backups before any upload begins.
# NEVER submits jobs automatically. Stops on the first error.
param(
    [string]$IntegratedRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),
    [string]$HLQ = "",
    [ValidateSet('Default','Member1','Member2','DB2','All')]
    [string]$Scope = "Default",
    [string]$SingleMember = "",
    [switch]$BackupOnly,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$IntegratedRoot = [System.IO.Path]::GetFullPath($IntegratedRoot)

# Dynamic z/OS configuration resolution
. (Join-Path $PSScriptRoot "Get-ZoweEnvironment.ps1")
$zoweConfig = Get-ZoweConfig -ExplicitHlq $HLQ -IntegratedRoot $IntegratedRoot
$HLQ = $zoweConfig.ZoweUserId

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "MSME LOANGUARD - MAINFRAME BACKUP & SOURCE DEPLOYMENT TOOL" -ForegroundColor Cyan
Write-Host "TARGET HLQ      : $HLQ" -ForegroundColor Yellow
Write-Host "INTEGRATED ROOT : $IntegratedRoot" -ForegroundColor Yellow
Write-Host "MODE            : $(if ($DryRun) { 'DRY RUN (NO MODIFICATIONS)' } elseif ($BackupOnly) { 'BACKUP ONLY' } else { 'BACKUP + DEPLOY' })" -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Cyan

# 1. Target member manifests
$m2Files = @(
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\cobol\member2\LNJOIN_ZOS.cbl"
        RemoteDSN  = "$HLQ.SOURCE(LNJOIN)"
        TargetPDS  = "$HLQ.SOURCE"
        Member     = "LNJOIN"
        Ext        = "cbl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\cobol\member2\LNDISB_ZOS.cbl"
        RemoteDSN  = "$HLQ.SOURCE(LNDISB)"
        TargetPDS  = "$HLQ.SOURCE"
        Member     = "LNDISB"
        Ext        = "cbl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\cobol\member2\LNREPAY_ZOS.cbl"
        RemoteDSN  = "$HLQ.SOURCE(LNREPAY)"
        TargetPDS  = "$HLQ.SOURCE"
        Member     = "LNREPAY"
        Ext        = "cbl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\rexx\SCHDCHK.rexx"
        RemoteDSN  = "$HLQ.LNGUARD.REXX(SCHDCHK)"
        TargetPDS  = "$HLQ.LNGUARD.REXX"
        Member     = "SCHDCHK"
        Ext        = "rexx"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\rexx\RUNINIT.rexx"
        RemoteDSN  = "$HLQ.LNGUARD.REXX(RUNINIT)"
        TargetPDS  = "$HLQ.LNGUARD.REXX"
        Member     = "RUNINIT"
        Ext        = "rexx"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member2\COBCOMP.jcl"
        RemoteDSN  = "$HLQ.JCL(COBCOMP)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "COBCOMP"
        Ext        = "jcl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member2\PRCM2PRD.jcl"
        RemoteDSN  = "$HLQ.JCL(PRCM2PRD)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "PRCM2PRD"
        Ext        = "jcl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member2\PRCM2TST.jcl"
        RemoteDSN  = "$HLQ.JCL(PRCM2TST)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "PRCM2TST"
        Ext        = "jcl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member2\JOBSET2.jcl"
        RemoteDSN  = "$HLQ.JCL(JOBSET2)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "JOBSET2"
        Ext        = "jcl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member2\JOBSET2T.jcl"
        RemoteDSN  = "$HLQ.JCL(JOBSET2T)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "JOBSET2T"
        Ext        = "jcl"
    }
)

$m1Files = @(
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\cobol\member1\LNAPPVAL-IBM.cbl"
        RemoteDSN  = "$HLQ.SOURCE(LNAPPVAL)"
        TargetPDS  = "$HLQ.SOURCE"
        Member     = "LNAPPVAL"
        Ext        = "cbl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\cobol\member1\GSTINCKF.cbl"
        RemoteDSN  = "$HLQ.SOURCE(GSTINCKF)"
        TargetPDS  = "$HLQ.SOURCE"
        Member     = "GSTINCKF"
        Ext        = "cbl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\cobol\member1\GSTINGST-IBM.cbl"
        RemoteDSN  = "$HLQ.SOURCE(GSTINGST)"
        TargetPDS  = "$HLQ.SOURCE"
        Member     = "GSTINGST"
        Ext        = "cbl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\cobol\member1\UWSCORE_ZOS.cbl"
        RemoteDSN  = "$HLQ.SOURCE(UWSCORE)"
        TargetPDS  = "$HLQ.SOURCE"
        Member     = "UWSCORE"
        Ext        = "cbl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member1\LNAPPVAL-MAINFRAME.jcl"
        RemoteDSN  = "$HLQ.JCL(LNAPPVAL)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "LNAPPVAL"
        Ext        = "jcl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member1\GSTINGST-RUN.jcl"
        RemoteDSN  = "$HLQ.JCL(GSTINGST)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "GSTINGST"
        Ext        = "jcl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member1\UWSCORE-MAINFRAME.jcl"
        RemoteDSN  = "$HLQ.JCL(UWSCORE)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "UWSCORE"
        Ext        = "jcl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member1\UWALLOC-FACTORS.jcl"
        RemoteDSN  = "$HLQ.JCL(UWALLOC)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "UWALLOC"
        Ext        = "jcl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member1\CREATEAPPIN.jcl"
        RemoteDSN  = "$HLQ.JCL(CRAPPIN)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "CRAPPIN"
        Ext        = "jcl"
    }
)

$db2Files = @(
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\cobol\member2\LNAUDIT_ZOS.cbl"
        RemoteDSN  = "$HLQ.SOURCE(LNAUDIT)"
        TargetPDS  = "$HLQ.SOURCE"
        Member     = "LNAUDIT"
        Ext        = "cbl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member2\JOBDB2T.jcl"
        RemoteDSN  = "$HLQ.JCL(JOBDB2T)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "JOBDB2T"
        Ext        = "jcl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member2\JOBDB2A.jcl"
        RemoteDSN  = "$HLQ.JCL(JOBDB2A)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "JOBDB2A"
        Ext        = "jcl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member2\JOBDB2D.jcl"
        RemoteDSN  = "$HLQ.JCL(JOBDB2D)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "JOBDB2D"
        Ext        = "jcl"
    },
    @{
        LocalPath  = Join-Path $IntegratedRoot "mainframe\jcl\member2\JOBDB2B.jcl"
        RemoteDSN  = "$HLQ.JCL(JOBDB2B)"
        TargetPDS  = "$HLQ.JCL"
        Member     = "JOBDB2B"
        Ext        = "jcl"
    }
)

switch ($Scope) {
    "Member1" { $sourceFiles = $m1Files }
    "Member2" { $sourceFiles = $m2Files }
    "DB2"     { $sourceFiles = $db2Files }
    "All"     { $sourceFiles = $m1Files + $m2Files + $db2Files }
    Default   { $sourceFiles = $m2Files }
}

if (-not [string]::IsNullOrWhiteSpace($SingleMember)) {
    $sourceFiles = @($sourceFiles | Where-Object { $_.Member -ieq $SingleMember -or ([System.IO.Path]::GetFileNameWithoutExtension($_.LocalPath) -ieq $SingleMember) })
    if ($sourceFiles.Count -eq 0) {
        throw "Member '$SingleMember' not found in whitelist for scope '$Scope'."
    }
}

# 2. Phase 1: Local Preflight Verification
Write-Host "`n[PHASE 1] Preflight Local File Verification..." -ForegroundColor Cyan
foreach ($item in $sourceFiles) {
    if (-not (Test-Path -LiteralPath $item.LocalPath -PathType Leaf)) {
        throw "FATAL: Local source/JCL file does not exist: $($item.LocalPath)"
    }
    $fileInfo = Get-Item -LiteralPath $item.LocalPath
    if ($fileInfo.Length -eq 0) {
        throw "FATAL: Local source/JCL file is empty (0 bytes): $($item.LocalPath)"
    }
    $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $item.LocalPath).Hash
    $lineCount = @(Get-Content -LiteralPath $item.LocalPath).Count
    Write-Host ("  [OK] Local: {0,-35} | {1,5} bytes | {2,4} lines | SHA256: {3}" -f (Split-Path $item.LocalPath -Leaf), $fileInfo.Length, $lineCount, $hash.Substring(0, 16) + "...") -ForegroundColor Green
}

# 3. Phase 2: Remote z/OS Backup Verification (All backups must succeed BEFORE any upload)
$timestamp = (Get-Date).ToString("yyyyMMdd_HHmmss")
$backupDir = Join-Path $IntegratedRoot "outputs\mainframe_backups\backup_$timestamp"
if (-not $DryRun) {
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
}
Write-Host "`n[PHASE 2] Downloading Remote z/OS Members to Local Backup Directory..." -ForegroundColor Cyan
Write-Host "  Backup Directory: $backupDir" -ForegroundColor Gray

# Retrieve list of existing members in each remote target PDS to know whether backup is expected
$pdsList = @($sourceFiles | ForEach-Object { $_.TargetPDS }) | Select-Object -Unique
$remoteMembersCache = @{}

foreach ($pds in $pdsList) {
    $membersOut = & zowe zos-files list all-members $pds 2>&1
    if ($LASTEXITCODE -eq 0) {
        $remoteMembersCache[$pds] = @($membersOut | ForEach-Object { $_.Trim().ToUpper() })
    } else {
        if ($DryRun) {
            # Offline/fallback cache in dry-run mode
            $remoteMembersCache[$pds] = @("LNJOIN", "LNDISB", "LNREPAY", "SCHDCHK", "RUNINIT", "LNAPPVAL", "GSTINCKF", "GSTINGST", "UWSCORE", "LNAUDIT", "COBCOMP", "PRCM2TST", "JOBSET2T", "UWALLOC", "CRAPPIN")
        } else {
            throw "FATAL: Cannot list remote members in $pds. Stopping deployment to protect existing members. Output: $membersOut"
        }
    }
}

$backedUpCount = 0
foreach ($item in $sourceFiles) {
    $pdsMembers = $remoteMembersCache[$item.TargetPDS]
    $memberExistsOnRemote = ($pdsMembers -contains $item.Member.ToUpper())

    if ($memberExistsOnRemote) {
        $backupFile = Join-Path $backupDir "$($item.Member)_REMOTE.$($item.Ext)"
        Write-Host "  Downloading: $($item.RemoteDSN) -> $backupFile..." -NoNewline
        
        if ($DryRun) {
            Write-Host " [DRY RUN - VERIFIED]" -ForegroundColor Yellow
            $backedUpCount++
            continue
        }

        $dlOutput = & zowe zos-files download data-set $item.RemoteDSN --file $backupFile 2>&1
        $rc = $LASTEXITCODE
        if ($rc -ne 0) {
            Write-Host " [FAILED]" -ForegroundColor Red
            throw "FATAL: Failed to download $($item.RemoteDSN). Exit code: $rc. Error: $dlOutput. UPLOAD ABORTED."
        }

        if (-not (Test-Path -LiteralPath $backupFile) -or (Get-Item -LiteralPath $backupFile).Length -eq 0) {
            Write-Host " [EMPTY/MISSING]" -ForegroundColor Red
            throw "FATAL: Downloaded backup file is missing or empty: $backupFile. UPLOAD ABORTED."
        }

        $bkpLen = (Get-Item -LiteralPath $backupFile).Length
        $bkpHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $backupFile).Hash
        Write-Host " [SUCCESS ($bkpLen bytes, SHA256: $($bkpHash.Substring(0, 16))...)]" -ForegroundColor Green
        $backedUpCount++
    } else {
        Write-Host "  Checking: $($item.RemoteDSN)... [NEW MEMBER ON z/OS - NO REMOTE BACKUP REQUIRED]" -ForegroundColor DarkGray
    }
}

Write-Host "`nAll Remote Backups Downloaded & Verified Successfully ($backedUpCount members backed up)." -ForegroundColor Green
if ($BackupOnly) {
    Write-Host "Backup-only switch specified. Halting before upload." -ForegroundColor Yellow
    exit 0
}

# 4. Phase 3: Controlled Upload (Only executed if Phase 2 fully succeeded)
Write-Host "`n[PHASE 3] Uploading Whitelisted Members to Remote z/OS..." -ForegroundColor Cyan
foreach ($item in $sourceFiles) {
    Write-Host "  Uploading: $(Split-Path $item.LocalPath -Leaf) -> $($item.RemoteDSN)..." -NoNewline
    
    if ($DryRun) {
        Write-Host " [DRY RUN - SKIPPED]" -ForegroundColor Yellow
        continue
    }

    $ulOutput = & zowe zos-files upload file-to-data-set $item.LocalPath $item.RemoteDSN 2>&1
    $rc = $LASTEXITCODE
    if ($rc -ne 0) {
        Write-Host " [FAILED]" -ForegroundColor Red
        $errDetails = ($ulOutput | Out-String).Trim()
        throw "FATAL: Failed to upload $($item.LocalPath) to $($item.RemoteDSN). Exit code: $rc.`n$errDetails"
    }

    Write-Host " [UPLOADED OK]" -ForegroundColor Green
}

Write-Host "`n==========================================================" -ForegroundColor Green
Write-Host "ALL REQUESTED MEMBERS UPLOADED TO z/OS SUCCESSFULLY!" -ForegroundColor Green
Write-Host "NOTE: Zero jobs submitted. Load modules remain untouched." -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Green
