       IDENTIFICATION DIVISION.
       PROGRAM-ID. RPT201.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT LOAN-MASTER-FILE ASSIGN TO "LOANMST"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS LA-LOAN-ID
               FILE STATUS IS FS-LMST.

           SELECT REPORT-FILE ASSIGN TO "RPT201"
               FILE STATUS IS FS-RPT.

       DATA DIVISION.
       FILE SECTION.
       FD  LOAN-MASTER-FILE.
       01  LMST-RAW-REC.
           05  LA-LOAN-ID        PIC X(10).
           05  LA-REST           PIC X(340).

       FD  REPORT-FILE
           RECORDING MODE IS F.
       01  RPT-REC.
           05  RPT-CC            PIC X.
           05  RPT-LINE          PIC X(132).

       WORKING-STORAGE SECTION.
       01  FS-LMST               PIC X(2).
       01  FS-RPT                PIC X(2).

       01  WS-EOF                PIC X VALUE "N".
       01  WS-PAGE-NO            PIC 9(3) VALUE 1.

       01  WS-TOTAL-LOANS        PIC 9(6) VALUE 0.
       01  WS-TOTAL-DISB         PIC 9(11)V99 VALUE 0.
       01  WS-TOTAL-COLLAT       PIC 9(11)V99 VALUE 0.

       01  WS-FIELDS.
           05  WS-F OCCURS 30 TIMES PIC X(50).

       01  WS-RAW-LINE           PIC X(350).
       01  WS-LINE-LEN           PIC 9(4).
       01  WS-CHAR-IDX           PIC 9(4).
       01  WS-FLD-COUNT          PIC 9(3).
       01  WS-FLD-START          PIC 9(4).
       01  WS-FLD-LEN            PIC 9(4).

       01  RPT-HEADER-1.
           05  FILLER            PIC X(10) VALUE "REPORT ID:".
           05  FILLER            PIC X(8)  VALUE "RPT201  ".
           05  FILLER            PIC X(30) VALUE
               "  MSME LOANGUARD - PORTFOLIO".
           05  FILLER            PIC X(30) VALUE
               " & DISBURSEMENT REGISTER    ".
           05  FILLER            PIC X(35) VALUE SPACES.
           05  FILLER            PIC X(6)  VALUE "PAGE: ".
           05  R-PAGE            PIC ZZ9.
           05  FILLER            PIC X(10) VALUE SPACES.

       01  RPT-HEADER-2.
           05  FILLER            PIC X(132) VALUE ALL "=".

       01  RPT-HEADER-3.
           05  FILLER            PIC X(12) VALUE "LOAN ID     ".
           05  FILLER            PIC X(12) VALUE "BORROWER ID ".
           05  FILLER            PIC X(12) VALUE "APP ID      ".
           05  FILLER            PIC X(6)  VALUE "PROD  ".
           05  FILLER            PIC X(10) VALUE "DISB DATE ".
           05  FILLER            PIC X(16) VALUE "   SANCTION AMT ".
           05  FILLER            PIC X(16) VALUE "  DISBURSED AMT ".
           05  FILLER            PIC X(8)  VALUE " ROI(%) ".
           05  FILLER            PIC X(6)  VALUE "TENURE".
           05  FILLER            PIC X(6)  VALUE "STAT  ".
           05  FILLER            PIC X(16) VALUE " COLLATERAL VAL ".
           05  FILLER            PIC X(12) VALUE SPACES.

       01  RPT-HEADER-4.
           05  FILLER            PIC X(132) VALUE ALL "-".

       01  RPT-DETAIL.
           05  D-LOAN-ID         PIC X(10).
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-BRW-ID          PIC X(10).
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-APP-ID          PIC X(10).
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-PROD            PIC X(4).
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-DISB-DATE       PIC X(8).
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-SANCTION-AMT    PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-DISBURSED-AMT   PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-ROI             PIC Z9.99.
           05  FILLER            PIC X(2)  VALUE "% ".
           05  D-TENURE          PIC ZZ9.
           05  FILLER            PIC X(3)  VALUE "M  ".
           05  D-STAT            PIC X(2).
           05  FILLER            PIC X(4)  VALUE SPACES.
           05  D-COLLATERAL      PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER            PIC X(12) VALUE SPACES.

       01  RPT-FOOTER.
           05  FILLER            PIC X(132) VALUE ALL "=".

       01  RPT-TOTALS.
           05  FILLER            PIC X(15) VALUE "TOTAL LOANS   :".
           05  T-LOAN-COUNT      PIC ZZZ,ZZ9.
           05  FILLER            PIC X(22) VALUE
               "  TOTAL DISBURSED AMT:".
           05  T-DISB-SUM        PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER            PIC X(23) VALUE
               "   TOTAL COLLATERAL   :".
           05  T-COLLAT-SUM      PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER            PIC X(26) VALUE SPACES.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT LOAN-MASTER-FILE
           IF FS-LMST NOT = "00"
               DISPLAY "RPT201 ERROR: UNABLE TO OPEN LOANMST: "
                       FS-LMST
               MOVE 8 TO RETURN-CODE
               STOP RUN
           END-IF

           OPEN OUTPUT REPORT-FILE
           IF FS-RPT NOT = "00"
               DISPLAY "RPT201 ERROR: UNABLE TO OPEN RPT201: "
                       FS-RPT
               CLOSE LOAN-MASTER-FILE
               MOVE 8 TO RETURN-CODE
               STOP RUN
           END-IF

           PERFORM 1000-PRINT-HEADERS

           PERFORM UNTIL WS-EOF = "Y"
               READ LOAN-MASTER-FILE INTO WS-RAW-LINE
                   AT END
                       MOVE "Y" TO WS-EOF
                   NOT AT END
                       PERFORM 2000-PROCESS-RECORD
               END-READ
           END-PERFORM

           PERFORM 3000-PRINT-TOTALS

           CLOSE LOAN-MASTER-FILE
           CLOSE REPORT-FILE
           DISPLAY "RPT201 REPORT GENERATION COMPLETE (RC=0)"
           MOVE 0 TO RETURN-CODE
           STOP RUN.

       1000-PRINT-HEADERS.
           MOVE WS-PAGE-NO TO R-PAGE
           MOVE "1" TO RPT-CC
           MOVE RPT-HEADER-1 TO RPT-LINE
           WRITE RPT-REC

           MOVE " " TO RPT-CC
           MOVE RPT-HEADER-2 TO RPT-LINE
           WRITE RPT-REC

           MOVE " " TO RPT-CC
           MOVE RPT-HEADER-3 TO RPT-LINE
           WRITE RPT-REC

           MOVE " " TO RPT-CC
           MOVE RPT-HEADER-4 TO RPT-LINE
           WRITE RPT-REC.

       2000-PROCESS-RECORD.
           IF WS-RAW-LINE = SPACES
               EXIT PARAGRAPH
           END-IF
           PERFORM 2100-PARSE-FIELDS
           IF WS-FLD-COUNT < 20
               EXIT PARAGRAPH
           END-IF

           INITIALIZE RPT-DETAIL
           MOVE WS-F(1) TO D-LOAN-ID
           MOVE WS-F(2) TO D-BRW-ID
           MOVE WS-F(3) TO D-APP-ID
           MOVE WS-F(4) TO D-PROD
           COMPUTE D-SANCTION-AMT = FUNCTION NUMVAL(WS-F(5))
           COMPUTE D-DISBURSED-AMT = FUNCTION NUMVAL(WS-F(6))
           COMPUTE D-ROI = FUNCTION NUMVAL(WS-F(11))
           COMPUTE D-TENURE = FUNCTION NUMVAL(WS-F(12))
           MOVE WS-F(15) TO D-DISB-DATE
           MOVE WS-F(18) TO D-STAT
           COMPUTE D-COLLATERAL = FUNCTION NUMVAL(WS-F(20))

           ADD 1 TO WS-TOTAL-LOANS
           COMPUTE WS-TOTAL-DISB =
               WS-TOTAL-DISB + FUNCTION NUMVAL(WS-F(6))
           COMPUTE WS-TOTAL-COLLAT =
               WS-TOTAL-COLLAT + FUNCTION NUMVAL(WS-F(20))

           MOVE " " TO RPT-CC
           MOVE RPT-DETAIL TO RPT-LINE
           WRITE RPT-REC.

       2100-PARSE-FIELDS.
           INITIALIZE WS-FIELDS
           MOVE 1 TO WS-FLD-COUNT
           MOVE 1 TO WS-FLD-START
           COMPUTE WS-LINE-LEN =
               FUNCTION LENGTH(FUNCTION TRIM(WS-RAW-LINE, TRAILING))
           PERFORM VARYING WS-CHAR-IDX FROM 1 BY 1
               UNTIL WS-CHAR-IDX > WS-LINE-LEN
               IF WS-RAW-LINE(WS-CHAR-IDX:1) = "|"
                   COMPUTE WS-FLD-LEN = WS-CHAR-IDX - WS-FLD-START
                   IF WS-FLD-LEN > 0
                       MOVE WS-RAW-LINE(WS-FLD-START:WS-FLD-LEN)
                           TO WS-F(WS-FLD-COUNT)
                   END-IF
                   ADD 1 TO WS-FLD-COUNT
                   COMPUTE WS-FLD-START = WS-CHAR-IDX + 1
               END-IF
           END-PERFORM
           IF WS-FLD-START <= WS-LINE-LEN
               COMPUTE WS-FLD-LEN =
                   WS-LINE-LEN - WS-FLD-START + 1
               MOVE WS-RAW-LINE(WS-FLD-START:WS-FLD-LEN)
                   TO WS-F(WS-FLD-COUNT)
           END-IF.

       3000-PRINT-TOTALS.
           MOVE " " TO RPT-CC
           MOVE RPT-FOOTER TO RPT-LINE
           WRITE RPT-REC

           MOVE WS-TOTAL-LOANS  TO T-LOAN-COUNT
           MOVE WS-TOTAL-DISB   TO T-DISB-SUM
           MOVE WS-TOTAL-COLLAT TO T-COLLAT-SUM
           MOVE " " TO RPT-CC
           MOVE RPT-TOTALS TO RPT-LINE
           WRITE RPT-REC

           MOVE " " TO RPT-CC
           MOVE RPT-FOOTER TO RPT-LINE
           WRITE RPT-REC.

       END PROGRAM RPT201.
