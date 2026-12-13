       IDENTIFICATION DIVISION.
       PROGRAM-ID. RPT202.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT LOAN-MASTER-FILE ASSIGN TO "LOANMST"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS LA-LOAN-ID
               FILE STATUS IS FS-LMST.

           SELECT REPORT-FILE ASSIGN TO "RPT202"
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
       01  WS-TOTAL-OUTSTAND     PIC 9(11)V99 VALUE 0.
       01  WS-TOTAL-OVERDUE-P    PIC 9(11)V99 VALUE 0.
       01  WS-TOTAL-OVERDUE-I    PIC 9(11)V99 VALUE 0.
       01  WS-TOTAL-PENAL        PIC 9(9)V99 VALUE 0.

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
           05  FILLER            PIC X(8)  VALUE "RPT202  ".
           05  FILLER            PIC X(30) VALUE
               "  MSME LOANGUARD - COLLECTION".
           05  FILLER            PIC X(30) VALUE
               "S & OVERDUE AGEING REPORT   ".
           05  FILLER            PIC X(35) VALUE SPACES.
           05  FILLER            PIC X(6)  VALUE "PAGE: ".
           05  R-PAGE            PIC ZZ9.
           05  FILLER            PIC X(10) VALUE SPACES.

       01  RPT-HEADER-2.
           05  FILLER            PIC X(132) VALUE ALL "=".

       01  RPT-HEADER-3.
           05  FILLER            PIC X(12) VALUE "LOAN ID     ".
           05  FILLER            PIC X(12) VALUE "BORROWER ID ".
           05  FILLER            PIC X(17) VALUE " OUTSTANDING PRIN".
           05  FILLER            PIC X(15) VALUE "   OVERDUE PRIN".
           05  FILLER            PIC X(15) VALUE "    OVERDUE INT".
           05  FILLER            PIC X(13) VALUE "    PENAL DUE".
           05  FILLER            PIC X(12) VALUE " OLDEST DUE ".
           05  FILLER            PIC X(7)  VALUE " DPD  ".
           05  FILLER            PIC X(6)  VALUE "CLASS ".
           05  FILLER            PIC X(6)  VALUE "STAT  ".
           05  FILLER            PIC X(17) VALUE SPACES.

       01  RPT-HEADER-4.
           05  FILLER            PIC X(132) VALUE ALL "-".

       01  RPT-DETAIL.
           05  D-LOAN-ID         PIC X(10).
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-BRW-ID          PIC X(10).
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-OUTSTAND-PRIN   PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-OVERDUE-PRIN    PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-OVERDUE-INT     PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-PENAL-DUE       PIC Z,ZZZ,ZZ9.99.
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-OLDEST-DUE      PIC X(8).
           05  FILLER            PIC X(2)  VALUE SPACES.
           05  D-DPD             PIC ZZZ9.
           05  FILLER            PIC X(3)  VALUE SPACES.
           05  D-ASSET-CLASS     PIC X(3).
           05  FILLER            PIC X(3)  VALUE SPACES.
           05  D-STAT            PIC X(2).
           05  FILLER            PIC X(17) VALUE SPACES.

       01  RPT-FOOTER.
           05  FILLER            PIC X(132) VALUE ALL "=".

       01  RPT-TOTALS-1.
           05  FILLER            PIC X(15) VALUE "TOTAL ACCOUNTS:".
           05  T-LOAN-COUNT      PIC ZZZ,ZZ9.
           05  FILLER            PIC X(20) VALUE
               "  TOTAL OUTSTANDING:".
           05  T-OUTSTAND-SUM    PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER            PIC X(17) VALUE
               "   TOTAL OVERDUE:".
           05  T-OVERDUE-SUM     PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER            PIC X(37) VALUE SPACES.

       01  RPT-TOTALS-2.
           05  FILLER            PIC X(35) VALUE SPACES.
           05  FILLER            PIC X(21) VALUE
               "  TOTAL PENAL CHARGES".
           05  FILLER            PIC X(2)  VALUE ": ".
           05  T-PENAL-SUM       PIC Z,ZZZ,ZZ9.99.
           05  FILLER            PIC X(63) VALUE SPACES.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT LOAN-MASTER-FILE
           IF FS-LMST NOT = "00"
               DISPLAY "RPT202 ERROR: UNABLE TO OPEN LOANMST: "
                       FS-LMST
               MOVE 8 TO RETURN-CODE
               STOP RUN
           END-IF

           OPEN OUTPUT REPORT-FILE
           IF FS-RPT NOT = "00"
               DISPLAY "RPT202 ERROR: UNABLE TO OPEN RPT202: "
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
           DISPLAY "RPT202 REPORT GENERATION COMPLETE (RC=0)"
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
           IF WS-FLD-COUNT < 24
               EXIT PARAGRAPH
           END-IF

           INITIALIZE RPT-DETAIL
           MOVE WS-F(1) TO D-LOAN-ID
           MOVE WS-F(2) TO D-BRW-ID
           COMPUTE D-OUTSTAND-PRIN = FUNCTION NUMVAL(WS-F(7))
           COMPUTE D-OVERDUE-PRIN = FUNCTION NUMVAL(WS-F(8))
           COMPUTE D-OVERDUE-INT = FUNCTION NUMVAL(WS-F(9))
           COMPUTE D-PENAL-DUE = FUNCTION NUMVAL(WS-F(10))
           MOVE WS-F(18) TO D-STAT
           MOVE WS-F(22) TO D-OLDEST-DUE
           COMPUTE D-DPD = FUNCTION NUMVAL(WS-F(23))
           MOVE WS-F(24) TO D-ASSET-CLASS

           ADD 1 TO WS-TOTAL-LOANS
           COMPUTE WS-TOTAL-OUTSTAND =
               WS-TOTAL-OUTSTAND + FUNCTION NUMVAL(WS-F(7))
           COMPUTE WS-TOTAL-OVERDUE-P =
               WS-TOTAL-OVERDUE-P + FUNCTION NUMVAL(WS-F(8))
           COMPUTE WS-TOTAL-OVERDUE-I =
               WS-TOTAL-OVERDUE-I + FUNCTION NUMVAL(WS-F(9))
           COMPUTE WS-TOTAL-PENAL =
               WS-TOTAL-PENAL + FUNCTION NUMVAL(WS-F(10))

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

           MOVE WS-TOTAL-LOANS    TO T-LOAN-COUNT
           MOVE WS-TOTAL-OUTSTAND TO T-OUTSTAND-SUM
           COMPUTE WS-TOTAL-OVERDUE-P =
               WS-TOTAL-OVERDUE-P + WS-TOTAL-OVERDUE-I
           MOVE WS-TOTAL-OVERDUE-P TO T-OVERDUE-SUM
           MOVE " " TO RPT-CC
           MOVE RPT-TOTALS-1 TO RPT-LINE
           WRITE RPT-REC

           MOVE WS-TOTAL-PENAL TO T-PENAL-SUM
           MOVE " " TO RPT-CC
           MOVE RPT-TOTALS-2 TO RPT-LINE
           WRITE RPT-REC

           MOVE " " TO RPT-CC
           MOVE RPT-FOOTER TO RPT-LINE
           WRITE RPT-REC.

       END PROGRAM RPT202.
