       IDENTIFICATION DIVISION.
       PROGRAM-ID. CIRCCHK.
      ******************************************************************
      * MSME LOANGUARD - MEMBER 3: CIRCULAR TRADING PATTERN DETECTOR   *
      * IDENTIFIES RECIPROCAL TRANSACTIONS WITHIN 10% VALUE TOLERANCE  *
      * NOTE: FLAGS A PATTERN REQUIRING REVIEW, NOT CONCLUSIVE FRAUD.  *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TXN-IN ASSIGN TO TRADETXN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-TXN.
           SELECT CIRC-OUT ASSIGN TO CIRCOUT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-CIRC.
           SELECT RPT-OUT ASSIGN TO RPT302
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-RPT.
       DATA DIVISION.
       FILE SECTION.
       FD  TXN-IN RECORDING MODE IS F.
       01  TXN-REC.
           05  TR-ENTITY-A             PIC X(15).
           05  TR-ENTITY-B             PIC X(15).
           05  TR-TURNOVER-AB          PIC 9(9)V99.
           05  TR-TURNOVER-BA          PIC 9(9)V99.
           05  FILLER                  PIC X(460).

       FD  CIRC-OUT RECORDING MODE IS F.
       01  CIRC-REC                    PIC X(512).

       FD  RPT-OUT RECORDING MODE IS F.
       01  RPT-REC                     PIC X(132).

       WORKING-STORAGE SECTION.
       01  WS-DISPLAY-AMOUNTS.
           05  WS-TXT-AB               PIC 9(9).99.
           05  WS-TXT-BA               PIC 9(9).99.
           05  WS-TXT-DIFF             PIC 9(9).99.
           05  WS-TXT-RATIO            PIC 9(3).99.
           05  WS-DISP-AB              PIC ZZZZZZZ9.99.
           05  WS-DISP-BA              PIC ZZZZZZZ9.99.
           05  WS-DISP-RATIO           PIC ZZ9.99.
       01  FS-TXN                      PIC XX VALUE "00".
       01  FS-CIRC                     PIC XX VALUE "00".
       01  FS-RPT                      PIC XX VALUE "00".
       01  WS-EOF                      PIC X VALUE "N".

       01  WS-CALCS.
           05  WS-DIFF                 PIC 9(9)V99.
           05  WS-MAX                  PIC 9(9)V99.
           05  WS-RATIO                PIC 9(3)V99.
           05  WS-CIRCULAR-FLAG        PIC X.
           05  WS-TOTAL-PAIRS          PIC 9(6) VALUE 0.
           05  WS-FLAGGED-PAIRS        PIC 9(6) VALUE 0.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT TXN-IN
           OPEN OUTPUT CIRC-OUT RPT-OUT

           PERFORM 8000-PRINT-HEADER

           PERFORM UNTIL WS-EOF = "Y"
               READ TXN-IN
                   AT END
                       MOVE "Y" TO WS-EOF
                   NOT AT END
                       ADD 1 TO WS-TOTAL-PAIRS
                       PERFORM 1000-EVALUATE-PAIR
               END-READ
           END-PERFORM

           CLOSE TXN-IN CIRC-OUT RPT-OUT
           DISPLAY "CIRCCHK: EVALUATED " WS-TOTAL-PAIRS
                   " COUNTERPARTY PAIRS."
           DISPLAY "CIRCCHK: FLAGGED " WS-FLAGGED-PAIRS
                   " CIRCULAR CANDIDATES."
           MOVE 0 TO RETURN-CODE
           GOBACK.

       1000-EVALUATE-PAIR.
           MOVE "N" TO WS-CIRCULAR-FLAG
           MOVE 0 TO WS-RATIO

           IF TR-TURNOVER-AB > 0 AND TR-TURNOVER-BA > 0
               IF TR-TURNOVER-AB >= TR-TURNOVER-BA
                   COMPUTE WS-DIFF = TR-TURNOVER-AB - TR-TURNOVER-BA
                   MOVE TR-TURNOVER-AB TO WS-MAX
               ELSE
                   COMPUTE WS-DIFF = TR-TURNOVER-BA - TR-TURNOVER-AB
                   MOVE TR-TURNOVER-BA TO WS-MAX
               END-IF

               COMPUTE WS-RATIO = (WS-DIFF * 100) / WS-MAX

      * 10% TOLERANCE THRESHOLD
               IF WS-RATIO <= 10.00
                   MOVE "Y" TO WS-CIRCULAR-FLAG
                   ADD 1 TO WS-FLAGGED-PAIRS
               END-IF
           END-IF

      * WRITE OUT CIRCULAR DATA RECORD
           MOVE TR-TURNOVER-AB TO WS-TXT-AB
           MOVE TR-TURNOVER-BA TO WS-TXT-BA
           MOVE WS-DIFF        TO WS-TXT-DIFF
           MOVE WS-RATIO       TO WS-TXT-RATIO
           INITIALIZE CIRC-REC
           STRING TR-ENTITY-A DELIMITED BY SIZE
                  "|" TR-ENTITY-B DELIMITED BY SIZE
                  "|" WS-TXT-AB DELIMITED BY SIZE
                  "|" WS-TXT-BA DELIMITED BY SIZE
                  "|" WS-TXT-DIFF DELIMITED BY SIZE
                  "|" WS-TXT-RATIO DELIMITED BY SIZE
                  "|" WS-CIRCULAR-FLAG DELIMITED BY SIZE
                  INTO CIRC-REC
           WRITE CIRC-REC

      * WRITE REPORT RECORD IF FLAGGED
           IF WS-CIRCULAR-FLAG = "Y"
               MOVE TR-TURNOVER-AB TO WS-DISP-AB
               MOVE TR-TURNOVER-BA TO WS-DISP-BA
               MOVE WS-RATIO       TO WS-DISP-RATIO
               INITIALIZE RPT-REC
               STRING TR-ENTITY-A "  "
                      TR-ENTITY-B "  "
                      WS-DISP-AB "  "
                      WS-DISP-BA "  "
                      WS-DISP-RATIO "%      "
                      "POTENTIAL CIRCULAR PATTERN"
                      DELIMITED BY SIZE INTO RPT-REC
               WRITE RPT-REC
           END-IF.

       8000-PRINT-HEADER.
           MOVE "MSME LOANGUARD - RPT302: CIRCULAR TRADING AUDIT"
               TO RPT-REC
           WRITE RPT-REC
           MOVE ALL "-" TO RPT-REC
           WRITE RPT-REC
           STRING "ENTITY A GSTIN   ENTITY B GSTIN   "
                  "TURNOVER A->B   TURNOVER B->A   "
                  "VARIANCE  AUDIT CLASSIFICATION"
               DELIMITED BY SIZE INTO RPT-REC
           WRITE RPT-REC
           MOVE ALL "-" TO RPT-REC
           WRITE RPT-REC.
