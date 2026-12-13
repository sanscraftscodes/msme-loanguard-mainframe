       IDENTIFICATION DIVISION.
       PROGRAM-ID. ITCRISK.
      ******************************************************************
      * MSME LOANGUARD - MEMBER 3: HARD ITC AT RISK & SUPPLIER SCORING *
      * CALCULATES EXPOSURE, CHECKS CANCELLATIONS, ASSIGNS RISK TIER   *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT RECON-IN ASSIGN TO RECONIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-RECON.
           SELECT SUPP-IN ASSIGN TO SUPPMST
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-SUPP.
           SELECT RISK-OUT ASSIGN TO SUPPRISK
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-RISK.
           SELECT RPT-OUT ASSIGN TO RPT301
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-RPT.
       DATA DIVISION.
       FILE SECTION.
       FD  RECON-IN RECORDING MODE IS F.
       01  RECON-IN-REC                PIC X(512).

       FD  SUPP-IN RECORDING MODE IS F.
       01  SUPP-MST-REC.
           05  SM-GSTIN                PIC X(15).
           05  SM-NAME                 PIC X(40).
           05  SM-FILING-STATUS        PIC X(10).
           05  SM-CANCELLED-FLAG       PIC X(1).
           05  SM-CANCEL-DATE          PIC X(8).
           05  FILLER                  PIC X(438).

       FD  RISK-OUT RECORDING MODE IS F.
       01  RISK-OUT-REC                PIC X(512).

       FD  RPT-OUT RECORDING MODE IS F.
       01  RPT-REC                     PIC X(132).

       WORKING-STORAGE SECTION.
       01  FS-RECON                    PIC XX VALUE "00".
       01  FS-SUPP                     PIC XX VALUE "00".
       01  FS-RISK                     PIC XX VALUE "00".
       01  FS-RPT                      PIC XX VALUE "00".

       01  WS-EOF-RECON                PIC X VALUE "N".
       01  WS-EOF-SUPP                 PIC X VALUE "N".

       01  WS-SUPP-TABLE.
           05  WS-SUPP-ENTRY OCCURS 500 TIMES
               INDEXED BY SUPP-IDX.
               10  WS-ST-GSTIN         PIC X(15).
               10  WS-ST-NAME          PIC X(40).
               10  WS-ST-CANCELLED     PIC X(1).
               10  WS-ST-CANCEL-DATE   PIC X(8).
               10  WS-ST-TOT-INVS      PIC 9(6) VALUE 0.
               10  WS-ST-MATCH-INVS    PIC 9(6) VALUE 0.
               10  WS-ST-MIS-INVS      PIC 9(6) VALUE 0.
               10  WS-ST-CLAIMED-ITC   PIC 9(9)V99 VALUE 0.
               10  WS-ST-RISK-ITC      PIC 9(9)V99 VALUE 0.
               10  WS-ST-SCORE         PIC 9(3) VALUE 0.
               10  WS-ST-BAND          PIC X(6) VALUE "LOW   ".

       01  WS-SUPP-COUNT               PIC 9(4) VALUE 0.
       01  WS-SEARCH-IDX               PIC 9(4).
       01  WS-FOUND                    PIC X.

       01  WS-PARSED-FIELDS.
           05  PF-RECIP-GSTIN          PIC X(15).
           05  PF-SUPP-GSTIN           PIC X(15).
           05  PF-INV-NUM              PIC X(16).
           05  PF-INV-DATE             PIC X(8).
           05  PF-PRD                  PIC X(6).
           05  PF-PR-TAXABLE           PIC 9(9)V99.
           05  PF-PR-TAX               PIC 9(9)V99.
           05  PF-PR-ITC               PIC 9(9)V99.
           05  PF-2B-TAXABLE           PIC 9(9)V99.
           05  PF-2B-TAX               PIC 9(9)V99.
           05  PF-2B-ITC               PIC 9(9)V99.
           05  PF-STATUS               PIC X(15).
           05  PF-DAYS-DIFF            PIC S9(3).
           05  PF-ITC-AT-RISK          PIC 9(9)V99.
           05  PF-REASON-CODE          PIC X(6).

       01  WS-PAGE-NO                  PIC 9(3) VALUE 1.
       01  WS-LINE-NO                  PIC 9(2) VALUE 99.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT RECON-IN SUPP-IN
           OPEN OUTPUT RISK-OUT RPT-OUT

      * LOAD SUPPLIER MASTER INTO MEMORY TABLE
           PERFORM 1000-LOAD-SUPPLIERS

      * PROCESS RECONCILIATION RECORDS AGAINST SUPPLIER STATS
           PERFORM UNTIL WS-EOF-RECON = "Y"
               READ RECON-IN
                   AT END
                       MOVE "Y" TO WS-EOF-RECON
                   NOT AT END
                       PERFORM 2000-ACCUMULATE-RECON
               END-READ
           END-PERFORM

      * COMPUTE SUPPLIER RISK TIERS & EMIT OUTPUT
           PERFORM 3000-EVALUATE-SUPPLIERS

           CLOSE RECON-IN SUPP-IN RISK-OUT RPT-OUT
           DISPLAY "ITCRISK: COMPLETED PROCESSING " WS-SUPP-COUNT
                   " SUPPLIERS."
           MOVE 0 TO RETURN-CODE
           GOBACK.

       1000-LOAD-SUPPLIERS.
           PERFORM UNTIL WS-EOF-SUPP = "Y" OR WS-SUPP-COUNT >= 500
               READ SUPP-IN
                   AT END
                       MOVE "Y" TO WS-EOF-SUPP
                   NOT AT END
                       ADD 1 TO WS-SUPP-COUNT
                       SET SUPP-IDX TO WS-SUPP-COUNT
                       MOVE SM-GSTIN          TO WS-ST-GSTIN(SUPP-IDX)
                       MOVE SM-NAME           TO WS-ST-NAME(SUPP-IDX)
                       MOVE SM-CANCELLED-FLAG TO
                            WS-ST-CANCELLED(SUPP-IDX)
                       MOVE SM-CANCEL-DATE    TO
                            WS-ST-CANCEL-DATE(SUPP-IDX)
               END-READ
           END-PERFORM.

       2000-ACCUMULATE-RECON.
           MOVE RECON-IN-REC(16:15) TO PF-SUPP-GSTIN
           MOVE RECON-IN-REC(95:15) TO PF-STATUS

      * FIND SUPPLIER IN TABLE
           MOVE "N" TO WS-FOUND
           PERFORM VARYING WS-SEARCH-IDX FROM 1 BY 1
               UNTIL WS-SEARCH-IDX > WS-SUPP-COUNT OR WS-FOUND = "Y"
               IF WS-ST-GSTIN(WS-SEARCH-IDX) = PF-SUPP-GSTIN
                   MOVE "Y" TO WS-FOUND
                   SET SUPP-IDX TO WS-SEARCH-IDX
                   ADD 1 TO WS-ST-TOT-INVS(SUPP-IDX)
                   IF PF-STATUS = "MATCHED"
                       ADD 1 TO WS-ST-MATCH-INVS(SUPP-IDX)
                   ELSE
                       ADD 1 TO WS-ST-MIS-INVS(SUPP-IDX)
                   END-IF
               END-IF
           END-PERFORM.

       3000-EVALUATE-SUPPLIERS.
           PERFORM 8000-PRINT-HEADER
           PERFORM VARYING WS-SEARCH-IDX FROM 1 BY 1
               UNTIL WS-SEARCH-IDX > WS-SUPP-COUNT
               SET SUPP-IDX TO WS-SEARCH-IDX

      * CALCULATE SCORE BASED ON MISMATCH RATE & CANCEL STATUS
               IF WS-ST-CANCELLED(SUPP-IDX) = "Y"
                   MOVE 100 TO WS-ST-SCORE(SUPP-IDX)
                   MOVE "HIGH  " TO WS-ST-BAND(SUPP-IDX)
               ELSE
                   IF WS-ST-TOT-INVS(SUPP-IDX) > 0
                       COMPUTE WS-ST-SCORE(SUPP-IDX) =
                           (WS-ST-MIS-INVS(SUPP-IDX) * 100) /
                            WS-ST-TOT-INVS(SUPP-IDX)
                   ELSE
                       MOVE 0 TO WS-ST-SCORE(SUPP-IDX)
                   END-IF

                   IF WS-ST-SCORE(SUPP-IDX) >= 60
                       MOVE "HIGH  " TO WS-ST-BAND(SUPP-IDX)
                   ELSE
                       IF WS-ST-SCORE(SUPP-IDX) >= 30
                           MOVE "MEDIUM" TO WS-ST-BAND(SUPP-IDX)
                       ELSE
                           MOVE "LOW   " TO WS-ST-BAND(SUPP-IDX)
                       END-IF
                   END-IF
               END-IF

      * WRITE OUT DATA RECORD
               INITIALIZE RISK-OUT-REC
               STRING WS-ST-GSTIN(SUPP-IDX) "  "
                      WS-ST-NAME(SUPP-IDX)(1:30) "  "
                      WS-ST-TOT-INVS(SUPP-IDX) "    "
                      WS-ST-MIS-INVS(SUPP-IDX) "    "
                      WS-ST-SCORE(SUPP-IDX) "     "
                      WS-ST-BAND(SUPP-IDX)
                      DELIMITED BY SIZE INTO RPT-REC
               WRITE RPT-REC
           END-PERFORM.

       8000-PRINT-HEADER.
           MOVE "MSME LOANGUARD - RPT301: SUPPLIER ITC RISK REGISTER"
               TO RPT-REC
           WRITE RPT-REC
           MOVE ALL "-" TO RPT-REC
           WRITE RPT-REC
           STRING "SUPPLIER GSTIN   SUPPLIER NAME                   "
                  "TOTAL  MISMATCH  SCORE  RISK BAND"
               DELIMITED BY SIZE INTO RPT-REC
           WRITE RPT-REC
           MOVE ALL "-" TO RPT-REC
           WRITE RPT-REC.
