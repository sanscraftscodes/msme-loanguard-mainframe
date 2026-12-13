       IDENTIFICATION DIVISION.
       PROGRAM-ID. DPDCLS.
      *================================================================*
      * MSME LOANGUARD - MEMBER 4: DPD CALCULATION & IRAC CLASSIFIER   *
      * AUTHORITATIVE BANKING LOGIC IMPLEMENTATION (RBI IRAC NORMS)    *
      *                                                                *
      * RULES APPLIED:                                                 *
      * 1. DPD DERIVATION:                                             *
      *    If OVERDUE_PRIN = 0 and OVERDUE_INT = 0 -> DPD = 0          *
      *    Else DPD = INTEGER-OF-DATE(ASOF) - INTEGER-OF-DATE(OLDEST)  *
      * 2. ASSET CLASSIFICATION (RBI CIRCULAR):                        *
      *    DPD = 0        -> STD   (Standard Performing)               *
      *    DPD 1 - 30     -> SMA-0 (Special Mention Account 0)         *
      *    DPD 31 - 60    -> SMA-1 (Special Mention Account 1)         *
      *    DPD 61 - 90    -> SMA-2 (Special Mention Account 2)         *
      *    DPD >= 91      -> NPA   (Non-Performing Asset)              *
      * 3. NPA CURE / UPGRADE RULE:                                    *
      *    NPA account can ONLY be upgraded to STD if all overdues are *
      *    cleared AND attested in NPACLR dataset.                     *
      *================================================================*
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       REPOSITORY.
           FUNCTION ALL INTRINSIC.

       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT LOAN-IN ASSIGN TO LOANQ
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-LOAN.
           SELECT ASOF-IN ASSIGN TO ASOF
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-ASOF.
           SELECT NPA-IN ASSIGN TO NPACLR
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-NPA.
           SELECT CLASS-OUT ASSIGN TO M4CLASS
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-OUT.

       DATA DIVISION.
       FILE SECTION.
       FD LOAN-IN RECORDING MODE IS F.
       01 REC-LOAN PIC X(512).

       FD ASOF-IN RECORDING MODE IS F.
       01 REC-ASOF PIC X(512).

       FD NPA-IN RECORDING MODE IS F.
       01 REC-NPA PIC X(512).

       FD CLASS-OUT RECORDING MODE IS F.
       01 REC-CLASS PIC X(512).

       WORKING-STORAGE SECTION.
       01 FS-LOAN               PIC XX VALUE "00".
       01 FS-ASOF               PIC XX VALUE "00".
       01 FS-NPA                PIC XX VALUE "00".
       01 FS-OUT                PIC XX VALUE "00".

       01 WS-EOF                PIC X VALUE "N".
       01 WS-I                  PIC 9(4) COMP VALUE 0.
       01 WS-NPA-COUNT          PIC 9(4) COMP VALUE 0.
       01 WS-LOAN-COUNT         PIC 9(5) COMP VALUE 0.

       01 WS-FIELDS.
          05 WS-F OCCURS 26 TIMES PIC X(80).

       01 WS-NPA-TABLE.
          05 WS-NPA-ENTRY OCCURS 1000 TIMES.
             10 WS-NPA-LOAN     PIC X(12).
             10 WS-NPA-CLEAR    PIC X(01).
             10 WS-NPA-VERSION  PIC X(32).

       01 WS-ASOF-STR           PIC X(08).
       01 WS-ASOF-NUM           PIC 9(08).
       01  WS-DUE-STR             PIC X(10).
       01 WS-DUE-NUM            PIC 9(08).

       01 WS-ASOF-INT           PIC S9(09) COMP.
       01 WS-DUE-INT            PIC S9(09) COMP.
       01 WS-CALC-DPD           PIC S9(05) COMP VALUE 0.
       01 WS-FINAL-DPD          PIC 9(04) VALUE 0.

       01 WS-OVERDUE-PRIN       PIC S9(13)V99 COMP-3 VALUE 0.
       01 WS-OVERDUE-INT        PIC S9(13)V99 COMP-3 VALUE 0.

       01 WS-LOAN-ID            PIC X(12).
       01 WS-BORROWER-ID        PIC X(10).
       01 WS-OUTSTANDING        PIC X(15).
       01 WS-SECURED            PIC X(01).
       01 WS-COLLATERAL         PIC X(15).
       01 WS-PRIOR-CLASS        PIC X(05).
       01 WS-FINAL-CLASS        PIC X(05).
       01 WS-STATUS-DESC        PIC X(40).
       01 WS-CURE-FLAG          PIC X(01) VALUE "N".
       01 WS-NPA-DATE           PIC X(08) VALUE SPACES.
       01 WS-CURE-VER           PIC X(32) VALUE SPACES.
       01 WS-HIT                PIC X VALUE "N".

       01 WS-OUT-BUF            PIC X(512).

       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 0100-READ-ASOF-DATE
           PERFORM 0200-READ-NPA-TABLE
           PERFORM 0300-OPEN-FILES
           PERFORM 0400-PROCESS-LOANS
           PERFORM 0500-CLOSE-FILES
           DISPLAY "DPDCLS: PRODUCTION CLASSIFICATION COMPLETE"
           DISPLAY "DPDCLS: TOTAL LOANS PROCESSED = " WS-LOAN-COUNT
           MOVE 0 TO RETURN-CODE
           GOBACK.

       0100-READ-ASOF-DATE.
           OPEN INPUT ASOF-IN
           IF FS-ASOF NOT = "00"
               DISPLAY "DPDCLS: ASOF OPEN FAILED " FS-ASOF
               MOVE 8 TO RETURN-CODE
               STOP RUN
           END-IF
           READ ASOF-IN
             AT END
               DISPLAY "DPDCLS: ASOF CARD EMPTY"
               MOVE 8 TO RETURN-CODE
               STOP RUN
             NOT AT END
               MOVE FUNCTION TRIM(REC-ASOF(1:8)) TO WS-ASOF-STR
           END-READ
           CLOSE ASOF-IN
           IF TEST-NUMVAL(WS-ASOF-STR) NOT = 0 OR
              LENGTH(WS-ASOF-STR) < 8
               DISPLAY "DPDCLS: INVALID ASOF DATE (MUST BE YYYYMMDD)"
               MOVE 8 TO RETURN-CODE
               STOP RUN
           END-IF
           COMPUTE WS-ASOF-NUM = NUMVAL(WS-ASOF-STR)
           COMPUTE WS-ASOF-INT = INTEGER-OF-DATE(WS-ASOF-NUM).

       0200-READ-NPA-TABLE.
           OPEN INPUT NPA-IN
           IF FS-NPA NOT = "00"
               DISPLAY "DPDCLS: NPACLR NOT PRESENT - PROCEEDING WITHOUT"
               EXIT PARAGRAPH
           END-IF
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
             READ NPA-IN
               AT END
                 MOVE "Y" TO WS-EOF
               NOT AT END
                 IF REC-NPA NOT = SPACES AND WS-NPA-COUNT < 1000
                   ADD 1 TO WS-NPA-COUNT
                   UNSTRING REC-NPA DELIMITED BY "|"
                     INTO WS-NPA-LOAN(WS-NPA-COUNT)
                          WS-NPA-CLEAR(WS-NPA-COUNT)
                          WS-NPA-VERSION(WS-NPA-COUNT)
                   END-UNSTRING
                 END-IF
             END-READ
           END-PERFORM
           CLOSE NPA-IN
           DISPLAY "DPDCLS: NPA ENTRIES LOADED = "
                   WS-NPA-COUNT.

       0300-OPEN-FILES.
           OPEN INPUT LOAN-IN
           IF FS-LOAN NOT = "00"
               DISPLAY "DPDCLS: LOANQ OPEN FAILED " FS-LOAN
               MOVE 8 TO RETURN-CODE
               STOP RUN
           END-IF
           OPEN OUTPUT CLASS-OUT
           IF FS-OUT NOT = "00"
               DISPLAY "DPDCLS: M4CLASS OPEN FAILED " FS-OUT
               MOVE 8 TO RETURN-CODE
               STOP RUN
           END-IF.

       0400-PROCESS-LOANS.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
             READ LOAN-IN
               AT END
                 MOVE "Y" TO WS-EOF
               NOT AT END
                 IF REC-LOAN NOT = SPACES
                   PERFORM 1000-CLASSIFY-SINGLE-LOAN
                 END-IF
             END-READ
           END-PERFORM.

       0500-CLOSE-FILES.
           CLOSE LOAN-IN CLASS-OUT.

       1000-CLASSIFY-SINGLE-LOAN.
           MOVE SPACES TO WS-FIELDS
           UNSTRING REC-LOAN DELIMITED BY "|"
             INTO WS-F(1)  WS-F(2)  WS-F(3)  WS-F(4)
                  WS-F(5)  WS-F(6)  WS-F(7)  WS-F(8)
                  WS-F(9)  WS-F(10) WS-F(11) WS-F(12)
                  WS-F(13) WS-F(14) WS-F(15) WS-F(16)
                  WS-F(17) WS-F(18) WS-F(19) WS-F(20)
                  WS-F(21) WS-F(22) WS-F(23) WS-F(24)
                  WS-F(25) WS-F(26)
           END-UNSTRING

           MOVE FUNCTION TRIM(WS-F(1))  TO WS-LOAN-ID
           MOVE FUNCTION TRIM(WS-F(2))  TO WS-BORROWER-ID
           MOVE FUNCTION TRIM(WS-F(7))  TO WS-OUTSTANDING
           MOVE FUNCTION TRIM(WS-F(19)) TO WS-SECURED
           MOVE FUNCTION TRIM(WS-F(20)) TO WS-COLLATERAL
           MOVE FUNCTION TRIM(WS-F(24)) TO WS-PRIOR-CLASS

           IF WS-PRIOR-CLASS = SPACES
               MOVE "STD" TO WS-PRIOR-CLASS
           END-IF

           IF TEST-NUMVAL(WS-F(8)) = 0
               COMPUTE WS-OVERDUE-PRIN = NUMVAL(WS-F(8))
           ELSE
               MOVE 0 TO WS-OVERDUE-PRIN
           END-IF

           IF TEST-NUMVAL(WS-F(9)) = 0
               COMPUTE WS-OVERDUE-INT = NUMVAL(WS-F(9))
           ELSE
               MOVE 0 TO WS-OVERDUE-INT
           END-IF

      *----------------------------------------------------------------
      * STEP 1: CALCULATE DPD FROM OVERDUE STATUS & OLDEST DUE DATE
      *----------------------------------------------------------------
           MOVE 0 TO WS-CALC-DPD WS-FINAL-DPD
           MOVE "N" TO WS-CURE-FLAG
           MOVE SPACES TO WS-CURE-VER

           IF WS-OVERDUE-PRIN = 0 AND WS-OVERDUE-INT = 0
               MOVE 0 TO WS-FINAL-DPD
           ELSE
               PERFORM 1100-DERIVE-DPD-FROM-DATE
           END-IF

      *----------------------------------------------------------------
      * STEP 2: APPLY RBI ASSET CLASSIFICATION BRACKETS
      *----------------------------------------------------------------
           EVALUATE TRUE
             WHEN WS-FINAL-DPD = 0
               MOVE "STD" TO WS-FINAL-CLASS
               MOVE "STD_PERFORMING_CURRENT" TO WS-STATUS-DESC
             WHEN WS-FINAL-DPD >= 1 AND WS-FINAL-DPD <= 30
               MOVE "SMA-0" TO WS-FINAL-CLASS
               MOVE "SMA-0_EARLY_OVERDUE_1_30" TO WS-STATUS-DESC
             WHEN WS-FINAL-DPD >= 31 AND WS-FINAL-DPD <= 60
               MOVE "SMA-1" TO WS-FINAL-CLASS
               MOVE "SMA-1_SUB_60_DAY_OVERDUE" TO WS-STATUS-DESC
             WHEN WS-FINAL-DPD >= 61 AND WS-FINAL-DPD <= 90
               MOVE "SMA-2" TO WS-FINAL-CLASS
               MOVE "SMA-2_PRE_NPA_HIGH_RISK" TO WS-STATUS-DESC
             WHEN OTHER
               MOVE "NPA" TO WS-FINAL-CLASS
               MOVE "NPA_DEFAULT_EXCEEDS_90D" TO WS-STATUS-DESC
           END-EVALUATE

      *----------------------------------------------------------------
      * STEP 3: HANDLE NPA UPGRADE / CURE VERIFICATION (RBI NORM)
      * An account in NPA can ONLY upgrade if all overdues are 0
      * AND an attested clearance record exists.
      *----------------------------------------------------------------
           IF WS-PRIOR-CLASS = "NPA"
             IF WS-FINAL-CLASS NOT = "NPA"
               IF WS-OVERDUE-PRIN = 0 AND WS-OVERDUE-INT = 0
                 PERFORM 1200-CHECK-NPA-CLEARANCE
                 IF WS-HIT = "Y"
                   MOVE "STD" TO WS-FINAL-CLASS
                   MOVE "Y" TO WS-CURE-FLAG
                   MOVE "NPA_CURE_UPGRADE_APPROVED" TO WS-STATUS-DESC
                 ELSE
                   MOVE "NPA" TO WS-FINAL-CLASS
                   MOVE "NPA_RETAINED_NO_CLEARANCE" TO WS-STATUS-DESC
                 END-IF
               ELSE
                 MOVE "NPA" TO WS-FINAL-CLASS
                 MOVE "NPA_RETAINED_PARTIAL_PAYMENT" TO WS-STATUS-DESC
               END-IF
             ELSE
               MOVE "NPA_PERSISTENT_DEFAULT" TO WS-STATUS-DESC
             END-IF
           END-IF

           IF WS-FINAL-CLASS = "NPA" AND WS-PRIOR-CLASS NOT = "NPA"
               MOVE WS-ASOF-STR TO WS-NPA-DATE
           ELSE
               MOVE FUNCTION TRIM(WS-F(26)) TO WS-NPA-DATE
           END-IF

      *----------------------------------------------------------------
      * STEP 4: WRITE ENRICHED CLASSIFICATION RECORD
      *----------------------------------------------------------------
           MOVE SPACES TO WS-OUT-BUF
           STRING FUNCTION TRIM(WS-LOAN-ID) "|"
                  FUNCTION TRIM(WS-BORROWER-ID) "|"
                  WS-ASOF-STR "|"
                  WS-FINAL-DPD "|"
                  FUNCTION TRIM(WS-FINAL-CLASS) "|"
                  FUNCTION TRIM(WS-PRIOR-CLASS) "|"
                  FUNCTION TRIM(WS-STATUS-DESC) "|"
                  WS-CURE-FLAG "|"
                  FUNCTION TRIM(WS-NPA-DATE) "|"
                  FUNCTION TRIM(WS-OUTSTANDING) "|"
                  FUNCTION TRIM(WS-SECURED) "|"
                  FUNCTION TRIM(WS-COLLATERAL) "|"
                  FUNCTION TRIM(WS-F(8)) "|"
                  FUNCTION TRIM(WS-F(9))
                  DELIMITED BY SIZE INTO WS-OUT-BUF
           END-STRING

           MOVE WS-OUT-BUF TO REC-CLASS
           WRITE REC-CLASS
           ADD 1 TO WS-LOAN-COUNT.

       1100-DERIVE-DPD-FROM-DATE.
           MOVE SPACES TO WS-DUE-STR
           MOVE FUNCTION TRIM(WS-F(22)) TO WS-DUE-STR

      * Clean dashes if YYYY-MM-DD
           IF WS-DUE-STR(5:1) = "-" AND WS-DUE-STR(8:1) = "-"
             STRING WS-DUE-STR(1:4) WS-DUE-STR(6:2) WS-DUE-STR(9:2)
               DELIMITED BY SIZE INTO WS-DUE-STR
             END-STRING
           END-IF

           IF TEST-NUMVAL(WS-DUE-STR) = 0 AND
              LENGTH(TRIM(WS-DUE-STR)) = 8
             COMPUTE WS-DUE-NUM = NUMVAL(WS-DUE-STR)
             COMPUTE WS-DUE-INT = INTEGER-OF-DATE(WS-DUE-NUM)
             COMPUTE WS-CALC-DPD = WS-ASOF-INT - WS-DUE-INT
             IF WS-CALC-DPD < 0
               MOVE 0 TO WS-FINAL-DPD
             ELSE
               IF WS-CALC-DPD > 9999
                 MOVE 9999 TO WS-FINAL-DPD
               ELSE
                 MOVE WS-CALC-DPD TO WS-FINAL-DPD
               END-IF
             END-IF
           ELSE
      * Fallback to Field 23 if oldest due date is missing/invalid
             IF TEST-NUMVAL(WS-F(23)) = 0
               COMPUTE WS-FINAL-DPD = NUMVAL(WS-F(23))
             ELSE
               MOVE 1 TO WS-FINAL-DPD
             END-IF
           END-IF.

       1200-CHECK-NPA-CLEARANCE.
           MOVE "N" TO WS-HIT
           PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I > WS-NPA-COUNT
               IF WS-NPA-LOAN(WS-I) = WS-LOAN-ID AND
                  WS-NPA-CLEAR(WS-I) = "Y"
                 MOVE "Y" TO WS-HIT
                 MOVE WS-NPA-VERSION(WS-I) TO WS-CURE-VER
                 EXIT PERFORM
               END-IF
           END-PERFORM.
