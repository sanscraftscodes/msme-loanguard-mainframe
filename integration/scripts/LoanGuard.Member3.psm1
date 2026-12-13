Set-StrictMode -Version 2.0

function Add-LgM3Exception {
    param(
        [System.Collections.Generic.List[object]]$Exceptions,
        [string]$Source,
        [int]$LineNumber,
        [string]$BusinessKey,
        [string]$Code,
        [string]$Detail
    )

    $Exceptions.Add([PSCustomObject][ordered]@{
        Source      = $Source
        LineNumber  = $LineNumber
        BusinessKey = $BusinessKey
        ReasonCode  = $Code
        Detail      = $Detail
    })
}

function Get-LgM3Rows {
    param(
        [string]$Path,
        [string]$Source,
        [int]$ExpectedFieldCount,
        [System.Collections.Generic.List[object]]$Exceptions
    )

    $rows = [System.Collections.Generic.List[object]]::new()
    $lines = [System.IO.File]::ReadAllLines($Path, [System.Text.Encoding]::UTF8)
    for ($index = 0; $index -lt $lines.Length; $index++) {
        $line = $lines[$index]
        if ([string]::IsNullOrWhiteSpace($line)) {
            continue
        }

        $fields = [regex]::Split($line, '\|')
        $key = if ($fields.Length -gt 0) { $fields[0].Trim() } else { '' }
        $row = [PSCustomObject]@{
            Source     = $Source
            LineNumber = $index + 1
            Raw        = $line
            Fields     = $fields
            Key        = $key
            IsValid    = $true
        }

        if ($fields.Length -ne $ExpectedFieldCount) {
            $row.IsValid = $false
            Add-LgM3Exception -Exceptions $Exceptions -Source $Source -LineNumber ($index + 1) -BusinessKey $key -Code 'M301_BAD_FIELD_COUNT' -Detail "Expected $ExpectedFieldCount fields; found $($fields.Length)."
        } elseif ([string]::IsNullOrWhiteSpace($key)) {
            $row.IsValid = $false
            Add-LgM3Exception -Exceptions $Exceptions -Source $Source -LineNumber ($index + 1) -BusinessKey '' -Code 'M302_MISSING_KEY' -Detail 'The primary key field is blank.'
        }
        $rows.Add($row)
    }

    return $rows.ToArray()
}

function Test-LgM3Decimal {
    param([string]$Value)

    $parsed = [decimal]0
    return [decimal]::TryParse(
        $Value.Trim(),
        [System.Globalization.NumberStyles]::Number,
        [System.Globalization.CultureInfo]::InvariantCulture,
        [ref]$parsed
    )
}

function Test-LgM3Date {
    param(
        [string]$Value,
        [bool]$AllowBlank
    )

    $text = $Value.Trim()
    if ($AllowBlank -and [string]::IsNullOrWhiteSpace($text)) {
        return $true
    }

    $parsed = [datetime]::MinValue
    return [datetime]::TryParseExact(
        $text,
        'yyyyMMdd',
        [System.Globalization.CultureInfo]::InvariantCulture,
        [System.Globalization.DateTimeStyles]::None,
        [ref]$parsed
    )
}

function Test-LgM3NumericFields {
    param(
        [object]$Row,
        [int[]]$Indexes,
        [System.Collections.Generic.List[object]]$Exceptions,
        [string]$Label
    )

    foreach ($fieldIndex in $Indexes) {
        if (-not (Test-LgM3Decimal -Value $Row.Fields[$fieldIndex])) {
            $Row.IsValid = $false
            Add-LgM3Exception -Exceptions $Exceptions -Source $Row.Source -LineNumber $Row.LineNumber -BusinessKey $Row.Key -Code 'M303_INVALID_AMOUNT' -Detail "$Label field $($fieldIndex + 1) is not a valid invariant decimal."
        }
    }
}

