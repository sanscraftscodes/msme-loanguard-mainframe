
identification division.
program-id. GSTINGST.

environment division.
input-output section.
file-control.
    select gst-input
        assign to "data/gst-feed.txt"
        organization is line sequential
        file status is ws-input-status.

    select gst-valid
        assign to "output/GST-VALID.txt"
        organization is line sequential
        file status is ws-valid-status.

    select gst-reject
        assign to "output/GST-REJECT.txt"
        organization is line sequential
        file status is ws-reject-status.

    select gst-enrichment
        assign to "data/gst-summary-enrichment.txt"
        organization is line sequential
        file status is ws-enrichment-status.

    select gst-summary
        assign to "output/GST-SUMMARY.txt"
        organization is line sequential
        file status is ws-summary-status.

    select gst-summary-reject
        assign to "output/GST-SUMMARY-REJECT.txt"
        organization is line sequential
        file status is ws-summary-reject-status.

data division.
file section.

fd gst-input.
01 gst-input-record pic x(300).

fd gst-valid.
01 gst-valid-record pic x(300).

fd gst-reject.
01 gst-reject-record pic x(320).

fd gst-enrichment.
01 gst-enrichment-record pic x(300).

fd gst-summary.
01 gst-summary-record pic x(300).

fd gst-summary-reject.
01 gst-summary-reject-record pic x(320).

working-storage section.
01 ws-input-status pic xx.
01 ws-valid-status pic xx.
01 ws-reject-status pic xx.
01 ws-enrichment-status pic xx.
01 ws-summary-status pic xx.
01 ws-summary-reject-status pic xx.
01 ws-eof pic x value "N".
01 ws-enrichment-eof pic x value "N".
01 ws-summary-enabled pic x value "N".

01 ws-enrichment-count pic 9(4) comp-5 value 0.
01 ws-enrichment-index pic 9(4) comp-5 value 0.
01 ws-search-index pic 9(4) comp-5 value 0.
01 ws-match-count pic 9(4) comp-5 value 0.
01 ws-found-index pic 9(4) comp-5 value 0.
01 ws-summary-row-count pic 9(4) comp-5 value 0.
01 ws-summary-table.
   05 ws-summary-entry occurs 7000 times.
      10 ws-summary-key-gstin pic x(15).
      10 ws-summary-key-period pic x(6).
      10 ws-summary-line pic x(300).
      10 ws-summary-duplicate pic x.
01 ws-enrichment-pipes pic 999.
01 ws-enrichment-table.
   05 ws-enrichment-entry occurs 7000 times.
      10 ws-enrichment-gstin pic x(300).
      10 ws-enrichment-period pic x(300).
      10 ws-enrichment-taxable pic x(300).
      10 ws-enrichment-file-date pic x(300).
      10 ws-enrichment-due-date pic x(300).
      10 ws-enrichment-output-tax pic x(300).
      10 ws-enrichment-share pic x(300).
      10 ws-enrichment-status-derived pic x.
      10 ws-enrichment-error pic x(24).
      10 ws-enrichment-duplicate pic x.
01 ws-enrichment-fields.
   05 ws-enrichment-f1 pic x(300).
   05 ws-enrichment-f2 pic x(300).
   05 ws-enrichment-f3 pic x(300).
   05 ws-enrichment-f4 pic x(300).
   05 ws-enrichment-f5 pic x(300).
   05 ws-enrichment-f6 pic x(300).
   05 ws-enrichment-f7 pic x(300).
01 ws-current-derived-status pic x.
01 ws-summary-pointer pic 999.
01 ws-summary-diagnostic pic x(24).

01 ws-gstin pic x(15).
01 ws-period pic x(6).
01 ws-filing-status pic x.
01 ws-turnover-text pic x(12).
01 ws-tax-paid-text pic x(12).
01 ws-itc-text pic x(12).

01 ws-turnover pic s9(10)v99.
01 ws-tax-paid pic s9(10)v99.
01 ws-itc pic s9(10)v99.

01 ws-error-code pic x(4).
01 ws-pointer pic 999.
01 ws-i pic 99.
01 ws-field-count pic 999.
01 ws-scan-index pic 999.
01 ws-char pic x.

