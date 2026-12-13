       IDENTIFICATION DIVISION.
       PROGRAM-ID. PROVCALC.
      *================================================================*
      * MSME LOANGUARD - MEMBER 4: PRUDENTIAL PROVISIONING ENGINE      *
      * AUTHORITATIVE BANKING LOGIC IMPLEMENTATION (RBI PRUDENTIAL)    *
      *                                                                *
      * RULES APPLIED (RBI MASTER CIRCULAR - PRUDENTIAL NORMS):        *
      * 1. STANDARD ASSETS (STD, SMA-0, SMA-1, SMA-2):                 *
      *    MSME Advances: 0.25% on total outstanding balance           *
      * 2. SUB-STANDARD ASSETS (NPA <= 12 months / DPD 91-365):        *
      *    Secured portion: 15% | Unsecured portion: 25%               *
      * 3. DOUBTFUL ASSETS:                                            *
      *    D1 (up to 1 year doubtful):    Secured 25% | Unsecured 100% *
      *    D2 (1 to 3 years doubtful):   Secured 40% | Unsecured 100% *
      *    D3 (> 3 years doubtful):     Secured 100% | Unsecured 100% *
      * 4. LOSS ASSETS:                                                *
      *    100% on total outstanding balance                           *
      *================================================================*
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       REPOSITORY.
           FUNCTION ALL INTRINSIC.

       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PROV-IN ASSIGN TO PROVIN
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-IN.
           SELECT PROV-OUT ASSIGN TO PROVOUT
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-OUT.
           SELECT PROV-EXCP ASSIGN TO PROVEXCP
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-EXCP.

       DATA DIVISION.
       FILE SECTION.
       FD PROV-IN RECORDING MODE IS F.
       01 REC-PROV-IN PIC X(512).

       FD PROV-OUT RECORDING MODE IS F.
       01 REC-PROV-OUT PIC X(512).

       FD PROV-EXCP RECORDING MODE IS F.
       01 REC-PROV-EXCP PIC X(512).

       WORKING-STORAGE SECTION.
       01 FS-IN                 PIC XX VALUE "00".
       01 FS-OUT                PIC XX VALUE "00".
       01 FS-EXCP               PIC XX VALUE "00".

       01 WS-EOF                PIC X VALUE "N".
       01 WS-COUNT              PIC 9(7) COMP VALUE 0.
       01 WS-ERROR-COUNT        PIC 9(7) COMP VALUE 0.

       01 WS-FIELDS.
          05 WS-F OCCURS 30 TIMES PIC X(80).

       01 WS-LOAN-ID            PIC X(12).
       01 WS-AS-OF-DATE         PIC X(08).
       01 WS-ASSET-CLASS        PIC X(05).
       01 WS-DOUBTFUL-CAT       PIC X(03) VALUE "NA ".
       01 WS-SECURED-FLAG       PIC X(01) VALUE "N".
       01 WS-DPD                PIC 9(05) VALUE 0.

       01 WS-OUTSTANDING        PIC S9(13)V99 COMP-3 VALUE 0.
       01 WS-COLLATERAL         PIC S9(13)V99 COMP-3 VALUE 0.
       01 WS-SECURED-BASE       PIC S9(13)V99 COMP-3 VALUE 0.
       01 WS-UNSECURED-BASE     PIC S9(13)V99 COMP-3 VALUE 0.

       01 WS-SECURED-RATE       PIC S9(1)V9(4) COMP-3 VALUE 0.
       01 WS-UNSECURED-RATE     PIC S9(1)V9(4) COMP-3 VALUE 0.

       01 WS-SECURED-PROV       PIC S9(13)V99 COMP-3 VALUE 0.
       01 WS-UNSECURED-PROV     PIC S9(13)V99 COMP-3 VALUE 0.
       01 WS-TOTAL-PROVISION    PIC S9(13)V99 COMP-3 VALUE 0.

      * Display formatted fields
       01 WS-OUT-EDIT           PIC Z(12)9.99.
       01 WS-COLLAT-EDIT        PIC Z(12)9.99.
       01 WS-SEC-BASE-EDIT      PIC Z(12)9.99.
       01 WS-UNSEC-BASE-EDIT    PIC Z(12)9.99.
       01 WS-SEC-RATE-EDIT      PIC 9.9999.
       01 WS-UNSEC-RATE-EDIT    PIC 9.9999.
       01 WS-SEC-PROV-EDIT      PIC Z(12)9.99.
       01 WS-UNSEC-PROV-EDIT    PIC Z(12)9.99.
       01 WS-TOTAL-PROV-EDIT    PIC Z(12)9.99.

       01 WS-ERROR-MSG          PIC X(80) VALUE SPACES.
       01 WS-OUT-BUF            PIC X(512).

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT PROV-IN
           IF FS-IN NOT = "00"
               DISPLAY "PROVCALC: PROVIN OPEN FAILED " FS-IN
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF
           OPEN OUTPUT PROV-OUT PROV-EXCP
           IF FS-OUT NOT = "00" OR FS-EXCP NOT = "00"
               DISPLAY "PROVCALC: OUTPUT OPEN FAILED"
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF

           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
             READ PROV-IN
               AT END
                 MOVE "Y" TO WS-EOF
               NOT AT END
                 IF REC-PROV-IN NOT = SPACES
                   PERFORM 1000-PROCESS-RECORD
                 END-IF
             END-READ
           END-PERFORM

           CLOSE PROV-IN PROV-OUT PROV-EXCP
           DISPLAY "PROVCALC: PROVISIONING RUN COMPLETED"
           DISPLAY "PROVCALC: ACCOUNTS PROCESSED = " WS-COUNT
           DISPLAY "PROVCALC: EXCEPTIONS = " WS-ERROR-COUNT
           IF WS-ERROR-COUNT > 0
               MOVE 4 TO RETURN-CODE
           ELSE
               MOVE 0 TO RETURN-CODE
           END-IF
           GOBACK.

       1000-PROCESS-RECORD.
           ADD 1 TO WS-COUNT
           MOVE SPACES TO WS-FIELDS WS-ERROR-MSG
           UNSTRING REC-PROV-IN DELIMITED BY "|"
             INTO WS-F(1)  WS-F(2)  WS-F(3)  WS-F(4)
                  WS-F(5)  WS-F(6)  WS-F(7)  WS-F(8)
                  WS-F(9)  WS-F(10) WS-F(11) WS-F(12)
                  WS-F(13) WS-F(14) WS-F(15) WS-F(16)
                  WS-F(17) WS-F(18) WS-F(19) WS-F(20)
                  WS-F(21) WS-F(22) WS-F(23) WS-F(24)
                  WS-F(25) WS-F(26)
           END-UNSTRING

           MOVE FUNCTION TRIM(WS-F(1)) TO WS-LOAN-ID
           IF WS-LOAN-ID = SPACES
               MOVE "MISSING_LOAN_ID" TO WS-ERROR-MSG
               PERFORM 9000-WRITE-EXCEPTION
               EXIT PARAGRAPH
           END-IF

      * Determine if input is 14-field M4CLASS or 26-field LOAN_ACCOUNT
           IF WS-F(10) NOT = SPACES AND WS-F(15) = SPACES
      * Input is M4CLASS format
               MOVE FUNCTION TRIM(WS-F(3))  TO WS-AS-OF-DATE
               COMPUTE WS-DPD = NUMVAL(WS-F(4))
               MOVE FUNCTION TRIM(WS-F(5))  TO WS-ASSET-CLASS
               MOVE FUNCTION TRIM(WS-F(11)) TO WS-SECURED-FLAG
               IF TEST-NUMVAL(WS-F(10)) = 0
                   COMPUTE WS-OUTSTANDING = NUMVAL(WS-F(10))
               ELSE
                   MOVE 0 TO WS-OUTSTANDING
               END-IF
               IF TEST-NUMVAL(WS-F(12)) = 0
                   COMPUTE WS-COLLATERAL = NUMVAL(WS-F(12))
               ELSE
                   MOVE 0 TO WS-COLLATERAL
               END-IF
           ELSE
      * Input is LOAN_ACCOUNT format (26 fields)
               MOVE FUNCTION TRIM(WS-F(25)) TO WS-AS-OF-DATE
               IF TEST-NUMVAL(WS-F(23)) = 0
                   COMPUTE WS-DPD = NUMVAL(WS-F(23))
               ELSE
                   MOVE 0 TO WS-DPD
               END-IF
               MOVE FUNCTION TRIM(WS-F(24)) TO WS-ASSET-CLASS
               MOVE FUNCTION TRIM(WS-F(19)) TO WS-SECURED-FLAG
               IF TEST-NUMVAL(WS-F(7)) = 0
                   COMPUTE WS-OUTSTANDING = NUMVAL(WS-F(7))
               ELSE
                   MOVE 0 TO WS-OUTSTANDING
               END-IF
               IF TEST-NUMVAL(WS-F(20)) = 0
                   COMPUTE WS-COLLATERAL = NUMVAL(WS-F(20))
               ELSE
                   MOVE 0 TO WS-COLLATERAL
               END-IF
           END-IF

           IF WS-AS-OF-DATE = SPACES
               MOVE "20261104" TO WS-AS-OF-DATE
           END-IF

      *----------------------------------------------------------------
      * STEP 1: CALCULATE SECURED AND UNSECURED PROVISIONING BASES
      *----------------------------------------------------------------
           IF WS-OUTSTANDING <= 0
               MOVE 0 TO WS-SECURED-BASE WS-UNSECURED-BASE
                         WS-SECURED-PROV WS-UNSECURED-PROV
                         WS-TOTAL-PROVISION
               PERFORM 2000-WRITE-OUTPUT
               EXIT PARAGRAPH
           END-IF

           IF WS-SECURED-FLAG = "Y"
               IF WS-COLLATERAL >= WS-OUTSTANDING
                   MOVE WS-OUTSTANDING TO WS-SECURED-BASE
                   MOVE 0 TO WS-UNSECURED-BASE
               ELSE
                   MOVE WS-COLLATERAL TO WS-SECURED-BASE
                   COMPUTE WS-UNSECURED-BASE =
                       WS-OUTSTANDING - WS-COLLATERAL
               END-IF
           ELSE
               MOVE 0 TO WS-SECURED-BASE
               MOVE WS-OUTSTANDING TO WS-UNSECURED-BASE
           END-IF

      *----------------------------------------------------------------
      * STEP 2: APPLY RBI PROVISIONING RATES PER ASSET CLASS & AGE
      *----------------------------------------------------------------
           MOVE "NA " TO WS-DOUBTFUL-CAT
           EVALUATE TRUE
             WHEN WS-ASSET-CLASS = "STD"   OR
                  WS-ASSET-CLASS = "SMA-0" OR
                  WS-ASSET-CLASS = "SMA-1" OR
                  WS-ASSET-CLASS = "SMA-2"
               MOVE 0.0025 TO WS-SECURED-RATE
               MOVE 0.0025 TO WS-UNSECURED-RATE

             WHEN WS-ASSET-CLASS = "NPA"
               IF WS-DPD <= 365
      * Sub-standard Asset (NPA up to 1 year)
                   MOVE "SUB" TO WS-DOUBTFUL-CAT
                   MOVE 0.1500 TO WS-SECURED-RATE
                   MOVE 0.2500 TO WS-UNSECURED-RATE
               ELSE
                 IF WS-DPD <= 730
      * Doubtful 1 (NPA 1-2 years)
                     MOVE "D1 " TO WS-DOUBTFUL-CAT
                     MOVE 0.2500 TO WS-SECURED-RATE
                     MOVE 1.0000 TO WS-UNSECURED-RATE
                 ELSE
                   IF WS-DPD <= 1095
      * Doubtful 2 (NPA 2-3 years)
                       MOVE "D2 " TO WS-DOUBTFUL-CAT
                       MOVE 0.4000 TO WS-SECURED-RATE
                       MOVE 1.0000 TO WS-UNSECURED-RATE
                   ELSE
      * Doubtful 3 / Loss (NPA > 3 years)
                       MOVE "D3 " TO WS-DOUBTFUL-CAT
                       MOVE 1.0000 TO WS-SECURED-RATE
                       MOVE 1.0000 TO WS-UNSECURED-RATE
                   END-IF
                 END-IF
               END-IF

             WHEN WS-ASSET-CLASS = "LOSS"
               MOVE "LOS" TO WS-DOUBTFUL-CAT
               MOVE 1.0000 TO WS-SECURED-RATE
               MOVE 1.0000 TO WS-UNSECURED-RATE

             WHEN OTHER
      * Conservative default: 0.25% standard
               MOVE 0.0025 TO WS-SECURED-RATE
               MOVE 0.0025 TO WS-UNSECURED-RATE
           END-EVALUATE

      *----------------------------------------------------------------
      * STEP 3: COMPUTE PROVISIONS (ROUNDED HALF-UP)
      *----------------------------------------------------------------
           COMPUTE WS-SECURED-PROV ROUNDED =
               WS-SECURED-BASE * WS-SECURED-RATE
           COMPUTE WS-UNSECURED-PROV ROUNDED =
               WS-UNSECURED-BASE * WS-UNSECURED-RATE
           COMPUTE WS-TOTAL-PROVISION =
               WS-SECURED-PROV + WS-UNSECURED-PROV

           PERFORM 2000-WRITE-OUTPUT.

       2000-WRITE-OUTPUT.
           MOVE WS-OUTSTANDING     TO WS-OUT-EDIT
           MOVE WS-COLLATERAL      TO WS-COLLAT-EDIT
           MOVE WS-SECURED-BASE    TO WS-SEC-BASE-EDIT
           MOVE WS-UNSECURED-BASE  TO WS-UNSEC-BASE-EDIT
           MOVE WS-SECURED-RATE    TO WS-SEC-RATE-EDIT
           MOVE WS-UNSECURED-RATE  TO WS-UNSEC-RATE-EDIT
           MOVE WS-SECURED-PROV    TO WS-SEC-PROV-EDIT
           MOVE WS-UNSECURED-PROV  TO WS-UNSEC-PROV-EDIT
           MOVE WS-TOTAL-PROVISION TO WS-TOTAL-PROV-EDIT

           MOVE SPACES TO WS-OUT-BUF
           STRING FUNCTION TRIM(WS-AS-OF-DATE) "|"
                  FUNCTION TRIM(WS-LOAN-ID) "|"
                  FUNCTION TRIM(WS-ASSET-CLASS) "|"
                  FUNCTION TRIM(WS-DOUBTFUL-CAT) "|"
                  FUNCTION TRIM(WS-OUT-EDIT) "|"
                  FUNCTION TRIM(WS-COLLAT-EDIT) "|"
                  FUNCTION TRIM(WS-SEC-BASE-EDIT) "|"
                  FUNCTION TRIM(WS-UNSEC-BASE-EDIT) "|"
                  FUNCTION TRIM(WS-SEC-RATE-EDIT) "|"
                  FUNCTION TRIM(WS-UNSEC-RATE-EDIT) "|"
                  FUNCTION TRIM(WS-SEC-PROV-EDIT) "|"
                  FUNCTION TRIM(WS-UNSEC-PROV-EDIT) "|"
                  FUNCTION TRIM(WS-TOTAL-PROV-EDIT) "|"
                  "RBI-2026-V1"
                  DELIMITED BY SIZE INTO WS-OUT-BUF
           END-STRING

           MOVE WS-OUT-BUF TO REC-PROV-OUT
           WRITE REC-PROV-OUT.

       9000-WRITE-EXCEPTION.
           ADD 1 TO WS-ERROR-COUNT
           MOVE SPACES TO WS-OUT-BUF
           STRING FUNCTION TRIM(WS-LOAN-ID) "|"
                  FUNCTION TRIM(WS-ERROR-MSG) "|"
                  FUNCTION TRIM(REC-PROV-IN(1:100))
                  DELIMITED BY SIZE INTO WS-OUT-BUF
           END-STRING
           MOVE WS-OUT-BUF TO REC-PROV-EXCP
           WRITE REC-PROV-EXCP.
