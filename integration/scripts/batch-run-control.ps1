# MSME LoanGuard - Batch Run Control & Audit Tracking Module
# Implements durable run-control lifecycle: CREATED -> RUNNING -> (SUCCESS | COMPLETED_WITH_REJECTS | FAILED)
# Maintains per-step status, input manifest hashes, financial control totals, promotion state, and cleanup guards.
[CmdletBinding()]
param()

function Test-ValidMainframeRunId {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$RunId
    )

    if ([string]::IsNullOrWhiteSpace($RunId)) {
        return $false
    }
    # Mainframe qualifier: 1-8 chars, starts with A-Z or national (@, #, $), followed by alphanumeric or national
    if ($RunId -match '^[A-Z@#$][A-Z0-9@#$]{0,7}$') {
        return $true
    }
    return $false
}

function New-MainframeRunId {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$BusinessDate,
        [Parameter(Mandatory=$true)]
        [string]$IntegratedRoot
    )

    # Format: R + YYMMDD + 1-character suffix (e.g. R260128A)
    $cleanDate = ($BusinessDate -replace '[^0-9]', '')
    $yymmdd = if ($cleanDate.Length -ge 8) { $cleanDate.Substring(2, 6) } else { (Get-Date).ToString("yyMMdd") }
    $basePrefix = "R$yymmdd"

    $runControlDir = Join-Path $IntegratedRoot "outputs\integration\run_control"
    $candidateBase = Join-Path $IntegratedRoot "outputs\candidate"

    $suffixes = [char[]]([char]'A'..[char]'Z') + [char[]]([char]'0'..[char]'9')
    foreach ($suffix in $suffixes) {
        $candidateId = "$basePrefix$suffix"
        $jsonPath = Join-Path $runControlDir "${candidateId}.json"
        $candDir = Join-Path $candidateBase $candidateId

        if (-not (Test-Path $jsonPath) -and -not (Test-Path $candDir)) {
            return $candidateId
        }
    }

    # Fallback to random 8-character ID
    $hex = [System.Guid]::NewGuid().ToString("N").Substring(0, 7).ToUpper()
    return "R$hex"
}

