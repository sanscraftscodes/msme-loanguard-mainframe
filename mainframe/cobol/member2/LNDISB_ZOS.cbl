       IDENTIFICATION DIVISION.
       PROGRAM-ID. LNDISB.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL PARM-FILE ASSIGN TO "PARMCARD"
               FILE STATUS IS FS-PARM.

           SELECT OPTIONAL JOINED-FILE ASSIGN TO "JOINED"
               FILE STATUS IS FS-JOINED.

           SELECT LOAN-FILE ASSIGN TO "LOANMST"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS LA-LOAN-ID
               FILE STATUS IS FS-LOAN.

           SELECT TXN-FILE ASSIGN TO "LOANTXN"
               FILE STATUS IS FS-TXN.

           SELECT EXCEPT-FILE ASSIGN TO "DISBEXCP"
               FILE STATUS IS FS-ERR.

       DATA DIVISION.
       FILE SECTION.
       FD  PARM-FILE
           RECORDING MODE IS F.
       01  REC-PARM              PIC X(80).

       FD  JOINED-FILE
           RECORDING MODE IS F.
       01  REC-JOINED            PIC X(600).

       FD  LOAN-FILE.
       01  REC-LOAN.
           05  LA-LOAN-ID        PIC X(10).
           05  LA-REST           PIC X(340).

       FD  TXN-FILE
           RECORDING MODE IS F.
       01  REC-TXN               PIC X(200).

       FD  EXCEPT-FILE
           RECORDING MODE IS F.
       01  REC-EXCEPT            PIC X(200).

       WORKING-STORAGE SECTION.
       01  FS-PARM               PIC X(2).
       01  FS-JOINED             PIC X(2).
       01  FS-LOAN               PIC X(2).
       01  FS-TXN                PIC X(2).
       01  FS-ERR                PIC X(2).

       01  WS-EOF-JOINED         PIC X VALUE 'N'.
       01  WS-HAS-WARNINGS       PIC X VALUE 'N'.
       01  WS-BUSINESS-DATE      PIC X(8) VALUE "20260128".

       01  WS-TXN-SEQ            PIC 9(10) VALUE 1.
       01  WS-TXN-ID             PIC X(13).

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
       01  WS-PURPOSE            PIC X(2).
       01  WS-PRODUCT-CODE       PIC X(4).
       01  WS-COLL-FLAG          PIC X(1).
       01  WS-COLL-VAL-TXT       PIC X(15).
       01  WS-COLL-VAL-NUM       PIC 9(9)V99.
       01  WS-DECISION           PIC X(12).
       01  WS-ELIG-LIMIT-TXT     PIC X(15).
       01  WS-ELIG-LIMIT-NUM     PIC 9(9)V99.
       01  WS-ROI-TXT            PIC X(6).
       01  WS-ROI-NUM            PIC 99V9999.
       01  WS-TENURE-TXT         PIC X(5).
       01  WS-TENURE-NUM         PIC 999.
       01  WS-SANCTION-AMT-TXT   PIC X(15).
       01  WS-SANCTION-AMT-NUM   PIC 9(9)V99.
       01  WS-SANCTION-DATE      PIC X(8).
       01  WS-COND-CLEARED       PIC X(1).

       01  WS-LOAN-ID            PIC X(10).

       01  WS-DATE-REQ           PIC X(10).
       01  WS-DATE-IN            PIC X(8).
       01  WS-DATE-OUT           PIC X(8).
       01  WS-DATE-STAT          PIC X(2).
       01  WS-SAN-AGE-DAYS       PIC 9(7).
       01  WS-SAN-DAY            PIC 99.
       01  WS-FIRST-DUE-DATE     PIC X(8).
       01  WS-MATURITY-DATE      PIC X(8).
       01  WS-OFFSET-STR         PIC X(8).

       01  WS-MONTHLY-RATE       PIC 9V9(8).
       01  WS-FACTOR             PIC 9V9(12).
       01  WS-EMI                PIC 9(9)V99.

       01  WS-FMT-SAN-AMT        PIC 9(9).99.
       01  WS-FMT-EMI            PIC 9(9).99.
       01  WS-FMT-COLL-VAL       PIC 9(9).99.
       01  WS-FMT-ZERO           PIC 9(9).99.
       01  WS-FMT-PENAL-ZERO     PIC 9(7).99.

       01  WS-DISB-COUNT         PIC 9(4) VALUE 0.

       PROCEDURE DIVISION.
       0000-MAIN.
           DISPLAY "MSME LOANGUARD - LOAN DISBURSEMENT (Z/OS)"
           DISPLAY "-----------------------------------------"

           MOVE 0 TO WS-FMT-ZERO
           MOVE 0 TO WS-FMT-PENAL-ZERO

           PERFORM 0500-READ-BUSINESS-DATE
           PERFORM 0600-VALIDATE-BUSINESS-DATE

           OPEN INPUT JOINED-FILE
           IF FS-JOINED NOT = "00"
               DISPLAY "WARNING: JOINED FILE NOT FOUND (RC=4)"
               MOVE 4 TO RETURN-CODE
               STOP RUN
           END-IF

           OPEN I-O LOAN-FILE
           IF FS-LOAN NOT = "00"
               OPEN OUTPUT LOAN-FILE
           END-IF

           IF FS-LOAN NOT = "00"
               DISPLAY "ERROR: UNABLE TO OPEN LOAN MASTER: " FS-LOAN
               CLOSE JOINED-FILE
               MOVE 8 TO RETURN-CODE
               STOP RUN
           END-IF

           OPEN EXTEND TXN-FILE
           IF FS-TXN NOT = "00"
               OPEN OUTPUT TXN-FILE
           END-IF

           OPEN EXTEND EXCEPT-FILE
           IF FS-ERR NOT = "00"
               OPEN OUTPUT EXCEPT-FILE
           END-IF

           PERFORM UNTIL WS-EOF-JOINED = 'Y'
               READ JOINED-FILE
                   AT END
                       MOVE 'Y' TO WS-EOF-JOINED
                   NOT AT END
                       IF REC-JOINED NOT = SPACES
                           MOVE REC-JOINED TO WS-RAW-LINE
                           PERFORM 8000-PARSE-FIELDS
                           PERFORM 1000-PROCESS-DISBURSEMENT
                       END-IF
               END-READ
           END-PERFORM

           CLOSE JOINED-FILE
           CLOSE LOAN-FILE
           CLOSE TXN-FILE
           CLOSE EXCEPT-FILE

           DISPLAY " "
           DISPLAY "DISBURSEMENT RUN FINISHED. DISBURSED: "
                   WS-DISB-COUNT

           IF WS-HAS-WARNINGS = 'Y'
               MOVE 4 TO RETURN-CODE
               DISPLAY "COMPLETED WITH REJECTS/EXCEPTIONS (RC=4)"
           ELSE
               MOVE 0 TO RETURN-CODE
               DISPLAY "COMPLETED CLEANLY (RC=0)"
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

       0600-VALIDATE-BUSINESS-DATE.
           MOVE "VALD" TO WS-DATE-REQ
           MOVE WS-BUSINESS-DATE TO WS-DATE-IN
           MOVE SPACES TO WS-DATE-OUT
           CALL "DATEUTIL" USING WS-DATE-REQ
                                 WS-DATE-IN
                                 WS-DATE-OUT
                                 WS-DATE-STAT

           IF WS-DATE-STAT NOT = "00"
               DISPLAY "FATAL: INVALID BATCH BUSINESS DATE "
                       WS-BUSINESS-DATE
               MOVE 8 TO RETURN-CODE
               STOP RUN
           END-IF.

       1000-PROCESS-DISBURSEMENT.
           MOVE WS-F(1)  TO WS-APP-ID
           MOVE WS-F(2)  TO WS-BORROWER-ID
           MOVE WS-F(11) TO WS-TENURE-TXT
           MOVE WS-F(12) TO WS-PURPOSE
           MOVE WS-F(14) TO WS-COLL-FLAG
           MOVE WS-F(15) TO WS-COLL-VAL-TXT
           MOVE WS-F(18) TO WS-DECISION
           MOVE WS-F(19) TO WS-ELIG-LIMIT-TXT
           MOVE WS-F(20) TO WS-ROI-TXT
           MOVE WS-F(23) TO WS-SANCTION-AMT-TXT
           MOVE WS-F(24) TO WS-SANCTION-DATE
           MOVE WS-F(25) TO WS-COND-CLEARED

           STRING "LN0" WS-APP-ID(4:7)
               DELIMITED BY SIZE INTO WS-LOAN-ID

           STRING FUNCTION TRIM(WS-PURPOSE) "01"
               DELIMITED BY SIZE INTO WS-PRODUCT-CODE

           DISPLAY "--------------------------------------------------"
           DISPLAY "EVALUATING DISBURSEMENT: " WS-APP-ID
                   " (LOAN: " WS-LOAN-ID ")"

           *> CHECK 1: DUPLICATE DISBURSEMENT (L307) VIA VSAM KSDS
           MOVE WS-LOAN-ID TO LA-LOAN-ID
           READ LOAN-FILE KEY IS LA-LOAN-ID
           IF FS-LOAN = "00"
               DISPLAY "REJECTED: ALREADY DISBURSED (L307)"
               MOVE 'Y' TO WS-HAS-WARNINGS
               PERFORM 9100-LOG-L307
               EXIT PARAGRAPH
           END-IF

           *> CHECK 2: DECISION ELIGIBILITY (L305)
           EVALUATE FUNCTION TRIM(WS-DECISION)
               WHEN "UW_APPROVED"
                   CONTINUE
               WHEN "UW_COND"
                   IF WS-COND-CLEARED NOT = 'Y'
                       DISPLAY "REJECTED: CONDITION NOT CLEARED (L305)"
                       MOVE 'Y' TO WS-HAS-WARNINGS
                       PERFORM 9100-LOG-L305-COND
                       EXIT PARAGRAPH
                   END-IF
               WHEN "UW_REFER"
                   DISPLAY "REJECTED: UW_REFER INELIGIBLE (L305)"
                   MOVE 'Y' TO WS-HAS-WARNINGS
                   PERFORM 9100-LOG-L305-REFER
                   EXIT PARAGRAPH
               WHEN "UW_DECLINED"
                   DISPLAY "REJECTED: UW_DECLINED INELIGIBLE (L305)"
                   MOVE 'Y' TO WS-HAS-WARNINGS
                   PERFORM 9100-LOG-L305-DECLINED
                   EXIT PARAGRAPH
               WHEN OTHER
                   DISPLAY "REJECTED: UNKNOWN DECISION (L305)"
                   MOVE 'Y' TO WS-HAS-WARNINGS
                   PERFORM 9100-LOG-L305-UNKNOWN
                   EXIT PARAGRAPH
           END-EVALUATE

           *> CHECK 3: SANCTION DATE VALIDITY (L311)
           MOVE "VALD" TO WS-DATE-REQ
           MOVE WS-SANCTION-DATE TO WS-DATE-IN
           MOVE SPACES TO WS-DATE-OUT
           CALL "DATEUTIL" USING WS-DATE-REQ
                                 WS-DATE-IN
                                 WS-DATE-OUT
                                 WS-DATE-STAT

           IF WS-DATE-STAT NOT = "00"
               DISPLAY "REJECTED: INVALID SANCTION DATE (L311)"
               MOVE 'Y' TO WS-HAS-WARNINGS
               PERFORM 9100-LOG-L311-DATE
               EXIT PARAGRAPH
           END-IF

           *> CHECK 4: SANCTION AGE 0 TO 90 DAYS (L306)
           MOVE "DIFF" TO WS-DATE-REQ
           MOVE WS-SANCTION-DATE TO WS-DATE-IN
           MOVE WS-BUSINESS-DATE TO WS-DATE-OUT
           CALL "DATEUTIL" USING WS-DATE-REQ
                                 WS-DATE-IN
                                 WS-DATE-OUT
                                 WS-DATE-STAT

           IF WS-DATE-STAT NOT = "00"
               DISPLAY "REJECTED: DATE DIFF CALCULATION FAILED (L311)"
               MOVE 'Y' TO WS-HAS-WARNINGS
               PERFORM 9100-LOG-L311-DIFF
               EXIT PARAGRAPH
           END-IF

           IF WS-DATE-OUT(1:1) = "-"
               DISPLAY "REJECTED: FUTURE SANCTION DATE (L306)"
               MOVE 'Y' TO WS-HAS-WARNINGS
               PERFORM 9100-LOG-L306-FUTURE
               EXIT PARAGRAPH
           END-IF

           COMPUTE WS-SAN-AGE-DAYS =
               FUNCTION NUMVAL(WS-DATE-OUT(2:7))
           IF WS-SAN-AGE-DAYS > 90
               DISPLAY "REJECTED: SANCTION EXPIRED > 90 DAYS (L306): "
                       WS-SAN-AGE-DAYS " DAYS"
               MOVE 'Y' TO WS-HAS-WARNINGS
               PERFORM 9100-LOG-L306-EXPIRED
               EXIT PARAGRAPH
           END-IF
           DISPLAY "SANCTION AGE: " WS-SAN-AGE-DAYS
                   " DAYS (VALID <= 90)"

           *> CHECK 5: SANCTION AMOUNT VS ELIGIBLE LIMIT (L310)
           COMPUTE WS-SANCTION-AMT-NUM =
               FUNCTION NUMVAL(WS-SANCTION-AMT-TXT)
           COMPUTE WS-ELIG-LIMIT-NUM =
               FUNCTION NUMVAL(WS-ELIG-LIMIT-TXT)

           IF WS-SANCTION-AMT-NUM <= 0
               DISPLAY "REJECTED: NON-POSITIVE SANCTION AMOUNT (L303)"
               MOVE 'Y' TO WS-HAS-WARNINGS
               PERFORM 9100-LOG-L303
               EXIT PARAGRAPH
           END-IF

           IF WS-SANCTION-AMT-NUM > WS-ELIG-LIMIT-NUM
               DISPLAY "REJECTED: SANCTION AMOUNT EXCEEDS LIMIT (L310)"
               MOVE 'Y' TO WS-HAS-WARNINGS
               PERFORM 9100-LOG-L310
               EXIT PARAGRAPH
           END-IF

           *> CHECK 6: COLLATERAL CHECK FOR SECURED LOANS (L308)
           COMPUTE WS-COLL-VAL-NUM =
               FUNCTION NUMVAL(WS-COLL-VAL-TXT)
           IF WS-COLL-FLAG = 'Y' AND WS-COLL-VAL-NUM <= 0
               DISPLAY "REJECTED: COLLATERAL DOCS PENDING (L308)"
               MOVE 'Y' TO WS-HAS-WARNINGS
               PERFORM 9100-LOG-L308
               EXIT PARAGRAPH
           END-IF

           PERFORM 2000-EXECUTE-DISBURSEMENT.

       2000-EXECUTE-DISBURSEMENT.
           COMPUTE WS-ROI-NUM = FUNCTION NUMVAL(WS-ROI-TXT)
           COMPUTE WS-TENURE-NUM = FUNCTION NUMVAL(WS-TENURE-TXT)

           COMPUTE WS-MONTHLY-RATE ROUNDED = WS-ROI-NUM / 1200
           COMPUTE WS-FACTOR = (1 + WS-MONTHLY-RATE) ** WS-TENURE-NUM
           COMPUTE WS-EMI ROUNDED =
               WS-SANCTION-AMT-NUM * WS-MONTHLY-RATE * WS-FACTOR
               / (WS-FACTOR - 1)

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

           IF WS-DATE-STAT = "00"
               STRING WS-DATE-OUT(1:6) "05" DELIMITED BY SIZE
                   INTO WS-FIRST-DUE-DATE
           ELSE
               MOVE WS-SANCTION-DATE TO WS-FIRST-DUE-DATE
           END-IF

           MOVE "ADDM" TO WS-DATE-REQ
           MOVE WS-FIRST-DUE-DATE TO WS-DATE-IN
           COMPUTE WS-SAN-AGE-DAYS = WS-TENURE-NUM - 1
           MOVE SPACES TO WS-OFFSET-STR
           STRING "+" WS-SAN-AGE-DAYS DELIMITED BY SIZE
               INTO WS-OFFSET-STR
           INSPECT WS-OFFSET-STR REPLACING ALL " " BY "0"
           CALL "DATEUTIL" USING WS-DATE-REQ
                                 WS-DATE-IN
                                 WS-DATE-OUT
                                 WS-DATE-STAT

           IF WS-DATE-STAT = "00"
               STRING WS-DATE-OUT(1:6) "05" DELIMITED BY SIZE
                   INTO WS-MATURITY-DATE
           ELSE
               MOVE WS-FIRST-DUE-DATE TO WS-MATURITY-DATE
           END-IF

           MOVE WS-SANCTION-AMT-NUM TO WS-FMT-SAN-AMT
           MOVE WS-EMI              TO WS-FMT-EMI
           MOVE WS-COLL-VAL-NUM     TO WS-FMT-COLL-VAL

           *> 1. Write Loan Master Record to VSAM KSDS
           MOVE SPACES TO REC-LOAN
           STRING FUNCTION TRIM(WS-LOAN-ID) "|"
                  FUNCTION TRIM(WS-BORROWER-ID) "|"
                  FUNCTION TRIM(WS-APP-ID) "|"
                  FUNCTION TRIM(WS-PRODUCT-CODE) "|"
                  WS-FMT-SAN-AMT "|"
                  WS-FMT-SAN-AMT "|"
                  WS-FMT-SAN-AMT "|"
                  WS-FMT-ZERO "|"
                  WS-FMT-ZERO "|"
                  WS-FMT-PENAL-ZERO "|"
                  FUNCTION TRIM(WS-ROI-TXT) "|"
                  WS-TENURE-NUM "|"
                  WS-FMT-EMI "|05|"
                  WS-BUSINESS-DATE "|"
                  WS-FIRST-DUE-DATE "|"
                  WS-MATURITY-DATE "|AC|"
                  WS-COLL-FLAG "|"
                  WS-FMT-COLL-VAL "|        |        |0000|STD|"
                  WS-BUSINESS-DATE "|        "
               DELIMITED BY SIZE INTO REC-LOAN
           WRITE REC-LOAN
               INVALID KEY
                   REWRITE REC-LOAN
           END-WRITE

           *> 2. Write Disbursement Transaction
           *> 2. Write Stable Disbursement Transaction Identifier
           STRING "TXND0" WS-LOAN-ID(3:8)
               DELIMITED BY SIZE INTO WS-TXN-ID
           INSPECT WS-TXN-ID REPLACING ALL " " BY "0"
           ADD 1 TO WS-TXN-SEQ

           MOVE SPACES TO REC-TXN
           STRING WS-TXN-ID "|"
                  FUNCTION TRIM(WS-LOAN-ID) "|"
                  WS-BUSINESS-DATE "|DISB|"
                  WS-FMT-SAN-AMT "|"
                  WS-FMT-SAN-AMT "|"
                  WS-FMT-ZERO "|"
                  WS-FMT-PENAL-ZERO "|POSTED|DISBURSEMENT"
               DELIMITED BY SIZE INTO REC-TXN
           WRITE REC-TXN

           ADD 1 TO WS-DISB-COUNT
           DISPLAY "SUCCESS: DISBURSED LOAN " WS-LOAN-ID
                   " AMOUNT=" WS-FMT-SAN-AMT.

       9100-LOG-L307.
           MOVE SPACES TO REC-EXCEPT
           STRING FUNCTION TRIM(WS-APP-ID) "|L307|ALREADY_DISBURSED"
               DELIMITED BY SIZE INTO REC-EXCEPT
           WRITE REC-EXCEPT.

       9100-LOG-L305-COND.
           MOVE SPACES TO REC-EXCEPT
           STRING FUNCTION TRIM(WS-APP-ID)
                  "|L305|CONDITION_NOT_CLEARED"
               DELIMITED BY SIZE INTO REC-EXCEPT
           WRITE REC-EXCEPT.

       9100-LOG-L305-REFER.
           MOVE SPACES TO REC-EXCEPT
           STRING FUNCTION TRIM(WS-APP-ID)
                  "|L305|UW_REFER_INELIGIBLE_FOR_DISBURSEMENT"
               DELIMITED BY SIZE INTO REC-EXCEPT
           WRITE REC-EXCEPT.

       9100-LOG-L305-DECLINED.
           MOVE SPACES TO REC-EXCEPT
           STRING FUNCTION TRIM(WS-APP-ID)
                  "|L305|UW_DECLINED_INELIGIBLE_FOR_DISBURSEMENT"
               DELIMITED BY SIZE INTO REC-EXCEPT
           WRITE REC-EXCEPT.

       9100-LOG-L305-UNKNOWN.
           MOVE SPACES TO REC-EXCEPT
           STRING FUNCTION TRIM(WS-APP-ID)
                  "|L305|UNKNOWN_UNDERWRITING_DECISION"
               DELIMITED BY SIZE INTO REC-EXCEPT
           WRITE REC-EXCEPT.

       9100-LOG-L311-DATE.
           MOVE SPACES TO REC-EXCEPT
           STRING FUNCTION TRIM(WS-APP-ID) "|L311|INVALID_SANCTION_DATE"
               DELIMITED BY SIZE INTO REC-EXCEPT
           WRITE REC-EXCEPT.

       9100-LOG-L311-DIFF.
           MOVE SPACES TO REC-EXCEPT
           STRING FUNCTION TRIM(WS-APP-ID)
                  "|L311|DATE_CALCULATION_ERROR"
               DELIMITED BY SIZE INTO REC-EXCEPT
           WRITE REC-EXCEPT.

       9100-LOG-L306-FUTURE.
           MOVE SPACES TO REC-EXCEPT
           STRING FUNCTION TRIM(WS-APP-ID) "|L306|FUTURE_SANCTION_DATE"
               DELIMITED BY SIZE INTO REC-EXCEPT
           WRITE REC-EXCEPT.

       9100-LOG-L306-EXPIRED.
           MOVE SPACES TO REC-EXCEPT
           STRING FUNCTION TRIM(WS-APP-ID)
                  "|L306|SANCTION_EXPIRED_OVER_90_DAYS"
               DELIMITED BY SIZE INTO REC-EXCEPT
           WRITE REC-EXCEPT.

       9100-LOG-L303.
           MOVE SPACES TO REC-EXCEPT
           STRING FUNCTION TRIM(WS-APP-ID)
                  "|L303|NON_POSITIVE_SANCTION_AMOUNT"
               DELIMITED BY SIZE INTO REC-EXCEPT
           WRITE REC-EXCEPT.

       9100-LOG-L310.
           MOVE SPACES TO REC-EXCEPT
           STRING FUNCTION TRIM(WS-APP-ID)
                  "|L310|SANCTION_AMT_EXCEEDS_ELIGIBLE_LIMIT"
               DELIMITED BY SIZE INTO REC-EXCEPT
           WRITE REC-EXCEPT.

       9100-LOG-L308.
           MOVE SPACES TO REC-EXCEPT
           STRING FUNCTION TRIM(WS-APP-ID)
                  "|L308|COLLATERAL_DOCS_PENDING"
               DELIMITED BY SIZE INTO REC-EXCEPT
           WRITE REC-EXCEPT.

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

       END PROGRAM LNDISB.