procedure division.
main-procedure.
    open input gst-input

    if ws-input-status not = "00"
        display "ERROR opening data/gst-feed.txt: "
            ws-input-status
        stop run
    end-if

    open output gst-valid gst-reject

    if ws-valid-status not = "00" or
       ws-reject-status not = "00"
        display "ERROR opening GST output files."
        display "VALID status: " ws-valid-status
        display "REJECT status: " ws-reject-status
        close gst-input
        stop run
    end-if

    open output gst-summary gst-summary-reject

    if ws-summary-status not = "00" or
       ws-summary-reject-status not = "00"
        display "ERROR opening GST summary output files."
        close gst-input gst-valid gst-reject
        stop run
    end-if

    open input gst-enrichment
    if ws-enrichment-status = "00"
        move "Y" to ws-summary-enabled
        perform load-gst-enrichment
    else
        if ws-enrichment-status not = "35"
            display "ERROR opening data/gst-summary-enrichment.txt: "
                ws-enrichment-status
            close gst-input gst-valid gst-reject
                gst-summary gst-summary-reject
            stop run
        end-if
        display "GST summary skipped: optional enrichment file is absent."
    end-if

    display "MSME LoanGuard - GST Ingestion"
    display "------------------------------"

    perform until ws-eof = "Y"
        read gst-input
            at end
                move "Y" to ws-eof
            not at end
                perform process-gst-record
        end-read
    end-perform

    if ws-summary-enabled = "Y"
        perform publish-summary-rows
    end-if

    close gst-input gst-valid gst-reject
    if ws-summary-enabled = "Y"
        close gst-enrichment
    end-if
    close gst-summary gst-summary-reject

    display "GST ingestion completed."
    display "Check output/GST-VALID.txt"
    display "Check output/GST-REJECT.txt"
    display "Check output/GST-SUMMARY.txt"
    display "Check output/GST-SUMMARY-REJECT.txt"

    stop run.

process-gst-record.
    move spaces to ws-gstin ws-period
        ws-filing-status ws-turnover-text
        ws-tax-paid-text ws-itc-text ws-error-code

    move zero to ws-turnover ws-tax-paid ws-itc

    move zero to ws-field-count
    perform varying ws-scan-index from 1 by 1
        until ws-scan-index > 300
        if gst-input-record(ws-scan-index:1) = "|"
            add 1 to ws-field-count
        end-if
    end-perform

    if ws-field-count not = 5
        move "G001" to ws-error-code
    else
        unstring gst-input-record
        delimited by "|"
        into ws-gstin
             ws-period
             ws-filing-status
             ws-turnover-text
             ws-tax-paid-text
             ws-itc-text
        end-unstring
    end-if

    if ws-error-code = spaces
        perform validate-gst-record
    end-if

    if ws-error-code = spaces
        move spaces to gst-valid-record
        move gst-input-record to gst-valid-record
        write gst-valid-record
        display "ACCEPTED: " ws-gstin
            " PERIOD: " ws-period
        if ws-summary-enabled = "Y"
            perform write-gst-summary
        end-if
    else
        move spaces to gst-reject-record
        move 1 to ws-pointer

        string
            function trim(gst-input-record trailing)
            "|"
            ws-error-code
            into gst-reject-record
            with pointer ws-pointer
        end-string

        write gst-reject-record
        display "REJECTED: " ws-gstin
            " ERROR: " ws-error-code
    end-if.

load-gst-enrichment.
    perform until ws-enrichment-eof = "Y"
        read gst-enrichment
            at end
                move "Y" to ws-enrichment-eof
            not at end
                perform process-gst-enrichment
        end-read
    end-perform.