function New-BatchRunControl {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$IntegratedRoot,
        [Parameter(Mandatory=$true)]
        [string]$BusinessDate,
        [Parameter(Mandatory=$false)]
        [ValidateSet('TEST', 'VALIDATION', 'PRODUCTION')]
        [string]$RunMode = 'VALIDATION',
        [Parameter(Mandatory=$false)]
        [string]$RunId,
        [Parameter(Mandatory=$false)]
        [string]$CohortManifestPath
    )

    # Generate or validate RunId
    if ([string]::IsNullOrWhiteSpace($RunId)) {
        $RunId = New-MainframeRunId -BusinessDate $BusinessDate -IntegratedRoot $IntegratedRoot
    } else {
        $RunId = $RunId.Trim().ToUpper()
        if (-not (Test-ValidMainframeRunId -RunId $RunId)) {
            throw "FATAL: Invalid RunId '$RunId'. Mainframe qualifiers must be 1-8 alphanumeric chars starting with a letter or national character."
        }
    }

    $runControlDir = Join-Path $IntegratedRoot "outputs\integration\run_control"
    if (-not (Test-Path $runControlDir)) {
        New-Item -ItemType Directory -Path $runControlDir -Force | Out-Null
    }

    # PREVENT DUPLICATE RUN ID REUSE
    $runJsonPath = Join-Path $runControlDir "${RunId}.json"
    if (Test-Path $runJsonPath) {
        throw "FATAL: Duplicate RunId '$RunId'. Reuse of an existing run ID is prohibited."
    }

    $manifestSummary = @{}
    if ($CohortManifestPath -and (Test-Path $CohortManifestPath)) {
        $lines = Get-Content $CohortManifestPath
        $manifestSummary = @{
            path = $CohortManifestPath
            line_count = $lines.Count
            hash = (Get-FileHash -LiteralPath $CohortManifestPath -Algorithm SHA256).Hash
        }
    }

    $trackedDatasets = @(
        @{ name = 'JOINED';   dsn_suffix = "CAND.$RunId.JOINED";   status = 'PENDING'; cleanup_eligible = $false },
        @{ name = 'JEXCP';    dsn_suffix = "CAND.$RunId.JEXCP";    status = 'PENDING'; cleanup_eligible = $false },
        @{ name = 'SCHDAUD';  dsn_suffix = "CAND.$RunId.SCHDAUD";  status = 'PENDING'; cleanup_eligible = $false },
        @{ name = 'DISBTXN';  dsn_suffix = "CAND.$RunId.DISBTXN";  status = 'PENDING'; cleanup_eligible = $false },
        @{ name = 'DEXCP';    dsn_suffix = "CAND.$RunId.DEXCP";    status = 'PENDING'; cleanup_eligible = $false },
        @{ name = 'REPAYTXN'; dsn_suffix = "CAND.$RunId.REPAYTXN"; status = 'PENDING'; cleanup_eligible = $false },
        @{ name = 'REPREJ';   dsn_suffix = "CAND.$RunId.REPREJ";   status = 'PENDING'; cleanup_eligible = $false },
        @{ name = 'RPT201';   dsn_suffix = "CAND.$RunId.RPT201";   status = 'PENDING'; cleanup_eligible = $false },
        @{ name = 'RPT202';   dsn_suffix = "CAND.$RunId.RPT202";   status = 'PENDING'; cleanup_eligible = $false }
    )

    $runObj = [ordered]@{
        run_id = $RunId
        business_date = $BusinessDate
        run_mode = $RunMode
        status = 'CREATED'
        created_time = (Get-Date).ToString("o")
        start_time = $null
        end_time = $null
        final_rc = $null
        manifest = $manifestSummary
        tracked_datasets = $trackedDatasets
        cleanup_eligible = $false
        promotion_state = 'NOT_STARTED' # NOT_STARTED | IN_PROGRESS | PROMOTED | PARTIAL_FAILURE_RECOVERY_REQUIRED
        steps = @()
        totals = [ordered]@{
            applications_read = 0
            applications_accepted = 0
            applications_rejected = 0
            loans_disbursed_count = 0
            total_disbursed_amount = 0.00
            repayments_read_count = 0
            repayments_posted_count = 0
            repayments_rejected_count = 0
            total_repaid_amount = 0.00
            total_outstanding_amount = 0.00
            ledger_discrepancy = 0.00
        }
        reconciliation_passed = $false
        promoted = $false
        candidate_dir = (Join-Path $IntegratedRoot "outputs\candidate\$RunId")
    }

    $runObj | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $runJsonPath -Encoding utf8

    # Also maintain persistent summary log (flat file compatible with mainframe RUN.CTRL)
    $flatLogPath = Join-Path $runControlDir "RUN_CONTROL_MASTER.txt"
    $flatLine = "$RunId|$BusinessDate|$RunMode|CREATED|$((Get-Date).ToString('yyyyMMddHHmmss'))|||||||||||0|NOT_STARTED"
    Add-Content -LiteralPath $flatLogPath -Value $flatLine -Encoding utf8

    Write-Verbose "Initialized Batch Run Control for $RunId (Mode: $RunMode, Date: $BusinessDate)"
    return $runObj
}

function Test-BatchRunCleanupAllowed {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$IntegratedRoot,
        [Parameter(Mandatory=$true)]
        [string]$RunId,
        [switch]$ForceRecovery
    )

    $runControlDir = Join-Path $IntegratedRoot "outputs\integration\run_control"
    $runJsonPath = Join-Path $runControlDir "${RunId}.json"
    $candidateDir = Join-Path $IntegratedRoot "outputs\candidate\$RunId"

    if (-not (Test-Path $runJsonPath)) {
        return @{
            Allowed = $false
            Reason = "No auditable manifest found for RunId '$RunId'. Deletion of untracked datasets is strictly prohibited."
        }
    }

    $runObj = Get-Content -LiteralPath $runJsonPath -Raw | ConvertFrom-Json

    # Completed runs are permanently preserved and IMMUTABLE
    if ($runObj.status -eq 'SUCCESS' -or $runObj.status -eq 'COMPLETED_WITH_REJECTS') {
        return @{
            Allowed = $false
            Reason = "Run '$RunId' is in completed state '$($runObj.status)'. Completed-run outputs are immutable and permanently preserved."
        }
    }

    # Candidate cleanup requires explicit validated recovery authorization
    if (-not $ForceRecovery) {
        return @{
            Allowed = $false
            Reason = "Run '$RunId' status is '$($runObj.status)'. Unsafe deletion blocked. Pre-existing candidate outputs require explicit recovery authorization (ForceRecovery)."
        }
    }

    # Explicit recovery authorized for incomplete/failed runs
    return @{
        Allowed = $true
        Reason = "Authorized cleanup of disposable candidate outputs for incomplete/failed run '$RunId'."
    }
}

