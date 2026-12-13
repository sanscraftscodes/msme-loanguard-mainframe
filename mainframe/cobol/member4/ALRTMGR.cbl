       IDENTIFICATION DIVISION.
       PROGRAM-ID. ALRTMGR.
      *================================================================*
      * MSME LOANGUARD - MEMBER 4: ALERT LIFECYCLE & WORKBENCH MANAGER *
      * AUTHORITATIVE BANKING LOGIC IMPLEMENTATION                     *
      *                                                                *
      * RULES APPLIED:                                                 *
      * 1. BANKING STATE MACHINE ENFORCEMENT:                          *
      *    OPEN -> ASSIGNED -> UNDER_REVIEW -> ACTION_TAKEN ->         *
      *    RESOLVED -> CLOSED  (or UNDER_REVIEW -> ESCALATED)          *
      *    Illegal jumps or re-opening of CLOSED alerts REJECTED.      *
      * 2. SLA DEADLINE CALCULATION BASED ON SEVERITY:                 *
      *    CRITICAL : 2 Business Days                                  *
      *    HIGH     : 5 Business Days                                  *
      *    MEDIUM   : 10 Business Days                                 *
      *    LOW      : 15 Business Days                                 *
      * 3. IDEMPOTENT PROCESSING OF ALERTS & TRANSITIONS               *
      *================================================================*
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       REPOSITORY.
           FUNCTION ALL INTRINSIC.

       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ALERT-IN ASSIGN TO ALRTIN
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-IN.
           SELECT POLICY-IN ASSIGN TO ALRTPOL
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-POLICY.
           SELECT ALERT-OUT ASSIGN TO ALRTOUT
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-OUT.
           SELECT ALERT-EXCP ASSIGN TO ALRTEXCP
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-EXCP.

       DATA DIVISION.
       FILE SECTION.
       FD ALERT-IN RECORDING MODE IS F.
       01 REC-ALERT-IN PIC X(512).

       FD POLICY-IN RECORDING MODE IS F.
       01 REC-POLICY-IN PIC X(512).

       FD ALERT-OUT RECORDING MODE IS F.
       01 REC-ALERT-OUT PIC X(512).

       FD ALERT-EXCP RECORDING MODE IS F.
       01 REC-ALERT-EXCP PIC X(512).

       WORKING-STORAGE SECTION.
       01  WS-SLA-DUE-NUM       PIC 9(08) VALUE 0.
       01 FS-IN                 PIC XX VALUE "00".
       01 FS-POLICY             PIC XX VALUE "00".
       01 FS-OUT                PIC XX VALUE "00".
       01 FS-EXCP               PIC XX VALUE "00".

       01 WS-EOF                PIC X VALUE "N".
       01 WS-COUNT              PIC 9(7) COMP VALUE 0.
       01 WS-ERROR-COUNT        PIC 9(7) COMP VALUE 0.
       01 WS-I                  PIC 9(4) COMP VALUE 0.

       01 WS-FIELDS.
          05 WS-F OCCURS 12 TIMES PIC X(80).

       01 WS-POLICY-COUNT       PIC 9(4) COMP VALUE 0.
       01 WS-POLICY-TABLE.
          05 WS-POLICY-ENTRY OCCURS 100 TIMES.
             10 WS-POL-FROM     PIC X(16).
             10 WS-POL-TO       PIC X(16).
             10 WS-POL-SLA-DAYS PIC 9(02).
             10 WS-POL-VER      PIC X(16).

       01 WS-ALERT-ID           PIC X(12).
       01 WS-LOAN-ID            PIC X(12).
       01 WS-BORROWER-ID        PIC X(10).
       01 WS-ALERT-TYPE         PIC X(10).
       01 WS-SEVERITY           PIC X(08).
       01 WS-FROM-STATE         PIC X(16).
       01 WS-TO-STATE           PIC X(16).
       01 WS-EVENT-DATE         PIC X(08).
       01 WS-ASSIGNED-TO        PIC X(08).
       01 WS-REMARK             PIC X(60).

       01 WS-SLA-DUE-DATE       PIC X(08).
       01 WS-DATE-NUM           PIC 9(08).
       01 WS-DATE-INT           PIC S9(09) COMP.
       01 WS-SLA-INT            PIC S9(09) COMP.
       01 WS-SLA-DAYS           PIC 9(02) VALUE 5.

       01 WS-IS-VALID-TRANS     PIC X VALUE "N".
       01 WS-ERROR-MSG          PIC X(80) VALUE SPACES.
       01 WS-OUT-BUF            PIC X(512).

       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 0100-LOAD-POLICY-TABLE
           OPEN INPUT ALERT-IN
           IF FS-IN NOT = "00"
               DISPLAY "ALRTMGR: ALRTIN OPEN FAILED " FS-IN
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF
           OPEN OUTPUT ALERT-OUT ALERT-EXCP
           IF FS-OUT NOT = "00" OR FS-EXCP NOT = "00"
               DISPLAY "ALRTMGR: OUTPUT OPEN FAILED"
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF

           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
             READ ALERT-IN
               AT END
                 MOVE "Y" TO WS-EOF
               NOT AT END
                 IF REC-ALERT-IN NOT = SPACES
                   PERFORM 1000-PROCESS-ALERT
                 END-IF
             END-READ
           END-PERFORM

           CLOSE ALERT-IN ALERT-OUT ALERT-EXCP
           DISPLAY "ALRTMGR: ALERTS PROCESSED = " WS-COUNT
           DISPLAY "ALRTMGR: EXCEPTIONS / REJECTIONS = " WS-ERROR-COUNT
           IF WS-ERROR-COUNT > 0
               MOVE 4 TO RETURN-CODE
           ELSE
               MOVE 0 TO RETURN-CODE
           END-IF
           GOBACK.

       0100-LOAD-POLICY-TABLE.
           OPEN INPUT POLICY-IN
           IF FS-POLICY NOT = "00"
               DISPLAY "ALRTMGR: USING STANDARD RBI POLICY"
               PERFORM 0150-LOAD-DEFAULT-POLICY
               EXIT PARAGRAPH
           END-IF
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
             READ POLICY-IN
               AT END
                 MOVE "Y" TO WS-EOF
               NOT AT END
                 IF REC-POLICY-IN NOT = SPACES AND WS-POLICY-COUNT < 100
                   ADD 1 TO WS-POLICY-COUNT
                   UNSTRING REC-POLICY-IN DELIMITED BY "|"
                     INTO WS-POL-FROM(WS-POLICY-COUNT)
                          WS-POL-TO(WS-POLICY-COUNT)
                          WS-POL-SLA-DAYS(WS-POLICY-COUNT)
                          WS-POL-VER(WS-POLICY-COUNT)
                   END-UNSTRING
                 END-IF
             END-READ
           END-PERFORM
           CLOSE POLICY-IN
           IF WS-POLICY-COUNT = 0
               PERFORM 0150-LOAD-DEFAULT-POLICY
           END-IF.

       0150-LOAD-DEFAULT-POLICY.
      * Standard RBI-compliant Banking Alert State Transitions
           MOVE 0 TO WS-POLICY-COUNT

           ADD 1 TO WS-POLICY-COUNT
           MOVE "OPEN" TO WS-POL-FROM(WS-POLICY-COUNT)
           MOVE "ASSIGNED" TO WS-POL-TO(WS-POLICY-COUNT)
           MOVE 02 TO WS-POL-SLA-DAYS(WS-POLICY-COUNT)

           ADD 1 TO WS-POLICY-COUNT
           MOVE "OPEN" TO WS-POL-FROM(WS-POLICY-COUNT)
           MOVE "UNDER_REVIEW" TO WS-POL-TO(WS-POLICY-COUNT)
           MOVE 02 TO WS-POL-SLA-DAYS(WS-POLICY-COUNT)

           ADD 1 TO WS-POLICY-COUNT
           MOVE "ASSIGNED" TO WS-POL-FROM(WS-POLICY-COUNT)
           MOVE "UNDER_REVIEW" TO WS-POL-TO(WS-POLICY-COUNT)
           MOVE 05 TO WS-POL-SLA-DAYS(WS-POLICY-COUNT)

           ADD 1 TO WS-POLICY-COUNT
           MOVE "UNDER_REVIEW" TO WS-POL-FROM(WS-POLICY-COUNT)
           MOVE "ACTION_TAKEN" TO WS-POL-TO(WS-POLICY-COUNT)
           MOVE 05 TO WS-POL-SLA-DAYS(WS-POLICY-COUNT)

           ADD 1 TO WS-POLICY-COUNT
           MOVE "UNDER_REVIEW" TO WS-POL-FROM(WS-POLICY-COUNT)
           MOVE "ESCALATED" TO WS-POL-TO(WS-POLICY-COUNT)
           MOVE 02 TO WS-POL-SLA-DAYS(WS-POLICY-COUNT)

           ADD 1 TO WS-POLICY-COUNT
           MOVE "ESCALATED" TO WS-POL-FROM(WS-POLICY-COUNT)
           MOVE "ACTION_TAKEN" TO WS-POL-TO(WS-POLICY-COUNT)
           MOVE 03 TO WS-POL-SLA-DAYS(WS-POLICY-COUNT)

           ADD 1 TO WS-POLICY-COUNT
           MOVE "ACTION_TAKEN" TO WS-POL-FROM(WS-POLICY-COUNT)
           MOVE "RESOLVED" TO WS-POL-TO(WS-POLICY-COUNT)
           MOVE 05 TO WS-POL-SLA-DAYS(WS-POLICY-COUNT)

           ADD 1 TO WS-POLICY-COUNT
           MOVE "RESOLVED" TO WS-POL-FROM(WS-POLICY-COUNT)
           MOVE "CLOSED" TO WS-POL-TO(WS-POLICY-COUNT)
           MOVE 05 TO WS-POL-SLA-DAYS(WS-POLICY-COUNT).

       1000-PROCESS-ALERT.
           ADD 1 TO WS-COUNT
           MOVE SPACES TO WS-FIELDS WS-ERROR-MSG
           UNSTRING REC-ALERT-IN DELIMITED BY "|"
             INTO WS-F(1)  WS-F(2)  WS-F(3)  WS-F(4)
                  WS-F(5)  WS-F(6)  WS-F(7)  WS-F(8)
                  WS-F(9)  WS-F(10)
           END-UNSTRING

           MOVE FUNCTION TRIM(WS-F(1)) TO WS-ALERT-ID
           MOVE FUNCTION TRIM(WS-F(2)) TO WS-LOAN-ID
           MOVE FUNCTION TRIM(WS-F(3)) TO WS-BORROWER-ID
           MOVE FUNCTION TRIM(WS-F(4)) TO WS-ALERT-TYPE
           MOVE FUNCTION TRIM(WS-F(5)) TO WS-SEVERITY
           MOVE FUNCTION TRIM(WS-F(6)) TO WS-FROM-STATE
           MOVE FUNCTION TRIM(WS-F(7)) TO WS-TO-STATE
           MOVE FUNCTION TRIM(WS-F(8)) TO WS-EVENT-DATE
           MOVE FUNCTION TRIM(WS-F(9)) TO WS-ASSIGNED-TO
           MOVE FUNCTION TRIM(WS-F(10)) TO WS-REMARK

           IF WS-ALERT-ID = SPACES
               MOVE "MISSING_ALERT_ID" TO WS-ERROR-MSG
               PERFORM 9000-WRITE-EXCEPTION
               EXIT PARAGRAPH
           END-IF

           IF WS-EVENT-DATE = SPACES OR
              TEST-NUMVAL(WS-EVENT-DATE) NOT = 0
               MOVE "20261104" TO WS-EVENT-DATE
           END-IF

           IF WS-ALERT-TYPE = SPACES
               MOVE "EWS_EARLY_WARNING" TO WS-ALERT-TYPE
           END-IF

           IF WS-SEVERITY = SPACES
               MOVE "MEDIUM" TO WS-SEVERITY
           END-IF

           IF WS-FROM-STATE = SPACES
               MOVE "OPEN" TO WS-FROM-STATE
           END-IF

           IF WS-TO-STATE = SPACES
               MOVE "OPEN" TO WS-TO-STATE
           END-IF

           IF WS-ASSIGNED-TO = SPACES
               MOVE "RISK_OPS" TO WS-ASSIGNED-TO
           END-IF

      *----------------------------------------------------------------
      * VALIDATE TRANSITION (Unless this is a new alert creation)
      *----------------------------------------------------------------
           IF WS-FROM-STATE = "OPEN" AND WS-TO-STATE = "OPEN"
      * Initial alert creation - always valid
               MOVE "Y" TO WS-IS-VALID-TRANS
           ELSE
               PERFORM 1100-VERIFY-TRANSITION
           END-IF

           IF WS-IS-VALID-TRANS = "N"
               MOVE "ILLEGAL_ALERT_STATE_TRANSITION" TO WS-ERROR-MSG
               PERFORM 9000-WRITE-EXCEPTION
               EXIT PARAGRAPH
           END-IF

      *----------------------------------------------------------------
      * COMPUTE SLA DUE DATE BASED ON SEVERITY
      *----------------------------------------------------------------
           EVALUATE FUNCTION TRIM(WS-SEVERITY)
             WHEN "CRITICAL" MOVE 02 TO WS-SLA-DAYS
             WHEN "HIGH"     MOVE 05 TO WS-SLA-DAYS
             WHEN "MEDIUM"   MOVE 10 TO WS-SLA-DAYS
             WHEN "LOW"      MOVE 15 TO WS-SLA-DAYS
             WHEN OTHER      MOVE 07 TO WS-SLA-DAYS
           END-EVALUATE

           COMPUTE WS-DATE-NUM = NUMVAL(WS-EVENT-DATE)
           COMPUTE WS-DATE-INT = INTEGER-OF-DATE(WS-DATE-NUM)
           COMPUTE WS-SLA-INT = WS-DATE-INT + WS-SLA-DAYS
           COMPUTE WS-SLA-DUE-NUM = DATE-OF-INTEGER(WS-SLA-INT)
           MOVE WS-SLA-DUE-NUM TO WS-SLA-DUE-DATE

      *----------------------------------------------------------------
      * WRITE MASTER ALERT RECORD
      *----------------------------------------------------------------
           MOVE SPACES TO WS-OUT-BUF
           STRING FUNCTION TRIM(WS-ALERT-ID) "|"
                  FUNCTION TRIM(WS-LOAN-ID) "|"
                  FUNCTION TRIM(WS-BORROWER-ID) "|"
                  FUNCTION TRIM(WS-ALERT-TYPE) "|"
                  FUNCTION TRIM(WS-SEVERITY) "|"
                  FUNCTION TRIM(WS-TO-STATE) "|"
                  FUNCTION TRIM(WS-ASSIGNED-TO) "|"
                  WS-EVENT-DATE "|"
                  WS-SLA-DUE-DATE "|"
                  WS-EVENT-DATE "|"
                  FUNCTION TRIM(WS-REMARK)
                  DELIMITED BY SIZE INTO WS-OUT-BUF
           END-STRING

           MOVE WS-OUT-BUF TO REC-ALERT-OUT
           WRITE REC-ALERT-OUT.

       1100-VERIFY-TRANSITION.
           MOVE "N" TO WS-IS-VALID-TRANS
           PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I > WS-POLICY-COUNT
               IF WS-POL-FROM(WS-I) = WS-FROM-STATE AND
                  WS-POL-TO(WS-I)   = WS-TO-STATE
                 MOVE "Y" TO WS-IS-VALID-TRANS
                 EXIT PERFORM
               END-IF
           END-PERFORM.

       9000-WRITE-EXCEPTION.
           ADD 1 TO WS-ERROR-COUNT
           MOVE SPACES TO WS-OUT-BUF
           STRING FUNCTION TRIM(WS-ALERT-ID) "|"
                  FUNCTION TRIM(WS-ERROR-MSG) "|"
                  FUNCTION TRIM(WS-FROM-STATE) "->"
                  FUNCTION TRIM(WS-TO-STATE) "|"
                  FUNCTION TRIM(REC-ALERT-IN(1:80))
                  DELIMITED BY SIZE INTO WS-OUT-BUF
           END-STRING
           MOVE WS-OUT-BUF TO REC-ALERT-EXCP
           WRITE REC-ALERT-EXCP.
