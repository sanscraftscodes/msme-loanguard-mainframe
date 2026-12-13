      *================================================================*
      * MSME LOANGUARD - MEMBER 1: UNDERWRITING POLICY ENGINE (Z/OS)   *
      * ENTERPRISE COBOL 6.5 FIXED-FORMAT PORT (COLUMNS 8-72)          *
      * QSAM FB DATASETS WITH STANDARD EXTERNAL DD NAMES               *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UWSCORE.
 
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CONTROL-FILE ASSIGN TO UWCTRL
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS FS-CONTROL.
           SELECT APPLICATION-FILE ASSIGN TO UWAPP
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS FS-APP.
           SELECT GST-FILE ASSIGN TO UWGST
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS FS-GST.
           SELECT BORROWER-FILE ASSIGN TO UWBRW
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS FS-BORROWER.
           SELECT CAP-FILE ASSIGN TO UWCAP
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS FS-CAP.
           SELECT RELATIONSHIP-FILE ASSIGN TO UWREL
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-RELATIONSHIP.
           SELECT SMA-FILE ASSIGN TO UWSMA
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS FS-SMA.
           SELECT DECISION-FILE ASSIGN TO UWDEC
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS FS-DECISION.
           SELECT DIAGNOSTIC-FILE ASSIGN TO UWERR
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS FS-DIAGNOSTIC.
           SELECT SCORE-AUDIT-FILE ASSIGN TO UWAUD
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS FS-SCORE-AUDIT.
 
       DATA DIVISION.
       FILE SECTION.
       FD  CONTROL-FILE.
       01  CONTROL-RECORD            PIC X(32).
       FD  APPLICATION-FILE.
       01  APPLICATION-RECORD        PIC X(500).
       FD  GST-FILE.
       01  GST-RECORD                PIC X(300).
       FD  BORROWER-FILE.
       01  BORROWER-RECORD           PIC X(100).
       FD  CAP-FILE.
       01  CAP-RECORD                PIC X(100).
       FD  RELATIONSHIP-FILE.
       01  RELATIONSHIP-RECORD       PIC X(100).
       FD  SMA-FILE.
       01  SMA-RECORD                PIC X(100).
       FD  DECISION-FILE.
       01  DECISION-RECORD           PIC X(500).
       FD  DIAGNOSTIC-FILE.
       01  DIAGNOSTIC-RECORD         PIC X(300).
       FD  SCORE-AUDIT-FILE.
       01  SCORE-AUDIT-RECORD        PIC X(300).
 
       WORKING-STORAGE SECTION.
       01  fs-control pic xx.
       01  fs-app pic xx.
       01  fs-gst pic xx.
       01  fs-borrower pic xx.
       01  fs-cap pic xx.
       01  fs-relationship pic xx.
       01  fs-sma pic xx.
       01  fs-decision pic xx.
       01  fs-diagnostic pic xx.
       01  fs-score-audit pic xx.
       01  eof-flag pic x value "N".
       01  eof-control pic x value "N".
       01  run-rc pic 99 value 0.
       01  row-rc pic 99 value 0.
       01  fatal-flag pic x value "N".
       01  gst-schema-error pic x value "N".
       01  control-error pic x value "N".
       01  output-error pic x value "N".
       01  business-date pic x(8).
       01  business-date-num pic 9(8).
       01  parsed-year pic 9(4).
       01  parsed-month pic 99.
 
       01  app-count pic 9(4) comp-5 value 0.
       01  app-table.
           05 app-entry occurs 1000 times.
           10 app-id pic x(10).
           10 app-borrower-id pic x(10).
           10 app-gstin pic x(15).
           10 app-reg-date pic x(8).
           10 app-request-text pic x(20).
           10 app-request pic s9(13)v99 comp-3.
           10 app-error pic x(16).
           10 app-duplicate pic x value "N".
 
       01  borrower-count pic 9(4) comp-5 value 0.
       01  borrower-table.
           05 borrower-entry occurs 1000 times.
           10 borrower-key pic x(10).
           10 borrower-gstin pic x(15).
           10 borrower-status pic x.
           10 borrower-reg-date pic x(8).
 
       01  cap-count pic 9(4) comp-5 value 0.
       01  cap-table.
           05 cap-entry occurs 1000 times.
           10 cap-app-key pic x(10).
           10 cap-amount pic s9(13)v99 comp-3.
 
       01  gst-count pic 9(4) comp-5 value 0.
       01  gst-table.
           05 gst-entry occurs 7000 times.
           10 gst-key pic x(15).
           10 gst-period pic x(6).
           10 gst-turnover pic s9(13)v99 comp-3.
           10 gst-taxable pic s9(13)v99 comp-3.
           10 gst-file-date pic x(8).
           10 gst-due-date pic x(8).
           10 gst-itc pic s9(13)v99 comp-3.
           10 gst-output-tax pic s9(13)v99 comp-3.
           10 gst-concentration pic s9(5)v99 comp-3.
           10 gst-status pic x.
 
       01  relationship-count pic 9(4) comp-5 value 0.
       01  relationship-table.
           05 relationship-entry occurs 1000 times.
           10 relationship-key pic x(10).
           10 relationship-complete pic x.
           10 relationship-due pic 99.
           10 relationship-ontime pic 99.
 
       01  sma-count pic 9(4) comp-5 value 0.
       01  sma-table.
           05 sma-entry occurs 1000 times.
           10 sma-key pic x(10).
           10 sma-complete pic x.
           10 sma-event-count pic 99.
 
       01  app-lines.
           05 app-field-1 pic x(100).
           05 app-field-2 pic x(100).
           05 app-field-3 pic x(100).
           05 app-field-4 pic x(100).
           05 app-field-5 pic x(100).
           05 app-field-6 pic x(100).
           05 app-field-7 pic x(100).
           05 app-field-8 pic x(100).
           05 app-field-9 pic x(100).
           05 app-field-10 pic x(100).
           05 app-field-11 pic x(100).
           05 app-field-12 pic x(100).
           05 app-field-13 pic x(100).
           05 app-field-14 pic x(100).
           05 app-field-15 pic x(100).
       01  gst-fields.
           05 gst-f1 pic x(30).
           05 gst-f2 pic x(10).
           05 gst-f3 pic x(30).
           05 gst-f4 pic x(30).
           05 gst-f5 pic x(10).
           05 gst-f6 pic x(10).
           05 gst-f7 pic x(30).
           05 gst-f8 pic x(30).
           05 gst-f9 pic x(20).
           05 gst-f10 pic x.
       01  borrower-fields.
           05 borrower-f1 pic x(20).
           05 borrower-f2 pic x(20).
           05 borrower-f3 pic x(10).
           05 borrower-f4 pic x(20).
       01  cap-fields.
           05 cap-f1 pic x(20).
           05 cap-f2 pic x(30).
       01  relationship-fields.
           05 relationship-f1 pic x(20).
           05 relationship-f2 pic x(5).
           05 relationship-f3 pic x(5).
           05 relationship-f4 pic x(5).
       01  sma-fields.
           05 sma-f1 pic x(20).
           05 sma-f2 pic x(5).
           05 sma-f3 pic x(5).
 
       01  pipe-count pic 9(4) comp-5.
       01  scan-index pic 9(4) comp-5.
       01  app-token-start pic 9(4) comp-5.
       01  app-token-end pic 9(4) comp-5.
       01  app-token-length pic 9(4) comp-5.
       01  app-token-char-index pic 9(4) comp-5.
       01  app-token-valid pic x.
       01  gst-status-token-valid pic x.
       01  gst-status-token-start pic 9(4) comp-5.
       01  gst-status-token-length pic 9(4) comp-5.
       01  gst-date-token-error pic x.
       01  gst-file-token-start pic 9(4) comp-5.
       01  gst-file-token-length pic 9(4) comp-5.
       01  gst-due-token-start pic 9(4) comp-5.
       01  gst-due-token-length pic 9(4) comp-5.
       01  gst-record-end pic 9(4) comp-5.
       01  app-request-minor-units pic 9(11).
       01  uw-char pic x.
       01  borrower-sep-1 pic 9(4) comp-5.
       01  borrower-sep-2 pic 9(4) comp-5.
       01  borrower-sep-3 pic 9(4) comp-5.
       01  borrower-record-length pic 9(4) comp-5.
       01  borrower-status-length pic 9(4) comp-5.
       01  borrower-date-length pic 9(4) comp-5.
       01  i pic 9(4) comp-5.
       01  j pic 9(4) comp-5.
       01  k pic 9(4) comp-5.
       01  p pic 9(4) comp-5.
       01  ptr pic 9(4) comp-5.
       01  found-index pic 9(4) comp-5.
       01  app-index pic 9(4) comp-5.
       01  gst-index pic 9(4) comp-5.
       01  borrower-index pic 9(4) comp-5.
       01  cap-index pic 9(4) comp-5.
       01  relationship-index pic 9(4) comp-5.
       01  sma-index pic 9(4) comp-5.
       01  temp-number pic s9(13)v99 comp-3.
       01  period-number pic 9(6).
       01  period-year pic 9(4).
       01  period-month pic 99.
       01  period-array.
           05 target-period occurs 12 times pic x(6).
       01  gst-slot-array.
           05 gst-slot occurs 12 times pic 9(4) comp-5.
       01  period-found-array.
           05 period-found occurs 12 times pic x.
       01  filing-status-array.
           05 filing-status occurs 12 times pic x.
 
       01  filed-count pic 99 comp-5.
       01  timely-count pic 99 comp-5.
       01  late-six-count pic 99 comp-5.
       01  missing-metric-flag pic x.
       01  turnover-total pic s9(15)v99 comp-3.
       01  itc-total pic s9(15)v99 comp-3.
       01  output-tax-total pic s9(15)v99 comp-3.
       01  recent-turnover pic s9(15)v99 comp-3.
       01  prior-turnover pic s9(15)v99 comp-3.
       01  recent-concentration pic s9(5)v99 comp-3.
       01  momentum-pct pic s9(8)v9(6) comp-3.
       01  cover-ratio pic s9(8)v9(8) comp-3.
       01  itc-ratio pic s9(8)v9(8) comp-3.
       01  cv-value pic s9(8)v9(6) comp-3.
       01  cv-sum pic s9(15)v99 comp-3.
       01  CV-SQUARES                COMP-2.
       01  CV-MEAN                   COMP-2.
       01  CV-VARIANCE               COMP-2.
       01  CV-SD                     COMP-2.
       01  CV-N                      PIC 99 COMP-5.
       01  CV-TEMP                   PIC S9(15)V99 COMP-3.
       01  WS-SLOT-IDX               PIC 99 COMP-5.
       01  score-total pic 999 comp-5.
       01  points pic 99 comp-5.
       01  eligible-limit pic s9(13)v99 comp-3.
       01  raw-limit pic s9(13)v99 comp-3.
       01  rate-value pic 99v99.
       01  score-text pic Z(2)9.
       01  limit-display pic Z(11)9.99.
       01  rate-display pic Z9.99.
       01  score-out pic x(3).
       01  band-out pic x.
       01  decision-out pic x(12).
       01  limit-out pic x(20).
       01  rate-out pic x(10).
       01  reason-out pic x(20).
       01  reason-count pic 99 comp-5.
       01  diag-source pic x(20).
       01  diag-key pic x(30).
       01  diag-code pic x(30).
       01  audit-code pic x(24).
       01  audit-name pic x(32).
       01  audit-max pic 99 comp-5.
       01  audit-max-text pic Z9.
       01  audit-points-text pic Z9.
       01  audit-rule pic x(100).
       01  id-char pic x.
       01  char-count pic 9(4) comp-5.
       01  reg-year pic 9(4).
       01  reg-month pic 99.
       01  reg-day pic 99.
       01  biz-year pic 9(4).
       01  biz-month pic 99.
       01  biz-day pic 99.
       01  vintage-months pic s999 comp-5.
       01  anniversary-day pic 99.
       01  days-in-target pic 99.
       01  target-year pic 9(4).
       01  target-month pic 99.
       01  anniversary-date pic x(8).
 
       PROCEDURE DIVISION.
       main.
           perform open-inputs
           if run-rc = 8
           move 8 to return-code
           goback
           end-if
 
           open output decision-file diagnostic-file score-audit-file
           if fs-decision not = "00" or fs-diagnostic not = "00" or
           fs-score-audit not = "00"
           display "ERROR: cannot open UWSCORE outputs."
           move 8 to return-code
           goback
           end-if
 
           perform load-control
           perform load-borrowers
           perform load-caps
           perform load-relationships
           perform load-sma
           perform load-gst
           perform load-applications
           perform check-duplicate-keys
 
           close control-file application-file gst-file borrower-file
           cap-file relationship-file sma-file
 
           if control-error = "Y"
           close decision-file diagnostic-file score-audit-file
           move 8 to return-code
           goback
           end-if
 
           if gst-schema-error = "Y"
           close decision-file diagnostic-file score-audit-file
           move 4 to return-code
           goback
           end-if
 
           if fatal-flag = "Y"
           move "*" to diag-source diag-key
           move "DUPLICATE_KEY" to diag-code
           perform write-diagnostic
           close decision-file diagnostic-file score-audit-file
           move 12 to return-code
           goback
           end-if
 
           perform varying app-index from 1 by 1
           until app-index > app-count or output-error = "Y"
           perform process-application
           end-perform
 
           close decision-file diagnostic-file score-audit-file
           if fs-decision not = "00" or fs-diagnostic not = "00" or
           fs-score-audit not = "00" or
           output-error = "Y"
           move 8 to return-code
           else
           move run-rc to return-code
           end-if
           goback.
 
       open-inputs.
           open input control-file application-file gst-file
               borrower-file
           cap-file relationship-file sma-file
           if fs-control not = "00" or fs-app not = "00" or
           fs-gst not = "00" or fs-borrower not = "00" or
           fs-cap not = "00" or fs-relationship not = "00" or
           fs-sma not = "00"
           display "ERROR: required UWSCORE input file unavailable."
           display "FILE STATUS control/app/gst/borrower/cap/rel/sma: "
           fs-control fs-app fs-gst fs-borrower fs-cap
           fs-relationship fs-sma
           move 8 to run-rc
           end-if.
 
       load-control.
           read control-file
           at end move "Y" to eof-control
           end-read
           if eof-control = "Y"
           move "CONTROL" to diag-source
           move "*" to diag-key
           move "MISSING_BUSINESS_DATE" to diag-code
           perform add-row-error
           move "Y" to control-error
           exit paragraph
           end-if
           if function length(function trim(control-record)) not = 8
           move "CONTROL" to diag-source
           move "*" to diag-key
           move "INVALID_BUSINESS_DATE" to diag-code
           perform add-row-error
           move "Y" to control-error
           exit paragraph
           end-if
           move function trim(control-record) to business-date
           if function test-date-yyyymmdd(function
               integer(function numval(business-date))) not = 0
           move "CONTROL" to diag-source
           move "*" to diag-key
           move "INVALID_BUSINESS_DATE" to diag-code
           perform add-row-error
           move "Y" to control-error
           exit paragraph
           end-if
           compute business-date-num = function numval(business-date).
 
       load-borrowers.
           move "N" to eof-flag
           perform until eof-flag = "Y"
           read borrower-file
           at end move "Y" to eof-flag
           not at end perform parse-borrower
           end-read
           end-perform.
 
       parse-borrower.
           move 0 to pipe-count
           inspect borrower-record tallying pipe-count for all "|"
           if pipe-count not = 3
           move "BORROWER" to diag-source
           move "*" to diag-key
           move "MALFORMED_ROW" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           move 0 to borrower-sep-1 borrower-sep-2 borrower-sep-3
           move 0 to pipe-count
           compute borrower-record-length =
           function length(function trim(borrower-record trailing))
           perform varying scan-index from 1 by 1
           until scan-index > borrower-record-length
           if borrower-record(scan-index:1) = "|"
           add 1 to pipe-count
           evaluate pipe-count
           when 1 move scan-index to borrower-sep-1
           when 2 move scan-index to borrower-sep-2
           when 3 move scan-index to borrower-sep-3
           end-evaluate
           end-if
           end-perform
           compute borrower-status-length =
           borrower-sep-3 - borrower-sep-2 - 1
           compute borrower-date-length =
           borrower-record-length - borrower-sep-3
           move spaces to borrower-fields
           unstring borrower-record delimited by "|"
           into borrower-f1 borrower-f2 borrower-f3 borrower-f4
           end-unstring
           if borrower-status-length not = 1 or
           borrower-date-length not = 8 or
           (borrower-f3(1:1) not = "A" and "C" and "S") or
           borrower-f4(1:8) = spaces or
           function test-numval(borrower-f4(1:8)) not = 0 or
           function test-date-yyyymmdd(function integer(
               function numval(borrower-f4(1:8)))) not = 0
           move "BORROWER" to diag-source
           move function trim(borrower-f1) to diag-key
           move "INVALID_BORROWER_FIELDS" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           if borrower-count >= 1000
           move "Y" to fatal-flag
           exit paragraph
           end-if
           add 1 to borrower-count
           move borrower-f1 to borrower-key(borrower-count)
           move borrower-f2 to borrower-gstin(borrower-count)
           move borrower-f3(1:1) to borrower-status(borrower-count)
           move borrower-f4(1:8) to borrower-reg-date(borrower-count).
 
       load-caps.
           move "N" to eof-flag
           perform until eof-flag = "Y"
           read cap-file
           at end move "Y" to eof-flag
           not at end perform parse-cap
           end-read
           end-perform.
 
       parse-cap.
           move 0 to pipe-count
           inspect cap-record tallying pipe-count for all "|"
           if pipe-count not = 1
           move "CAP" to diag-source
           move "*" to diag-key
           move "MALFORMED_ROW" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           move spaces to cap-fields
           unstring cap-record delimited by "|"
           into cap-f1 cap-f2
           end-unstring
           if function test-numval(function trim(cap-f2)) not = 0
           move "CAP" to diag-source
           move function trim(cap-f1) to diag-key
           move "INVALID_AMOUNT" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           compute temp-number = function numval(cap-f2)
           if temp-number <= zero or cap-count >= 1000
           move "CAP" to diag-source
           move function trim(cap-f1) to diag-key
           move "INVALID_AMOUNT" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           add 1 to cap-count
           move cap-f1 to cap-app-key(cap-count)
           move temp-number to cap-amount(cap-count).
 
       load-relationships.
           move "N" to eof-flag
           perform until eof-flag = "Y"
           read relationship-file
           at end move "Y" to eof-flag
           not at end perform parse-relationship
           end-read
           end-perform.
 
       parse-relationship.
           move 0 to pipe-count
           inspect relationship-record tallying pipe-count for all "|"
           if pipe-count not = 3
           move "RELATIONSHIP" to diag-source
           move "*" to diag-key
           move "MALFORMED_ROW" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           move spaces to relationship-fields
           unstring relationship-record delimited by "|"
           into relationship-f1 relationship-f2
           relationship-f3 relationship-f4
           end-unstring
           if (relationship-f2 not = "Y" and relationship-f2 not = "N")
               or
           function test-numval(function trim(relationship-f3)) not = 0
               or
           function test-numval(function trim(relationship-f4)) not = 0
           move "RELATIONSHIP" to diag-source
           move function trim(relationship-f1) to diag-key
           move "INVALID_HISTORY" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           compute temp-number = function numval(relationship-f3)
           if temp-number < 0 or temp-number > 12 or
           temp-number not = function integer(temp-number)
           move "RELATIONSHIP" to diag-source
           move function trim(relationship-f1) to diag-key
           move "INVALID_HISTORY" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           compute temp-number = function numval(relationship-f4)
           if temp-number < 0 or temp-number > 12 or
           temp-number not = function integer(temp-number) or
           temp-number > function numval(relationship-f3)
           move "RELATIONSHIP" to diag-source
           move function trim(relationship-f1) to diag-key
           move "INVALID_HISTORY" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           if relationship-count >= 1000
           move "Y" to fatal-flag
           exit paragraph
           end-if
           add 1 to relationship-count
           move relationship-f1 to relationship-key(relationship-count)
           move relationship-f2(1:1) to
           relationship-complete(relationship-count)
           compute relationship-due(relationship-count) =
           function numval(relationship-f3)
           compute relationship-ontime(relationship-count) =
           function numval(relationship-f4).
 
       load-sma.
           move "N" to eof-flag
           perform until eof-flag = "Y"
           read sma-file
           at end move "Y" to eof-flag
           not at end perform parse-sma
           end-read
           end-perform.
 
       parse-sma.
           move 0 to pipe-count
           inspect sma-record tallying pipe-count for all "|"
           if pipe-count not = 2
           move "SMA" to diag-source
           move "*" to diag-key
           move "MALFORMED_ROW" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           move spaces to sma-fields
           unstring sma-record delimited by "|"
           into sma-f1 sma-f2 sma-f3
           end-unstring
           if (sma-f2 not = "Y" and sma-f2 not = "N") or
           function test-numval(function trim(sma-f3)) not = 0
           move "SMA" to diag-source
           move function trim(sma-f1) to diag-key
           move "INVALID_HISTORY" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           compute temp-number = function numval(sma-f3)
           if temp-number < zero or temp-number > 99 or
           temp-number not = function integer(temp-number)
           move "SMA" to diag-source
           move function trim(sma-f1) to diag-key
           move "INVALID_HISTORY" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           if sma-count >= 1000
           move "Y" to fatal-flag
           exit paragraph
           end-if
           add 1 to sma-count
           move sma-f1 to sma-key(sma-count)
           move sma-f2(1:1) to sma-complete(sma-count)
           compute sma-event-count(sma-count) = function numval(sma-f3).
 
       load-gst.
           move "N" to eof-flag
           perform until eof-flag = "Y"
           read gst-file
           at end move "Y" to eof-flag
           not at end perform parse-gst
           end-read
           end-perform.
 
       parse-gst.
           move 0 to pipe-count
           inspect gst-record tallying pipe-count for all "|"
           if pipe-count = 8
           move "Y" to gst-schema-error
           move "GST" to diag-source
           move "*" to diag-key
           move "LEGACY_GST_SCHEMA" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           if pipe-count not = 9
           move "Y" to gst-schema-error
           move "GST" to diag-source
           move "*" to diag-key
           move "MALFORMED_ROW" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           perform validate-gst-status-token
           move spaces to gst-fields
           unstring gst-record delimited by "|"
           into gst-f1 gst-f2 gst-f3 gst-f4 gst-f5 gst-f6
           gst-f7 gst-f8 gst-f9 gst-f10
           end-unstring
           if gst-status-token-valid not = "Y"
           move "Y" to gst-schema-error
           move "GST" to diag-source
           move function trim(gst-f1) to diag-key
           move "INVALID_FILING_STATUS" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           perform validate-gst-date-tokens
           if gst-date-token-error = "Y"
           move "Y" to gst-schema-error
           move "GST" to diag-source
           move function trim(gst-f1) to diag-key
           move "INVALID_DATE" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           if function test-numval(function trim(gst-f2)) not = 0 or
           function test-numval(function trim(gst-f3)) not = 0 or
           function test-numval(function trim(gst-f4)) not = 0 or
           function test-numval(function trim(gst-f7)) not = 0 or
           function test-numval(function trim(gst-f8)) not = 0 or
           function test-numval(function trim(gst-f9)) not = 0
           move "GST" to diag-source
           move function trim(gst-f1) to diag-key
           move "INVALID_NUMBER" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           if function length(function trim(gst-f2)) not = 6 or
           function numval(gst-f2(5:2)) < 1 or
           function numval(gst-f2(5:2)) > 12 or
           function numval(gst-f2(1:4)) < 1
           move "GST" to diag-source
           move function trim(gst-f1) to diag-key
           move "INVALID_PERIOD" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           if gst-count >= 7000
           move "Y" to fatal-flag
           exit paragraph
           end-if
           add 1 to gst-count
           move gst-f1 to gst-key(gst-count)
           move gst-f2 to gst-period(gst-count)
           compute gst-turnover(gst-count) = function numval(gst-f3)
           compute gst-taxable(gst-count) = function numval(gst-f4)
           move gst-f5 to gst-file-date(gst-count)
           move gst-f6 to gst-due-date(gst-count)
           compute gst-itc(gst-count) = function numval(gst-f7)
           compute gst-output-tax(gst-count) = function numval(gst-f8)
           compute gst-concentration(gst-count) = function
               numval(gst-f9)
           if gst-turnover(gst-count) < zero or
           gst-taxable(gst-count) < zero or
           gst-itc(gst-count) < zero or
           gst-output-tax(gst-count) < zero or
           gst-concentration(gst-count) < zero or
           gst-concentration(gst-count) > 100
           move "GST" to diag-source
           move function trim(gst-f1) to diag-key
           move "INVALID_VALUE" to diag-code
           perform add-row-error
           subtract 1 from gst-count
           exit paragraph
           end-if
           if gst-file-date(gst-count) = spaces
      * PROJECT ASSUMPTION: blank file date is a legitimate not-filed
      * row.
           move "N" to gst-status(gst-count)
           if gst-due-date(gst-count) not = spaces
           if function test-date-yyyymmdd(function integer(
               function numval(gst-due-date(gst-count)))) not = 0 or
           gst-due-date(gst-count)(1:6) <= gst-period(gst-count)
           move "Y" to gst-schema-error
           move "GST" to diag-source
           move function trim(gst-f1) to diag-key
           move "INVALID_DATE" to diag-code
           perform add-row-error
           subtract 1 from gst-count
           exit paragraph
           end-if
           end-if
           else
           if function length(function trim(gst-f5)) not = 8 or
           function length(function trim(gst-f6)) not = 8 or
           function test-date-yyyymmdd(function integer(
               function numval(gst-file-date(gst-count)))) not = 0 or
           function test-date-yyyymmdd(function integer(
               function numval(gst-due-date(gst-count)))) not = 0 or
           gst-file-date(gst-count)(1:6) <= gst-period(gst-count) or
           gst-due-date(gst-count)(1:6) <= gst-period(gst-count)
           move "Y" to gst-schema-error
           move "GST" to diag-source
           move function trim(gst-f1) to diag-key
           move "INVALID_DATE" to diag-code
           perform add-row-error
           subtract 1 from gst-count
           exit paragraph
           end-if
           if gst-file-date(gst-count) <= gst-due-date(gst-count)
           move "F" to gst-status(gst-count)
           else
           move "L" to gst-status(gst-count)
           end-if
           end-if
           if gst-status(gst-count) not = gst-f10(1:1)
           move "Y" to gst-schema-error
           move "GST" to diag-source
           move function trim(gst-f1) to diag-key
           move "FILING_STATUS_DATE_MISMATCH" to diag-code
           perform add-row-error
           subtract 1 from gst-count
           exit paragraph
           end-if
           move gst-f10(1:1) to gst-status(gst-count).
 
       validate-gst-date-tokens.
           move "N" to gst-date-token-error
           move 0 to gst-file-token-start gst-file-token-length
           gst-due-token-start gst-due-token-length pipe-count
           perform varying scan-index from 1 by 1
           until scan-index > 300 or pipe-count >= 6
           if gst-record(scan-index:1) = "|"
           add 1 to pipe-count
           evaluate pipe-count
           when 4
           compute gst-file-token-start = scan-index + 1
           when 5
           compute gst-file-token-length =
           scan-index - gst-file-token-start
           compute gst-due-token-start = scan-index + 1
           when 6
           compute gst-due-token-length =
           scan-index - gst-due-token-start
           end-evaluate
           end-if
           end-perform
           if gst-file-token-length not = 0 and
           gst-file-token-length not = 8
           move "Y" to gst-date-token-error
           end-if
           if gst-due-token-length not = 0 and
           gst-due-token-length not = 8
           move "Y" to gst-date-token-error
           end-if
           if gst-file-token-length > 0
           if gst-due-token-length = 0
           move "Y" to gst-date-token-error
           end-if
           perform varying scan-index from 0 by 1
           until scan-index >= gst-file-token-length
           if gst-record(gst-file-token-start + scan-index:1)
           is not numeric
           move "Y" to gst-date-token-error
           end-if
           end-perform
           end-if
           if gst-due-token-length > 0
           perform varying scan-index from 0 by 1
           until scan-index >= gst-due-token-length
           if gst-record(gst-due-token-start + scan-index:1)
           is not numeric
           move "Y" to gst-date-token-error
           end-if
           end-perform
           end-if.
 
       validate-gst-status-token.
           move "N" to gst-status-token-valid
           move 0 to gst-status-token-start gst-status-token-length
           move 300 to gst-record-end
           perform until gst-record-end = 0
           if gst-record(gst-record-end:1) not = space
           exit perform
           end-if
           subtract 1 from gst-record-end
           end-perform
           move 0 to pipe-count
           perform varying scan-index from 1 by 1
           until scan-index > gst-record-end
           if gst-record(scan-index:1) = "|"
           add 1 to pipe-count
           if pipe-count = 9
           compute gst-status-token-start = scan-index + 1
           exit perform
           end-if
           end-if
           end-perform
           if gst-status-token-start > 0 and
           gst-record-end >= gst-status-token-start
           compute gst-status-token-length =
           gst-record-end - gst-status-token-start + 1
           if gst-status-token-length = 1
           if gst-record(gst-status-token-start:1) = "F" or
           gst-record(gst-status-token-start:1) = "L" or
           gst-record(gst-status-token-start:1) = "N"
           move "Y" to gst-status-token-valid
           end-if
           end-if
           end-if.
 
       load-applications.
           move "N" to eof-flag
           perform until eof-flag = "Y"
           read application-file
           at end move "Y" to eof-flag
           not at end perform parse-application
           end-read
           end-perform.
 
       parse-application.
           move 0 to pipe-count
           inspect application-record tallying pipe-count for all "|"
           if pipe-count not = 14
           move "APP" to diag-source
           move "*" to diag-key
           move "MALFORMED_APP" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           perform validate-app-request-token
           move spaces to app-lines
           unstring application-record delimited by "|"
           into app-field-1 app-field-2 app-field-3 app-field-4
           app-field-5 app-field-6 app-field-7 app-field-8
           app-field-9 app-field-10 app-field-11 app-field-12
           app-field-13 app-field-14 app-field-15
           end-unstring
           if app-count >= 1000
           move "APP" to diag-source
           move "*" to diag-key
           move "TOO_MANY_ROWS" to diag-code
           perform add-row-error
           exit paragraph
           end-if
           add 1 to app-count
           move spaces to app-error(app-count)
           move 0 to app-request(app-count)
           move app-field-1 to app-id(app-count)
           move app-field-2 to app-borrower-id(app-count)
           move app-field-3 to app-gstin(app-count)
           move app-field-9 to app-reg-date(app-count)
           move app-field-10 to app-request-text(app-count)
           if app-token-valid not = "Y"
           move "MALFORMED_APP" to app-error(app-count)
           else
           move app-field-10(1:11) to app-request-minor-units
           compute app-request(app-count) =
           app-request-minor-units / 100
           if app-request(app-count) <= zero
           move "MALFORMED_APP" to app-error(app-count)
           end-if
           end-if
           if app-id(app-count)(1:3) not = "APP" or
           app-borrower-id(app-count)(1:3) not = "BRW" or
           app-gstin(app-count) = spaces
           move "MALFORMED_APP" to app-error(app-count)
           end-if
           perform varying scan-index from 4 by 1 until scan-index > 10
           move app-id(app-count)(scan-index:1) to id-char
           if id-char < "0" or id-char > "9"
           move "MALFORMED_APP" to app-error(app-count)
           end-if
           move app-borrower-id(app-count)(scan-index:1) to id-char
           if id-char < "0" or id-char > "9"
           move "MALFORMED_APP" to app-error(app-count)
           end-if
           end-perform.
 
       validate-app-request-token.
           move "Y" to app-token-valid
           move 0 to app-token-start app-token-end pipe-count
           perform varying scan-index from 1 by 1 until scan-index > 500
           if application-record(scan-index:1) = "|"
           add 1 to pipe-count
           evaluate pipe-count
           when 9
           compute app-token-start = scan-index + 1
           when 10
           compute app-token-end = scan-index - 1
           exit perform
           end-evaluate
           end-if
           end-perform
 
           if app-token-start = 0 or app-token-end < app-token-start
           move "N" to app-token-valid
           else
           compute app-token-length = app-token-end - app-token-start +
               1
           if app-token-length not = 11
           move "N" to app-token-valid
           else
           perform varying app-token-char-index from app-token-start by
               1
           until app-token-char-index > app-token-end
           move application-record(app-token-char-index:1) to uw-char
           if uw-char is not numeric
           move "N" to app-token-valid
           end-if
           end-perform
           end-if
           end-if.
 
       check-duplicate-keys.
           perform varying i from 1 by 1 until i > app-count
           perform varying j from i by 1 until j > app-count
           if j > i and app-id(i) = app-id(j)
           move "Y" to app-duplicate(i) app-duplicate(j)
           move "Y" to fatal-flag
           end-if
           end-perform
           end-perform
           perform varying i from 1 by 1 until i > gst-count
           perform varying j from i by 1 until j > gst-count
           if j > i and gst-key(i) = gst-key(j) and
           gst-period(i) = gst-period(j)
           move "Y" to fatal-flag
           end-if
           end-perform
           end-perform
           perform varying i from 1 by 1 until i > borrower-count
           perform varying j from i by 1 until j > borrower-count
           if j > i and borrower-key(i) = borrower-key(j)
           move "Y" to fatal-flag
           end-if
           end-perform
           end-perform
           perform varying i from 1 by 1 until i > cap-count
           perform varying j from i by 1 until j > cap-count
           if j > i and cap-app-key(i) = cap-app-key(j)
           move "Y" to fatal-flag
           end-if
           end-perform
           end-perform
           perform varying i from 1 by 1 until i > relationship-count
           perform varying j from i by 1 until j > relationship-count
           if j > i and relationship-key(i) = relationship-key(j)
           move "Y" to fatal-flag
           end-if
           end-perform
           end-perform
           perform varying i from 1 by 1 until i > sma-count
           perform varying j from i by 1 until j > sma-count
           if j > i and sma-key(i) = sma-key(j)
           move "Y" to fatal-flag
           end-if
           end-perform
           end-perform.
 
       process-application.
           move app-id(app-index) to diag-key
           if app-error(app-index) not = spaces
           move "APP" to diag-source
           move "MALFORMED_APP" to diag-code
           perform write-diagnostic
           move 4 to run-rc
           exit paragraph
           end-if
           move 0 to borrower-index cap-index relationship-index
               sma-index
           perform varying i from 1 by 1 until i > borrower-count
           if borrower-key(i) = app-borrower-id(app-index)
           move i to borrower-index
           end-if
           end-perform
           perform varying i from 1 by 1 until i > cap-count
           if cap-app-key(i) = app-id(app-index)
           move i to cap-index
           end-if
           end-perform
           perform varying i from 1 by 1 until i > relationship-count
           if relationship-key(i) = app-borrower-id(app-index)
           move i to relationship-index
           end-if
           end-perform
           perform varying i from 1 by 1 until i > sma-count
           if sma-key(i) = app-borrower-id(app-index)
           move i to sma-index
           end-if
           end-perform
           if borrower-index = 0
           move "BORROWER" to diag-source
           move "MISSING_BORROWER" to diag-code
           perform reject-application
           exit paragraph
           end-if
           if borrower-status(borrower-index) not = "A" and "C" and "S"
           move "BORROWER" to diag-source
           move "INVALID_STATUS" to diag-code
           perform reject-application
           exit paragraph
           end-if
           if borrower-gstin(borrower-index) not = app-gstin(app-index)
           move "BORROWER" to diag-source
           move "GSTIN_MISMATCH" to diag-code
           perform reject-application
           exit paragraph
           end-if
           if borrower-status(borrower-index) = "C" or "S"
           move spaces to reason-out
           move "U201" to reason-out(1:4)
           move "UW_DECLINED" to decision-out
           move spaces to score-out band-out limit-out rate-out
           perform write-decision
           exit paragraph
           end-if
           if function test-date-yyyymmdd(function integer(
               function numval(borrower-reg-date(borrower-index))))
               not = 0
               or
           borrower-reg-date(borrower-index) not =
           app-reg-date(app-index) or
           borrower-reg-date(borrower-index) > business-date
           move "BORROWER" to diag-source
           move "INVALID_REG_DATE" to diag-code
           perform reject-application
           exit paragraph
           end-if
           perform calculate-vintage
           if vintage-months < 6
           move spaces to reason-out
           move "U202" to reason-out(1:4)
           move "UW_DECLINED" to decision-out
           move spaces to score-out band-out limit-out rate-out
           perform write-decision
           exit paragraph
           end-if
 
           perform build-target-periods
           perform collect-gst-history
           if filed-count < 6
           move spaces to reason-out
           move "U203" to reason-out(1:4)
           move "UW_REFER" to decision-out
           move spaces to score-out band-out limit-out rate-out
           perform write-decision
           exit paragraph
           end-if
           if missing-metric-flag = "Y"
           move "GST" to diag-source
           move "MISSING_GST_METRIC" to diag-code
           perform reject-application
           exit paragraph
           end-if
           if cap-index = 0
           move "CAP" to diag-source
           move "MISSING_CAP" to diag-code
           perform reject-application
           exit paragraph
           end-if
           if relationship-index = 0 or sma-index = 0
           move "HISTORY" to diag-source
           move "INCOMPLETE_HISTORY" to diag-code
           perform reject-application
           exit paragraph
           end-if
           if relationship-index > relationship-count or
           sma-index > sma-count
           move "HISTORY" to diag-source
           move "INVALID_HISTORY_INDEX" to diag-code
           perform reject-application
           exit paragraph
           end-if
           if relationship-complete(relationship-index) not = "Y" or
           sma-complete(sma-index) not = "Y"
           move "HISTORY" to diag-source
           move "INCOMPLETE_HISTORY" to diag-code
           perform reject-application
           exit paragraph
           end-if
           if relationship-due(relationship-index) > 12 or
           relationship-ontime(relationship-index) >
           relationship-due(relationship-index)
           move "HISTORY" to diag-source
           move "INVALID_HISTORY" to diag-code
           perform reject-application
           exit paragraph
           end-if
           perform calculate-score
           perform assign-decision
           perform calculate-limit
           perform build-reasons
           perform write-decision.
 
       reject-application.
           perform write-diagnostic
           move 4 to run-rc.
 
       build-target-periods.
      * PROJECT ASSUMPTION: use twelve closed periods before the
      * business month.
           move business-date(1:4) to period-year
           move business-date(5:2) to period-month
           if period-month = 1
           subtract 1 from period-year
           move 12 to period-month
           else
           subtract 1 from period-month
           end-if
           perform 11 times
           if period-month = 1
           subtract 1 from period-year
           move 12 to period-month
           else
           subtract 1 from period-month
           end-if
           end-perform
           perform varying k from 1 by 1 until k > 12
           move period-year to target-period(k)(1:4)
           move period-month to target-period(k)(5:2)
           if period-month = 12
           add 1 to period-year
           move 1 to period-month
           else
           add 1 to period-month
           end-if
           end-perform.
 
       collect-gst-history.
           move 0 to filed-count timely-count late-six-count
           turnover-total itc-total output-tax-total recent-turnover
           prior-turnover recent-concentration
           move "N" to missing-metric-flag
           initialize gst-slot-array period-found-array
               filing-status-array
           perform varying k from 1 by 1 until k > 12
           move 0 to found-index
           perform varying i from 1 by 1 until i > gst-count
           if gst-key(i) = app-gstin(app-index) and
           gst-period(i) = target-period(k)
           move i to found-index
           end-if
           end-perform
           if found-index = 0
           move "N" to filing-status(k)
           move "Y" to missing-metric-flag
           else
           move found-index to gst-slot(k)
           move "Y" to period-found(k)
           move gst-status(found-index) to filing-status(k)
           add gst-turnover(found-index) to turnover-total
           add gst-itc(found-index) to itc-total
           add gst-output-tax(found-index) to output-tax-total
           if gst-status(found-index) = "F" or "L"
           add 1 to filed-count
           end-if
           if gst-status(found-index) = "F"
           add 1 to timely-count
           end-if
           if k >= 7 and gst-status(found-index) = "L"
           add 1 to late-six-count
           end-if
           if k >= 10 and gst-concentration(found-index) >
           recent-concentration
           move gst-concentration(found-index) to
           recent-concentration
           end-if
           if k >= 7 and k <= 9
           add gst-turnover(found-index) to prior-turnover
           end-if
           if k >= 10
           add gst-turnover(found-index) to recent-turnover
           end-if
           end-if
           end-perform.
 
       calculate-vintage.
      * PROJECT ASSUMPTION: calendar-month age; clamp the six-month
      * anniversary
      * to the last day of the target month. The predicate U202 is
      * PDF-specified.
           move borrower-reg-date(borrower-index)(1:4) to reg-year
           move borrower-reg-date(borrower-index)(5:2) to reg-month
           move borrower-reg-date(borrower-index)(7:2) to reg-day
           move business-date(1:4) to biz-year
           move business-date(5:2) to biz-month
           move business-date(7:2) to biz-day
           compute vintage-months =
           ((biz-year - reg-year) * 12) + (biz-month - reg-month)
           move reg-year to target-year
           move reg-month to target-month
           perform 6 times
           if target-month = 12
           add 1 to target-year
           move 1 to target-month
           else
           add 1 to target-month
           end-if
           end-perform
           evaluate target-month
           when 4 when 6 when 9 when 11
           move 30 to days-in-target
           when 2
           move 28 to days-in-target
           if function mod(target-year, 400) = 0 or
           (function mod(target-year, 4) = 0 and
           function mod(target-year, 100) not = 0)
           move 29 to days-in-target
           end-if
           when other
           move 31 to days-in-target
           end-evaluate
           move reg-day to anniversary-day
           if anniversary-day > days-in-target
           move days-in-target to anniversary-day
           end-if
           move target-year to anniversary-date(1:4)
           move target-month to anniversary-date(5:2)
           move anniversary-day to anniversary-date(7:2)
           if business-date < anniversary-date
           subtract 1 from vintage-months
           end-if.
 
       calculate-score.
      * PROJECT ASSUMPTION: component weights/tiers below come from
      * docs/UWSCORE-project-rules.md, not from the PDF scorecard.
           move 0 to score-total points
           compute temp-number = timely-count * 100 / 12
           evaluate true
           when temp-number >= 90 move 25 to points
           when temp-number >= 75 move 20 to points
           when temp-number >= 60 move 15 to points
           when temp-number >= 50 move 10 to points
           when temp-number >= 25 move 5 to points
           when other move 0 to points
           end-evaluate
           add points to score-total
           move "FILING" to audit-code
           move "Filing regularity" to audit-name
           move 25 to audit-max
           evaluate points
           when 25 move "timely>=90%=25" to audit-rule
           when 20 move "timely>=75%=20" to audit-rule
           when 15 move "timely>=60%=15" to audit-rule
           when 10 move "timely>=50%=10" to audit-rule
           when 5 move "timely>=25%=5" to audit-rule
           when other move "timely<25%=0" to audit-rule
           end-evaluate
           perform write-score-audit
 
           if app-request(app-index) > zero
           compute cover-ratio = turnover-total / app-request(app-index)
           else
           move 0 to cover-ratio
           end-if
           evaluate true
           when cover-ratio >= 4 move 20 to points
           when cover-ratio >= 3 move 15 to points
           when cover-ratio >= 2 move 10 to points
           when cover-ratio >= 1 move 5 to points
           when other move 0 to points
           end-evaluate
           add points to score-total
           move "COVER" to audit-code
           move "Turnover cover" to audit-name
           move 20 to audit-max
           evaluate points
           when 20 move "cover>=4.00x=20" to audit-rule
           when 15 move "cover>=3.00x=15" to audit-rule
           when 10 move "cover>=2.00x=10" to audit-rule
           when 5 move "cover>=1.00x=5" to audit-rule
           when other move "cover<1.00x=0" to audit-rule
           end-evaluate
           perform write-score-audit
 
           if prior-turnover = zero
           if recent-turnover = zero
           move 0 to momentum-pct
           else
           move 100 to momentum-pct
           end-if
           else
           compute momentum-pct =
           (recent-turnover - prior-turnover) * 100 /
           prior-turnover
           end-if
           evaluate true
           when momentum-pct >= 10 move 15 to points
           when momentum-pct >= 0 move 12 to points
           when momentum-pct >= -10 move 8 to points
           when momentum-pct >= -25 move 4 to points
           when other move 0 to points
           end-evaluate
           add points to score-total
           move "MOMENTUM" to audit-code
           move "Turnover momentum" to audit-name
           move 15 to audit-max
           evaluate points
           when 15 move "momentum>=+10%=15" to audit-rule
           when 12 move "momentum>=0%=12" to audit-rule
           when 8 move "momentum>=-10%=8" to audit-rule
           when 4 move "momentum>=-25%=4" to audit-rule
           when other move "momentum<-25%=0" to audit-rule
           end-evaluate
           perform write-score-audit
 
           evaluate true
           when recent-concentration <= 25 move 10 to points
           when recent-concentration <= 40 move 8 to points
           when recent-concentration <= 60 move 5 to points
           when recent-concentration <= 80 move 2 to points
           when other move 0 to points
           end-evaluate
           add points to score-total
           move "CONCENTRATION" to audit-code
           move "Customer concentration" to audit-name
           move 10 to audit-max
           evaluate points
           when 10 move "share<=25%=10" to audit-rule
           when 8 move "share<=40%=8" to audit-rule
           when 5 move "share<=60%=5" to audit-rule
           when 2 move "share<=80%=2" to audit-rule
           when other move "share>80%=0" to audit-rule
           end-evaluate
           perform write-score-audit
 
           evaluate true
           when vintage-months >= 36 move 10 to points
           when vintage-months >= 24 move 8 to points
           when vintage-months >= 12 move 5 to points
           when other move 3 to points
           end-evaluate
           add points to score-total
           move "VINTAGE" to audit-code
           move "Registration vintage" to audit-name
           move 10 to audit-max
           evaluate points
           when 10 move "vintage>=36m=10" to audit-rule
           when 8 move "vintage>=24m=8" to audit-rule
           when 5 move "vintage>=12m=5" to audit-rule
           when other move "vintage>=6m=3" to audit-rule
           end-evaluate
           perform write-score-audit
 
           if output-tax-total = zero
           if itc-total = zero
           move 0 to itc-ratio
           else
           move 999 to itc-ratio
           end-if
           else
           compute itc-ratio = itc-total / output-tax-total
           end-if
           evaluate true
           when itc-ratio <= 0.80 move 10 to points
           when itc-ratio <= 1.00 move 8 to points
           when itc-ratio <= 1.20 move 5 to points
           when other move 0 to points
           end-evaluate
           add points to score-total
           move "ITC_PROXY" to audit-code
           move "ITC utilisation proxy" to audit-name
           move 10 to audit-max
           evaluate points
           when 10 move "ratio<=0.80=10" to audit-rule
           when 8 move "ratio<=1.00=8" to audit-rule
           when 5 move "ratio<=1.20=5" to audit-rule
           when other move "ratio>1.20=0" to audit-rule
           end-evaluate
           perform write-score-audit
 
           perform calculate-cv
           evaluate true
           when cv-value <= 10 move 5 to points
           when cv-value <= 25 move 3 to points
           when cv-value <= 50 move 1 to points
           when other move 0 to points
           end-evaluate
           add points to score-total
           move "CONSISTENCY" to audit-code
           move "Consistency CV" to audit-name
           move 5 to audit-max
           evaluate points
           when 5 move "cv<=10%=5" to audit-rule
           when 3 move "cv<=25%=3" to audit-rule
           when 1 move "cv<=50%=1" to audit-rule
           when other move "cv>50% or unavailable=0" to audit-rule
           end-evaluate
           perform write-score-audit
 
           move 0 to points
           if relationship-due(relationship-index) > 0
           compute temp-number =
           relationship-ontime(relationship-index) * 100 /
           relationship-due(relationship-index)
           evaluate true
           when temp-number >= 95 move 5 to points
           when temp-number >= 85 move 3 to points
           when temp-number >= 70 move 1 to points
           when other move 0 to points
           end-evaluate
           end-if
           add points to score-total
           move "RELATIONSHIP" to audit-code
           move "Relationship record" to audit-name
           move 5 to audit-max
           evaluate points
           when 5 move "on_time>=95%=5" to audit-rule
           when 3 move "on_time>=85%=3" to audit-rule
           when 1 move "on_time>=70%=1" to audit-rule
           when other move "on_time<70% or no history=0" to audit-rule
           end-evaluate
           perform write-score-audit.
 
       write-score-audit.
           move spaces to score-audit-record
           move audit-max to audit-max-text
           move points to audit-points-text
           move 1 to ptr
           string
               function trim(app-id(app-index)) delimited by size
               "|" delimited by size
               function trim(audit-code) delimited by size
               "|" delimited by size
               function trim(audit-name) delimited by size
               "|" delimited by size
               function trim(audit-max-text) delimited by size
               "|" delimited by size
               function trim(audit-points-text) delimited by size
               "|" delimited by size
               function trim(audit-rule) delimited by size
               into score-audit-record with pointer ptr
           end-string
           write score-audit-record
           if fs-score-audit not = "00"
           move "Y" to output-error
           end-if.
 
       calculate-cv.
           move 0 to cv-sum cv-squares cv-n cv-mean cv-variance cv-sd
               cv-value
           perform varying k from 12 by -1 until k < 1 or cv-n = 6
           if period-found(k) = "Y" and
           (filing-status(k) = "F" or "L")
           add 1 to cv-n
           move gst-slot(k) to ws-slot-idx
           move gst-taxable(ws-slot-idx) to cv-temp
           add cv-temp to cv-sum
           compute cv-squares = cv-squares + (cv-temp * cv-temp)
           end-if
           end-perform
           if cv-n = 6
           compute cv-mean = cv-sum / 6
           if cv-mean = zero
           move 0 to cv-value
           else
           compute cv-variance = (cv-squares / 6) -
           (cv-mean * cv-mean)
           if cv-variance < zero move zero to cv-variance end-if
           compute cv-sd = function sqrt(cv-variance)
           compute cv-value = cv-sd * 100 / cv-mean
           end-if
           else
           move 999 to cv-value
           end-if.
 
       assign-decision.
      * PDF REQUIREMENT: score bands and labels follow Mainframe_v2.pdf
      * p. 38.
           evaluate true
           when score-total >= 75
           move "A" to band-out
           move "UW_APPROVED" to decision-out
           move 11.00 to rate-value
           when score-total >= 60
           move "B" to band-out
           move "UW_COND" to decision-out
           move 12.50 to rate-value
           when score-total >= 45
           move "C" to band-out
           move "UW_REFER" to decision-out
           move 14.00 to rate-value
           when other
           move "D" to band-out
           move "UW_DECLINED" to decision-out
           move spaces to rate-out
           end-evaluate
           move score-total to score-text
           move function trim(score-text) to score-out
           if band-out not = "D"
           move rate-value to rate-display
           move function trim(rate-display) to rate-out
           end-if.
 
       calculate-limit.
      * PDF REQUIREMENT: min(request, 25% TTM turnover, product cap),
      * floored
      * to Rs 10,000 (p. 38). TTM turnover input basis/window are
      * assumptions.
           compute raw-limit rounded = turnover-total * 0.25
           if raw-limit > app-request(app-index)
           move app-request(app-index) to raw-limit
           end-if
           if raw-limit > cap-amount(cap-index)
           move cap-amount(cap-index) to raw-limit
           end-if
           compute eligible-limit = function integer(raw-limit / 10000)
               * 10000
           if band-out = "D"
           move spaces to limit-out
           else
           move eligible-limit to limit-display
           move function trim(limit-display) to limit-out
           end-if.
 
       build-reasons.
      * PROJECT ASSUMPTIONS: U204-U210 triggers/order follow
      * project-rules.md.
           move spaces to reason-out
           move 0 to reason-count ptr
           if eligible-limit < app-request(app-index)
           move "U210" to diag-code
           perform append-reason
           end-if
           if cover-ratio < 2
           move "U204" to diag-code
           perform append-reason
           end-if
           if momentum-pct < -10
           move "U205" to diag-code
           perform append-reason
           end-if
           if late-six-count >= 2
           move "U206" to diag-code
           perform append-reason
           end-if
           if recent-concentration > 60
           move "U207" to diag-code
           perform append-reason
           end-if
           if itc-ratio > 1.2 or
           (itc-total > zero and output-tax-total = zero)
           move "U208" to diag-code
           perform append-reason
           end-if
           if sma-event-count(sma-index) > 0
           move "U209" to diag-code
           perform append-reason
           end-if.
 
       append-reason.
           if reason-count < 5
           add 1 to reason-count
           compute p = (reason-count - 1) * 4 + 1
           move diag-code(1:4) to reason-out(p:4)
           end-if.
 
       write-decision.
           move spaces to decision-record
           move 1 to ptr
           string
               function trim(app-id(app-index)) delimited by size
               "|" delimited by size
               function trim(score-out) delimited by size
               "|" delimited by size
               function trim(band-out) delimited by size
               "|" delimited by size
               function trim(decision-out) delimited by size
               "|" delimited by size
               function trim(limit-out) delimited by size
               "|" delimited by size
               function trim(rate-out) delimited by size
               "|" delimited by size
               function trim(reason-out trailing) delimited by size
               "|" delimited by size
               into decision-record with pointer ptr
           end-string
           write decision-record
           if fs-decision not = "00"
           move "Y" to output-error
           end-if.
 
       write-diagnostic.
           move spaces to diagnostic-record
           move 1 to ptr
           string
               function trim(diag-source) delimited by size
               "|" delimited by size
               function trim(diag-key) delimited by size
               "|" delimited by size
               function trim(diag-code) delimited by size
               into diagnostic-record with pointer ptr
           end-string
           write diagnostic-record
           if fs-diagnostic not = "00"
           move "Y" to output-error
           end-if.
 
       add-row-error.
           perform write-diagnostic
           move 4 to run-rc.