function Invoke-BatchRunCandidateCleanup {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$IntegratedRoot,
        [Parameter(Mandatory=$true)]
        [string]$RunId,
        [switch]$ForceRecovery
    )

    $auth = Test-BatchRunCleanupAllowed -IntegratedRoot $IntegratedRoot -RunId $RunId -ForceRecovery:$ForceRecovery
    if (-not $auth.Allowed) {
        throw "FATAL: Cleanup denied for RunId '$RunId': $($auth.Reason)"
    }

    $candidateDir = Join-Path $IntegratedRoot "outputs\candidate\$RunId"
    if (Test-Path $candidateDir) {
        Remove-Item -Recurse -Force -LiteralPath $candidateDir
        Write-Verbose "Scratched disposable candidate directory for $($RunId): $candidateDir"
    }

    # Update manifest cleanup eligibility
    $runControlDir = Join-Path $IntegratedRoot "outputs\integration\run_control"
    $runJsonPath = Join-Path $runControlDir "${RunId}.json"
    if (Test-Path $runJsonPath) {
        $runObj = Get-Content -LiteralPath $runJsonPath -Raw | ConvertFrom-Json
        $runObj.cleanup_eligible = $true
        $runObj | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $runJsonPath -Encoding utf8
    }

    return $true
}

function Start-BatchRun {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$IntegratedRoot,
        [Parameter(Mandatory=$true)]
        [string]$RunId
    )

    $runControlDir = Join-Path $IntegratedRoot "outputs\integration\run_control"
    $runJsonPath = Join-Path $runControlDir "${RunId}.json"
    if (-not (Test-Path $runJsonPath)) {
        throw "Run control record not found for RunId: $RunId"
    }

    $runObj = Get-Content -LiteralPath $runJsonPath -Raw | ConvertFrom-Json

    # Check for pre-existing candidate datasets without recovery authorization
    $candidateDir = Join-Path $IntegratedRoot "outputs\candidate\$RunId"
    if (Test-Path $candidateDir) {
        $files = @(Get-ChildItem -LiteralPath $candidateDir)
        if ($files.Count -gt 0) {
            throw "FATAL: Candidate directory for RunId '$RunId' already contains existing files ($($files.Count) items). Pre-existing outputs must not be overwritten without explicit recovery."
        }
    } else {
        New-Item -ItemType Directory -Path $candidateDir -Force | Out-Null
    }

    $runObj.status = 'RUNNING'
    $runObj.start_time = (Get-Date).ToString("o")
    $runObj.candidate_dir = $candidateDir

    $runObj | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $runJsonPath -Encoding utf8
    return $runObj
}

function Update-BatchRunStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$IntegratedRoot,
        [Parameter(Mandatory=$true)]
        [string]$RunId,
        [Parameter(Mandatory=$true)]
        [int]$StepNo,
        [Parameter(Mandatory=$true)]
        [string]$StepName,
        [Parameter(Mandatory=$true)]
        [string]$Program,
        [Parameter(Mandatory=$true)]
        [string]$Status,
        [Parameter(Mandatory=$true)]
        [int]$ReturnCode,
        [int]$RecordsIn = 0,
        [int]$RecordsOut = 0,
        [int]$RecordsRej = 0
    )

    $runControlDir = Join-Path $IntegratedRoot "outputs\integration\run_control"
    $runJsonPath = Join-Path $runControlDir "${RunId}.json"
    $runObj = Get-Content -LiteralPath $runJsonPath -Raw | ConvertFrom-Json

    $stepEntry = [ordered]@{
        step_no = $StepNo
        step_name = $StepName
        program = $Program
        status = $Status
        return_code = $ReturnCode
        records_in = $RecordsIn
        records_out = $RecordsOut
        records_rejected = $RecordsRej
        timestamp = (Get-Date).ToString("o")
    }

    $existingSteps = @($runObj.steps | Where-Object { $_.step_no -ne $StepNo })
    $existingSteps += $stepEntry
    $runObj.steps = @($existingSteps | Sort-Object step_no)

    $runObj | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $runJsonPath -Encoding utf8
}

function Set-BatchRunTotals {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$IntegratedRoot,
        [Parameter(Mandatory=$true)]
        [string]$RunId,
        [Parameter(Mandatory=$true)]
        [hashtable]$Totals
    )

    $runControlDir = Join-Path $IntegratedRoot "outputs\integration\run_control"
    $runJsonPath = Join-Path $runControlDir "${RunId}.json"
    $runObj = Get-Content -LiteralPath $runJsonPath -Raw | ConvertFrom-Json

    foreach ($k in $Totals.Keys) {
        if ($runObj.totals.PSObject.Properties[$k]) {
            $runObj.totals.$k = $Totals[$k]
        }
    }

    $runObj | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $runJsonPath -Encoding utf8
}

