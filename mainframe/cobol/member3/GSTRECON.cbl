       IDENTIFICATION DIVISION.
       PROGRAM-ID. GSTRECON.
      ******************************************************************
      * MSME LOANGUARD - MEMBER 3: GSTR-2B VS PURCHASE REGISTER MATCH  *
      * SEQUENTIAL 2-PASS MATCH-MERGE ENGINE USING 46-BYTE MATCH KEY   *
      * RECIPIENT GSTIN (15) + SUPPLIER GSTIN (15) + NORM INV NUM (16) *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PR-IN ASSIGN TO PRIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-PR.
           SELECT GSTR-IN ASSIGN TO GSTRIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-GSTR.
           SELECT RECON-OUT ASSIGN TO RECONOUT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-RECON.
           SELECT EXCP-OUT ASSIGN TO M3EXCP
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-EXCP.
           SELECT SUM-OUT ASSIGN TO M3SUM
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-SUM.
       DATA DIVISION.
       FILE SECTION.
       FD  PR-IN RECORDING MODE IS F.
       01  PR-REC.
           05  PR-MATCH-KEY.
               10  PR-RECIP-GSTIN      PIC X(15).
               10  PR-SUPP-GSTIN       PIC X(15).
               10  PR-INV-NUM          PIC X(16).
           05  PR-INV-DATE             PIC X(8).
           05  PR-RETURN-PERIOD        PIC X(6).
           05  PR-TAXABLE-VAL          PIC 9(9)V99.
           05  PR-TAX-AMT              PIC 9(9)V99.
           05  PR-ITC-AMT              PIC 9(9)V99.
           05  FILLER                  PIC X(421).

       FD  GSTR-IN RECORDING MODE IS F.
       01  GSTR-REC.
           05  GSTR-MATCH-KEY.
               10  GSTR-RECIP-GSTIN    PIC X(15).
               10  GSTR-SUPP-GSTIN     PIC X(15).
               10  GSTR-INV-NUM        PIC X(16).
           05  GSTR-INV-DATE           PIC X(8).
           05  GSTR-RETURN-PERIOD      PIC X(6).
           05  GSTR-TAXABLE-VAL        PIC 9(9)V99.
           05  GSTR-TAX-AMT            PIC 9(9)V99.
           05  GSTR-ITC-AMT            PIC 9(9)V99.
           05  FILLER                  PIC X(421).

       FD  RECON-OUT RECORDING MODE IS F.
       01  RECON-REC                   PIC X(512).

       FD  EXCP-OUT RECORDING MODE IS F.
       01  EXCP-REC                    PIC X(512).

       FD  SUM-OUT RECORDING MODE IS F.
       01  SUM-REC                     PIC X(512).

       WORKING-STORAGE SECTION.
       01  WS-DISPLAY-AMOUNTS.
           05  WS-TXT-PR-TAXABLE       PIC 9(9).99.
           05  WS-TXT-PR-TAX           PIC 9(9).99.
           05  WS-TXT-PR-ITC           PIC 9(9).99.
           05  WS-TXT-2B-TAXABLE       PIC 9(9).99.
           05  WS-TXT-2B-TAX           PIC 9(9).99.
           05  WS-TXT-2B-ITC           PIC 9(9).99.
           05  WS-TXT-ITC-RISK         PIC 9(9).99.
           05  WS-TXT-HARD-ITC         PIC 9(11).99.
       01  FS-PR                       PIC XX VALUE "00".
       01  FS-GSTR                     PIC XX VALUE "00".
       01  FS-RECON                    PIC XX VALUE "00".
       01  FS-EXCP                     PIC XX VALUE "00".
       01  FS-SUM                      PIC XX VALUE "00".

       01  WS-EOF-PR                   PIC X VALUE "N".
       01  WS-EOF-GSTR                 PIC X VALUE "N".

       01  WS-COUNTS.
           05  WS-CNT-PR               PIC 9(7) VALUE 0.
           05  WS-CNT-GSTR             PIC 9(7) VALUE 0.
           05  WS-CNT-MATCHED          PIC 9(7) VALUE 0.
           05  WS-CNT-VAL-MIS          PIC 9(7) VALUE 0.
           05  WS-CNT-PRD-MIS          PIC 9(7) VALUE 0.
           05  WS-CNT-MISS-2B          PIC 9(7) VALUE 0.
           05  WS-CNT-MISS-PR          PIC 9(7) VALUE 0.
           05  WS-CNT-PROBABLE         PIC 9(7) VALUE 0.
           05  WS-CNT-DUPLICATE        PIC 9(7) VALUE 0.
           05  WS-CNT-TOTAL-OUT        PIC 9(7) VALUE 0.

       01  WS-FINANCIALS.
           05  WS-TOT-PR-ITC           PIC 9(11)V99 VALUE 0.
           05  WS-TOT-2B-ITC           PIC 9(11)V99 VALUE 0.
           05  WS-HARD-ITC-RISK        PIC 9(11)V99 VALUE 0.

       01  WS-RECON-ENTRY.
           05  WR-MATCH-KEY            PIC X(46).
           05  WR-INV-DATE             PIC X(8).
           05  WR-RETURN-PERIOD        PIC X(6).
           05  WR-PR-TAXABLE           PIC 9(9)V99.
           05  WR-PR-TAX               PIC 9(9)V99.
           05  WR-PR-ITC               PIC 9(9)V99.
           05  WR-2B-TAXABLE           PIC 9(9)V99.
           05  WR-2B-TAX               PIC 9(9)V99.
           05  WR-2B-ITC               PIC 9(9)V99.
           05  WR-STATUS               PIC X(15).
           05  WR-DAYS-DIFF            PIC S9(3) VALUE 0.
           05  WR-ITC-AT-RISK          PIC 9(9)V99 VALUE 0.
           05  WR-REASON-CODE          PIC X(6).

       01  WS-GSTIN-CHECK-AREA.
           05  WS-GSTIN-PARAM          PIC X(15).
           05  WS-GSTIN-LEN            PIC X(2) VALUE "15".
           05  WS-GSTIN-STATUS         PIC X VALUE SPACE.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT PR-IN GSTR-IN
           OPEN OUTPUT RECON-OUT EXCP-OUT SUM-OUT

           PERFORM 1000-READ-PR
           PERFORM 1100-READ-GSTR

           PERFORM UNTIL WS-EOF-PR = "Y" AND WS-EOF-GSTR = "Y"
               EVALUATE TRUE
                   WHEN WS-EOF-PR = "N" AND WS-EOF-GSTR = "N"
                       IF PR-MATCH-KEY = GSTR-MATCH-KEY
                           PERFORM 2000-MATCH-KEYS
                           PERFORM 1000-READ-PR
                           PERFORM 1100-READ-GSTR
                       ELSE
                           IF PR-MATCH-KEY < GSTR-MATCH-KEY
                               PERFORM 2100-PR-ONLY
                               PERFORM 1000-READ-PR
                           ELSE
                               PERFORM 2200-GSTR-ONLY
                               PERFORM 1100-READ-GSTR
                           END-IF
                       END-IF

                   WHEN WS-EOF-PR = "N" AND WS-EOF-GSTR = "Y"
                       PERFORM 2100-PR-ONLY
                       PERFORM 1000-READ-PR

                   WHEN WS-EOF-PR = "Y" AND WS-EOF-GSTR = "N"
                       PERFORM 2200-GSTR-ONLY
                       PERFORM 1100-READ-GSTR
               END-EVALUATE
           END-PERFORM

           PERFORM 3000-WRITE-SUMMARY

           CLOSE PR-IN GSTR-IN RECON-OUT EXCP-OUT SUM-OUT
           DISPLAY "GSTRECON: COMPLETED RUN."
           DISPLAY "GSTRECON: PR=" WS-CNT-PR " 2B=" WS-CNT-GSTR
           DISPLAY "GSTRECON: MATCHED=" WS-CNT-MATCHED
           DISPLAY "GSTRECON: VAL_MISMATCH=" WS-CNT-VAL-MIS
           DISPLAY "GSTRECON: PRD_MISMATCH=" WS-CNT-PRD-MIS
           DISPLAY "GSTRECON: MISSING_2B=" WS-CNT-MISS-2B
           DISPLAY "GSTRECON: MISSING_PR=" WS-CNT-MISS-PR
           DISPLAY "GSTRECON: HARD ITC AT RISK=" WS-HARD-ITC-RISK

           IF WS-CNT-VAL-MIS > 0 OR WS-CNT-MISS-2B > 0
               MOVE 4 TO RETURN-CODE
           ELSE
               MOVE 0 TO RETURN-CODE
           END-IF
           GOBACK.

       1000-READ-PR.
           READ PR-IN
               AT END
                   MOVE "Y" TO WS-EOF-PR
                   MOVE HIGH-VALUES TO PR-MATCH-KEY
               NOT AT END
                   ADD 1 TO WS-CNT-PR
                   ADD PR-ITC-AMT TO WS-TOT-PR-ITC
           END-READ.

       1100-READ-GSTR.
           READ GSTR-IN
               AT END
                   MOVE "Y" TO WS-EOF-GSTR
                   MOVE HIGH-VALUES TO GSTR-MATCH-KEY
               NOT AT END
                   ADD 1 TO WS-CNT-GSTR
                   ADD GSTR-ITC-AMT TO WS-TOT-2B-ITC
           END-READ.

       2000-MATCH-KEYS.
           INITIALIZE WS-RECON-ENTRY
           MOVE PR-MATCH-KEY       TO WR-MATCH-KEY
           MOVE PR-INV-DATE        TO WR-INV-DATE
           MOVE PR-RETURN-PERIOD   TO WR-RETURN-PERIOD
           MOVE PR-TAXABLE-VAL     TO WR-PR-TAXABLE
           MOVE PR-TAX-AMT         TO WR-PR-TAX
           MOVE PR-ITC-AMT         TO WR-PR-ITC
           MOVE GSTR-TAXABLE-VAL   TO WR-2B-TAXABLE
           MOVE GSTR-TAX-AMT       TO WR-2B-TAX
           MOVE GSTR-ITC-AMT       TO WR-2B-ITC

           IF PR-TAXABLE-VAL = GSTR-TAXABLE-VAL AND
              PR-TAX-AMT = GSTR-TAX-AMT
               IF PR-RETURN-PERIOD = GSTR-RETURN-PERIOD
                   MOVE "MATCHED" TO WR-STATUS
                   MOVE 0 TO WR-ITC-AT-RISK
                   MOVE "M300" TO WR-REASON-CODE
                   ADD 1 TO WS-CNT-MATCHED
               ELSE
                   MOVE "PRD_MISMATCH" TO WR-STATUS
                   MOVE 0 TO WR-ITC-AT-RISK
                   MOVE "M302" TO WR-REASON-CODE
                   ADD 1 TO WS-CNT-PRD-MIS
               END-IF
           ELSE
               MOVE "VAL_MISMATCH" TO WR-STATUS
               IF PR-ITC-AMT > GSTR-ITC-AMT
                   COMPUTE WR-ITC-AT-RISK = PR-ITC-AMT - GSTR-ITC-AMT
               ELSE
                   MOVE 0 TO WR-ITC-AT-RISK
               END-IF
               ADD WR-ITC-AT-RISK TO WS-HARD-ITC-RISK
               MOVE "M301" TO WR-REASON-CODE
               ADD 1 TO WS-CNT-VAL-MIS
           END-IF

           PERFORM 2500-WRITE-OUTPUT.

       2100-PR-ONLY.
           INITIALIZE WS-RECON-ENTRY
           MOVE PR-MATCH-KEY       TO WR-MATCH-KEY
           MOVE PR-INV-DATE        TO WR-INV-DATE
           MOVE PR-RETURN-PERIOD   TO WR-RETURN-PERIOD
           MOVE PR-TAXABLE-VAL     TO WR-PR-TAXABLE
           MOVE PR-TAX-AMT         TO WR-PR-TAX
           MOVE PR-ITC-AMT         TO WR-PR-ITC
           MOVE 0                  TO WR-2B-TAXABLE WR-2B-TAX WR-2B-ITC
           MOVE "MISSING_IN_2B"    TO WR-STATUS
           MOVE PR-ITC-AMT         TO WR-ITC-AT-RISK
           ADD PR-ITC-AMT          TO WS-HARD-ITC-RISK
           MOVE "M303"             TO WR-REASON-CODE
           ADD 1 TO WS-CNT-MISS-2B
           PERFORM 2500-WRITE-OUTPUT.

       2200-GSTR-ONLY.
           INITIALIZE WS-RECON-ENTRY
           MOVE GSTR-MATCH-KEY     TO WR-MATCH-KEY
           MOVE GSTR-INV-DATE      TO WR-INV-DATE
           MOVE GSTR-RETURN-PERIOD TO WR-RETURN-PERIOD
           MOVE 0                  TO WR-PR-TAXABLE WR-PR-TAX WR-PR-ITC
           MOVE GSTR-TAXABLE-VAL   TO WR-2B-TAXABLE
           MOVE GSTR-TAX-AMT       TO WR-2B-TAX
           MOVE GSTR-ITC-AMT       TO WR-2B-ITC
           MOVE "MISSING_IN_PR"    TO WR-STATUS
           MOVE 0                  TO WR-ITC-AT-RISK
           MOVE "M304"             TO WR-REASON-CODE
           ADD 1 TO WS-CNT-MISS-PR
           PERFORM 2500-WRITE-OUTPUT.

       2500-WRITE-OUTPUT.
           MOVE WR-PR-TAXABLE TO WS-TXT-PR-TAXABLE
           MOVE WR-PR-TAX     TO WS-TXT-PR-TAX
           MOVE WR-PR-ITC     TO WS-TXT-PR-ITC
           MOVE WR-2B-TAXABLE TO WS-TXT-2B-TAXABLE
           MOVE WR-2B-TAX     TO WS-TXT-2B-TAX
           MOVE WR-2B-ITC     TO WS-TXT-2B-ITC
           MOVE WR-ITC-AT-RISK TO WS-TXT-ITC-RISK
           STRING WR-MATCH-KEY DELIMITED BY SIZE
                  "|" WR-INV-DATE DELIMITED BY SIZE
                  "|" WR-RETURN-PERIOD DELIMITED BY SIZE
                  "|" WS-TXT-PR-TAXABLE DELIMITED BY SIZE
                  "|" WS-TXT-PR-TAX DELIMITED BY SIZE
                  "|" WS-TXT-PR-ITC DELIMITED BY SIZE
                  "|" WS-TXT-2B-TAXABLE DELIMITED BY SIZE
                  "|" WS-TXT-2B-TAX DELIMITED BY SIZE
                  "|" WS-TXT-2B-ITC DELIMITED BY SIZE
                  "|" WR-STATUS DELIMITED BY SIZE
                  "|" WR-DAYS-DIFF DELIMITED BY SIZE
                  "|" WS-TXT-ITC-RISK DELIMITED BY SIZE
                  "|" WR-REASON-CODE DELIMITED BY SIZE
                  INTO RECON-REC
           WRITE RECON-REC
           ADD 1 TO WS-CNT-TOTAL-OUT

           IF WR-STATUS NOT = "MATCHED"
               MOVE RECON-REC TO EXCP-REC
               WRITE EXCP-REC
           END-IF.

       3000-WRITE-SUMMARY.
           MOVE WS-HARD-ITC-RISK TO WS-TXT-HARD-ITC
           STRING "RECON_SUMMARY|TOTAL_PR=" WS-CNT-PR
                  "|TOTAL_2B=" WS-CNT-GSTR
                  "|MATCHED=" WS-CNT-MATCHED
                  "|VAL_MISMATCH=" WS-CNT-VAL-MIS
                  "|PRD_MISMATCH=" WS-CNT-PRD-MIS
                  "|MISSING_2B=" WS-CNT-MISS-2B
                  "|MISSING_PR=" WS-CNT-MISS-PR
                  "|HARD_ITC_RISK=" WS-TXT-HARD-ITC
                  DELIMITED BY SIZE INTO SUM-REC
           WRITE SUM-REC.
