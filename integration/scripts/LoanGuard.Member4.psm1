Set-StrictMode -Version 2.0

function Get-LgM4DpdBand {
    param([int]$Dpd)

    if ($Dpd -lt 0) {
        throw 'DPD must be zero or greater.'
    }
    if ($Dpd -eq 0) { return 'STD' }
    if ($Dpd -le 30) { return 'SMA-0' }
    if ($Dpd -le 60) { return 'SMA-1' }
    if ($Dpd -le 90) { return 'SMA-2' }
    return 'NPA'
}

function Get-LgM4EwsBand {
    param([decimal]$Score)

    if ($Score -lt 35) { return 'GREEN' }
    if ($Score -lt 60) { return 'AMBER' }
    return 'RED'
}

function Test-LgM4AlertTransition {
    param(
        [string]$FromState,
        [string]$ToState,
        [object]$AllowedTransitions,
        [string]$ErrorCode
    )

    $fromProperty = $AllowedTransitions.PSObject.Properties[$FromState]
    if ($null -eq $fromProperty) {
        return [PSCustomObject]@{ Accepted = $false; ErrorCode = $ErrorCode; Detail = "No transitions are configured from '$FromState'." }
    }
    $allowedTargets = @($fromProperty.Value | ForEach-Object { [string]$_ })
    if ($allowedTargets -contains $ToState) {
        return [PSCustomObject]@{ Accepted = $true; ErrorCode = ''; Detail = '' }
    }
    return [PSCustomObject]@{ Accepted = $false; ErrorCode = $ErrorCode; Detail = "Transition '$FromState' to '$ToState' is not configured." }
}

function Add-LgM4Exception {
    param(
        [System.Collections.Generic.List[object]]$Exceptions,
        [string]$Source,
        [string]$BusinessKey,
        [string]$Code,
        [string]$Detail
    )

    $Exceptions.Add([PSCustomObject][ordered]@{
        Source      = $Source
        BusinessKey = $BusinessKey
        ReasonCode  = $Code
        Detail      = $Detail
    })
}

function Write-LgM4Csv {
    param(
        [string]$Path,
        [object[]]$Rows,
        [string[]]$Headers
    )

    if ($Rows.Count -gt 0) {
        $content = @($Rows | ConvertTo-Csv -NoTypeInformation)
    } else {
        $content = @('"' + ($Headers -join '","') + '"')
    }
    Write-LgM4AtomicText -Path $Path -Text ([string]::Join("`r`n", $content) + "`r`n")
}

function Write-LgM4AtomicText {
    param([string]$Path, [string]$Text)

    $temporaryPath = $Path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    $encoding = [System.Text.UTF8Encoding]::new($false)
    [System.IO.File]::WriteAllText($temporaryPath, $Text, $encoding)
    Move-Item -LiteralPath $temporaryPath -Destination $Path -Force
}

function Get-LgM4Decimal {
    param([string]$Value, [string]$Label)

    $parsed = [decimal]0
    if (-not [decimal]::TryParse(
        $Value.Trim(),
        [System.Globalization.NumberStyles]::Number,
        [System.Globalization.CultureInfo]::InvariantCulture,
        [ref]$parsed
    )) {
        throw "$Label is not an invariant decimal."
    }
    return $parsed
}

function Get-LgM4OptionalCsv {
    param([string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path)) {
        return @()
    }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Optional Member 4 input does not exist: $Path"
    }
    return @(Import-Csv -LiteralPath $Path -Encoding UTF8)
}

function Get-LgM4Property {
    param([object]$InputObject, [string]$Name)

    if ($null -eq $InputObject) { return $null }
    $property = $InputObject.PSObject.Properties[$Name]
    if ($null -eq $property) { return $null }
    return $property.Value
}

