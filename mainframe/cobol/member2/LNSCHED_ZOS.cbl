       IDENTIFICATION DIVISION.
       PROGRAM-ID. LNSCHED.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL PARM-FILE ASSIGN TO "PARMCARD"
               FILE STATUS IS FS-PARM.

           SELECT OPTIONAL JOINED-FILE ASSIGN TO "JOINED"
               FILE STATUS IS FS-JOINED.

           SELECT SCHED-FILE ASSIGN TO "SCHEDULE"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS SR-KEY
               FILE STATUS IS FS-SCHED.

       DATA DIVISION.
       FILE SECTION.
       FD  PARM-FILE
           RECORDING MODE IS F.
       01  REC-PARM              PIC X(80).

       FD  JOINED-FILE
           RECORDING MODE IS F.
       01  REC-JOINED            PIC X(600).

       FD  SCHED-FILE.
       01  REC-SCHED.
           05  SR-KEY.
               10  SR-LOAN-ID    PIC X(10).
               10  SR-DELIM-1    PIC X.
               10  SR-INST-NO    PIC 9(3).
           05  SR-DELIM-2        PIC X.
           05  SR-DUE-DATE       PIC X(8).
           05  SR-DELIM-3        PIC X.
           05  SR-OPEN-PRIN      PIC 9(9).99.
           05  SR-DELIM-4        PIC X.
           05  SR-EMI-AMT        PIC 9(9).99.
           05  SR-DELIM-5        PIC X.
           05  SR-PRIN-COMP      PIC 9(9).99.
           05  SR-DELIM-6        PIC X.
           05  SR-INT-COMP       PIC 9(9).99.
           05  SR-DELIM-7        PIC X.
           05  SR-PAID-AMT       PIC 9(9).99.
           05  SR-DELIM-8        PIC X.
           05  SR-PAID-DATE      PIC X(8).
           05  SR-DELIM-9        PIC X.
           05  SR-STATUS         PIC X.
           05  SR-DELIM-10       PIC X.
           05  SR-CLOSE-PRIN     PIC 9(9).99.
           05  SR-FILLER         PIC X(88).

       WORKING-STORAGE SECTION.
       01  FS-PARM               PIC X(2).
       01  FS-JOINED             PIC X(2).
       01  FS-SCHED              PIC X(2).

       01  WS-EOF-JOINED         PIC X VALUE 'N'.
       01  WS-HAS-WARNINGS       PIC X VALUE 'N'.
       01  WS-BUSINESS-DATE      PIC X(8) VALUE "20260128".

       01  WS-RAW-LINE           PIC X(600).
       01  WS-LINE-LEN           PIC 9(4).
       01  WS-CHAR-IDX           PIC 9(4).
       01  WS-FLD-COUNT          PIC 9(3).
       01  WS-FLD-START          PIC 9(4).
       01  WS-FLD-LEN            PIC 9(4).
       01  WS-CLR-IDX            PIC 9(4).
       01  WS-FIELDS.
           05  WS-F OCCURS 30 TIMES PIC X(60).

       01  WS-APP-ID             PIC X(10).
       01  WS-BORROWER-ID        PIC X(10).
       01  WS-LOAN-ID            PIC X(10).
       01  WS-DECISION           PIC X(12).
       01  WS-COND-CLEARED       PIC X(1).
       01  WS-SANCTION-AMT-TXT   PIC X(15).
       01  WS-SANCTION-DATE      PIC X(8).
       01  WS-ROI-TXT            PIC X(6).
       01  WS-TENURE-TXT         PIC X(5).

       01  WS-PRINCIPAL          PIC 9(9)V99 VALUE 2500000.00.
       01  WS-ANNUAL-RATE        PIC 99V9999 VALUE 12.5000.
       01  WS-MONTHS             PIC 999 VALUE 36.
       01  WS-MONTHLY-RATE       PIC 9V9(8).
       01  WS-FACTOR             PIC 9V9(12).
       01  WS-EMI                PIC 9(9)V99.
       01  WS-BALANCE            PIC 9(9)V99.
       01  WS-OPENING-BALANCE    PIC 9(9)V99.
       01  WS-INTEREST           PIC 9(9)V99.
       01  WS-PRINCIPAL-PAID     PIC 9(9)V99.
       01  WS-MONTH              PIC 999.
       01  WS-ROUNDED-INTEREST   PIC 9(9)V99.

       01  WS-FIRST-DUE-DATE     PIC X(8).
       01  WS-CURRENT-DUE-DATE   PIC X(8).
       01  WS-DATE-REQ           PIC X(10).
       01  WS-DATE-IN            PIC X(8).
       01  WS-DATE-OUT           PIC X(8).
       01  WS-DATE-STAT          PIC X(2).
       01  WS-OFFSET-STR         PIC X(8).
       01  WS-SAN-DAY            PIC 99.

       01  WS-FMT-OFFSET.
           05  WS-FMT-OFF-SIGN   PIC X VALUE "+".
           05  WS-FMT-OFF-DIGITS PIC 9(7).

       01  WS-FMT-OPEN-PRIN      PIC 9(9).99.
       01  WS-FMT-EMI            PIC 9(9).99.
       01  WS-FMT-PRIN-PAID      PIC 9(9).99.
       01  WS-FMT-INTEREST       PIC 9(9).99.
       01  WS-FMT-CLOSE-PRIN     PIC 9(9).99.

       01  WS-PROCESSED-COUNT    PIC 9(4) VALUE 0.

       PROCEDURE DIVISION.
       0000-MAIN.
           DISPLAY "MSME LOANGUARD - LOAN SCHEDULE GENERATION (Z/OS)"
           DISPLAY "------------------------------------------------"

           PERFORM 0500-READ-BUSINESS-DATE

           OPEN INPUT JOINED-FILE
           IF FS-JOINED NOT = "00"
               DISPLAY "WARNING: JOINED FILE NOT FOUND (RC=4)"
               MOVE 4 TO RETURN-CODE
               STOP RUN
           END-IF

           OPEN I-O SCHED-FILE
           IF FS-SCHED NOT = "00"
               OPEN OUTPUT SCHED-FILE
           END-IF

           IF FS-SCHED NOT = "00"
               DISPLAY "ERROR: UNABLE TO OPEN SCHEDULE FILE: " FS-SCHED
               CLOSE JOINED-FILE
               MOVE 8 TO RETURN-CODE
               STOP RUN
           END-IF

           PERFORM UNTIL WS-EOF-JOINED = 'Y'
               READ JOINED-FILE
                   AT END
                       MOVE 'Y' TO WS-EOF-JOINED
                   NOT AT END
                       IF REC-JOINED NOT = SPACES
                           MOVE REC-JOINED TO WS-RAW-LINE
                           PERFORM 8000-PARSE-FIELDS
                           PERFORM 1000-PROCESS-JOINED-RECORD
                       END-IF
               END-READ
           END-PERFORM

           CLOSE JOINED-FILE
           CLOSE SCHED-FILE

           DISPLAY " "
           DISPLAY "SCHEDULE GENERATION COMPLETE. PROCESSED: "
                   WS-PROCESSED-COUNT

           IF WS-HAS-WARNINGS = 'Y'
               MOVE 4 TO RETURN-CODE
           ELSE
               MOVE 0 TO RETURN-CODE
           END-IF

           STOP RUN.

       0500-READ-BUSINESS-DATE.
           OPEN INPUT PARM-FILE
           IF FS-PARM = "00"
               READ PARM-FILE
                   AT END
                       CONTINUE
                   NOT AT END
                       IF REC-PARM(1:14) = "BUSINESS_DATE="
                           MOVE REC-PARM(15:8) TO WS-BUSINESS-DATE
                       ELSE
                           IF REC-PARM(1:8) NOT = SPACES
                               MOVE REC-PARM(1:8) TO WS-BUSINESS-DATE
                           END-IF
                       END-IF
               END-READ
               CLOSE PARM-FILE
           END-IF
           DISPLAY "BATCH BUSINESS DATE: " WS-BUSINESS-DATE.

       1000-PROCESS-JOINED-RECORD.
           MOVE WS-F(1)  TO WS-APP-ID
           MOVE WS-F(2)  TO WS-BORROWER-ID
           MOVE WS-F(11) TO WS-TENURE-TXT
           MOVE WS-F(18) TO WS-DECISION
           MOVE WS-F(20) TO WS-ROI-TXT
           MOVE WS-F(23) TO WS-SANCTION-AMT-TXT
           MOVE WS-F(24) TO WS-SANCTION-DATE
           MOVE WS-F(25) TO WS-COND-CLEARED

           STRING "LN0" WS-APP-ID(4:7)
               DELIMITED BY SIZE INTO WS-LOAN-ID

           DISPLAY "--------------------------------------------------"
           DISPLAY "PROCESSING APPLICATION: " WS-APP-ID
                   " (LOAN: " WS-LOAN-ID ")"
           DISPLAY "DECISION: " WS-DECISION

           EVALUATE FUNCTION TRIM(WS-DECISION)
               WHEN "UW_APPROVED"
                   PERFORM 2000-GENERATE-SCHEDULE
               WHEN "UW_COND"
                   IF WS-COND-CLEARED = 'Y'
                       DISPLAY "CONDITION CLEARED: Y - PROCEEDING"
                       PERFORM 2000-GENERATE-SCHEDULE
                   ELSE
                       DISPLAY "HELD: UW_COND CONDITION NOT CLEARED"
                       MOVE 'Y' TO WS-HAS-WARNINGS
                   END-IF
               WHEN "UW_REFER"
                   DISPLAY "HELD: UW_REFER MANUAL REVIEW REQUIRED"
                   MOVE 'Y' TO WS-HAS-WARNINGS
               WHEN "UW_DECLINED"
                   DISPLAY "REJECTED: UW_DECLINED (L305)"
                   MOVE 'Y' TO WS-HAS-WARNINGS
               WHEN OTHER
                   DISPLAY "REJECTED: INVALID DECISION"
                   MOVE 'Y' TO WS-HAS-WARNINGS
           END-EVALUATE.

       2000-GENERATE-SCHEDULE.
           COMPUTE WS-PRINCIPAL =
               FUNCTION NUMVAL(WS-SANCTION-AMT-TXT)
           COMPUTE WS-ANNUAL-RATE =
               FUNCTION NUMVAL(WS-ROI-TXT)
           COMPUTE WS-MONTHS =
               FUNCTION NUMVAL(WS-TENURE-TXT)

           IF WS-PRINCIPAL <= 0 OR WS-MONTHS < 6 OR WS-MONTHS > 120 OR
              WS-ANNUAL-RATE <= 0
               DISPLAY "ERROR: INVALID LOAN PARAMETERS FOR " WS-APP-ID
               MOVE 'Y' TO WS-HAS-WARNINGS
               EXIT PARAGRAPH
           END-IF

           PERFORM 3000-DETERMINE-FIRST-DUE-DATE

           COMPUTE WS-MONTHLY-RATE ROUNDED =
               WS-ANNUAL-RATE / 1200

           COMPUTE WS-FACTOR =
               (1 + WS-MONTHLY-RATE) ** WS-MONTHS

           COMPUTE WS-EMI ROUNDED =
               WS-PRINCIPAL * WS-MONTHLY-RATE * WS-FACTOR
               / (WS-FACTOR - 1)

           MOVE WS-PRINCIPAL TO WS-BALANCE

           DISPLAY "PRINCIPAL: " WS-PRINCIPAL
           DISPLAY "ANNUAL RATE (%): " WS-ANNUAL-RATE
           DISPLAY "TENURE (MONTHS): " WS-MONTHS
           DISPLAY "MONTHLY EMI: " WS-EMI
           DISPLAY "FIRST DUE DATE: " WS-FIRST-DUE-DATE

           PERFORM VARYING WS-MONTH FROM 1 BY 1
               UNTIL WS-MONTH > WS-MONTHS

               MOVE WS-BALANCE TO WS-OPENING-BALANCE

               COMPUTE WS-INTEREST ROUNDED =
                   WS-BALANCE * WS-MONTHLY-RATE

               COMPUTE WS-PRINCIPAL-PAID =
                   WS-EMI - WS-INTEREST

               IF WS-MONTH = WS-MONTHS
                   MOVE WS-BALANCE TO WS-PRINCIPAL-PAID
                   COMPUTE WS-EMI =
                       WS-PRINCIPAL-PAID + WS-INTEREST
               END-IF

               COMPUTE WS-BALANCE =
                   WS-BALANCE - WS-PRINCIPAL-PAID

               IF WS-BALANCE < 0
                   MOVE 0 TO WS-BALANCE
               END-IF

               PERFORM 3500-CALCULATE-INSTAL-DUE-DATE
               PERFORM 4000-WRITE-SCHEDULE-RECORD
           END-PERFORM

           ADD 1 TO WS-PROCESSED-COUNT.

       3000-DETERMINE-FIRST-DUE-DATE.
           COMPUTE WS-SAN-DAY =
               FUNCTION NUMVAL(WS-SANCTION-DATE(7:2))
           IF WS-SAN-DAY <= 5
               MOVE "+0000001" TO WS-OFFSET-STR
           ELSE
               MOVE "+0000002" TO WS-OFFSET-STR
           END-IF

           MOVE "ADDM" TO WS-DATE-REQ
           MOVE WS-SANCTION-DATE TO WS-DATE-IN
           MOVE WS-OFFSET-STR TO WS-DATE-OUT
           CALL "DATEUTIL" USING WS-DATE-REQ
                                 WS-DATE-IN
                                 WS-DATE-OUT
                                 WS-DATE-STAT

           IF WS-DATE-STAT NOT = "00"
               DISPLAY "WARNING: DATEUTIL ADDM FAILED: " WS-DATE-STAT
               MOVE WS-SANCTION-DATE TO WS-FIRST-DUE-DATE
           ELSE
               STRING WS-DATE-OUT(1:6) "05" DELIMITED BY SIZE
                   INTO WS-FIRST-DUE-DATE
           END-IF.

       3500-CALCULATE-INSTAL-DUE-DATE.
           IF WS-MONTH = 1
               MOVE WS-FIRST-DUE-DATE TO WS-CURRENT-DUE-DATE
           ELSE
               COMPUTE WS-FMT-OFF-DIGITS = WS-MONTH - 1
               MOVE "+" TO WS-FMT-OFF-SIGN
               MOVE WS-FMT-OFFSET TO WS-OFFSET-STR

               MOVE "ADDM" TO WS-DATE-REQ
               MOVE WS-FIRST-DUE-DATE TO WS-DATE-IN
               MOVE WS-OFFSET-STR TO WS-DATE-OUT
               CALL "DATEUTIL" USING WS-DATE-REQ
                                     WS-DATE-IN
                                     WS-DATE-OUT
                                     WS-DATE-STAT

               IF WS-DATE-STAT = "00"
                   STRING WS-DATE-OUT(1:6) "05" DELIMITED BY SIZE
                       INTO WS-CURRENT-DUE-DATE
               ELSE
                   MOVE WS-FIRST-DUE-DATE TO WS-CURRENT-DUE-DATE
               END-IF
           END-IF.

       4000-WRITE-SCHEDULE-RECORD.
           MOVE WS-OPENING-BALANCE TO WS-FMT-OPEN-PRIN
           MOVE WS-EMI             TO WS-FMT-EMI
           MOVE WS-PRINCIPAL-PAID  TO WS-FMT-PRIN-PAID
           MOVE WS-INTEREST        TO WS-FMT-INTEREST
           MOVE WS-BALANCE         TO WS-FMT-CLOSE-PRIN

           MOVE SPACES             TO REC-SCHED
           MOVE WS-LOAN-ID         TO SR-LOAN-ID
           MOVE "|"                TO SR-DELIM-1
           MOVE WS-MONTH           TO SR-INST-NO
           MOVE "|"                TO SR-DELIM-2
           MOVE WS-CURRENT-DUE-DATE TO SR-DUE-DATE
           MOVE "|"                TO SR-DELIM-3
           MOVE WS-FMT-OPEN-PRIN   TO SR-OPEN-PRIN
           MOVE "|"                TO SR-DELIM-4
           MOVE WS-FMT-EMI         TO SR-EMI-AMT
           MOVE "|"                TO SR-DELIM-5
           MOVE WS-FMT-PRIN-PAID   TO SR-PRIN-COMP
           MOVE "|"                TO SR-DELIM-6
           MOVE WS-FMT-INTEREST    TO SR-INT-COMP
           MOVE "|"                TO SR-DELIM-7
           MOVE 0.00               TO SR-PAID-AMT
           MOVE "|"                TO SR-DELIM-8
           MOVE SPACES             TO SR-PAID-DATE
           MOVE "|"                TO SR-DELIM-9
           MOVE "P"                TO SR-STATUS
           MOVE "|"                TO SR-DELIM-10
           MOVE WS-FMT-CLOSE-PRIN  TO SR-CLOSE-PRIN
           MOVE SPACES             TO SR-FILLER

           WRITE REC-SCHED
               INVALID KEY
                   REWRITE REC-SCHED
           END-WRITE.

       8000-PARSE-FIELDS.
           PERFORM VARYING WS-CLR-IDX FROM 1 BY 1 UNTIL WS-CLR-IDX > 30
               MOVE SPACES TO WS-F(WS-CLR-IDX)
           END-PERFORM

           COMPUTE WS-LINE-LEN =
               FUNCTION LENGTH(FUNCTION TRIM(WS-RAW-LINE))
           MOVE 1 TO WS-FLD-COUNT
           MOVE 1 TO WS-FLD-START
           MOVE 0 TO WS-FLD-LEN

           PERFORM VARYING WS-CHAR-IDX FROM 1 BY 1
                   UNTIL WS-CHAR-IDX > WS-LINE-LEN
               IF WS-RAW-LINE(WS-CHAR-IDX:1) = "|"
                   IF WS-FLD-LEN > 0
                       MOVE WS-RAW-LINE(WS-FLD-START:WS-FLD-LEN)
                           TO WS-F(WS-FLD-COUNT)
                   ELSE
                       MOVE SPACES TO WS-F(WS-FLD-COUNT)
                   END-IF
                   ADD 1 TO WS-FLD-COUNT
                   COMPUTE WS-FLD-START = WS-CHAR-IDX + 1
                   MOVE 0 TO WS-FLD-LEN
               ELSE
                   ADD 1 TO WS-FLD-LEN
                   IF WS-CHAR-IDX = WS-LINE-LEN
                       MOVE WS-RAW-LINE(WS-FLD-START:WS-FLD-LEN)
                           TO WS-F(WS-FLD-COUNT)
                   END-IF
               END-IF
           END-PERFORM.

       END PROGRAM LNSCHED.
