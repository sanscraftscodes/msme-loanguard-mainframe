       IDENTIFICATION DIVISION.
       PROGRAM-ID. EWSENG.
      *================================================================*
      * MSME LOANGUARD - MEMBER 4: EARLY WARNING SYSTEM (EWS) ENGINE   *
      * AUTHORITATIVE 7-SIGNAL SCORING ALGORITHM & BANDING             *
      *                                                                *
      * SIGNALS & WEIGHTS:                                             *
      * 1. TURNOVER TREND / SALES CONTRACTION       (20%)              *
      * 2. GST RETURN FILING DELAY                  (15%)              *
      * 3. GST RECONCILIATION MISMATCH RATE (M3)    (15%)              *
      * 4. INPUT TAX CREDIT (ITC) AT RISK (M3)      (15%)              *
      * 5. BORROWER CONCENTRATION RISK              (10%)              *
      * 6. REPAYMENT DELINQUENCY (DPD / SMA)        (15%)              *
      * 7. CIRCULAR / RECIPROCAL TRADING FLAG (M3)  (10%)              *
      *                                                                *
      * THRESHOLDS:                                                    *
      *   SCORE <  35.00 -> GREEN (Performing / Normal)               *
      *   SCORE <  60.00 -> AMBER (Watchlist / Enhanced Monitoring)    *
      *   SCORE >= 60.00 -> RED   (High Risk / Action Required)        *
      *================================================================*
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       REPOSITORY.
           FUNCTION ALL INTRINSIC.

       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EWS-IN ASSIGN TO EWSIN
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-IN.
           SELECT EWS-OUT ASSIGN TO EWSOUT
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-OUT.
           SELECT EWS-EXCP ASSIGN TO EWSEXCP
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-EXCP.

       DATA DIVISION.
       FILE SECTION.
       FD EWS-IN RECORDING MODE IS F.
       01 REC-EWS-IN PIC X(512).

       FD EWS-OUT RECORDING MODE IS F.
       01 REC-EWS-OUT PIC X(512).

       FD EWS-EXCP RECORDING MODE IS F.
       01 REC-EWS-EXCP PIC X(512).

       WORKING-STORAGE SECTION.
       01 FS-IN                 PIC XX VALUE "00".
       01 FS-OUT                PIC XX VALUE "00".
       01 FS-EXCP               PIC XX VALUE "00".

       01 WS-EOF                PIC X VALUE "N".
       01 WS-COUNT              PIC 9(7) COMP VALUE 0.
       01 WS-ERROR-COUNT        PIC 9(7) COMP VALUE 0.

       01 WS-FIELDS.
          05 WS-F OCCURS 15 TIMES PIC X(80).

       01 WS-LOAN-ID            PIC X(12).
       01 WS-BORROWER-ID        PIC X(10).
       01 WS-AS-OF-DATE         PIC X(08).

      * Raw metric inputs
       01 WS-RAW-TURNOVER-DROP  PIC S9(3)V99 COMP-3 VALUE 0.
       01 WS-RAW-FILING-DELAY   PIC S9(5) COMP-3 VALUE 0.
       01 WS-RAW-RECON-MISMATCH PIC S9(3)V99 COMP-3 VALUE 0.
       01 WS-RAW-ITC-RISK       PIC S9(3)V99 COMP-3 VALUE 0.
       01 WS-RAW-CONC-RISK      PIC S9(3)V99 COMP-3 VALUE 0.
       01 WS-RAW-DPD            PIC S9(5) COMP-3 VALUE 0.
       01 WS-RAW-CIRCULAR-FLAG  PIC X(01) VALUE "N".

      * 7 Signal normalized scores (0 to 100)
       01 WS-SIG1-SCORE         PIC S9(3)V99 COMP-3 VALUE 0.
       01 WS-SIG2-SCORE         PIC S9(3)V99 COMP-3 VALUE 0.
       01 WS-SIG3-SCORE         PIC S9(3)V99 COMP-3 VALUE 0.
       01 WS-SIG4-SCORE         PIC S9(3)V99 COMP-3 VALUE 0.
       01 WS-SIG5-SCORE         PIC S9(3)V99 COMP-3 VALUE 0.
       01 WS-SIG6-SCORE         PIC S9(3)V99 COMP-3 VALUE 0.
       01 WS-SIG7-SCORE         PIC S9(3)V99 COMP-3 VALUE 0.

       01 WS-TOTAL-SCORE        PIC S9(3)V99 COMP-3 VALUE 0.
       01 WS-BAND               PIC X(05).
       01 WS-TRIGGER-REASON     PIC X(30).

      * Formatted outputs
       01 WS-S1-EDIT            PIC ZZ9.99.
       01 WS-S2-EDIT            PIC ZZ9.99.
       01 WS-S3-EDIT            PIC ZZ9.99.
       01 WS-S4-EDIT            PIC ZZ9.99.
       01 WS-S5-EDIT            PIC ZZ9.99.
       01 WS-S6-EDIT            PIC ZZ9.99.
       01 WS-S7-EDIT            PIC ZZ9.99.
       01 WS-TOTAL-EDIT         PIC ZZ9.99.

       01 WS-ERROR-MSG          PIC X(80) VALUE SPACES.
       01 WS-OUT-BUF            PIC X(512).

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT EWS-IN
           IF FS-IN NOT = "00"
               DISPLAY "EWSENG: EWSIN OPEN FAILED " FS-IN
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF
           OPEN OUTPUT EWS-OUT EWS-EXCP
           IF FS-OUT NOT = "00" OR FS-EXCP NOT = "00"
               DISPLAY "EWSENG: OUTPUT OPEN FAILED"
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF

           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
             READ EWS-IN
               AT END
                 MOVE "Y" TO WS-EOF
               NOT AT END
                 IF REC-EWS-IN NOT = SPACES
                   PERFORM 1000-SCORE-BORROWER
                 END-IF
             END-READ
           END-PERFORM

           CLOSE EWS-IN EWS-OUT EWS-EXCP
           DISPLAY "EWSENG: EWS SCORING COMPLETED"
           DISPLAY "EWSENG: RECORDS EVALUATED = " WS-COUNT
           DISPLAY "EWSENG: EXCEPTIONS = " WS-ERROR-COUNT
           IF WS-ERROR-COUNT > 0
               MOVE 4 TO RETURN-CODE
           ELSE
               MOVE 0 TO RETURN-CODE
           END-IF
           GOBACK.

       1000-SCORE-BORROWER.
           ADD 1 TO WS-COUNT
           MOVE SPACES TO WS-FIELDS WS-ERROR-MSG
           UNSTRING REC-EWS-IN DELIMITED BY "|"
             INTO WS-F(1)  WS-F(2)  WS-F(3)  WS-F(4)
                  WS-F(5)  WS-F(6)  WS-F(7)  WS-F(8)
                  WS-F(9)  WS-F(10) WS-F(11) WS-F(12)
           END-UNSTRING

           MOVE FUNCTION TRIM(WS-F(1)) TO WS-LOAN-ID
           IF WS-LOAN-ID = SPACES
               MOVE "MISSING_LOAN_ID" TO WS-ERROR-MSG
               PERFORM 9000-WRITE-EXCEPTION
               EXIT PARAGRAPH
           END-IF

      * Check if input is multi-metric or legacy 3-field
           IF WS-F(4) = SPACES
      * Legacy 3-field format: LOAN_ID | SCORE | POLICY_VERSION
               IF TEST-NUMVAL(WS-F(2)) NOT = 0
                   MOVE "INVALID_SUPPLIED_SCORE" TO WS-ERROR-MSG
                   PERFORM 9000-WRITE-EXCEPTION
                   EXIT PARAGRAPH
               END-IF
               COMPUTE WS-TOTAL-SCORE = NUMVAL(WS-F(2))
               MOVE "BRW0000000" TO WS-BORROWER-ID
               MOVE "20261104"   TO WS-AS-OF-DATE
               MOVE WS-TOTAL-SCORE TO WS-SIG1-SCORE WS-SIG2-SCORE
                                     WS-SIG3-SCORE WS-SIG4-SCORE
                                     WS-SIG5-SCORE WS-SIG6-SCORE
                                     WS-SIG7-SCORE
               MOVE "LEGACY_COMPOSITE_SCORE" TO WS-TRIGGER-REASON
           ELSE
      * Full 7-signal multi-metric format
               MOVE FUNCTION TRIM(WS-F(2)) TO WS-BORROWER-ID
               MOVE FUNCTION TRIM(WS-F(3)) TO WS-AS-OF-DATE
               PERFORM 1100-CALCULATE-7-SIGNALS
           END-IF

           IF WS-AS-OF-DATE = SPACES
               MOVE "20261104" TO WS-AS-OF-DATE
           END-IF

      * Apply Banding thresholds
           EVALUATE TRUE
             WHEN WS-TOTAL-SCORE < 35.00
               MOVE "GREEN" TO WS-BAND
               IF WS-TRIGGER-REASON = SPACES
                   MOVE "LOW_RISK_PERFORMING" TO WS-TRIGGER-REASON
               END-IF
             WHEN WS-TOTAL-SCORE < 60.00
               MOVE "AMBER" TO WS-BAND
               IF WS-TRIGGER-REASON = SPACES
                   MOVE "EARLY_WARNING_WATCHLIST" TO WS-TRIGGER-REASON
               END-IF
             WHEN OTHER
               MOVE "RED  " TO WS-BAND
               IF WS-TRIGGER-REASON = SPACES
                   MOVE "HIGH_RISK_INTERVENTION" TO WS-TRIGGER-REASON
               END-IF
           END-EVALUATE

           PERFORM 2000-WRITE-EWS-RECORD.

       1100-CALCULATE-7-SIGNALS.
      * Parse inputs
           IF TEST-NUMVAL(WS-F(4)) = 0
               COMPUTE WS-RAW-TURNOVER-DROP = NUMVAL(WS-F(4))
           ELSE
               MOVE 0 TO WS-RAW-TURNOVER-DROP
           END-IF

           IF TEST-NUMVAL(WS-F(5)) = 0
               COMPUTE WS-RAW-FILING-DELAY = NUMVAL(WS-F(5))
           ELSE
               MOVE 0 TO WS-RAW-FILING-DELAY
           END-IF

           IF TEST-NUMVAL(WS-F(6)) = 0
               COMPUTE WS-RAW-RECON-MISMATCH = NUMVAL(WS-F(6))
           ELSE
               MOVE 0 TO WS-RAW-RECON-MISMATCH
           END-IF

           IF TEST-NUMVAL(WS-F(7)) = 0
               COMPUTE WS-RAW-ITC-RISK = NUMVAL(WS-F(7))
           ELSE
               MOVE 0 TO WS-RAW-ITC-RISK
           END-IF

           IF TEST-NUMVAL(WS-F(8)) = 0
               COMPUTE WS-RAW-CONC-RISK = NUMVAL(WS-F(8))
           ELSE
               MOVE 0 TO WS-RAW-CONC-RISK
           END-IF

           IF TEST-NUMVAL(WS-F(9)) = 0
               COMPUTE WS-RAW-DPD = NUMVAL(WS-F(9))
           ELSE
               MOVE 0 TO WS-RAW-DPD
           END-IF

           MOVE FUNCTION TRIM(WS-F(10)) TO WS-RAW-CIRCULAR-FLAG

      * Signal 1: Turnover Drop (20% weight)
           EVALUATE TRUE
             WHEN WS-RAW-TURNOVER-DROP < 10.00
                 MOVE 10.00 TO WS-SIG1-SCORE
             WHEN WS-RAW-TURNOVER-DROP < 25.00
                 MOVE 40.00 TO WS-SIG1-SCORE
             WHEN WS-RAW-TURNOVER-DROP < 50.00
                 MOVE 75.00 TO WS-SIG1-SCORE
             WHEN OTHER
                 MOVE 100.00 TO WS-SIG1-SCORE
           END-EVALUATE

      * Signal 2: Return Filing Delay (15% weight)
           EVALUATE TRUE
             WHEN WS-RAW-FILING-DELAY <= 0
                 MOVE 0.00 TO WS-SIG2-SCORE
             WHEN WS-RAW-FILING-DELAY <= 15
                 MOVE 30.00 TO WS-SIG2-SCORE
             WHEN WS-RAW-FILING-DELAY <= 30
                 MOVE 60.00 TO WS-SIG2-SCORE
             WHEN OTHER
                 MOVE 100.00 TO WS-SIG2-SCORE
           END-EVALUATE

      * Signal 3: GST Recon Mismatch Rate (15% weight)
           EVALUATE TRUE
             WHEN WS-RAW-RECON-MISMATCH < 5.00
                 MOVE 10.00 TO WS-SIG3-SCORE
             WHEN WS-RAW-RECON-MISMATCH < 15.00
                 MOVE 40.00 TO WS-SIG3-SCORE
             WHEN WS-RAW-RECON-MISMATCH < 30.00
                 MOVE 75.00 TO WS-SIG3-SCORE
             WHEN OTHER
                 MOVE 100.00 TO WS-SIG3-SCORE
           END-EVALUATE

      * Signal 4: ITC at Risk Ratio (15% weight)
           EVALUATE TRUE
             WHEN WS-RAW-ITC-RISK < 5.00
                 MOVE 10.00 TO WS-SIG4-SCORE
             WHEN WS-RAW-ITC-RISK < 15.00
                 MOVE 50.00 TO WS-SIG4-SCORE
             WHEN OTHER
                 MOVE 90.00 TO WS-SIG4-SCORE
           END-EVALUATE

      * Signal 5: Concentration Risk (10% weight)
           EVALUATE TRUE
             WHEN WS-RAW-CONC-RISK < 25.00
                 MOVE 10.00 TO WS-SIG5-SCORE
             WHEN WS-RAW-CONC-RISK < 50.00
                 MOVE 50.00 TO WS-SIG5-SCORE
             WHEN OTHER
                 MOVE 85.00 TO WS-SIG5-SCORE
           END-EVALUATE

      * Signal 6: Repayment Delinquency / DPD (15% weight)
           EVALUATE TRUE
             WHEN WS-RAW-DPD = 0
                 MOVE 0.00 TO WS-SIG6-SCORE
             WHEN WS-RAW-DPD <= 30
                 MOVE 40.00 TO WS-SIG6-SCORE
             WHEN WS-RAW-DPD <= 60
                 MOVE 70.00 TO WS-SIG6-SCORE
             WHEN OTHER
                 MOVE 100.00 TO WS-SIG6-SCORE
           END-EVALUATE

      * Signal 7: Circular Trading Indicator (10% weight)
           IF WS-RAW-CIRCULAR-FLAG = "Y"
               MOVE 100.00 TO WS-SIG7-SCORE
               MOVE "CIRCULAR_TRADING_DETECTED" TO WS-TRIGGER-REASON
           ELSE
               MOVE 0.00 TO WS-SIG7-SCORE
           END-IF

      * Compute Weighted Composite Score
           COMPUTE WS-TOTAL-SCORE ROUNDED =
               (WS-SIG1-SCORE * 0.20) +
               (WS-SIG2-SCORE * 0.15) +
               (WS-SIG3-SCORE * 0.15) +
               (WS-SIG4-SCORE * 0.15) +
               (WS-SIG5-SCORE * 0.10) +
               (WS-SIG6-SCORE * 0.15) +
               (WS-SIG7-SCORE * 0.10)

           IF WS-TRIGGER-REASON = SPACES
             IF WS-SIG6-SCORE >= 70
               MOVE "PERSISTENT_DELINQUENCY_DPD" TO WS-TRIGGER-REASON
             ELSE
               IF WS-SIG1-SCORE >= 75
                 MOVE "SEVERE_TURNOVER_CONTRACTION" TO WS-TRIGGER-REASON
               ELSE
                 IF WS-SIG3-SCORE >= 75
                   MOVE "HIGH_GST_RECON_MISMATCH" TO WS-TRIGGER-REASON
                 END-IF
               END-IF
             END-IF
           END-IF.

       2000-WRITE-EWS-RECORD.
           MOVE WS-SIG1-SCORE  TO WS-S1-EDIT
           MOVE WS-SIG2-SCORE  TO WS-S2-EDIT
           MOVE WS-SIG3-SCORE  TO WS-S3-EDIT
           MOVE WS-SIG4-SCORE  TO WS-S4-EDIT
           MOVE WS-SIG5-SCORE  TO WS-S5-EDIT
           MOVE WS-SIG6-SCORE  TO WS-S6-EDIT
           MOVE WS-SIG7-SCORE  TO WS-S7-EDIT
           MOVE WS-TOTAL-SCORE TO WS-TOTAL-EDIT

           MOVE SPACES TO WS-OUT-BUF
           STRING FUNCTION TRIM(WS-BORROWER-ID) "|"
                  FUNCTION TRIM(WS-LOAN-ID) "|"
                  FUNCTION TRIM(WS-AS-OF-DATE) "|"
                  FUNCTION TRIM(WS-S1-EDIT) "|"
                  FUNCTION TRIM(WS-S2-EDIT) "|"
                  FUNCTION TRIM(WS-S3-EDIT) "|"
                  FUNCTION TRIM(WS-S4-EDIT) "|"
                  FUNCTION TRIM(WS-S5-EDIT) "|"
                  FUNCTION TRIM(WS-S6-EDIT) "|"
                  FUNCTION TRIM(WS-S7-EDIT) "|"
                  FUNCTION TRIM(WS-TOTAL-EDIT) "|"
                  FUNCTION TRIM(WS-BAND) "|"
                  FUNCTION TRIM(WS-TRIGGER-REASON) "|"
                  "EWS-2026-V1"
                  DELIMITED BY SIZE INTO WS-OUT-BUF
           END-STRING

           MOVE WS-OUT-BUF TO REC-EWS-OUT
           WRITE REC-EWS-OUT.

       9000-WRITE-EXCEPTION.
           ADD 1 TO WS-ERROR-COUNT
           MOVE SPACES TO WS-OUT-BUF
           STRING FUNCTION TRIM(WS-LOAN-ID) "|"
                  FUNCTION TRIM(WS-ERROR-MSG) "|"
                  FUNCTION TRIM(REC-EWS-IN(1:100))
                  DELIMITED BY SIZE INTO WS-OUT-BUF
           END-STRING
           MOVE WS-OUT-BUF TO REC-EWS-EXCP
           WRITE REC-EWS-EXCP.
