      * MAINFRAME COPY: FIXED FORMAT, QSAM FB, EXTERNAL DD NAMES.
      * APPIN LRECL 300; VALOUT LRECL 500; REJOUT LRECL 320.

       identification division.
       program-id. LNAPPVAL.

       environment division.
       input-output section.
       file-control.
           select input-file
               assign to APPIN
               organization is sequential
               file status is ws-input-status.

           select valid-file
               assign to VALOUT
               organization is sequential
               file status is ws-valid-status.

           select reject-file
               assign to REJOUT
               organization is sequential
               file status is ws-reject-status.

       data division.
       file section.

       fd input-file.
       01 input-record pic x(300).

       fd valid-file.
       01 valid-record pic x(500).

       fd reject-file.
       01 reject-record pic x(320).

       working-storage section.
       01 ws-input-status pic xx.
       01 ws-valid-status pic xx.
       01 ws-reject-status pic xx.
       01 ws-eof pic x value "N".

       01 ws-app-id pic x(10).
       01 ws-borrower-id pic x(10).
       01 ws-gstin pic x(15).
       01 ws-pan pic x(10).
       01 ws-business-name pic x(40).
       01 ws-constitution pic x(2).
       01 ws-msme-cat pic x(2).
       01 ws-industry-code pic x(4).
       01 ws-regn-date pic x(8).
       01 ws-amount-text pic x(11).
       01 ws-tenure-text pic x(3).
       01 ws-purpose pic x(2).
       01 ws-app-date pic x(8).
       01 ws-regn-date-number pic 9(8).
       01 ws-app-date-number pic 9(8).
       01 ws-collateral-flag pic x.
       01 ws-collateral-text pic x(11).

       01 ws-request-amount pic s9(9)v99.
       01 ws-request-minor-units pic 9(11).
       01 ws-tenure pic s999.
       01 ws-collateral-value pic s9(9)v99.
       01 ws-collateral-minor-units pic 9(11).
       01 ws-error-code pic x(4).

       01 ws-i pic 9(4).
       01 ws-j pic 9(4).
       01 ws-field-count pic 999.
       01 ws-scan-index pic 999.
       01 ws-record-end pic 999.
       01 ws-current-field pic 99.
       01 ws-token-start pic 999.
       01 ws-token-end pic 999.
       01 ws-token-length pic 999.
       01 ws-token-char-index pic 999.
       01 ws-money-valid pic x.
       01 ws-pointer pic 999.
       01 ws-reject-length pic 999.
       01 ws-seen-count pic 9(4) value 0.
       01 ws-seen-table.
          05 ws-seen-item occurs 1000 times.
             10 ws-seen-id pic x(10).

       01 ws-char pic x.
       01 ws-gstin-length pic x(2).
       01 ws-gstin-status pic x.
       01 ws-gstin-module pic x(8) value "GSTINCHK".
       01 ws-gstin-pan pic x(10).
       01 ws-valid-format pic x.

       procedure division.
       main-procedure.
           open input input-file

           if ws-input-status not = "00"
               display "ERROR: Cannot open APPIN DD"
               display "File status: " ws-input-status
               stop run
           end-if

           open output valid-file reject-file

           if ws-valid-status not = "00" or
              ws-reject-status not = "00"
               display "ERROR: Cannot open output files"
               display "VALID status: " ws-valid-status
               display "REJECT status: " ws-reject-status
               close input-file
               stop run
           end-if

           display "MSME LoanGuard Batch Validation"
           display "--------------------------------"

           perform until ws-eof = "Y"
               read input-file
                   at end
                       move "Y" to ws-eof
                   not at end
                       perform process-record
               end-read
           end-perform

           close input-file
           close valid-file
           close reject-file

           display "Batch processing completed."
           display "Check VALOUT DD"
           display "Check REJOUT DD"

           stop run.

       process-record.
           move spaces to ws-app-id
               ws-borrower-id ws-gstin ws-pan
               ws-business-name ws-constitution
               ws-msme-cat ws-industry-code
               ws-regn-date ws-amount-text
               ws-tenure-text ws-purpose
               ws-app-date ws-collateral-flag
               ws-collateral-text ws-error-code

           move zero to ws-request-amount
               ws-tenure ws-collateral-value

           move zero to ws-field-count
           perform varying ws-scan-index from 1 by 1
               until ws-scan-index > 300
               if input-record(ws-scan-index:1) = "|"
                   add 1 to ws-field-count
               end-if
           end-perform

           if ws-field-count not = 14
               move "V108" to ws-error-code
           else
               perform validate-money-tokens
               unstring input-record
               delimited by "|"
               into ws-app-id
                    ws-borrower-id
                    ws-gstin
                    ws-pan
                    ws-business-name
                    ws-constitution
                    ws-msme-cat
                    ws-industry-code
                    ws-regn-date
                    ws-amount-text
                    ws-tenure-text
                    ws-purpose
                    ws-app-date
                    ws-collateral-flag
                    ws-collateral-text
               end-unstring
           end-if

           if ws-error-code = spaces
               perform check-duplicate
           end-if

           if ws-error-code = spaces
               perform validate-application
           end-if

           if ws-error-code = spaces
               move spaces to valid-record
               move input-record to valid-record
               write valid-record
               display "ACCEPTED: " ws-app-id
           else
               move spaces to reject-record
               move 1 to ws-pointer
                move 300 to ws-reject-length
                perform until ws-reject-length = 0
                    if input-record(ws-reject-length:1) not = space
                        exit perform
                    end-if
                    subtract 1 from ws-reject-length
                end-perform
                if ws-reject-length > 0
                    string input-record(1:ws-reject-length)
                        delimited by size
                        into reject-record
                        with pointer ws-pointer
                    end-string
                end-if
                string "|" delimited by size
                    ws-error-code delimited by size
                    into reject-record
                    with pointer ws-pointer
                end-string

               write reject-record
               display "REJECTED: " ws-app-id
                   " ERROR: " ws-error-code
           end-if.

       check-duplicate.
           if ws-app-id = spaces
               exit paragraph
           end-if

           perform varying ws-j from 1 by 1
               until ws-j > ws-seen-count
               if ws-app-id = ws-seen-id(ws-j)
                   move "V107" to ws-error-code
                   exit paragraph
               end-if
           end-perform

           if ws-seen-count < 1000
               add 1 to ws-seen-count
               move ws-app-id to ws-seen-id(ws-seen-count)
           end-if.

       validate-application.
           if ws-app-id = spaces or
              ws-borrower-id = spaces or
              ws-gstin = spaces or
              ws-pan = spaces or
              ws-business-name = spaces or
              ws-constitution = spaces or
              ws-msme-cat = spaces or
              ws-industry-code = spaces or
              ws-regn-date = spaces or
              ws-amount-text = spaces or
              ws-tenure-text = spaces or
              ws-purpose = spaces or
              ws-app-date = spaces or
              ws-collateral-flag = spaces or
               ws-collateral-text = spaces
               move "V108" to ws-error-code
               exit paragraph
           end-if

            if ws-money-valid not = "Y"
                move "V104" to ws-error-code
                exit paragraph
            end-if

            if ws-amount-text is not numeric
               move "V104" to ws-error-code
               exit paragraph
           end-if

           if function test-numval(
               function trim(ws-tenure-text)) not = 0
               move "V105" to ws-error-code
               exit paragraph
           end-if

            if ws-collateral-text is not numeric
               move "V104" to ws-error-code
               exit paragraph
           end-if

            move ws-amount-text to ws-request-minor-units
            move ws-collateral-text to ws-collateral-minor-units
           compute ws-request-amount =
                ws-request-minor-units / 100

           compute ws-tenure =
               function numval(ws-tenure-text)

           compute ws-collateral-value =
                ws-collateral-minor-units / 100

           perform validate-application-id
           if ws-error-code not = spaces
               exit paragraph
           end-if

           perform validate-borrower-id
           if ws-error-code not = spaces
               exit paragraph
           end-if

           if ws-request-amount <= zero
               move "V104" to ws-error-code
               exit paragraph
           end-if

           if ws-tenure < 6 or ws-tenure > 120
               move "V105" to ws-error-code
               exit paragraph
           end-if

           if ws-collateral-value < zero
               move "V104" to ws-error-code
               exit paragraph
           end-if

           perform validate-codes
           if ws-error-code not = spaces
               exit paragraph
           end-if

           perform validate-dates
           if ws-error-code not = spaces
               exit paragraph
           end-if

           perform validate-gstin-format
           if ws-error-code not = spaces
               exit paragraph
           end-if

           perform validate-gstin-checksum
           if ws-error-code not = spaces
               exit paragraph
           end-if

           perform validate-pan-match.

       validate-money-tokens.
           move 300 to ws-record-end
           perform until ws-record-end = 0
               if input-record(ws-record-end:1) not = space
                   exit perform
               end-if
               subtract 1 from ws-record-end
           end-perform

           move "Y" to ws-money-valid
           if ws-record-end = 0
               move "N" to ws-money-valid
           else
               move 1 to ws-current-field ws-token-start
               perform varying ws-scan-index from 1 by 1
                   until ws-scan-index > ws-record-end
                   if input-record(ws-scan-index:1) = "|"
                       if ws-current-field = 10
                           compute ws-token-end = ws-scan-index - 1
                           perform check-money-token
                       end-if
                       add 1 to ws-current-field
                       compute ws-token-start = ws-scan-index + 1
                   else
                       if ws-current-field = 10 and
                          input-record(ws-scan-index:1)
                            is not numeric
                           move "N" to ws-money-valid
                       end-if
                   end-if
               end-perform

               if ws-current-field = 15
                   move ws-record-end to ws-token-end
                   perform check-money-token
               else
                   move "N" to ws-money-valid
               end-if
            end-if.

       check-money-token.
           compute ws-token-length =
               ws-token-end - ws-token-start + 1
           if ws-token-length not = 11
               move "N" to ws-money-valid
           else
               perform varying ws-token-char-index from
                   ws-token-start by 1
                   until ws-token-char-index > ws-token-end
                   if input-record(ws-token-char-index:1)
                      is not numeric
                       move "N" to ws-money-valid
                   end-if
               end-perform
           end-if.

       validate-application-id.
           if ws-app-id(1:3) not = "APP"
               move "V109" to ws-error-code
               exit paragraph
           end-if

           perform varying ws-i from 4 by 1
               until ws-i > 10
               move ws-app-id(ws-i:1) to ws-char
               if ws-char < "0" or ws-char > "9"
                   move "V109" to ws-error-code
                   exit paragraph
               end-if
           end-perform.

       validate-borrower-id.
           if ws-borrower-id(1:3) not = "BRW"
               move "V109" to ws-error-code
               exit paragraph
           end-if

           perform varying ws-i from 4 by 1
               until ws-i > 10
               move ws-borrower-id(ws-i:1) to ws-char
               if ws-char < "0" or ws-char > "9"
                   move "V109" to ws-error-code
                   exit paragraph
               end-if
           end-perform.

       validate-codes.
           if ws-constitution not = "PR" and
              ws-constitution not = "PT" and
              ws-constitution not = "LL" and
              ws-constitution not = "PV"
               move "V109" to ws-error-code
               exit paragraph
           end-if

           if ws-msme-cat not = "MI" and
              ws-msme-cat not = "SM" and
              ws-msme-cat not = "ME"
               move "V109" to ws-error-code
               exit paragraph
           end-if

           if ws-purpose not = "WC" and
              ws-purpose not = "TL" and
              ws-purpose not = "EQ"
               move "V109" to ws-error-code
               exit paragraph
           end-if

           if ws-collateral-flag not = "Y" and
              ws-collateral-flag not = "N"
               move "V109" to ws-error-code
               exit paragraph
           end-if

           if ws-collateral-value > zero and
              ws-collateral-flag = "N"
               move "V109" to ws-error-code
           end-if.

       validate-dates.
           perform varying ws-i from 1 by 1
               until ws-i > 8
               if ws-regn-date(ws-i:1) < "0" or
                  ws-regn-date(ws-i:1) > "9"
                   move "V106" to ws-error-code
                   exit paragraph
               end-if

               if ws-app-date(ws-i:1) < "0" or
                  ws-app-date(ws-i:1) > "9"
                   move "V106" to ws-error-code
                   exit paragraph
               end-if
           end-perform

            compute ws-regn-date-number =
                function numval(ws-regn-date)
            compute ws-app-date-number =
                function numval(ws-app-date)

           if function test-date-yyyymmdd(
                ws-regn-date-number) not = 0
               move "V106" to ws-error-code
               exit paragraph
           end-if

           if function test-date-yyyymmdd(
                ws-app-date-number) not = 0
               move "V106" to ws-error-code
               exit paragraph
           end-if

           if ws-regn-date > ws-app-date
               move "V106" to ws-error-code
           end-if.

       validate-gstin-format.
           move "Y" to ws-valid-format

           perform varying ws-i from 1 by 1
               until ws-i > 15
               move ws-gstin(ws-i:1) to ws-char

               if ws-i <= 2
                   if ws-char < "0" or ws-char > "9"
                       move "N" to ws-valid-format
                   end-if
               else
                   if (ws-char < "0" or ws-char > "9")
                      and (ws-char < "A" or ws-char > "Z")
                       move "N" to ws-valid-format
                   end-if
               end-if
           end-perform

           if ws-valid-format = "N"
               move "V101" to ws-error-code
           end-if.

       validate-gstin-checksum.
           move "15" to ws-gstin-length
           move spaces to ws-gstin-status
           call ws-gstin-module using
               by reference ws-gstin
               by reference ws-gstin-length
               by reference ws-gstin-status
           if ws-gstin-status not = "V"
               move "V102" to ws-error-code
           end-if.

       validate-pan-match.
           move ws-gstin(3:10) to ws-gstin-pan

           if ws-pan not = ws-gstin-pan
               move "V103" to ws-error-code
           end-if.