function Invoke-LgMember4 {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$IntegratedRoot,
        [Parameter(Mandatory = $true)]
        [string]$AsOfDate,
        [string]$Member3OutputDirectory,
        [string]$OutputDirectory,
        [string]$NpaClearancePath,
        [string]$ProvisionPolicyPath,
        [string]$UnsecuredBalancesPath,
        [string]$EwsScoresPath,
        [string]$AlertEventsPath,
        [string]$AlertPolicyPath
    )

    $parsedAsOfDate = [datetime]::MinValue
    if (-not [datetime]::TryParseExact($AsOfDate, 'yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::None, [ref]$parsedAsOfDate)) {
        throw "AsOfDate must be explicitly supplied in yyyy-MM-dd format; received '$AsOfDate'."
    }
    if ([string]::IsNullOrWhiteSpace($Member3OutputDirectory)) {
        $Member3OutputDirectory = Join-Path $IntegratedRoot 'data\member3\output'
    }
    if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
        $OutputDirectory = Join-Path $IntegratedRoot 'data\member4\output'
    }
    $loanQualityPath = Join-Path $Member3OutputDirectory 'M3-LOAN-QUALITY.csv'
    if (-not (Test-Path -LiteralPath $loanQualityPath -PathType Leaf)) {
        throw "Member 3 validated loan snapshot is missing: $loanQualityPath. Run Member 3 first."
    }

    $loans = @(Import-Csv -LiteralPath $loanQualityPath -Encoding UTF8 | Where-Object { $_.M3RecordValid -eq 'Y' })
    $exceptions = [System.Collections.Generic.List[object]]::new()
    $blocked = [System.Collections.Generic.List[string]]::new()
    $npaClearance = @{}
    if (-not [string]::IsNullOrWhiteSpace($NpaClearancePath)) {
        foreach ($entry in @(Get-LgM4OptionalCsv -Path $NpaClearancePath)) {
            $loanId = [string](Get-LgM4Property -InputObject $entry -Name 'LoanId')
            $cleared = [string](Get-LgM4Property -InputObject $entry -Name 'ArrearsCleared')
            $policyVersion = [string](Get-LgM4Property -InputObject $entry -Name 'PolicyVersion')
            if ([string]::IsNullOrWhiteSpace($loanId) -or $cleared -notin @('Y','N') -or [string]::IsNullOrWhiteSpace($policyVersion)) {
                Add-LgM4Exception -Exceptions $exceptions -Source 'NPA_CLEARANCE' -BusinessKey $loanId -Code 'M401_INVALID_NPA_CLEARANCE' -Detail 'Expected LoanId, ArrearsCleared (Y/N), and PolicyVersion.'
                continue
            }
            if ($npaClearance.ContainsKey($loanId)) {
                Add-LgM4Exception -Exceptions $exceptions -Source 'NPA_CLEARANCE' -BusinessKey $loanId -Code 'M402_DUPLICATE_NPA_CLEARANCE' -Detail 'Only one clearance decision is allowed per loan.'
                $npaClearance.Remove($loanId)
                continue
            }
            $npaClearance[$loanId] = [PSCustomObject]@{ Cleared = $cleared; PolicyVersion = $policyVersion }
        }
    }

    $classifications = [System.Collections.Generic.List[object]]::new()
    foreach ($loan in $loans) {
        $dpd = 0
        if (-not [int]::TryParse([string]$loan.Dpd, [ref]$dpd) -or $dpd -lt 0) {
            Add-LgM4Exception -Exceptions $exceptions -Source 'M3-LOAN-QUALITY' -BusinessKey $loan.LoanId -Code 'M403_INVALID_DPD' -Detail 'DPD must be a nonnegative integer.'
            continue
        }
        $dpdBand = Get-LgM4DpdBand -Dpd $dpd
        $priorClass = ([string]$loan.PriorAssetClass).Trim()
        $assetClass = $dpdBand
        $classificationStatus = 'CLASSIFIED_FROM_SUPPLIED_DPD'
        $curePolicyVersion = ''
        if ($priorClass -eq 'NPA' -and $dpdBand -ne 'NPA') {
            if ($npaClearance.ContainsKey([string]$loan.LoanId) -and $npaClearance[[string]$loan.LoanId].Cleared -eq 'Y') {
                $curePolicyVersion = $npaClearance[[string]$loan.LoanId].PolicyVersion
                $classificationStatus = 'NPA_CURE_CLEARANCE_CONFIRMED'
            } else {
                $assetClass = 'NPA'
                $classificationStatus = if ($npaClearance.ContainsKey([string]$loan.LoanId)) { 'NPA_RETAINED_ARREARS_NOT_CLEARED' } else { 'BLOCKED_NPA_CURE_EVIDENCE_MISSING' }
                if ($classificationStatus -eq 'BLOCKED_NPA_CURE_EVIDENCE_MISSING') {
                    $blocked.Add("NPA cure for $($loan.LoanId) cannot be evaluated without approved arrears-clearance evidence.")
                }
            }
        }
        $classifications.Add([PSCustomObject][ordered]@{
            LoanId              = $loan.LoanId
            AsOfDate            = $AsOfDate
            Dpd                 = $dpd
            DpdBand             = $dpdBand
            PriorClass          = $priorClass
            AssetClass          = $assetClass
            ClassificationStatus = $classificationStatus
            CurePolicyVersion   = $curePolicyVersion
        })
    }

    $provisions = [System.Collections.Generic.List[object]]::new()
    $provisionComponents = @{}
    $provisionPolicyVersion = ''
    $provisionPolicyValid = $false
    $policy = $null
    if (-not [string]::IsNullOrWhiteSpace($ProvisionPolicyPath)) {
        if (-not (Test-Path -LiteralPath $ProvisionPolicyPath -PathType Leaf)) {
            throw "Provision policy file does not exist: $ProvisionPolicyPath"
        }
        $policy = Get-Content -LiteralPath $ProvisionPolicyPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $provisionPolicyVersion = [string]$policy.policyVersion
        $roundingModeName = [string]$policy.roundingMode
        $decimalPlaces = -1
        $roundingModeValid = [int]::TryParse([string]$policy.decimalPlaces, [ref]$decimalPlaces) -and $decimalPlaces -ge 0 -and $decimalPlaces -le 4 -and $roundingModeName -in @('ToEven','AwayFromZero')
        $provisionPolicyValid = -not [string]::IsNullOrWhiteSpace($provisionPolicyVersion) -and $null -ne $policy.componentsByClass -and $roundingModeValid
        if ($provisionPolicyValid) {
            foreach ($classProperty in $policy.componentsByClass.PSObject.Properties) {
                $components = @($classProperty.Value)
                if ($components.Count -eq 0) {
                    $provisionPolicyValid = $false
                    continue
                }
                foreach ($component in $components) {
                    $baseName = [string]$component.base
                    $rateValue = [decimal]0
                    $validBases = @('OutstandingPrincipal','OverduePrincipal','OverdueInterest','PenalDue','CollateralValue','UnsecuredAmount')
                    if ($validBases -notcontains $baseName -or -not [decimal]::TryParse([string]$component.rate, [System.Globalization.NumberStyles]::Number, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$rateValue) -or $rateValue -lt 0) {
                        $provisionPolicyValid = $false
                    }
                }
            }
        }
    }

    $unsecuredByLoan = @{}
    if (-not [string]::IsNullOrWhiteSpace($UnsecuredBalancesPath)) {
        foreach ($entry in @(Get-LgM4OptionalCsv -Path $UnsecuredBalancesPath)) {
            $loanId = [string](Get-LgM4Property -InputObject $entry -Name 'LoanId')
            $amountText = [string](Get-LgM4Property -InputObject $entry -Name 'UnsecuredAmount')
            try {
                $amount = Get-LgM4Decimal -Value $amountText -Label 'UnsecuredAmount'
                if ([string]::IsNullOrWhiteSpace($loanId) -or $amount -lt 0 -or $unsecuredByLoan.ContainsKey($loanId)) {
                    throw 'LoanId must be unique and UnsecuredAmount must be nonnegative.'
                }
                $unsecuredByLoan[$loanId] = $amount
            } catch {
                Add-LgM4Exception -Exceptions $exceptions -Source 'UNSECURED_BALANCES' -BusinessKey $loanId -Code 'M404_INVALID_UNSECURED_BALANCE' -Detail $_.Exception.Message
            }
        }
    }

    foreach ($classification in $classifications) {
        $componentsProperty = if ($provisionPolicyValid) { $policy.componentsByClass.PSObject.Properties[$classification.AssetClass] } else { $null }
        if ($null -eq $componentsProperty) {
            $provisions.Add([PSCustomObject][ordered]@{
                LoanId          = $classification.LoanId
                AsOfDate        = $AsOfDate
                AssetClass      = $classification.AssetClass
                ProvisionAmount = ''
                PolicyVersion   = $provisionPolicyVersion
                Status          = 'BLOCKED_NO_APPROVED_PROVISION_COMPONENTS'
            })
            if (-not $blocked.Contains('Provision policy is missing or does not define this asset class.')) {
                $blocked.Add('Provision policy is missing or does not define this asset class.')
            }
            continue
        }

        $amount = [decimal]0
        $calculationBlocked = $false
        foreach ($component in @($componentsProperty.Value)) {
            $baseName = [string]$component.base
            if ($baseName -eq 'UnsecuredAmount') {
                if (-not $unsecuredByLoan.ContainsKey([string]$classification.LoanId)) {
                    $calculationBlocked = $true
                    break
                }
                $base = [decimal]$unsecuredByLoan[[string]$classification.LoanId]
            } else {
                $sourceValue = [string](Get-LgM4Property -InputObject ($loans | Where-Object { $_.LoanId -eq $classification.LoanId } | Select-Object -First 1) -Name $baseName)
                try {
                    $base = Get-LgM4Decimal -Value $sourceValue -Label $baseName
                } catch {
                    Add-LgM4Exception -Exceptions $exceptions -Source 'PROVISIONS' -BusinessKey $classification.LoanId -Code 'M405_INVALID_PROVISION_BASE' -Detail $_.Exception.Message
                    $calculationBlocked = $true
                    break
                }
            }
            $rate = [decimal]::Parse([string]$component.rate, [System.Globalization.CultureInfo]::InvariantCulture)
            $amount += $base * $rate
        }
        if ($calculationBlocked) {
            $provisions.Add([PSCustomObject][ordered]@{
                LoanId          = $classification.LoanId
                AsOfDate        = $AsOfDate
                AssetClass      = $classification.AssetClass
                ProvisionAmount = ''
                PolicyVersion   = $provisionPolicyVersion
                Status          = 'BLOCKED_REQUIRED_BASE_MISSING'
            })
            $blocked.Add("Provision base is missing for $($classification.LoanId).")
        } else {
            $roundingMode = [System.Enum]::Parse([System.MidpointRounding], $roundingModeName)
            $amount = [math]::Round($amount, $decimalPlaces, $roundingMode)
            $amountFormat = if ($decimalPlaces -eq 0) { '0' } else { '0.' + ('0' * $decimalPlaces) }
            $provisions.Add([PSCustomObject][ordered]@{
                LoanId          = $classification.LoanId
                AsOfDate        = $AsOfDate
                AssetClass      = $classification.AssetClass
                ProvisionAmount = $amount.ToString($amountFormat, [System.Globalization.CultureInfo]::InvariantCulture)
                PolicyVersion   = $provisionPolicyVersion
                Status          = 'CALCULATED_FROM_EXPLICIT_POLICY'
            })
        }
    }

    $ewsScores = [System.Collections.Generic.List[object]]::new()
    if ([string]::IsNullOrWhiteSpace($EwsScoresPath)) {
        $blocked.Add('EWS score generation is blocked: the approved indicator set/weights are unavailable and no externally approved scores were supplied.')
    } else {
        $seenEwsLoans = @{}
        foreach ($entry in @(Get-LgM4OptionalCsv -Path $EwsScoresPath)) {
            $loanId = [string](Get-LgM4Property -InputObject $entry -Name 'LoanId')
            $policyVersion = [string](Get-LgM4Property -InputObject $entry -Name 'PolicyVersion')
            try {
                $score = Get-LgM4Decimal -Value ([string](Get-LgM4Property -InputObject $entry -Name 'Score')) -Label 'Score'
                if ($seenEwsLoans.ContainsKey($loanId) -or [string]::IsNullOrWhiteSpace($loanId) -or [string]::IsNullOrWhiteSpace($policyVersion)) {
                    throw 'LoanId must be unique and PolicyVersion must be supplied.'
                }
                if (@($loans | Where-Object { $_.LoanId -eq $loanId }).Count -eq 0) {
                    Add-LgM4Exception -Exceptions $exceptions -Source 'EWS_SCORES' -BusinessKey $loanId -Code 'M406_ORPHAN_EWS_SCORE' -Detail 'EWS score references a loan absent from the validated Member 3 snapshot.'
                    continue
                }
                $seenEwsLoans[$loanId] = $true
                $ewsScores.Add([PSCustomObject][ordered]@{
                    LoanId        = $loanId
                    AsOfDate      = $AsOfDate
                    Score         = $score.ToString('0.##', [System.Globalization.CultureInfo]::InvariantCulture)
                    Band          = Get-LgM4EwsBand -Score $score
                    PolicyVersion = $policyVersion
                    Status        = 'BAND_ASSIGNED_TO_APPROVED_SCORE'
                })
            } catch {
                Add-LgM4Exception -Exceptions $exceptions -Source 'EWS_SCORES' -BusinessKey $loanId -Code 'M407_INVALID_EWS_SCORE' -Detail $_.Exception.Message
            }
        }
        $missingEws = @($loans | Where-Object { -not $seenEwsLoans.ContainsKey([string]$_.LoanId) })
        if ($missingEws.Count -gt 0) {
            $blocked.Add("$($missingEws.Count) validated loans have no supplied EWS score.")
        }
    }

    $alerts = [System.Collections.Generic.List[object]]::new()
    $alertStatus = 'BLOCKED_NO_APPROVED_ALERT_POLICY'
    if (-not [string]::IsNullOrWhiteSpace($AlertEventsPath) -and -not [string]::IsNullOrWhiteSpace($AlertPolicyPath)) {
        if (-not (Test-Path -LiteralPath $AlertPolicyPath -PathType Leaf)) {
            throw "Alert policy file does not exist: $AlertPolicyPath"
        }
        $alertPolicy = Get-Content -LiteralPath $AlertPolicyPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $alertErrorCode = [string]$alertPolicy.errorCode
        $alertPolicyVersion = [string]$alertPolicy.policyVersion
        $alertEvents = @(Get-LgM4OptionalCsv -Path $AlertEventsPath)
        if ([string]::IsNullOrWhiteSpace($alertErrorCode) -or [string]::IsNullOrWhiteSpace($alertPolicyVersion) -or $null -eq $alertPolicy.allowedTransitions) {
            $blocked.Add('Alert lifecycle policy is incomplete.')
        } else {
            $seenEvents = @{}
            $validatedLoanIds = @{}
            foreach ($loan in $loans) { $validatedLoanIds[[string]$loan.LoanId] = $true }
            foreach ($event in $alertEvents) {
                $eventId = [string](Get-LgM4Property -InputObject $event -Name 'EventId')
                $alertId = [string](Get-LgM4Property -InputObject $event -Name 'AlertId')
                $loanId = [string](Get-LgM4Property -InputObject $event -Name 'LoanId')
                $fromState = [string](Get-LgM4Property -InputObject $event -Name 'FromState')
                $toState = [string](Get-LgM4Property -InputObject $event -Name 'ToState')
                $eventDate = [string](Get-LgM4Property -InputObject $event -Name 'EventDate')
                $dateValue = [datetime]::MinValue
                if ([string]::IsNullOrWhiteSpace($eventId) -or $seenEvents.ContainsKey($eventId) -or [string]::IsNullOrWhiteSpace($alertId) -or -not [datetime]::TryParseExact($eventDate, 'yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::None, [ref]$dateValue)) {
                    Add-LgM4Exception -Exceptions $exceptions -Source 'ALERT_EVENTS' -BusinessKey $eventId -Code 'M408_INVALID_ALERT_EVENT' -Detail 'EventId must be unique; AlertId must be present; EventDate must use yyyy-MM-dd.'
                    continue
                }
                $seenEvents[$eventId] = $true
                if (-not $validatedLoanIds.ContainsKey($loanId)) {
                    Add-LgM4Exception -Exceptions $exceptions -Source 'ALERT_EVENTS' -BusinessKey $eventId -Code 'M409_ORPHAN_ALERT_LOAN' -Detail "Alert references missing validated loan '$loanId'."
                    continue
                }
                $transition = Test-LgM4AlertTransition -FromState $fromState -ToState $toState -AllowedTransitions $alertPolicy.allowedTransitions -ErrorCode $alertErrorCode
                if (-not $transition.Accepted) {
                    Add-LgM4Exception -Exceptions $exceptions -Source 'ALERT_EVENTS' -BusinessKey $alertId -Code $transition.ErrorCode -Detail $transition.Detail
                    continue
                }
                $alerts.Add([PSCustomObject][ordered]@{
                    EventId       = $eventId
                    AlertId       = $alertId
                    LoanId        = [string](Get-LgM4Property -InputObject $event -Name 'LoanId')
                    Trigger       = [string](Get-LgM4Property -InputObject $event -Name 'Trigger')
                    FromState     = $fromState
                    ToState       = $toState
                    EventDate     = $eventDate
                    PolicyVersion = $alertPolicyVersion
                    Status        = 'TRANSITION_VALIDATED'
                })
            }
            $alertStatus = 'VALIDATED_USING_EXPLICIT_POLICY'
        }
    } else {
        $blocked.Add('Alert transitions are blocked: approved transition rules, error convention, and event history were not supplied.')
    }

    $member3SummaryPath = Join-Path $Member3OutputDirectory 'M3-SUMMARY.json'
    $member3Status = 'UNKNOWN'
    if (Test-Path -LiteralPath $member3SummaryPath -PathType Leaf) {
        $m3Summary = Get-Content -LiteralPath $member3SummaryPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $member3Status = [string]$m3Summary.validationStatus
        if ([string]::IsNullOrWhiteSpace($member3Status)) {
            $member3Status = [string]$m3Summary.status
        }
    }
    $status = if ($member3Status -ne 'PASS' -or $exceptions.Count -gt 0) { 'FAIL' } elseif ($blocked.Count -gt 0) { 'PASS_WITH_BLOCKED_POLICIES' } else { 'PASS' }
    $summary = [ordered]@{
        schemaVersion = '1.0'
        member = '4'
        status = $status
        asOfDate = $AsOfDate
        member3Status = $member3Status
        inputLoanCount = $loans.Count
        classificationCount = $classifications.Count
        provisionCount = $provisions.Count
        ewsScoreCount = $ewsScores.Count
        alertEventCount = $alerts.Count
        exceptionCount = $exceptions.Count
        blockedItems = @($blocked.ToArray())
        dpdSource = 'Member 2 loan-master DPD field; not recalculated from schedules'
        npaCureRule = if ([string]::IsNullOrWhiteSpace($NpaClearancePath)) { 'BLOCKED_NO_APPROVED_CLEARANCE_EVIDENCE' } else { 'EXTERNAL_CLEARANCE_ATTESTATION_USED' }
        provisioningPolicyVersion = $provisionPolicyVersion
        alertStatus = $alertStatus
    }

    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    Write-LgM4Csv -Path (Join-Path $OutputDirectory 'M4-CLASSIFICATION.csv') -Rows @($classifications.ToArray()) -Headers @('LoanId','AsOfDate','Dpd','DpdBand','PriorClass','AssetClass','ClassificationStatus','CurePolicyVersion')
    Write-LgM4Csv -Path (Join-Path $OutputDirectory 'M4-PROVISIONS.csv') -Rows @($provisions.ToArray()) -Headers @('LoanId','AsOfDate','AssetClass','ProvisionAmount','PolicyVersion','Status')
    Write-LgM4Csv -Path (Join-Path $OutputDirectory 'M4-EWS-SCORES.csv') -Rows @($ewsScores.ToArray()) -Headers @('LoanId','AsOfDate','Score','Band','PolicyVersion','Status')
    Write-LgM4Csv -Path (Join-Path $OutputDirectory 'M4-ALERTS.csv') -Rows @($alerts.ToArray()) -Headers @('EventId','AlertId','LoanId','Trigger','FromState','ToState','EventDate','PolicyVersion','Status')
    Write-LgM4Csv -Path (Join-Path $OutputDirectory 'M4-EXCEPTIONS.csv') -Rows @($exceptions.ToArray()) -Headers @('Source','BusinessKey','ReasonCode','Detail')
    Write-LgM4AtomicText -Path (Join-Path $OutputDirectory 'M4-SUMMARY.json') -Text ((ConvertTo-Json -InputObject $summary -Depth 20) + "`r`n")

    return [PSCustomObject]@{
        Status          = $status
        Summary          = $summary
        ExceptionCount  = $exceptions.Count
        OutputDirectory = $OutputDirectory
    }
}

Export-ModuleMember -Function Invoke-LgMember4, Get-LgM4DpdBand, Get-LgM4EwsBand, Test-LgM4AlertTransition
