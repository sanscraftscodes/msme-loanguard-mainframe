[CmdletBinding()]
param(
    [string]$IntegratedRoot = ""
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($IntegratedRoot)) {
    $IntegratedRoot = Split-Path -Parent $PSScriptRoot
}
$IntegratedRoot = [System.IO.Path]::GetFullPath($IntegratedRoot)
Import-Module (Join-Path $IntegratedRoot 'integration\scripts\LoanGuard.Member3.psm1') -Force
Import-Module (Join-Path $IntegratedRoot 'integration\scripts\LoanGuard.Member4.psm1') -Force

$script:passed = 0
$script:failed = 0
$script:evidence = [System.Collections.Generic.List[object]]::new()

function Assert-Lg {
    param([bool]$Condition, [string]$Name, [string]$Detail = '')

    if ($Condition) {
        $script:passed++
        $script:evidence.Add([PSCustomObject]@{ Test = $Name; Result = 'PASS'; Detail = $Detail })
        Write-Output "PASS $Name"
    } else {
        $script:failed++
        $script:evidence.Add([PSCustomObject]@{ Test = $Name; Result = 'FAIL'; Detail = $Detail })
        Write-Output "FAIL $Name $Detail"
    }
}

function New-LgFixtureRoot {
    param([string]$Name)

    $root = Join-Path ([System.IO.Path]::GetTempPath()) ('loanguard-' + $Name + '-' + [guid]::NewGuid().ToString('N'))
    $txnDir = Join-Path $root 'data\member2\output\transactions'
    $scheduleDir = Join-Path $root 'data\member2\output\schedules'
    $rejectDir = Join-Path $root 'data\member2\output\rejects'
    New-Item -ItemType Directory -Path $txnDir -Force | Out-Null
    New-Item -ItemType Directory -Path $scheduleDir -Force | Out-Null
    New-Item -ItemType Directory -Path $rejectDir -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $IntegratedRoot 'data\member2\output\transactions\LOAN_ACCOUNT.txt') -Destination (Join-Path $txnDir 'LOAN_ACCOUNT.txt')
    Copy-Item -LiteralPath (Join-Path $IntegratedRoot 'data\member2\output\transactions\LOAN_TXN.txt') -Destination (Join-Path $txnDir 'LOAN_TXN.txt')
    Copy-Item -LiteralPath (Join-Path $IntegratedRoot 'data\member2\output\schedules\REPAY_SCHEDULE.txt') -Destination (Join-Path $scheduleDir 'REPAY_SCHEDULE.txt')
    Copy-Item -LiteralPath (Join-Path $IntegratedRoot 'data\member2\output\rejects\DISB_EXCEPTIONS.txt') -Destination (Join-Path $rejectDir 'DISB_EXCEPTIONS.txt')
    $loanFixture = @(Get-Content -LiteralPath (Join-Path $txnDir 'LOAN_ACCOUNT.txt'))[0]
    $txnFixture = @(Get-Content -LiteralPath (Join-Path $txnDir 'LOAN_TXN.txt'))[0]
    $scheduleFixture = @(Get-Content -LiteralPath (Join-Path $scheduleDir 'REPAY_SCHEDULE.txt'))[0]
    $exceptionFixture = @(Get-Content -LiteralPath (Join-Path $rejectDir 'DISB_EXCEPTIONS.txt'))[0]
    Write-LgLines -Path (Join-Path $txnDir 'LOAN_ACCOUNT.txt') -Lines @($loanFixture)
    Write-LgLines -Path (Join-Path $txnDir 'LOAN_TXN.txt') -Lines @($txnFixture)
    Write-LgLines -Path (Join-Path $scheduleDir 'REPAY_SCHEDULE.txt') -Lines @($scheduleFixture)
    Write-LgLines -Path (Join-Path $rejectDir 'DISB_EXCEPTIONS.txt') -Lines @($exceptionFixture)
    return $root
}

function Write-LgLines {
    param([string]$Path, [string[]]$Lines)

    [System.IO.File]::WriteAllLines($Path, $Lines, [System.Text.UTF8Encoding]::new($false))
}