function Test-LgM3DateFields {
    param(
        [object]$Row,
        [int[]]$Indexes,
        [int[]]$OptionalIndexes,
        [System.Collections.Generic.List[object]]$Exceptions,
        [string]$Label
    )

    foreach ($fieldIndex in $Indexes) {
        $allowBlank = $OptionalIndexes -contains $fieldIndex
        if (-not (Test-LgM3Date -Value $Row.Fields[$fieldIndex] -AllowBlank $allowBlank)) {
            $Row.IsValid = $false
            Add-LgM3Exception -Exceptions $Exceptions -Source $Row.Source -LineNumber $Row.LineNumber -BusinessKey $Row.Key -Code 'M304_INVALID_DATE' -Detail "$Label field $($fieldIndex + 1) must use yyyyMMdd."
        }
    }
}

function Write-LgM3Csv {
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
    $text = [string]::Join("`r`n", $content) + "`r`n"
    Write-LgM3AtomicText -Path $Path -Text $text
}

function Write-LgM3AtomicText {
    param([string]$Path, [string]$Text)

    $temporaryPath = $Path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    $encoding = [System.Text.UTF8Encoding]::new($false)
    [System.IO.File]::WriteAllText($temporaryPath, $Text, $encoding)
    Move-Item -LiteralPath $temporaryPath -Destination $Path -Force
}