function Set-BatchRunPromotionState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$IntegratedRoot,
        [Parameter(Mandatory=$true)]
        [string]$RunId,
        [Parameter(Mandatory=$true)]
        [ValidateSet('NOT_STARTED', 'IN_PROGRESS', 'PROMOTED', 'PARTIAL_FAILURE_RECOVERY_REQUIRED')]
        [string]$PromotionState,
        [string]$Details = ""
    )

    $runControlDir = Join-Path $IntegratedRoot "outputs\integration\run_control"
    $runJsonPath = Join-Path $runControlDir "${RunId}.json"
    $runObj = Get-Content -LiteralPath $runJsonPath -Raw | ConvertFrom-Json

    $runObj.promotion_state = $PromotionState
    if ($PromotionState -eq 'PROMOTED') {
        $runObj.promoted = $true
    } elseif ($PromotionState -eq 'PARTIAL_FAILURE_RECOVERY_REQUIRED') {
        $runObj.promoted = $false
        $runObj.status = 'FAILED'
    }

    $runObj | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $runJsonPath -Encoding utf8

    # Audit logging
    $auditFile = Join-Path $runControlDir "PROMOTION_AUDIT.log"
    $logLine = "$((Get-Date).ToString('o')) | RUNID: $RunId | STATE: $PromotionState | $Details"
    Add-Content -LiteralPath $auditFile -Value $logLine -Encoding utf8
}

function Complete-BatchRun {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$IntegratedRoot,
        [Parameter(Mandatory=$true)]
        [string]$RunId,
        [Parameter(Mandatory=$true)]
        [ValidateSet('SUCCESS', 'COMPLETED_WITH_REJECTS', 'FAILED')]
        [string]$FinalStatus,
        [int]$FinalRc = 0,
        [bool]$ReconciliationPassed = $false,
        [bool]$Promoted = $false
    )

    $runControlDir = Join-Path $IntegratedRoot "outputs\integration\run_control"
    $runJsonPath = Join-Path $runControlDir "${RunId}.json"
    $runObj = Get-Content -LiteralPath $runJsonPath -Raw | ConvertFrom-Json

    # A run can ONLY be SUCCESS if reconciliation passed and no critical step failed
    if ($FinalStatus -eq 'SUCCESS' -and (-not $ReconciliationPassed)) {
        Write-Warning "Cannot set status to SUCCESS because reconciliation failed. Setting to FAILED."
        $FinalStatus = 'FAILED'
        if ($FinalRc -eq 0) { $FinalRc = 8 }
    }

    $runObj.status = $FinalStatus
    $runObj.end_time = (Get-Date).ToString("o")
    $runObj.final_rc = $FinalRc
    $runObj.reconciliation_passed = $ReconciliationPassed
    $runObj.promoted = $Promoted

    # Completed runs cannot have their outputs cleaned
    if ($FinalStatus -eq 'SUCCESS' -or $FinalStatus -eq 'COMPLETED_WITH_REJECTS') {
        $runObj.cleanup_eligible = $false
    } else {
        $runObj.cleanup_eligible = $true
    }

    $runObj | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $runJsonPath -Encoding utf8

    # Append terminal audit line to RUN_CONTROL_MASTER.txt
    $flatLogPath = Join-Path $runControlDir "RUN_CONTROL_MASTER.txt"
    $t = $runObj.totals
    $flatLine = "$($runObj.run_id)|$($runObj.business_date)|$($runObj.run_mode)|$FinalStatus|$($runObj.start_time)|$($runObj.end_time)|$($t.applications_read)|$($t.applications_accepted)|$($t.applications_rejected)|$($t.loans_disbursed_count)|$($t.total_disbursed_amount)|$($t.repayments_read_count)|$($t.total_repaid_amount)|$($t.total_outstanding_amount)|$($t.ledger_discrepancy)|$FinalRc|$($runObj.promotion_state)"
    Add-Content -LiteralPath $flatLogPath -Value $flatLine -Encoding utf8

    return $runObj
}

function Get-BatchRunControl {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$IntegratedRoot,
        [Parameter(Mandatory=$true)]
        [string]$RunId
    )

    $runControlDir = Join-Path $IntegratedRoot "outputs\integration\run_control"
    $runJsonPath = Join-Path $runControlDir "${RunId}.json"
    if (Test-Path $runJsonPath) {
        return (Get-Content -LiteralPath $runJsonPath -Raw | ConvertFrom-Json)
    }
    return $null
}

function Test-BatchRunCandidateUsable {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$IntegratedRoot,
        [Parameter(Mandatory=$true)]
        [string]$RunId
    )

    $run = Get-BatchRunControl -IntegratedRoot $IntegratedRoot -RunId $RunId
    if (-not $run) { return $false }
    if ($run.status -eq 'SUCCESS' -or $run.status -eq 'COMPLETED_WITH_REJECTS') {
        return $run.reconciliation_passed
    }
    return $false
}