process-gst-enrichment.
    move spaces to ws-enrichment-fields
        ws-summary-diagnostic
    move zero to ws-enrichment-pipes
    perform varying ws-scan-index from 1 by 1
        until ws-scan-index > 300
        if gst-enrichment-record(ws-scan-index:1) = "|"
            add 1 to ws-enrichment-pipes
        end-if
    end-perform

    if ws-enrichment-pipes not = 6
        move "MALFORMED_ENRICHMENT" to ws-summary-diagnostic
        move spaces to ws-enrichment-f1 ws-enrichment-f2
    else
        unstring gst-enrichment-record delimited by "|"
            into ws-enrichment-f1 ws-enrichment-f2
                 ws-enrichment-f3 ws-enrichment-f4
                 ws-enrichment-f5 ws-enrichment-f6
                 ws-enrichment-f7
        end-unstring

        if ws-enrichment-f1 = spaces or
           function length(function trim(ws-enrichment-f1)) not = 15 or
           ws-enrichment-f2 = spaces or
           function length(function trim(ws-enrichment-f2)) not = 6 or
           ws-enrichment-f3 = spaces or
           ws-enrichment-f6 = spaces or
           ws-enrichment-f7 = spaces
            move "MISSING_ENRICHMENT_FIELD" to ws-summary-diagnostic
        else
            move ws-enrichment-f2 to ws-period
            move spaces to ws-error-code
            perform validate-period
            if ws-error-code not = spaces
                move "INVALID_PERIOD" to ws-summary-diagnostic
            end-if
        end-if

        if ws-summary-diagnostic = spaces and
           (function test-numval(
             function trim(ws-enrichment-f3)) not = 0 or
            function test-numval(
             function trim(ws-enrichment-f6)) not = 0 or
            function test-numval(
             function trim(ws-enrichment-f7)) not = 0)
            move "INVALID_METRIC" to ws-summary-diagnostic
        end-if

        if ws-summary-diagnostic = spaces and
           (function numval(ws-enrichment-f3) < zero or
            function numval(ws-enrichment-f6) < zero or
            function numval(ws-enrichment-f7) < zero or
            function numval(ws-enrichment-f7) > 100)
            move "INVALID_METRIC" to ws-summary-diagnostic
        end-if

        if ws-summary-diagnostic = spaces
            perform derive-enrichment-status
        end-if
    end-if

    if ws-enrichment-count >= 7000
        move "ENRICHMENT_TABLE_FULL" to ws-summary-diagnostic
        move "*" to ws-enrichment-f1 ws-enrichment-f2
        perform write-summary-reject
    else
        add 1 to ws-enrichment-count
        move ws-enrichment-f1 to
            ws-enrichment-gstin(ws-enrichment-count)
        move ws-enrichment-f2 to
            ws-enrichment-period(ws-enrichment-count)
        move ws-enrichment-f3 to
            ws-enrichment-taxable(ws-enrichment-count)
        move ws-enrichment-f4 to
            ws-enrichment-file-date(ws-enrichment-count)
        move ws-enrichment-f5 to
            ws-enrichment-due-date(ws-enrichment-count)
        move ws-enrichment-f6 to
            ws-enrichment-output-tax(ws-enrichment-count)
        move ws-enrichment-f7 to
            ws-enrichment-share(ws-enrichment-count)
        move ws-current-derived-status to
            ws-enrichment-status-derived(ws-enrichment-count)
        move ws-summary-diagnostic to
            ws-enrichment-error(ws-enrichment-count)
        move "N" to ws-enrichment-duplicate(ws-enrichment-count)

        perform varying ws-search-index from 1 by 1
            until ws-search-index >= ws-enrichment-count
            if ws-enrichment-gstin(ws-search-index) =
                   ws-enrichment-gstin(ws-enrichment-count) and
               ws-enrichment-period(ws-search-index) =
                   ws-enrichment-period(ws-enrichment-count)
                move "Y" to
                    ws-enrichment-duplicate(ws-search-index)
                move "Y" to
                    ws-enrichment-duplicate(ws-enrichment-count)
            end-if
        end-perform

        if ws-summary-diagnostic not = spaces
            perform write-summary-reject
        end-if
    end-if.

