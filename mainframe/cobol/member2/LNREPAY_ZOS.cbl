       IDENTIFICATION DIVISION.
       PROGRAM-ID. LNREPAY.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL PARM-FILE ASSIGN TO "PARMCARD"
               FILE STATUS IS FS-PARM.

           SELECT OPTIONAL FEED-FILE ASSIGN TO "REPAYFD"
               FILE STATUS IS FS-FEED.

           SELECT LOAN-FILE ASSIGN TO "LOANMST"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS LA-LOAN-ID
               FILE STATUS IS FS-LOAN.

           SELECT SCHED-FILE ASSIGN TO "SCHEDULE"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS SR-KEY
               FILE STATUS IS FS-SCHED.

           SELECT TXN-FILE ASSIGN TO "LOANTXN"
               FILE STATUS IS FS-TXN.

           SELECT REJECT-FILE ASSIGN TO "REPREJ"
               FILE STATUS IS FS-REJ.

       DATA DIVISION.
       FILE SECTION.
       FD  PARM-FILE
           RECORDING MODE IS F.
       01  REC-PARM              PIC X(80).

       FD  FEED-FILE
           RECORDING MODE IS F.
       01  REC-FEED              PIC X(150).

       FD  LOAN-FILE.
       01  REC-LOAN.
           05  LA-LOAN-ID        PIC X(10).
           05  LA-REST           PIC X(340).

       FD  SCHED-FILE.
       01  REC-SCHED.
           05  SR-KEY.
               10  SR-LOAN-ID    PIC X(10).
               10  SR-DELIM-1    PIC X.
               10  SR-INST-NO    PIC 9(3).
           05  SR-REST           PIC X(186).

       FD  TXN-FILE
           RECORDING MODE IS F.
       01  REC-TXN               PIC X(200).

       FD  REJECT-FILE
           RECORDING MODE IS F.
       01  REC-REJECT            PIC X(200).

       WORKING-STORAGE SECTION.
       01  FS-PARM               PIC X(2).
       01  FS-FEED               PIC X(2).
       01  FS-LOAN               PIC X(2).
       01  FS-SCHED              PIC X(2).
       01  FS-TXN                PIC X(2).
       01  FS-REJ                PIC X(2).

       01  WS-EOF                PIC X VALUE 'N'.
       01  WS-EOF-FEED           PIC X VALUE 'N'.
       01  WS-HAS-WARNINGS       PIC X VALUE 'N'.
       01  WS-BUSINESS-DATE      PIC X(8) VALUE "20260128".

       01  WS-POSTED-COUNT       PIC 9(5) VALUE 0.
       01  WS-POSTED-TABLE.
           05  WS-POSTED-ENTRY OCCURS 5000 TIMES.
               10  WS-POSTED-TXN-ID    PIC X(13).
               10  WS-POSTED-LOAN-ID   PIC X(10).
               10  WS-POSTED-AMT       PIC 9(9)V99.

       01  WS-LOAN-COUNT         PIC 9(4) VALUE 0.
       01  WS-LOAN-TABLE.
           05  WL-ENTRY OCCURS 1000 TIMES INDEXED BY L-IDX.
               10  WL-LOAN-ID          PIC X(10).
               10  WL-BORROWER-ID      PIC X(10).
               10  WL-APP-ID           PIC X(10).
               10  WL-PRODUCT-CODE     PIC X(4).
               10  WL-SANCTION-AMT     PIC 9(9)V99.
               10  WL-DISBURSED-AMT    PIC 9(9)V99.
               10  WL-OUTSTANDING-PRIN PIC 9(9)V99.
               10  WL-OVERDUE-PRIN     PIC 9(9)V99.
               10  WL-OVERDUE-INT      PIC 9(9)V99.
               10  WL-PENAL-DUE        PIC 9(7)V99.
               10  WL-ROI-ANNUAL       PIC 9(2)V99.
               10  WL-TENURE-MTHS      PIC 9(3).
               10  WL-EMI-AMT          PIC 9(9)V99.
               10  WL-EMI-DUE-DAY      PIC 9(2).
               10  WL-DISB-DATE        PIC X(8).
               10  WL-FIRST-EMI-DATE   PIC X(8).
               10  WL-MATURITY-DATE    PIC X(8).
               10  WL-LOAN-STATUS      PIC X(2).
               10  WL-SECURED-FLAG     PIC X(1).
               10  WL-COLLATERAL-VAL   PIC 9(9)V99.
               10  WL-LAST-PAID-DATE   PIC X(8).
               10  WL-OLDEST-DUE-DATE  PIC X(8).
               10  WL-DPD              PIC 9(4).
               10  WL-ASSET-CLASS      PIC X(3).
               10  WL-CLASS-DATE       PIC X(8).
               10  WL-NPA-DATE         PIC X(8).

       01  WS-SCHED-COUNT        PIC 9(6) VALUE 0.
       01  WS-SCHED-TABLE.
           05  WS-SCHED-ENTRY OCCURS 20000 TIMES INDEXED BY S-IDX.
               10  WS-S-LOAN-ID        PIC X(10).
               10  WS-S-INSTAL-NO      PIC 9(3).
               10  WS-S-DUE-DATE       PIC X(8).
               10  WS-S-OPEN-PRIN      PIC 9(9)V99.
               10  WS-S-EMI-AMT        PIC 9(9)V99.
               10  WS-S-PRIN-COMP      PIC 9(9)V99.
               10  WS-S-INT-COMP       PIC 9(9)V99.
               10  WS-S-PAID-AMT       PIC 9(9)V99.
               10  WS-S-PAID-DATE      PIC X(8).
               10  WS-S-STATUS         PIC X(1).
               10  WS-S-CLOSE-PRIN     PIC 9(9)V99.

       01  WS-RAW-LINE           PIC X(500).
       01  WS-LINE-LEN           PIC 9(4).
       01  WS-CHAR-IDX           PIC 9(4).
       01  WS-FLD-COUNT          PIC 9(3).
       01  WS-FLD-START          PIC 9(4).
       01  WS-FLD-LEN            PIC 9(4).
       01  WS-CLR-IDX            PIC 9(4).
       01  WS-FIELDS.
           05  WS-F OCCURS 30 TIMES PIC X(60).

       01  WS-TXN-ID             PIC X(13).
       01  WS-LOAN-ID            PIC X(10).
       01  WS-PAY-DATE           PIC X(8).
       01  WS-PAY-AMT            PIC 9(9)V99.
       01  WS-PAY-TYPE           PIC X(4).

       01  WS-LOAN-IDX           PIC 9(4) VALUE 0.
       01  WS-I                  PIC 9(6) VALUE 0.
       01  WS-J                  PIC 9(6) VALUE 0.

       01  WS-REM-AMT            PIC 9(9)V99.
       01  WS-ALLOC-PENAL        PIC 9(7)V99 VALUE 0.00.
       01  WS-ALLOC-INT          PIC 9(9)V99 VALUE 0.00.
       01  WS-ALLOC-PRIN         PIC 9(9)V99 VALUE 0.00.
       01  WS-INSTAL-INT-DUE     PIC 9(9)V99.
       01  WS-INSTAL-PRIN-DUE    PIC 9(9)V99.
       01  WS-PAY-INT-PART       PIC 9(9)V99.
       01  WS-PAY-PRIN-PART      PIC 9(9)V99.
       01  WS-TXN-STATUS         PIC X(8) VALUE "POSTED".

       01  WS-FMT-AMT1           PIC 9(9).99.
       01  WS-FMT-AMT2           PIC 9(9).99.
       01  WS-FMT-AMT3           PIC 9(9).99.
       01  WS-FMT-AMT4           PIC 9(9).99.
       01  WS-FMT-AMT5           PIC 9(9).99.
       01  WS-FMT-AMT6           PIC 9(9).99.
       01  WS-FMT-PENAL          PIC 9(7).99.
       01  WS-FMT-ROI            PIC 9(2).99.
       01  WS-FMT-EMI            PIC 9(9).99.
       01  WS-FMT-COLLAT         PIC 9(9).99.

       01  WS-SUCCESS-COUNT      PIC 9(5) VALUE 0.

       PROCEDURE DIVISION.
       0000-MAIN.
           DISPLAY "MSME LOANGUARD - REPAYMENT PROCESSING (Z/OS)"
           DISPLAY "---------------------------------------------"

           PERFORM 0500-READ-BUSINESS-DATE
           PERFORM 0600-LOAD-TXN-HISTORY
           PERFORM 0700-LOAD-LOANS
           PERFORM 0800-LOAD-SCHEDULE

           OPEN INPUT FEED-FILE
           IF FS-FEED NOT = "00"
               DISPLAY "WARNING: REPAYFD FILE NOT FOUND (RC=0)"
               MOVE 0 TO RETURN-CODE
               STOP RUN
           END-IF

           OPEN EXTEND REJECT-FILE
           IF FS-REJ NOT = "00"
               OPEN OUTPUT REJECT-FILE
           END-IF

           OPEN EXTEND TXN-FILE
           IF FS-TXN NOT = "00"
               OPEN OUTPUT TXN-FILE
           END-IF

           MOVE 'N' TO WS-EOF-FEED
           PERFORM UNTIL WS-EOF-FEED = 'Y'
               READ FEED-FILE
                   AT END
                       MOVE 'Y' TO WS-EOF-FEED
                   NOT AT END
                       IF REC-FEED NOT = SPACES
                           MOVE REC-FEED TO WS-RAW-LINE
                           PERFORM 8000-PARSE-FIELDS
                           PERFORM 1000-PROCESS-REPAYMENT-ROW
                       END-IF
               END-READ
           END-PERFORM

           CLOSE FEED-FILE
           CLOSE TXN-FILE
           CLOSE REJECT-FILE

           PERFORM 2000-UPDATE-OLDEST-DUE-DATES
           PERFORM 3000-SAVE-LOANS
           PERFORM 4000-SAVE-SCHEDULE

           DISPLAY " "
           DISPLAY "REPAYMENT RUN COMPLETE. PROCESSED: "
                   WS-SUCCESS-COUNT

           IF WS-HAS-WARNINGS = 'Y'
               MOVE 4 TO RETURN-CODE
               DISPLAY "COMPLETED WITH REJECTS / WARNINGS (RC=4)"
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

       0600-LOAD-TXN-HISTORY.
           OPEN INPUT TXN-FILE
           IF FS-TXN = "00"
               MOVE 'N' TO WS-EOF
               PERFORM UNTIL WS-EOF = 'Y'
                   READ TXN-FILE
                       AT END
                           MOVE 'Y' TO WS-EOF
                       NOT AT END
                           IF REC-TXN NOT = SPACES
                               MOVE REC-TXN TO WS-RAW-LINE
                               PERFORM 8000-PARSE-FIELDS
                               IF WS-FLD-COUNT >= 5
                                   IF WS-POSTED-COUNT >= 5000
                                       DISPLAY
                                         "FATAL: TXN TABLE OVERFLOW"
                                       MOVE 8 TO RETURN-CODE
                                       STOP RUN
                                   END-IF
                                   ADD 1 TO WS-POSTED-COUNT
                                   MOVE WS-F(1) TO
                                     WS-POSTED-TXN-ID(WS-POSTED-COUNT)
                                   MOVE WS-F(2) TO
                                     WS-POSTED-LOAN-ID(WS-POSTED-COUNT)
                                   COMPUTE
                                     WS-POSTED-AMT(WS-POSTED-COUNT) =
                                       FUNCTION NUMVAL(WS-F(5))
                               ELSE
                                   MOVE 'Y' TO WS-HAS-WARNINGS
                                   DISPLAY
                                     "WARNING: MALFORMED HISTORY RECORD"
                                     " (FIELDS < 5): " REC-TXN(1:20)
                               END-IF
                           END-IF
                   END-READ
               END-PERFORM
               CLOSE TXN-FILE
           ELSE
               IF FS-TXN = "05"
                   CLOSE TXN-FILE
               END-IF
           END-IF
           DISPLAY "LOADED POSTED TRANSACTIONS: " WS-POSTED-COUNT.

       0700-LOAD-LOANS.
           OPEN I-O LOAN-FILE
           IF FS-LOAN NOT = "00"
               OPEN INPUT LOAN-FILE
           END-IF

           IF FS-LOAN = "00"
               MOVE 'N' TO WS-EOF
               PERFORM UNTIL WS-EOF = 'Y'
                   READ LOAN-FILE NEXT
                       AT END
                           MOVE 'Y' TO WS-EOF
                       NOT AT END
                           IF REC-LOAN NOT = SPACES
                               MOVE REC-LOAN TO WS-RAW-LINE
                               PERFORM 8000-PARSE-FIELDS
                               IF WS-FLD-COUNT >= 24
                                   IF WS-LOAN-COUNT >= 1000
                                       DISPLAY
                                         "FATAL: LOAN TABLE OVERFLOW"
                                       MOVE 8 TO RETURN-CODE
                                       STOP RUN
                                   END-IF
                                   ADD 1 TO WS-LOAN-COUNT
                                   MOVE WS-LOAN-COUNT TO WS-I
                                   MOVE WS-F(1)  TO
                                       WL-LOAN-ID(WS-I)
                                   MOVE WS-F(2)  TO
                                       WL-BORROWER-ID(WS-I)
                                   MOVE WS-F(3)  TO
                                       WL-APP-ID(WS-I)
                                   MOVE WS-F(4)  TO
                                       WL-PRODUCT-CODE(WS-I)
                                   COMPUTE WL-SANCTION-AMT(WS-I) =
                                       FUNCTION NUMVAL(WS-F(5))
                                   COMPUTE WL-DISBURSED-AMT(WS-I) =
                                       FUNCTION NUMVAL(WS-F(6))
                                   COMPUTE WL-OUTSTANDING-PRIN(WS-I) =
                                       FUNCTION NUMVAL(WS-F(7))
                                   COMPUTE WL-OVERDUE-PRIN(WS-I) =
                                       FUNCTION NUMVAL(WS-F(8))
                                   COMPUTE WL-OVERDUE-INT(WS-I) =
                                       FUNCTION NUMVAL(WS-F(9))
                                   COMPUTE WL-PENAL-DUE(WS-I) =
                                       FUNCTION NUMVAL(WS-F(10))
                                   COMPUTE WL-ROI-ANNUAL(WS-I) =
                                       FUNCTION NUMVAL(WS-F(11))
                                   COMPUTE WL-TENURE-MTHS(WS-I) =
                                       FUNCTION NUMVAL(WS-F(12))
                                   COMPUTE WL-EMI-AMT(WS-I) =
                                       FUNCTION NUMVAL(WS-F(13))
                                   COMPUTE WL-EMI-DUE-DAY(WS-I) =
                                       FUNCTION NUMVAL(WS-F(14))
                                   MOVE WS-F(15) TO
                                       WL-DISB-DATE(WS-I)
                                   MOVE WS-F(16) TO
                                       WL-FIRST-EMI-DATE(WS-I)
                                   MOVE WS-F(17) TO
                                       WL-MATURITY-DATE(WS-I)
                                   MOVE WS-F(18) TO
                                       WL-LOAN-STATUS(WS-I)
                                   MOVE WS-F(19) TO
                                       WL-SECURED-FLAG(WS-I)
                                   COMPUTE WL-COLLATERAL-VAL(WS-I) =
                                       FUNCTION NUMVAL(WS-F(20))
                                   MOVE WS-F(21) TO
                                       WL-LAST-PAID-DATE(WS-I)
                                   MOVE WS-F(22) TO
                                       WL-OLDEST-DUE-DATE(WS-I)
                                   COMPUTE WL-DPD(WS-I) =
                                       FUNCTION NUMVAL(WS-F(23))
                                   MOVE WS-F(24) TO
                                       WL-ASSET-CLASS(WS-I)
                                   IF WS-FLD-COUNT >= 25
                                       MOVE WS-F(25) TO
                                           WL-CLASS-DATE(WS-I)
                                   END-IF
                                   IF WS-FLD-COUNT >= 26
                                       MOVE WS-F(26) TO
                                           WL-NPA-DATE(WS-I)
                                   END-IF
                               END-IF
                           END-IF
                   END-READ
               END-PERFORM
               CLOSE LOAN-FILE
           END-IF
           DISPLAY "LOADED LOAN ACCOUNTS: " WS-LOAN-COUNT.

       0800-LOAD-SCHEDULE.
           OPEN I-O SCHED-FILE
           IF FS-SCHED NOT = "00"
               OPEN INPUT SCHED-FILE
           END-IF

           IF FS-SCHED = "00"
               MOVE 'N' TO WS-EOF
               PERFORM UNTIL WS-EOF = 'Y'
                   READ SCHED-FILE NEXT
                       AT END
                           MOVE 'Y' TO WS-EOF
                       NOT AT END
                           IF REC-SCHED NOT = SPACES
                               MOVE REC-SCHED TO WS-RAW-LINE
                               PERFORM 8000-PARSE-FIELDS
                               IF WS-FLD-COUNT >= 10
                                   IF WS-SCHED-COUNT >= 20000
                                       DISPLAY
                                         "FATAL: SCHED TABLE OVERFLOW"
                                       MOVE 8 TO RETURN-CODE
                                       STOP RUN
                                   END-IF
                                   ADD 1 TO WS-SCHED-COUNT
                                   MOVE WS-SCHED-COUNT TO WS-I
                                   MOVE WS-F(1) TO
                                       WS-S-LOAN-ID(WS-I)
                                   COMPUTE WS-S-INSTAL-NO(WS-I) =
                                       FUNCTION NUMVAL(WS-F(2))
                                   MOVE WS-F(3) TO
                                       WS-S-DUE-DATE(WS-I)
                                   COMPUTE WS-S-OPEN-PRIN(WS-I) =
                                       FUNCTION NUMVAL(WS-F(4))
                                   COMPUTE WS-S-EMI-AMT(WS-I) =
                                       FUNCTION NUMVAL(WS-F(5))
                                   COMPUTE WS-S-PRIN-COMP(WS-I) =
                                       FUNCTION NUMVAL(WS-F(6))
                                   COMPUTE WS-S-INT-COMP(WS-I) =
                                       FUNCTION NUMVAL(WS-F(7))
                                   COMPUTE WS-S-PAID-AMT(WS-I) =
                                       FUNCTION NUMVAL(WS-F(8))
                                   MOVE WS-F(9) TO
                                       WS-S-PAID-DATE(WS-I)
                                   MOVE WS-F(10) TO
                                       WS-S-STATUS(WS-I)
                                   IF WS-FLD-COUNT >= 11
                                       COMPUTE WS-S-CLOSE-PRIN(WS-I) =
                                           FUNCTION NUMVAL(WS-F(11))
                                   END-IF
                               END-IF
                           END-IF
                   END-READ
               END-PERFORM
               CLOSE SCHED-FILE
           END-IF
           DISPLAY "LOADED SCHEDULE INSTALLMENTS: " WS-SCHED-COUNT.

       1000-PROCESS-REPAYMENT-ROW.
           IF WS-FLD-COUNT < 5
               MOVE 'Y' TO WS-HAS-WARNINGS
               DISPLAY "REJECTED: MALFORMED REPAYMENT ROW"
               EXIT PARAGRAPH
           END-IF

           MOVE WS-F(1) TO WS-TXN-ID
           MOVE WS-F(2) TO WS-LOAN-ID
           MOVE WS-F(3) TO WS-PAY-DATE
           COMPUTE WS-PAY-AMT = FUNCTION NUMVAL(WS-F(4))
           MOVE WS-F(5) TO WS-PAY-TYPE

           DISPLAY "--------------------------------------------------"
           DISPLAY "PROCESSING TXN: " WS-TXN-ID " LOAN: " WS-LOAN-ID
                   " AMT=" WS-PAY-AMT " TYPE=" WS-PAY-TYPE

           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-POSTED-COUNT
               IF WS-POSTED-TXN-ID(WS-I) = WS-TXN-ID
                   IF WS-POSTED-LOAN-ID(WS-I) = WS-LOAN-ID AND
                      WS-POSTED-AMT(WS-I) = WS-PAY-AMT
                       DISPLAY
                         "REJECTED: DUPLICATE PAYMENT TXN (L304): "
                           WS-TXN-ID
                   MOVE 'Y' TO WS-HAS-WARNINGS
                       PERFORM 9100-LOG-REJECT-L304
                   ELSE
                       DISPLAY
                         "REJECTED: TXN ID CONFLICT (L304C): "
                               WS-TXN-ID
                       MOVE 'Y' TO WS-HAS-WARNINGS
                       PERFORM 9100-LOG-REJECT-L304C
                   END-IF
                   EXIT PARAGRAPH
               END-IF
           END-PERFORM

           IF WS-PAY-AMT <= 0
               DISPLAY "REJECTED: INVALID PAY AMOUNT (L303): "
                       WS-PAY-AMT
               MOVE 'Y' TO WS-HAS-WARNINGS
               PERFORM 9100-LOG-REJECT-L303
               EXIT PARAGRAPH
           END-IF

           MOVE 0 TO WS-LOAN-IDX
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LOAN-COUNT
               IF WL-LOAN-ID(WS-I) = WS-LOAN-ID
                   MOVE WS-I TO WS-LOAN-IDX
               END-IF
           END-PERFORM

           IF WS-LOAN-IDX = 0
               DISPLAY "REJECTED: LOAN NOT FOUND (L301): " WS-LOAN-ID
               MOVE 'Y' TO WS-HAS-WARNINGS
               PERFORM 9100-LOG-REJECT-L301
               EXIT PARAGRAPH
           END-IF

           IF WL-LOAN-STATUS(WS-LOAN-IDX) = "CL"
               DISPLAY "REJECTED: LOAN CLOSED (L302): " WS-LOAN-ID
               MOVE 'Y' TO WS-HAS-WARNINGS
               PERFORM 9100-LOG-REJECT-L302
               EXIT PARAGRAPH
           END-IF

           MOVE WS-PAY-AMT TO WS-REM-AMT
           MOVE 0 TO WS-ALLOC-PENAL
           MOVE 0 TO WS-ALLOC-INT
           MOVE 0 TO WS-ALLOC-PRIN
           MOVE "POSTED" TO WS-TXN-STATUS

           IF WL-PENAL-DUE(WS-LOAN-IDX) > 0
               IF WS-REM-AMT >= WL-PENAL-DUE(WS-LOAN-IDX)
                   MOVE WL-PENAL-DUE(WS-LOAN-IDX) TO WS-ALLOC-PENAL
                   COMPUTE WS-REM-AMT =
                       WS-REM-AMT - WL-PENAL-DUE(WS-LOAN-IDX)
                   MOVE 0 TO WL-PENAL-DUE(WS-LOAN-IDX)
               ELSE
                   MOVE WS-REM-AMT TO WS-ALLOC-PENAL
                   COMPUTE WL-PENAL-DUE(WS-LOAN-IDX) =
                       WL-PENAL-DUE(WS-LOAN-IDX) - WS-REM-AMT
                   MOVE 0 TO WS-REM-AMT
               END-IF
           END-IF

           PERFORM VARYING WS-J FROM 1 BY 1
                   UNTIL WS-J > WS-SCHED-COUNT
               IF WS-S-LOAN-ID(WS-J) = WS-LOAN-ID AND
                  WS-S-STATUS(WS-J) NOT = "D" AND
                  WS-REM-AMT > 0

                   IF WS-S-PAID-AMT(WS-J) < WS-S-INT-COMP(WS-J)
                       COMPUTE WS-INSTAL-INT-DUE =
                           WS-S-INT-COMP(WS-J) - WS-S-PAID-AMT(WS-J)
                       IF WS-REM-AMT >= WS-INSTAL-INT-DUE
                           MOVE WS-INSTAL-INT-DUE TO WS-PAY-INT-PART
                       ELSE
                           MOVE WS-REM-AMT TO WS-PAY-INT-PART
                       END-IF
                       COMPUTE WS-ALLOC-INT =
                           WS-ALLOC-INT + WS-PAY-INT-PART
                       COMPUTE WS-REM-AMT =
                           WS-REM-AMT - WS-PAY-INT-PART
                       COMPUTE WS-S-PAID-AMT(WS-J) =
                           WS-S-PAID-AMT(WS-J) + WS-PAY-INT-PART
                   END-IF

                   IF WS-REM-AMT > 0 AND
                      WS-S-PAID-AMT(WS-J) < WS-S-EMI-AMT(WS-J)
                       COMPUTE WS-INSTAL-PRIN-DUE =
                           WS-S-EMI-AMT(WS-J) - WS-S-PAID-AMT(WS-J)
                       IF WS-REM-AMT >= WS-INSTAL-PRIN-DUE
                           MOVE WS-INSTAL-PRIN-DUE TO WS-PAY-PRIN-PART
                       ELSE
                           MOVE WS-REM-AMT TO WS-PAY-PRIN-PART
                       END-IF
                       COMPUTE WS-ALLOC-PRIN =
                           WS-ALLOC-PRIN + WS-PAY-PRIN-PART
                       COMPUTE WS-REM-AMT =
                           WS-REM-AMT - WS-PAY-PRIN-PART
                       COMPUTE WS-S-PAID-AMT(WS-J) =
                           WS-S-PAID-AMT(WS-J) + WS-PAY-PRIN-PART
                       COMPUTE WL-OUTSTANDING-PRIN(WS-LOAN-IDX) =
                           WL-OUTSTANDING-PRIN(WS-LOAN-IDX) -
                           WS-PAY-PRIN-PART
                   END-IF

                   MOVE WS-PAY-DATE TO WS-S-PAID-DATE(WS-J)
                   IF WS-S-PAID-AMT(WS-J) >= WS-S-EMI-AMT(WS-J)
                       MOVE "D" TO WS-S-STATUS(WS-J)
                       IF FUNCTION TRIM(WS-PAY-TYPE) = "PREP"
                           EXIT PERFORM
                       END-IF
                   ELSE
                       MOVE "T" TO WS-S-STATUS(WS-J)
                       MOVE "PARTIAL" TO WS-TXN-STATUS
                   END-IF
               END-IF
           END-PERFORM

           IF FUNCTION TRIM(WS-PAY-TYPE) = "PART"
               MOVE "PARTIAL" TO WS-TXN-STATUS
           END-IF

           IF FUNCTION TRIM(WS-PAY-TYPE) = "PREP" AND WS-REM-AMT > 0
               COMPUTE WS-ALLOC-PRIN = WS-ALLOC-PRIN + WS-REM-AMT
               COMPUTE WL-OUTSTANDING-PRIN(WS-LOAN-IDX) =
                   WL-OUTSTANDING-PRIN(WS-LOAN-IDX) - WS-REM-AMT
               MOVE 0 TO WS-REM-AMT
               DISPLAY "PART-PREPAYMENT APPLIED TO PRINCIPAL"
           END-IF

           IF FUNCTION TRIM(WS-PAY-TYPE) = "FCLS"
               IF WL-OUTSTANDING-PRIN(WS-LOAN-IDX) <= 0.01 AND
                  WL-PENAL-DUE(WS-LOAN-IDX) <= 0.01
                   MOVE 0 TO WL-OUTSTANDING-PRIN(WS-LOAN-IDX)
                   MOVE "CL" TO WL-LOAN-STATUS(WS-LOAN-IDX)
                   PERFORM VARYING WS-J FROM 1 BY 1
                           UNTIL WS-J > WS-SCHED-COUNT
                       IF WS-S-LOAN-ID(WS-J) = WS-LOAN-ID
                           MOVE "D" TO WS-S-STATUS(WS-J)
                       END-IF
                   END-PERFORM
                   DISPLAY "LOAN FORECLOSED: STATUS SET TO CL"
               ELSE
                   MOVE "PARTIAL" TO WS-TXN-STATUS
                   DISPLAY "FORECLOSURE INSUFFICIENT: MARKED PARTIAL"
               END-IF
           END-IF

           IF WS-ALLOC-PRIN + WS-ALLOC-INT + WS-ALLOC-PENAL < WS-PAY-AMT
              AND FUNCTION TRIM(WS-PAY-TYPE) NOT = "PREP"
              AND FUNCTION TRIM(WS-PAY-TYPE) NOT = "FCLS"
               MOVE "PARTIAL" TO WS-TXN-STATUS
           END-IF

           MOVE WS-PAY-DATE TO WL-LAST-PAID-DATE(WS-LOAN-IDX)

           PERFORM 1500-WRITE-TXN-RECORD

           IF WS-POSTED-COUNT >= 5000
               DISPLAY "FATAL: TXN TABLE OVERFLOW"
               MOVE 8 TO RETURN-CODE
               STOP RUN
           END-IF
           ADD 1 TO WS-POSTED-COUNT
           MOVE WS-TXN-ID TO
               WS-POSTED-TXN-ID(WS-POSTED-COUNT)
           MOVE WS-LOAN-ID TO
               WS-POSTED-LOAN-ID(WS-POSTED-COUNT)
           MOVE WS-PAY-AMT TO
               WS-POSTED-AMT(WS-POSTED-COUNT)

           ADD 1 TO WS-SUCCESS-COUNT
           DISPLAY "SUCCESS: POSTED " WS-TXN-ID
                   " PENAL=" WS-ALLOC-PENAL
                   " INT=" WS-ALLOC-INT
                   " PRIN=" WS-ALLOC-PRIN
                   " STATUS=" WS-TXN-STATUS.

       1500-WRITE-TXN-RECORD.
           MOVE WS-PAY-AMT TO WS-FMT-AMT1
           MOVE WS-ALLOC-PRIN TO WS-FMT-AMT2
           MOVE WS-ALLOC-INT TO WS-FMT-AMT3
           MOVE WS-ALLOC-PENAL TO WS-FMT-PENAL

           MOVE SPACES TO REC-TXN
           STRING FUNCTION TRIM(WS-TXN-ID) "|"
                  FUNCTION TRIM(WS-LOAN-ID) "|"
                  WS-PAY-DATE "|"
                  FUNCTION TRIM(WS-PAY-TYPE) "|"
                  WS-FMT-AMT1 "|"
                  WS-FMT-AMT2 "|"
                  WS-FMT-AMT3 "|"
                  WS-FMT-PENAL "|"
                  FUNCTION TRIM(WS-TXN-STATUS) "|REPAYMENT"
               DELIMITED BY SIZE INTO REC-TXN
           WRITE REC-TXN.

       2000-UPDATE-OLDEST-DUE-DATES.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LOAN-COUNT
               MOVE SPACES TO WL-OLDEST-DUE-DATE(WS-I)
               PERFORM VARYING WS-J FROM 1 BY 1
                       UNTIL WS-J > WS-SCHED-COUNT
                   IF WS-S-LOAN-ID(WS-J) = WL-LOAN-ID(WS-I) AND
                      WS-S-STATUS(WS-J) NOT = "D" AND
                      WL-OLDEST-DUE-DATE(WS-I) = SPACES
                       MOVE WS-S-DUE-DATE(WS-J)
                           TO WL-OLDEST-DUE-DATE(WS-I)
                   END-IF
               END-PERFORM
           END-PERFORM.

       3000-SAVE-LOANS.
           OPEN I-O LOAN-FILE
           IF FS-LOAN NOT = "00"
               OPEN OUTPUT LOAN-FILE
           END-IF

           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LOAN-COUNT
               MOVE WL-SANCTION-AMT(WS-I) TO WS-FMT-AMT1
               MOVE WL-DISBURSED-AMT(WS-I) TO WS-FMT-AMT2
               MOVE WL-OUTSTANDING-PRIN(WS-I) TO WS-FMT-AMT3
               MOVE WL-OVERDUE-PRIN(WS-I) TO WS-FMT-AMT4
               MOVE WL-OVERDUE-INT(WS-I) TO WS-FMT-AMT5
               MOVE WL-PENAL-DUE(WS-I) TO WS-FMT-PENAL
               MOVE WL-ROI-ANNUAL(WS-I) TO WS-FMT-ROI

               MOVE WL-EMI-AMT(WS-I) TO WS-FMT-EMI
               MOVE WL-COLLATERAL-VAL(WS-I) TO WS-FMT-COLLAT

               MOVE SPACES TO REC-LOAN
               STRING FUNCTION TRIM(WL-LOAN-ID(WS-I)) "|"
                      FUNCTION TRIM(WL-BORROWER-ID(WS-I)) "|"
                      FUNCTION TRIM(WL-APP-ID(WS-I)) "|"
                      FUNCTION TRIM(WL-PRODUCT-CODE(WS-I)) "|"
                      WS-FMT-AMT1 "|"
                      WS-FMT-AMT2 "|"
                      WS-FMT-AMT3 "|"
                      WS-FMT-AMT4 "|"
                      WS-FMT-AMT5 "|"
                      WS-FMT-PENAL "|"
                      WS-FMT-ROI "|"
                      WL-TENURE-MTHS(WS-I) "|"
                      WS-FMT-EMI "|"
                      WL-EMI-DUE-DAY(WS-I) "|"
                      WL-DISB-DATE(WS-I) "|"
                      WL-FIRST-EMI-DATE(WS-I) "|"
                      WL-MATURITY-DATE(WS-I) "|"
                      WL-LOAN-STATUS(WS-I) "|"
                      WL-SECURED-FLAG(WS-I) "|"
                      WS-FMT-COLLAT "|"
                      WL-LAST-PAID-DATE(WS-I) "|"
                      WL-OLDEST-DUE-DATE(WS-I) "|"
                      WL-DPD(WS-I) "|"
                      WL-ASSET-CLASS(WS-I) "|"
                      WL-CLASS-DATE(WS-I) "|"
                      WL-NPA-DATE(WS-I)
                   DELIMITED BY SIZE INTO REC-LOAN

               MOVE WL-LOAN-ID(WS-I) TO LA-LOAN-ID
               WRITE REC-LOAN
                   INVALID KEY
                       REWRITE REC-LOAN
               END-WRITE
           END-PERFORM
           CLOSE LOAN-FILE.

       4000-SAVE-SCHEDULE.
           OPEN I-O SCHED-FILE
           IF FS-SCHED NOT = "00"
               OPEN OUTPUT SCHED-FILE
           END-IF

           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-SCHED-COUNT
               MOVE WS-S-OPEN-PRIN(WS-I) TO WS-FMT-AMT1
               MOVE WS-S-EMI-AMT(WS-I) TO WS-FMT-AMT2
               MOVE WS-S-PRIN-COMP(WS-I) TO WS-FMT-AMT3
               MOVE WS-S-INT-COMP(WS-I) TO WS-FMT-AMT4
               MOVE WS-S-PAID-AMT(WS-I) TO WS-FMT-AMT5
               MOVE WS-S-CLOSE-PRIN(WS-I) TO WS-FMT-AMT6

               MOVE SPACES TO REC-SCHED
               STRING FUNCTION TRIM(WS-S-LOAN-ID(WS-I)) "|"
                      WS-S-INSTAL-NO(WS-I) "|"
                      WS-S-DUE-DATE(WS-I) "|"
                      WS-FMT-AMT1 "|"
                      WS-FMT-AMT2 "|"
                      WS-FMT-AMT3 "|"
                      WS-FMT-AMT4 "|"
                      WS-FMT-AMT5 "|"
                      WS-S-PAID-DATE(WS-I) "|"
                      WS-S-STATUS(WS-I) "|"
                      WS-FMT-AMT6
                   DELIMITED BY SIZE INTO REC-SCHED

               MOVE WS-S-LOAN-ID(WS-I) TO SR-LOAN-ID
               MOVE "|" TO SR-DELIM-1
               MOVE WS-S-INSTAL-NO(WS-I) TO SR-INST-NO
               WRITE REC-SCHED
                   INVALID KEY
                       REWRITE REC-SCHED
               END-WRITE
           END-PERFORM
           CLOSE SCHED-FILE.

       9100-LOG-REJECT-L304.
           MOVE SPACES TO REC-REJECT
           STRING FUNCTION TRIM(WS-TXN-ID) "|"
                  FUNCTION TRIM(WS-LOAN-ID)
                  "|L304|DUPLICATE_PAYMENT_TXN"
               DELIMITED BY SIZE INTO REC-REJECT
           WRITE REC-REJECT.

       9100-LOG-REJECT-L304C.
           MOVE SPACES TO REC-REJECT
           STRING FUNCTION TRIM(WS-TXN-ID) "|"
                  FUNCTION TRIM(WS-LOAN-ID)
                  "|L304C|TXN_ID_CONFLICT"
               DELIMITED BY SIZE INTO REC-REJECT
           WRITE REC-REJECT.

       9100-LOG-REJECT-L303.
           MOVE SPACES TO REC-REJECT
           STRING FUNCTION TRIM(WS-TXN-ID) "|"
                  FUNCTION TRIM(WS-LOAN-ID)
                  "|L303|INVALID_PAY_AMOUNT"
               DELIMITED BY SIZE INTO REC-REJECT
           WRITE REC-REJECT.

       9100-LOG-REJECT-L301.
           MOVE SPACES TO REC-REJECT
           STRING FUNCTION TRIM(WS-TXN-ID) "|"
                  FUNCTION TRIM(WS-LOAN-ID)
                  "|L301|LOAN_NOT_FOUND"
               DELIMITED BY SIZE INTO REC-REJECT
           WRITE REC-REJECT.

       9100-LOG-REJECT-L302.
           MOVE SPACES TO REC-REJECT
           STRING FUNCTION TRIM(WS-TXN-ID) "|"
                  FUNCTION TRIM(WS-LOAN-ID)
                  "|L302|LOAN_CLOSED"
               DELIMITED BY SIZE INTO REC-REJECT
           WRITE REC-REJECT.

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

       END PROGRAM LNREPAY.