function Invoke-LgMember3 {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$IntegratedRoot,
        [string]$LoanMasterPath,
        [string]$TransactionPath,
        [string]$SchedulePath,
        [string]$DisbursementExceptionPath,
        [string]$OutputDirectory
    )

    $IntegratedRoot = [System.IO.Path]::GetFullPath($IntegratedRoot)
    if ([string]::IsNullOrWhiteSpace($LoanMasterPath)) {
        $LoanMasterPath = Join-Path $IntegratedRoot 'data\member2\output\transactions\LOAN_ACCOUNT.txt'
    }
    if ([string]::IsNullOrWhiteSpace($TransactionPath)) {
        $TransactionPath = Join-Path $IntegratedRoot 'data\member2\output\transactions\LOAN_TXN.txt'
    }
    if ([string]::IsNullOrWhiteSpace($SchedulePath)) {
        $SchedulePath = Join-Path $IntegratedRoot 'data\member2\output\schedules\REPAY_SCHEDULE.txt'
    }
    if ([string]::IsNullOrWhiteSpace($DisbursementExceptionPath)) {
        $DisbursementExceptionPath = Join-Path $IntegratedRoot 'data\member2\output\rejects\DISB_EXCEPTIONS.txt'
    }
    if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
        $OutputDirectory = Join-Path $IntegratedRoot 'data\member3\output'
    }

    $requiredPaths = [ordered]@{
        LoanMaster             = $LoanMasterPath
        TransactionLedger      = $TransactionPath
        RepaymentSchedule      = $SchedulePath
        DisbursementExceptions = $DisbursementExceptionPath
    }
    foreach ($entry in $requiredPaths.GetEnumerator()) {
        if (-not (Test-Path -LiteralPath $entry.Value -PathType Leaf)) {
            throw "Required Member 2 input '$($entry.Key)' is missing: $($entry.Value)"
        }
    }

    $exceptions = [System.Collections.Generic.List[object]]::new()
    $loanRows = @(Get-LgM3Rows -Path $LoanMasterPath -Source 'LOAN_ACCOUNT' -ExpectedFieldCount 26 -Exceptions $exceptions)
    $transactionRows = @(Get-LgM3Rows -Path $TransactionPath -Source 'LOAN_TXN' -ExpectedFieldCount 10 -Exceptions $exceptions)
    $scheduleRows = @(Get-LgM3Rows -Path $SchedulePath -Source 'REPAY_SCHEDULE' -ExpectedFieldCount 11 -Exceptions $exceptions)
    $disbursementExceptionLines = @([System.IO.File]::ReadAllLines($DisbursementExceptionPath, [System.Text.Encoding]::UTF8) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })

    $inputCounts = [ordered]@{}
    $rowSets = @(
        [PSCustomObject]@{ Name = 'LoanMaster'; Rows = $loanRows; AllowEmpty = $false },
        [PSCustomObject]@{ Name = 'TransactionLedger'; Rows = $transactionRows; AllowEmpty = $false },
        [PSCustomObject]@{ Name = 'RepaymentSchedule'; Rows = $scheduleRows; AllowEmpty = $false },
        [PSCustomObject]@{ Name = 'DisbursementExceptions'; Rows = $disbursementExceptionLines; AllowEmpty = $true }
    )
    foreach ($set in $rowSets) {
        if ($set.Rows.Count -eq 0 -and -not $set.AllowEmpty) {
            Add-LgM3Exception -Exceptions $exceptions -Source $set.Name -LineNumber 0 -BusinessKey '' -Code 'M300_EMPTY_REQUIRED_INPUT' -Detail 'The required input exists but contains no nonblank records.'
        }
    }

    foreach ($row in $loanRows) {
        if (-not $row.IsValid) { continue }
        Test-LgM3NumericFields -Row $row -Indexes @(4,5,6,7,8,9,10,11,12,13,19,22) -Exceptions $exceptions -Label 'LOAN_ACCOUNT'
        Test-LgM3DateFields -Row $row -Indexes @(14,15,16,20,21,24,25) -OptionalIndexes @(20,21,25) -Exceptions $exceptions -Label 'LOAN_ACCOUNT'
    }
    foreach ($row in $transactionRows) {
        if (-not $row.IsValid) { continue }
        Test-LgM3DateFields -Row $row -Indexes @(2) -OptionalIndexes @() -Exceptions $exceptions -Label 'LOAN_TXN'
        Test-LgM3NumericFields -Row $row -Indexes @(4,5,6,7) -Exceptions $exceptions -Label 'LOAN_TXN'
    }
    foreach ($row in $scheduleRows) {
        if (-not $row.IsValid) { continue }
        $installment = 0
        if (-not [int]::TryParse($row.Fields[1].Trim(), [ref]$installment) -or $installment -lt 1) {
            $row.IsValid = $false
            Add-LgM3Exception -Exceptions $exceptions -Source $row.Source -LineNumber $row.LineNumber -BusinessKey $row.Key -Code 'M305_INVALID_INSTALLMENT' -Detail 'Installment number must be a positive integer.'
        }
        Test-LgM3DateFields -Row $row -Indexes @(2,8) -OptionalIndexes @(8) -Exceptions $exceptions -Label 'REPAY_SCHEDULE'
        Test-LgM3NumericFields -Row $row -Indexes @(3,4,5,6,7,10) -Exceptions $exceptions -Label 'REPAY_SCHEDULE'
    }

    foreach ($duplicateGroup in @($loanRows | Where-Object { $_.IsValid } | Group-Object -Property Key -CaseSensitive | Where-Object { $_.Count -gt 1 })) {
        foreach ($row in $duplicateGroup.Group) {
            $row.IsValid = $false
            Add-LgM3Exception -Exceptions $exceptions -Source $row.Source -LineNumber $row.LineNumber -BusinessKey $row.Key -Code 'M306_DUPLICATE_LOAN_ID' -Detail 'Loan ID is not unique; all rows for this key are excluded.'
        }
    }
    foreach ($duplicateGroup in @($transactionRows | Where-Object { $_.IsValid } | Group-Object -Property Key -CaseSensitive | Where-Object { $_.Count -gt 1 })) {
        foreach ($row in $duplicateGroup.Group) {
            $row.IsValid = $false
            Add-LgM3Exception -Exceptions $exceptions -Source $row.Source -LineNumber $row.LineNumber -BusinessKey $row.Key -Code 'M307_DUPLICATE_TRANSACTION_ID' -Detail 'Transaction ID is not unique; all rows for this key are excluded.'
        }
    }
    foreach ($duplicateGroup in @($scheduleRows | Where-Object { $_.IsValid } | Group-Object -Property { $_.Key + '|' + $_.Fields[1].Trim() } -CaseSensitive | Where-Object { $_.Count -gt 1 })) {
        foreach ($row in $duplicateGroup.Group) {
            $row.IsValid = $false
            Add-LgM3Exception -Exceptions $exceptions -Source $row.Source -LineNumber $row.LineNumber -BusinessKey ($row.Key + '|' + $row.Fields[1].Trim()) -Code 'M308_DUPLICATE_SCHEDULE_KEY' -Detail 'Loan ID/installment key is not unique; all rows for this key are excluded.'
        }
    }

    $validLoanIds = @{}
    foreach ($row in $loanRows) {
        if ($row.IsValid) {
            $validLoanIds[$row.Key] = $true
        }
    }
    foreach ($row in $transactionRows) {
        if ($row.IsValid -and -not $validLoanIds.ContainsKey($row.Fields[1].Trim())) {
            $row.IsValid = $false
            Add-LgM3Exception -Exceptions $exceptions -Source $row.Source -LineNumber $row.LineNumber -BusinessKey $row.Key -Code 'M309_ORPHAN_TRANSACTION' -Detail "Transaction references missing or invalid loan '$($row.Fields[1].Trim())'."
        }
    }
    foreach ($row in $scheduleRows) {
        if ($row.IsValid -and -not $validLoanIds.ContainsKey($row.Key)) {
            $row.IsValid = $false
            Add-LgM3Exception -Exceptions $exceptions -Source $row.Source -LineNumber $row.LineNumber -BusinessKey ($row.Key + '|' + $row.Fields[1].Trim()) -Code 'M310_ORPHAN_SCHEDULE' -Detail "Schedule references missing or invalid loan '$($row.Key)'."
        }
    }

    $loanQuality = [System.Collections.Generic.List[object]]::new()
    foreach ($row in $loanRows) {
        if (-not $row.IsValid) { continue }
        $fields = $row.Fields
        $loanQuality.Add([PSCustomObject][ordered]@{
            LoanId               = $fields[0].Trim()
            BorrowerId           = $fields[1].Trim()
            ApplicationId        = $fields[2].Trim()
            ProductCode          = $fields[3].Trim()
            SanctionAmount       = $fields[4].Trim()
            DisbursedAmount      = $fields[5].Trim()
            OutstandingPrincipal = $fields[6].Trim()
            OverduePrincipal     = $fields[7].Trim()
            OverdueInterest      = $fields[8].Trim()
            PenalDue             = $fields[9].Trim()
            RoiAnnual            = $fields[10].Trim()
            TenureMonths         = $fields[11].Trim()
            EmiAmount            = $fields[12].Trim()
            EmiDueDay            = $fields[13].Trim()
            DisbursementDate     = $fields[14].Trim()
            FirstEmiDate         = $fields[15].Trim()
            MaturityDate         = $fields[16].Trim()
            LoanStatus           = $fields[17].Trim()
            SecuredFlag          = $fields[18].Trim()
            CollateralValue      = $fields[19].Trim()
            LastPaidDate         = $fields[20].Trim()
            OldestDueDate        = $fields[21].Trim()
            Dpd                  = $fields[22].Trim()
            PriorAssetClass      = $fields[23].Trim()
            ClassDate            = $fields[24].Trim()
            NpaDate              = $fields[25].Trim()
            M3RecordValid        = 'Y'
        })
    }

    $validTransactions = @($transactionRows | Where-Object { $_.IsValid })
    $ledgerControls = [System.Collections.Generic.List[object]]::new()
    foreach ($group in @($validTransactions | Group-Object -Property { $_.Fields[3].Trim() + '|' + $_.Fields[8].Trim() } | Sort-Object -Property Name)) {
        $parts = $group.Name.Split('|')
        $totalAmount = [decimal]0
        $principalAmount = [decimal]0
        $interestAmount = [decimal]0
        $penaltyAmount = [decimal]0
        foreach ($row in $group.Group) {
            $totalAmount += [decimal]::Parse($row.Fields[4].Trim(), [System.Globalization.CultureInfo]::InvariantCulture)
            $principalAmount += [decimal]::Parse($row.Fields[5].Trim(), [System.Globalization.CultureInfo]::InvariantCulture)
            $interestAmount += [decimal]::Parse($row.Fields[6].Trim(), [System.Globalization.CultureInfo]::InvariantCulture)
            $penaltyAmount += [decimal]::Parse($row.Fields[7].Trim(), [System.Globalization.CultureInfo]::InvariantCulture)
        }
        $ledgerControls.Add([PSCustomObject][ordered]@{
            TransactionType = $parts[0]
            Status          = $parts[1]
            Count           = $group.Count
            TransactionAmt  = $totalAmount.ToString('0.00', [System.Globalization.CultureInfo]::InvariantCulture)
            PrincipalAmt    = $principalAmount.ToString('0.00', [System.Globalization.CultureInfo]::InvariantCulture)
            InterestAmt     = $interestAmount.ToString('0.00', [System.Globalization.CultureInfo]::InvariantCulture)
            PenaltyAmt      = $penaltyAmount.ToString('0.00', [System.Globalization.CultureInfo]::InvariantCulture)
        })
    }

    $inputCounts['LoanMaster'] = [ordered]@{ rows = $loanRows.Count; valid = @($loanRows | Where-Object { $_.IsValid }).Count; rejected = @($loanRows | Where-Object { -not $_.IsValid }).Count }
    $inputCounts['TransactionLedger'] = [ordered]@{ rows = $transactionRows.Count; valid = @($transactionRows | Where-Object { $_.IsValid }).Count; rejected = @($transactionRows | Where-Object { -not $_.IsValid }).Count }
    $inputCounts['RepaymentSchedule'] = [ordered]@{ rows = $scheduleRows.Count; valid = @($scheduleRows | Where-Object { $_.IsValid }).Count; rejected = @($scheduleRows | Where-Object { -not $_.IsValid }).Count }
    $inputCounts['DisbursementExceptions'] = [ordered]@{ rows = $disbursementExceptionLines.Count; parsed = 0; layoutStatus = 'BLOCKED_LAYOUT_UNDEFINED' }

    $inputHashes = [ordered]@{}
    foreach ($entry in $requiredPaths.GetEnumerator()) {
        $inputHashes[$entry.Key] = (Get-FileHash -LiteralPath $entry.Value -Algorithm SHA256).Hash
    }
    $hasExceptions = $exceptions.Count -gt 0
    $member3ValidationStatus = if ($hasExceptions) { 'FAIL' } else { 'PASS' }
    $member3Status = if ($hasExceptions) { 'FAIL' } else { 'PASS_WITH_BLOCKED_RECONCILIATION' }
    $summary = [ordered]@{
        schemaVersion = '1.0'
        member = '3'
        status = $member3Status
        validationStatus = $member3ValidationStatus
        inputs = $inputCounts
        inputSha256 = $inputHashes
        validLoanRecords = $loanQuality.Count
        validTransactionRecords = @($transactionRows | Where-Object { $_.IsValid }).Count
        validScheduleRecords = @($scheduleRows | Where-Object { $_.IsValid }).Count
        exceptionCount = $exceptions.Count
        financialReconciliation = 'BLOCKED_UNAPPROVED_TRANSACTION_SEMANTICS'
        disbursementExceptionLayout = 'BLOCKED_LAYOUT_UNDEFINED'
        ledgerControls = @($ledgerControls.ToArray())
    }

    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    Write-LgM3Csv -Path (Join-Path $OutputDirectory 'M3-EXCEPTIONS.csv') -Rows @($exceptions.ToArray()) -Headers @('Source','LineNumber','BusinessKey','ReasonCode','Detail')
    Write-LgM3Csv -Path (Join-Path $OutputDirectory 'M3-LOAN-QUALITY.csv') -Rows @($loanQuality.ToArray()) -Headers @('LoanId','BorrowerId','ApplicationId','ProductCode','SanctionAmount','DisbursedAmount','OutstandingPrincipal','OverduePrincipal','OverdueInterest','PenalDue','RoiAnnual','TenureMonths','EmiAmount','EmiDueDay','DisbursementDate','FirstEmiDate','MaturityDate','LoanStatus','SecuredFlag','CollateralValue','LastPaidDate','OldestDueDate','Dpd','PriorAssetClass','ClassDate','NpaDate','M3RecordValid')
    Write-LgM3Csv -Path (Join-Path $OutputDirectory 'M3-LEDGER-CONTROL.csv') -Rows @($ledgerControls.ToArray()) -Headers @('TransactionType','Status','Count','TransactionAmt','PrincipalAmt','InterestAmt','PenaltyAmt')
    $summaryJson = ConvertTo-Json -InputObject $summary -Depth 20
    Write-LgM3AtomicText -Path (Join-Path $OutputDirectory 'M3-SUMMARY.json') -Text ($summaryJson + "`r`n")

    return [PSCustomObject]@{
        Status          = $member3Status
        ValidationStatus = $member3ValidationStatus
        Summary          = $summary
        ExceptionCount  = $exceptions.Count
        OutputDirectory = $OutputDirectory
    }
}

Export-ModuleMember -Function Invoke-LgMember3