function Invoke-LgFixtureM3 {
    param([string]$Root)

    return Invoke-LgMember3 -IntegratedRoot $Root `
        -LoanMasterPath (Join-Path $Root 'data\member2\output\transactions\LOAN_ACCOUNT.txt') `
        -TransactionPath (Join-Path $Root 'data\member2\output\transactions\LOAN_TXN.txt') `
        -SchedulePath (Join-Path $Root 'data\member2\output\schedules\REPAY_SCHEDULE.txt') `
        -DisbursementExceptionPath (Join-Path $Root 'data\member2\output\rejects\DISB_EXCEPTIONS.txt') `
        -OutputDirectory (Join-Path $Root 'data\member3\output')
}

$sourceFiles = @(
    (Join-Path $IntegratedRoot 'data\member2\output\transactions\LOAN_ACCOUNT.txt'),
    (Join-Path $IntegratedRoot 'data\member2\output\transactions\LOAN_TXN.txt'),
    (Join-Path $IntegratedRoot 'data\member2\output\schedules\REPAY_SCHEDULE.txt'),
    (Join-Path $IntegratedRoot 'data\member2\output\rejects\DISB_EXCEPTIONS.txt')
)
$sourceHashesBefore = @{}
foreach ($path in $sourceFiles) {
    $sourceHashesBefore[$path] = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
}

$tempRoots = [System.Collections.Generic.List[string]]::new()
try {
    $baselineM3 = Invoke-LgMember3 -IntegratedRoot $IntegratedRoot
    $baselineSummary = $baselineM3.Summary
    Assert-Lg ($baselineSummary.inputs.LoanMaster.rows -eq 169) 'M3 baseline loan count' "found=$($baselineSummary.inputs.LoanMaster.rows)"
    Assert-Lg ($baselineSummary.inputs.TransactionLedger.rows -eq 172) 'M3 baseline transaction count' "found=$($baselineSummary.inputs.TransactionLedger.rows)"
    Assert-Lg ($baselineSummary.inputs.RepaymentSchedule.rows -eq 5052) 'M3 baseline schedule count' "found=$($baselineSummary.inputs.RepaymentSchedule.rows)"
    Assert-Lg ($baselineSummary.inputs.DisbursementExceptions.rows -eq 331) 'M3 baseline disbursement exception count' "found=$($baselineSummary.inputs.DisbursementExceptions.rows)"
    Assert-Lg ($baselineSummary.validationStatus -eq 'PASS' -and $baselineSummary.exceptionCount -eq 0) 'M3 baseline data quality' "status=$($baselineSummary.validationStatus); exceptions=$($baselineSummary.exceptionCount)"
    Assert-Lg ($baselineSummary.financialReconciliation -like 'BLOCKED*') 'M3 financial reconciliation is not guessed' $baselineSummary.financialReconciliation
    $ledgerSummary = @($baselineSummary.ledgerControls)
    $disbursements = @($ledgerSummary | Where-Object { $_.TransactionType -eq 'DISB' -and $_.Status -eq 'POSTED' })
    $repayments = @($ledgerSummary | Where-Object { $_.TransactionType -eq 'EMI' -and $_.Status -eq 'PARTIAL' })
    Assert-Lg ($disbursements.Count -eq 1 -and $disbursements[0].Count -eq 169 -and $repayments.Count -eq 1 -and $repayments[0].Count -eq 3) 'M3 groups ledger controls without filtering statuses' '169 DISB/POSTED; 3 EMI/PARTIAL.'

    $stableOutputs = @('M3-EXCEPTIONS.csv','M3-LOAN-QUALITY.csv','M3-LEDGER-CONTROL.csv')
    $stableHashesBefore = @{}
    foreach ($name in $stableOutputs) {
        $path = Join-Path $baselineM3.OutputDirectory $name
        $stableHashesBefore[$name] = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    }
    $rerunM3 = Invoke-LgMember3 -IntegratedRoot $IntegratedRoot
    $rerunStable = $true
    foreach ($name in $stableOutputs) {
        $path = Join-Path $rerunM3.OutputDirectory $name
        if ($stableHashesBefore[$name] -ne (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash) {
            $rerunStable = $false
        }
    }
    Assert-Lg $rerunStable 'M3 deterministic rerun' 'Business output CSV hashes must remain stable.'

    $baselineM4 = Invoke-LgMember4 -IntegratedRoot $IntegratedRoot -AsOfDate '2026-11-04'
    Assert-Lg ($baselineM4.Summary.classificationCount -eq 169) 'M4 consumes only validated M3 loan records' "found=$($baselineM4.Summary.classificationCount)"
    Assert-Lg ($baselineM4.Summary.status -eq 'PASS_WITH_BLOCKED_POLICIES') 'M4 blocks unavailable production policies' "status=$($baselineM4.Summary.status)"
    Assert-Lg ($baselineM4.Summary.ewsScoreCount -eq 0) 'M4 does not invent EWS scores' "found=$($baselineM4.Summary.ewsScoreCount)"
    $integrationOutputNames = @(
        'data\member3\output\M3-SUMMARY.json',
        'data\member3\output\M3-EXCEPTIONS.csv',
        'data\member3\output\M3-LOAN-QUALITY.csv',
        'data\member3\output\M3-LEDGER-CONTROL.csv',
        'data\member4\output\M4-SUMMARY.json',
        'data\member4\output\M4-CLASSIFICATION.csv',
        'data\member4\output\M4-PROVISIONS.csv',
        'data\member4\output\M4-EWS-SCORES.csv',
        'data\member4\output\M4-ALERTS.csv',
        'data\member4\output\M4-EXCEPTIONS.csv'
    )
    $integrationHashesBefore = @{}
    foreach ($name in $integrationOutputNames) {
        $path = Join-Path $IntegratedRoot $name
        $integrationHashesBefore[$name] = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    }
    $rerunM3 = Invoke-LgMember3 -IntegratedRoot $IntegratedRoot
    $rerunM4 = Invoke-LgMember4 -IntegratedRoot $IntegratedRoot -AsOfDate '2026-11-04'
    $fullRerunStable = $true
    foreach ($name in $integrationOutputNames) {
        $path = Join-Path $IntegratedRoot $name
        if ($integrationHashesBefore[$name] -ne (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash) {
            $fullRerunStable = $false
        }
    }
    Assert-Lg ($fullRerunStable -and $rerunM3.ValidationStatus -eq 'PASS' -and $rerunM4.Summary.status -eq 'PASS_WITH_BLOCKED_POLICIES') 'M3/M4 deterministic full local rerun' 'All business outputs have stable hashes.'

    $dpdCases = @(
        @{ Dpd = 0; Expected = 'STD' },
        @{ Dpd = 1; Expected = 'SMA-0' },
        @{ Dpd = 30; Expected = 'SMA-0' },
        @{ Dpd = 31; Expected = 'SMA-1' },
        @{ Dpd = 60; Expected = 'SMA-1' },
        @{ Dpd = 61; Expected = 'SMA-2' },
        @{ Dpd = 90; Expected = 'SMA-2' },
        @{ Dpd = 91; Expected = 'NPA' }
    )
    $dpdCasesPassed = $true
    foreach ($case in $dpdCases) {
        if ((Get-LgM4DpdBand -Dpd $case.Dpd) -ne $case.Expected) { $dpdCasesPassed = $false }
    }
    Assert-Lg $dpdCasesPassed 'M4 DPD band boundaries' '0, 1, 30, 31, 60, 61, 90, 91'
    $negativeDpdRejected = $false
    try { Get-LgM4DpdBand -Dpd -1 | Out-Null } catch { $negativeDpdRejected = $true }
    Assert-Lg $negativeDpdRejected 'M4 rejects negative DPD'

    $ewsCases = @(
        @{ Score = [decimal]34; Expected = 'GREEN' },
        @{ Score = [decimal]35; Expected = 'AMBER' },
        @{ Score = [decimal]59; Expected = 'AMBER' },
        @{ Score = [decimal]60; Expected = 'RED' },
        @{ Score = [decimal]61; Expected = 'RED' }
    )
    $ewsCasesPassed = $true
    foreach ($case in $ewsCases) {
        if ((Get-LgM4EwsBand -Score $case.Score) -ne $case.Expected) { $ewsCasesPassed = $false }
    }
    Assert-Lg $ewsCasesPassed 'M4 EWS score-band boundaries' '34, 35, 59, 60, 61'

    $allowedTransitions = '{"OPEN":["ASSIGNED"],"ASSIGNED":["UNDER_REVIEW"]}' | ConvertFrom-Json
    $validTransition = Test-LgM4AlertTransition -FromState 'OPEN' -ToState 'ASSIGNED' -AllowedTransitions $allowedTransitions -ErrorCode 'TEST-INVALID-TRANSITION'
    $invalidTransition = Test-LgM4AlertTransition -FromState 'OPEN' -ToState 'CLOSED' -AllowedTransitions $allowedTransitions -ErrorCode 'TEST-INVALID-TRANSITION'
    Assert-Lg $validTransition.Accepted 'M4 accepts configured alert transition'
    Assert-Lg (-not $invalidTransition.Accepted -and $invalidTransition.ErrorCode -eq 'TEST-INVALID-TRANSITION') 'M4 rejects unconfigured alert transition'

    $fixtureRoot = New-LgFixtureRoot -Name 'negative'
    $tempRoots.Add($fixtureRoot)
    $loanPath = Join-Path $fixtureRoot 'data\member2\output\transactions\LOAN_ACCOUNT.txt'
    $loanLines = @(Get-Content -LiteralPath $loanPath)
    Write-LgLines -Path $loanPath -Lines ($loanLines + $loanLines[0])
    $duplicateLoanResult = Invoke-LgFixtureM3 -Root $fixtureRoot
    $duplicateLoanExceptions = @(Import-Csv -LiteralPath (Join-Path $duplicateLoanResult.OutputDirectory 'M3-EXCEPTIONS.csv') | Where-Object { $_.ReasonCode -eq 'M306_DUPLICATE_LOAN_ID' })
    Assert-Lg ($duplicateLoanExceptions.Count -eq 2) 'M3 detects both duplicate loan rows' "found=$($duplicateLoanExceptions.Count)"

    $fixtureRoot = New-LgFixtureRoot -Name 'transaction'
    $tempRoots.Add($fixtureRoot)
    $txnPath = Join-Path $fixtureRoot 'data\member2\output\transactions\LOAN_TXN.txt'
    $txnLines = @(Get-Content -LiteralPath $txnPath)
    Write-LgLines -Path $txnPath -Lines ($txnLines + $txnLines[0])
    $duplicateTxnResult = Invoke-LgFixtureM3 -Root $fixtureRoot
    $duplicateTxnExceptions = @(Import-Csv -LiteralPath (Join-Path $duplicateTxnResult.OutputDirectory 'M3-EXCEPTIONS.csv') | Where-Object { $_.ReasonCode -eq 'M307_DUPLICATE_TRANSACTION_ID' })
    Assert-Lg ($duplicateTxnExceptions.Count -eq 2) 'M3 detects both duplicate transaction rows' "found=$($duplicateTxnExceptions.Count)"

    $fixtureRoot = New-LgFixtureRoot -Name 'orphan'
    $tempRoots.Add($fixtureRoot)
    $txnPath = Join-Path $fixtureRoot 'data\member2\output\transactions\LOAN_TXN.txt'
    $txnLines = @(Get-Content -LiteralPath $txnPath)
    $orphanFields = $txnLines[0].Split('|')
    $orphanFields[0] = 'TXN99999999999'
    $orphanFields[1] = 'LN99999999'
    Write-LgLines -Path $txnPath -Lines ($txnLines + ($orphanFields -join '|'))
    $orphanResult = Invoke-LgFixtureM3 -Root $fixtureRoot
    $orphanExceptions = @(Import-Csv -LiteralPath (Join-Path $orphanResult.OutputDirectory 'M3-EXCEPTIONS.csv') | Where-Object { $_.ReasonCode -eq 'M309_ORPHAN_TRANSACTION' })
    Assert-Lg ($orphanExceptions.Count -eq 1) 'M3 detects orphan transaction loan reference' "found=$($orphanExceptions.Count)"

    $fixtureRoot = New-LgFixtureRoot -Name 'schedule'
    $tempRoots.Add($fixtureRoot)
    $schedulePath = Join-Path $fixtureRoot 'data\member2\output\schedules\REPAY_SCHEDULE.txt'
    $scheduleLines = @(Get-Content -LiteralPath $schedulePath)
    $orphanScheduleFields = $scheduleLines[0].Split('|')
    $orphanScheduleFields[0] = 'LN99999999'
    Write-LgLines -Path $schedulePath -Lines ($scheduleLines + ($orphanScheduleFields -join '|'))
    $scheduleResult = Invoke-LgFixtureM3 -Root $fixtureRoot
    $scheduleExceptions = @(Import-Csv -LiteralPath (Join-Path $scheduleResult.OutputDirectory 'M3-EXCEPTIONS.csv') | Where-Object { $_.ReasonCode -eq 'M310_ORPHAN_SCHEDULE' })
    Assert-Lg ($scheduleExceptions.Count -eq 1) 'M3 detects orphan schedule loan reference' "found=$($scheduleExceptions.Count)"

    $fixtureRoot = New-LgFixtureRoot -Name 'bad-data'
    $tempRoots.Add($fixtureRoot)
    $txnPath = Join-Path $fixtureRoot 'data\member2\output\transactions\LOAN_TXN.txt'
    $txnLines = @(Get-Content -LiteralPath $txnPath)
    $badTxnFields = $txnLines[0].Split('|')
    $badTxnFields[4] = 'not-a-number'
    $txnLines[0] = $badTxnFields -join '|'
    Write-LgLines -Path $txnPath -Lines $txnLines
    $badDataResult = Invoke-LgFixtureM3 -Root $fixtureRoot
    $badDataExceptions = @(Import-Csv -LiteralPath (Join-Path $badDataResult.OutputDirectory 'M3-EXCEPTIONS.csv') | Where-Object { $_.ReasonCode -eq 'M303_INVALID_AMOUNT' })
    Assert-Lg ($badDataExceptions.Count -eq 1) 'M3 rejects malformed transaction amount' "found=$($badDataExceptions.Count)"

    $fixtureRoot = New-LgFixtureRoot -Name 'duplicate-schedule'
    $tempRoots.Add($fixtureRoot)
    $schedulePath = Join-Path $fixtureRoot 'data\member2\output\schedules\REPAY_SCHEDULE.txt'
    $scheduleLines = @(Get-Content -LiteralPath $schedulePath)
    Write-LgLines -Path $schedulePath -Lines ($scheduleLines + $scheduleLines[0])
    $duplicateScheduleResult = Invoke-LgFixtureM3 -Root $fixtureRoot
    $duplicateScheduleExceptions = @(Import-Csv -LiteralPath (Join-Path $duplicateScheduleResult.OutputDirectory 'M3-EXCEPTIONS.csv') | Where-Object { $_.ReasonCode -eq 'M308_DUPLICATE_SCHEDULE_KEY' })
    Assert-Lg ($duplicateScheduleExceptions.Count -eq 2) 'M3 detects duplicate loan/installment schedule keys' "found=$($duplicateScheduleExceptions.Count)"

    $missingInputRejected = $false
    $missingInputOutput = Join-Path $IntegratedRoot 'missing-input-test-output'
    try {
        Invoke-LgMember3 -IntegratedRoot $IntegratedRoot -LoanMasterPath (Join-Path $IntegratedRoot 'missing-loan-master.txt') -OutputDirectory $missingInputOutput | Out-Null
    } catch {
        $missingInputRejected = $_.Exception.Message -like '*Required Member 2 input*'
    }
    Assert-Lg ($missingInputRejected -and -not (Test-Path -LiteralPath $missingInputOutput)) 'M3 rejects missing required input before output creation'

    $fixtureRoot = New-LgFixtureRoot -Name 'invalid-date'
    $tempRoots.Add($fixtureRoot)
    $loanPath = Join-Path $fixtureRoot 'data\member2\output\transactions\LOAN_ACCOUNT.txt'
    $loanLines = @(Get-Content -LiteralPath $loanPath)
    $badDateFields = $loanLines[0].Split('|')
    $badDateFields[14] = '20261340'
    Write-LgLines -Path $loanPath -Lines @(($badDateFields -join '|'))
    $dateResult = Invoke-LgFixtureM3 -Root $fixtureRoot
    $dateExceptions = @(Import-Csv -LiteralPath (Join-Path $dateResult.OutputDirectory 'M3-EXCEPTIONS.csv') | Where-Object { $_.ReasonCode -eq 'M304_INVALID_DATE' })
    Assert-Lg ($dateExceptions.Count -eq 1) 'M3 rejects invalid calendar dates' "found=$($dateExceptions.Count)"

    $fixtureRoot = New-LgFixtureRoot -Name 'field-count'
    $tempRoots.Add($fixtureRoot)
    $loanPath = Join-Path $fixtureRoot 'data\member2\output\transactions\LOAN_ACCOUNT.txt'
    $loanLines = @(Get-Content -LiteralPath $loanPath)
    Write-LgLines -Path $loanPath -Lines ($loanLines + ($loanLines[0] + '|EXTRA'))
    $fieldCountResult = Invoke-LgFixtureM3 -Root $fixtureRoot
    $fieldCountExceptions = @(Import-Csv -LiteralPath (Join-Path $fieldCountResult.OutputDirectory 'M3-EXCEPTIONS.csv') | Where-Object { $_.ReasonCode -eq 'M301_BAD_FIELD_COUNT' })
    Assert-Lg ($fieldCountExceptions.Count -eq 1) 'M3 rejects unexpected record field counts' "found=$($fieldCountExceptions.Count)"

    $fixtureRoot = New-LgFixtureRoot -Name 'empty-required'
    $tempRoots.Add($fixtureRoot)
    $txnPath = Join-Path $fixtureRoot 'data\member2\output\transactions\LOAN_TXN.txt'
    [System.IO.File]::WriteAllText($txnPath, '')
    $emptyResult = Invoke-LgFixtureM3 -Root $fixtureRoot
    $emptyExceptions = @(Import-Csv -LiteralPath (Join-Path $emptyResult.OutputDirectory 'M3-EXCEPTIONS.csv') | Where-Object { $_.ReasonCode -eq 'M300_EMPTY_REQUIRED_INPUT' })
    Assert-Lg ($emptyExceptions.Count -eq 1) 'M3 distinguishes empty required inputs from missing inputs' "found=$($emptyExceptions.Count)"

    $fixtureRoot = New-LgFixtureRoot -Name 'npa'
    $tempRoots.Add($fixtureRoot)
    $loanPath = Join-Path $fixtureRoot 'data\member2\output\transactions\LOAN_ACCOUNT.txt'
    $loanLines = @(Get-Content -LiteralPath $loanPath)
    $npaFields = $loanLines[0].Split('|')
    $npaFields[23] = 'NPA'
    $loanLines[0] = $npaFields -join '|'
    Write-LgLines -Path $loanPath -Lines $loanLines
    $npaM3 = Invoke-LgFixtureM3 -Root $fixtureRoot
    $npaM4 = Invoke-LgMember4 -IntegratedRoot $fixtureRoot -AsOfDate '2026-11-04' -Member3OutputDirectory $npaM3.OutputDirectory -OutputDirectory (Join-Path $fixtureRoot 'data\member4\output')
    $npaRows = @(Import-Csv -LiteralPath (Join-Path $npaM4.OutputDirectory 'M4-CLASSIFICATION.csv') | Where-Object { $_.LoanId -eq $npaFields[0] })
    Assert-Lg ($npaRows.Count -eq 1 -and $npaRows[0].AssetClass -eq 'NPA' -and $npaRows[0].ClassificationStatus -eq 'BLOCKED_NPA_CURE_EVIDENCE_MISSING') 'M4 retains NPA when cure evidence is absent'

    $clearancePath = Join-Path $fixtureRoot 'npa-clearance.csv'
    Write-LgLines -Path $clearancePath -Lines @('LoanId,ArrearsCleared,PolicyVersion',"$($npaFields[0]),Y,TEST-ONLY")
    $curedM4 = Invoke-LgMember4 -IntegratedRoot $fixtureRoot -AsOfDate '2026-11-04' -Member3OutputDirectory $npaM3.OutputDirectory -OutputDirectory (Join-Path $fixtureRoot 'data\member4\cured-output') -NpaClearancePath $clearancePath
    $curedRow = @(Import-Csv -LiteralPath (Join-Path $curedM4.OutputDirectory 'M4-CLASSIFICATION.csv') | Where-Object { $_.LoanId -eq $npaFields[0] })
    Assert-Lg ($curedRow.Count -eq 1 -and $curedRow[0].AssetClass -eq 'STD' -and $curedRow[0].ClassificationStatus -eq 'NPA_CURE_CLEARANCE_CONFIRMED') 'M4 permits downgrade only with explicit clearance attestation'

    $policyPath = Join-Path $fixtureRoot 'test-only-provision-policy.json'
    $componentMap = [ordered]@{}
    foreach ($className in @('STD','SMA-0','SMA-1','SMA-2','NPA')) {
        $componentMap[$className] = @([ordered]@{ base = 'OutstandingPrincipal'; rate = '0.0025' })
    }
    $testPolicy = [ordered]@{
        policyVersion = 'TEST-ONLY-NOT-FOR-PRODUCTION'
        roundingMode = 'AwayFromZero'
        decimalPlaces = 2
        componentsByClass = $componentMap
    }
    [System.IO.File]::WriteAllText($policyPath, (ConvertTo-Json -InputObject $testPolicy -Depth 10), [System.Text.UTF8Encoding]::new($false))
    $policyM4 = Invoke-LgMember4 -IntegratedRoot $fixtureRoot -AsOfDate '2026-11-04' -Member3OutputDirectory $npaM3.OutputDirectory -OutputDirectory (Join-Path $fixtureRoot 'data\member4\policy-output') -NpaClearancePath $clearancePath -ProvisionPolicyPath $policyPath
    $provisionRows = @(Import-Csv -LiteralPath (Join-Path $policyM4.OutputDirectory 'M4-PROVISIONS.csv'))
    Assert-Lg ($provisionRows.Count -eq 1 -and @($provisionRows | Where-Object { $_.Status -eq 'CALCULATED_FROM_EXPLICIT_POLICY' }).Count -eq 1) 'M4 computes provisions only from an explicit test policy' 'Test-only policy; not an approved production policy.'

    $scorePath = Join-Path $fixtureRoot 'test-only-ews-scores.csv'
    Write-LgLines -Path $scorePath -Lines @('LoanId,Score,PolicyVersion',"$($npaFields[0]),35,TEST-ONLY")
    $scoredM4 = Invoke-LgMember4 -IntegratedRoot $fixtureRoot -AsOfDate '2026-11-04' -Member3OutputDirectory $npaM3.OutputDirectory -OutputDirectory (Join-Path $fixtureRoot 'data\member4\score-output') -EwsScoresPath $scorePath
    $scoreRows = @(Import-Csv -LiteralPath (Join-Path $scoredM4.OutputDirectory 'M4-EWS-SCORES.csv'))
    Assert-Lg ($scoreRows.Count -eq 1 -and $scoreRows[0].Band -eq 'AMBER') 'M4 bands a supplied, versioned EWS score'

    $alertEventPath = Join-Path $fixtureRoot 'test-only-alert-events.csv'
    Write-LgLines -Path $alertEventPath -Lines @(
        'EventId,AlertId,LoanId,Trigger,FromState,ToState,EventDate',
        "EVT-1,ALT-1,$($npaFields[0]),TEST,OPEN,ASSIGNED,2026-11-04",
        "EVT-2,ALT-2,$($npaFields[0]),TEST,OPEN,CLOSED,2026-11-04"
    )
    $alertPolicyPath = Join-Path $fixtureRoot 'test-only-alert-policy.json'
    $testAlertPolicy = [ordered]@{
        policyVersion = 'TEST-ONLY-NOT-FOR-PRODUCTION'
        errorCode = 'TEST-INVALID-TRANSITION'
        allowedTransitions = [ordered]@{ OPEN = @('ASSIGNED') }
    }
    [System.IO.File]::WriteAllText($alertPolicyPath, (ConvertTo-Json -InputObject $testAlertPolicy -Depth 10), [System.Text.UTF8Encoding]::new($false))
    $alertM4 = Invoke-LgMember4 -IntegratedRoot $fixtureRoot -AsOfDate '2026-11-04' -Member3OutputDirectory $npaM3.OutputDirectory -OutputDirectory (Join-Path $fixtureRoot 'data\member4\alert-output') -AlertEventsPath $alertEventPath -AlertPolicyPath $alertPolicyPath
    $alertRows = @(Import-Csv -LiteralPath (Join-Path $alertM4.OutputDirectory 'M4-ALERTS.csv'))
    $alertExceptions = @(Import-Csv -LiteralPath (Join-Path $alertM4.OutputDirectory 'M4-EXCEPTIONS.csv'))
    Assert-Lg ($alertRows.Count -eq 1 -and $alertExceptions.Count -eq 1 -and $alertExceptions[0].ReasonCode -eq 'TEST-INVALID-TRANSITION') 'M4 audits configured alert transitions'

    $m2Unchanged = $true
    foreach ($path in $sourceFiles) {
        if ($sourceHashesBefore[$path] -ne (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash) {
            $m2Unchanged = $false
        }
    }
    Assert-Lg $m2Unchanged 'Member 2 input files remain unchanged'
} catch {
    $script:failed++
    $script:evidence.Add([PSCustomObject]@{ Test = 'UNHANDLED_TEST_ERROR'; Result = 'FAIL'; Detail = $_.Exception.Message })
    Write-Output "FAIL UNHANDLED_TEST_ERROR $($_.Exception.Message)"
} finally {
    foreach ($root in $tempRoots) {
        if (Test-Path -LiteralPath $root -PathType Container) {
            Remove-Item -LiteralPath $root -Recurse -Force
        }
    }
}

$evidencePathM3 = Join-Path $IntegratedRoot 'data\member3\output\M3-TEST-EVIDENCE.json'
$evidencePathM4 = Join-Path $IntegratedRoot 'data\member4\output\M4-TEST-EVIDENCE.json'
$evidencePathIntegration = Join-Path $IntegratedRoot 'data\member4\output\M3-M4-TEST-EVIDENCE.json'
foreach ($path in @($evidencePathM3,$evidencePathM4,$evidencePathIntegration)) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $path) -Force | Out-Null
}
$testSummary = [ordered]@{
    executedAt = (Get-Date).ToString('o')
    passed = $script:passed
    failed = $script:failed
    status = if ($script:failed -eq 0) { 'PASS' } else { 'FAIL' }
    testResults = @($script:evidence.ToArray())
    productionGates = @(
        'Member 3 financial reconciliation remains blocked pending approved transaction semantics.',
        'Member 4 production provisioning, EWS scoring, NPA cure policy, and alert persistence remain policy-gated.',
        'No z/OS job was submitted; physical dataset layouts and isolated deployment targets remain unverified.'
    )
}
$testJson = ConvertTo-Json -InputObject $testSummary -Depth 20
[System.IO.File]::WriteAllText($evidencePathM3, $testJson + "`r`n", [System.Text.UTF8Encoding]::new($false))
[System.IO.File]::WriteAllText($evidencePathM4, $testJson + "`r`n", [System.Text.UTF8Encoding]::new($false))
[System.IO.File]::WriteAllText($evidencePathIntegration, $testJson + "`r`n", [System.Text.UTF8Encoding]::new($false))

Write-Output "Member 3/4 tests: passed=$($script:passed); failed=$($script:failed)"
Write-Output "Evidence: $evidencePathIntegration"
if ($script:failed -gt 0) { exit 1 }
exit 0