derive-enrichment-status.
    move "N" to ws-current-derived-status
    if ws-enrichment-f4 = spaces
        if ws-enrichment-f5 not = spaces
            if function length(function trim(ws-enrichment-f5)) not = 8 or
               function test-numval(
                 function trim(ws-enrichment-f5)) not = 0 or
               function test-date-yyyymmdd(
                 function numval(ws-enrichment-f5)) not = 0 or
               ws-enrichment-f5(1:6) <= ws-enrichment-f2(1:6)
                move "INVALID_DATE" to ws-summary-diagnostic
            end-if
        end-if
    else
        if function length(function trim(ws-enrichment-f4)) not = 8 or
           function length(function trim(ws-enrichment-f5)) not = 8 or
           function test-numval(
             function trim(ws-enrichment-f4)) not = 0 or
           function test-numval(
             function trim(ws-enrichment-f5)) not = 0 or
           function test-date-yyyymmdd(
             function numval(ws-enrichment-f4)) not = 0 or
           function test-date-yyyymmdd(
             function numval(ws-enrichment-f5)) not = 0 or
           ws-enrichment-f4(1:6) <= ws-enrichment-f2(1:6) or
           ws-enrichment-f5(1:6) <= ws-enrichment-f2(1:6)
            move "INVALID_DATE" to ws-summary-diagnostic
        else
            if ws-enrichment-f4 <= ws-enrichment-f5
                move "F" to ws-current-derived-status
            else
                move "L" to ws-current-derived-status
            end-if
        end-if
    end-if
    if ws-summary-diagnostic = spaces
        display "DERIVED FILING STATUS: "
            ws-current-derived-status
            " GSTIN: " function trim(ws-enrichment-f1)
            " PERIOD: " function trim(ws-enrichment-f2)
    end-if.

write-gst-summary.
    move ws-gstin to ws-enrichment-f1
    move ws-period to ws-enrichment-f2
    move spaces to ws-summary-diagnostic
    move zero to ws-match-count ws-found-index
    perform varying ws-search-index from 1 by 1
        until ws-search-index > ws-enrichment-count
        if ws-enrichment-gstin(ws-search-index) = ws-gstin and
           ws-enrichment-period(ws-search-index) = ws-period
            add 1 to ws-match-count
            move ws-search-index to ws-found-index
        end-if
    end-perform

    if ws-match-count = zero
        move "MISSING_ENRICHMENT" to ws-summary-diagnostic
        perform write-summary-reject
    else
        if ws-match-count > 1
            move "DUPLICATE_GSTIN_PERIOD" to ws-summary-diagnostic
            perform write-summary-reject
        else
            if ws-enrichment-error(ws-found-index) not = spaces or
               ws-enrichment-duplicate(ws-found-index) = "Y"
                if ws-enrichment-duplicate(ws-found-index) = "Y"
                    move "DUPLICATE_GSTIN_PERIOD"
                        to ws-summary-diagnostic
                else
                    move "INVALID_ENRICHMENT" to ws-summary-diagnostic
                end-if
                perform write-summary-reject
            else
                *> SYSOUT records mismatches without rejecting valid rows.
                if ws-filing-status not =
                   ws-enrichment-status-derived(ws-found-index)
                    display "DATA QUALITY EXCEPTION: GSTIN "
                        function trim(ws-gstin)
                        " PERIOD " function trim(ws-period)
                        " RAW STATUS " ws-filing-status
                        " DATE-DERIVED STATUS "
                        ws-enrichment-status-derived(ws-found-index)
                end-if
                move spaces to gst-summary-record
                move 1 to ws-summary-pointer
                string
                    function trim(ws-gstin) "|"
                    function trim(ws-period) "|"
                    function trim(ws-turnover-text) "|"
                    function trim(
                      ws-enrichment-taxable(ws-found-index)) "|"
                    function trim(
                      ws-enrichment-file-date(ws-found-index)) "|"
                    function trim(
                      ws-enrichment-due-date(ws-found-index)) "|"
                    function trim(ws-itc-text) "|"
                    function trim(
                      ws-enrichment-output-tax(ws-found-index)) "|"
                    function trim(ws-enrichment-share(ws-found-index)) "|"
                    ws-enrichment-status-derived(ws-found-index)
                    into gst-summary-record
                    with pointer ws-summary-pointer
                end-string
                perform stage-gst-summary
            end-if
        end-if
    end-if.

stage-gst-summary.
    if ws-summary-row-count >= 7000
        move "ENRICHMENT_TABLE_FULL" to ws-summary-diagnostic
        perform write-summary-reject
    else
        add 1 to ws-summary-row-count
        move ws-gstin to
            ws-summary-key-gstin(ws-summary-row-count)
        move ws-period to
            ws-summary-key-period(ws-summary-row-count)
        move gst-summary-record to
            ws-summary-line(ws-summary-row-count)
        move "N" to ws-summary-duplicate(ws-summary-row-count)
        perform varying ws-search-index from 1 by 1
            until ws-search-index >= ws-summary-row-count
            if ws-summary-key-gstin(ws-search-index) = ws-gstin and
               ws-summary-key-period(ws-search-index) = ws-period
                move "Y" to ws-summary-duplicate(ws-search-index)
                move "Y" to
                    ws-summary-duplicate(ws-summary-row-count)
            end-if
        end-perform
    end-if.

publish-summary-rows.
    perform varying ws-enrichment-index from 1 by 1
        until ws-enrichment-index > ws-summary-row-count
        if ws-summary-duplicate(ws-enrichment-index) = "Y"
            move ws-summary-key-gstin(ws-enrichment-index)
                to ws-enrichment-f1
            move ws-summary-key-period(ws-enrichment-index)
                to ws-enrichment-f2
            move "DUPLICATE_GSTIN_PERIOD" to ws-summary-diagnostic
            perform write-summary-reject
        else
            move ws-summary-line(ws-enrichment-index)
                to gst-summary-record
            write gst-summary-record
        end-if
    end-perform.

write-summary-reject.
    move spaces to gst-summary-reject-record
    move 1 to ws-summary-pointer
    string
        function trim(ws-enrichment-f1) "|"
        function trim(ws-enrichment-f2) "|"
        function trim(ws-summary-diagnostic)
        into gst-summary-reject-record
        with pointer ws-summary-pointer
    end-string
    write gst-summary-reject-record.

validate-gst-record.
    if ws-gstin = spaces or
       ws-period = spaces or
       ws-filing-status = spaces or
       ws-turnover-text = spaces or
       ws-tax-paid-text = spaces or
       ws-itc-text = spaces
        move "G001" to ws-error-code
        exit paragraph
    end-if

    if ws-filing-status not = "F" and
       ws-filing-status not = "L" and
       ws-filing-status not = "N"
        move "G002" to ws-error-code
        exit paragraph
    end-if

    perform validate-period
    if ws-error-code not = spaces
        exit paragraph
    end-if

    if function test-numval(
        function trim(ws-turnover-text)) not = 0
        move "G003" to ws-error-code
        exit paragraph
    end-if

    if function test-numval(
        function trim(ws-tax-paid-text)) not = 0
        move "G003" to ws-error-code
        exit paragraph
    end-if

    if function test-numval(
        function trim(ws-itc-text)) not = 0
        move "G003" to ws-error-code
        exit paragraph
    end-if

    compute ws-turnover =
        function numval(ws-turnover-text)
    compute ws-tax-paid =
        function numval(ws-tax-paid-text)
    compute ws-itc =
        function numval(ws-itc-text)

    if ws-turnover < zero or
       ws-tax-paid < zero or
       ws-itc < zero
        move "G003" to ws-error-code
        exit paragraph
    end-if

    if ws-filing-status = "N" and
       (ws-turnover not = zero or
        ws-tax-paid not = zero or
        ws-itc not = zero)
        move "G004" to ws-error-code
    end-if.

validate-period.
    if ws-period(1:4) < "0001" or
       ws-period(1:4) > "9999" or
       ws-period(5:2) < "01" or
       ws-period(5:2) > "12"
        move "G005" to ws-error-code
        exit paragraph
    end-if

    perform varying ws-i from 1 by 1
        until ws-i > 6
        move ws-period(ws-i:1) to ws-char
        if ws-char < "0" or ws-char > "9"
            move "G005" to ws-error-code
            exit paragraph
        end-if
    end-perform.

