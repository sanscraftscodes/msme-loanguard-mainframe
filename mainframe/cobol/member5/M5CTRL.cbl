       IDENTIFICATION DIVISION.
       PROGRAM-ID. M5CTRL.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT M3SUM-IN ASSIGN TO M3SUMI
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-M3SUM.
           SELECT M3EXCP-IN ASSIGN TO M3EXCPI
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-M3EXCP.
           SELECT LOANQ-IN ASSIGN TO LOANQI
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-LOANQ.
           SELECT CLASS-IN ASSIGN TO CLASSI
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-CLASS.
           SELECT PROV-IN ASSIGN TO PROVI
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-PROV.
           SELECT PROVEXCP-IN ASSIGN TO PROVXI
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-PROVX.
           SELECT EWS-IN ASSIGN TO EWSI
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-EWS.
           SELECT EWSEXCP-IN ASSIGN TO EWSXI
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-EWSX.
           SELECT ALERT-IN ASSIGN TO ALERTI
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-ALERT.
           SELECT ALRTEXCP-IN ASSIGN TO ALRTXI
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-ALRTX.
           SELECT SUMMARY-OUT ASSIGN TO M5SUM
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-SUMOUT.
           SELECT EXCEPTION-OUT ASSIGN TO M5EXCP
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-EXCPOUT.
       DATA DIVISION.
       FILE SECTION.
       FD  M3SUM-IN RECORDING MODE IS F.
       01  REC-M3SUM PIC X(512).
       FD  M3EXCP-IN RECORDING MODE IS F.
       01  REC-M3EXCP PIC X(512).
       FD  LOANQ-IN RECORDING MODE IS F.
       01  REC-LOANQ PIC X(512).
       FD  CLASS-IN RECORDING MODE IS F.
       01  REC-CLASS PIC X(512).
       FD  PROV-IN RECORDING MODE IS F.
       01  REC-PROV PIC X(512).
       FD  PROVEXCP-IN RECORDING MODE IS F.
       01  REC-PROVEXCP PIC X(512).
       FD  EWS-IN RECORDING MODE IS F.
       01  REC-EWS PIC X(512).
       FD  EWSEXCP-IN RECORDING MODE IS F.
       01  REC-EWSEXCP PIC X(512).
       FD  ALERT-IN RECORDING MODE IS F.
       01  REC-ALERT PIC X(512).
       FD  ALRTEXCP-IN RECORDING MODE IS F.
       01  REC-ALRTEXCP PIC X(512).
       FD  SUMMARY-OUT RECORDING MODE IS F.
       01  REC-M5SUM PIC X(512).
       FD  EXCEPTION-OUT RECORDING MODE IS F.
       01  REC-M5EXCP PIC X(512).
       WORKING-STORAGE SECTION.
       01  FS-M3SUM PIC XX.
       01  FS-M3EXCP PIC XX.
       01  FS-LOANQ PIC XX.
       01  FS-CLASS PIC XX.
       01  FS-PROV PIC XX.
       01  FS-PROVX PIC XX.
       01  FS-EWS PIC XX.
       01  FS-EWSX PIC XX.
       01  FS-ALERT PIC XX.
       01  FS-ALRTX PIC XX.
       01  FS-SUMOUT PIC XX.
       01  FS-EXCPOUT PIC XX.
       01  WS-EOF PIC X VALUE "N".
       01  WS-M3SUM-COUNT PIC 9(8) COMP-5 VALUE 0.
       01  WS-M3EXCP-COUNT PIC 9(8) COMP-5 VALUE 0.
       01  WS-LOANQ-COUNT PIC 9(8) COMP-5 VALUE 0.
       01  WS-CLASS-COUNT PIC 9(8) COMP-5 VALUE 0.
       01  WS-PROV-COUNT PIC 9(8) COMP-5 VALUE 0.
       01  WS-PROVX-COUNT PIC 9(8) COMP-5 VALUE 0.
       01  WS-EWS-COUNT PIC 9(8) COMP-5 VALUE 0.
       01  WS-EWSX-COUNT PIC 9(8) COMP-5 VALUE 0.
       01  WS-ALERT-COUNT PIC 9(8) COMP-5 VALUE 0.
       01  WS-ALRTX-COUNT PIC 9(8) COMP-5 VALUE 0.
       01  WS-RECON-HIT PIC 9(4) COMP VALUE 0.
       01  WS-EXCP-COUNT PIC 9(8) COMP-5 VALUE 0.
       01  WS-CONTROL-ERRORS PIC 9(8) COMP-5 VALUE 0.
       01  WS-CODE PIC X(32).
       01  WS-DETAIL PIC X(96).
       01  WS-STATUS PIC X(20).
       01  WS-OUT-TEXT PIC X(512).
       01  WS-LOANQ-DISP PIC 9(8).
       01  WS-CLASS-DISP PIC 9(8).
       01  WS-M3EXCP-DISP PIC 9(8).
       01  WS-PROV-DISP PIC 9(8).
       01  WS-PROVX-DISP PIC 9(8).
       01  WS-EWS-DISP PIC 9(8).
       01  WS-EWSX-DISP PIC 9(8).
       01  WS-ALERT-DISP PIC 9(8).
       01  WS-ALRTX-DISP PIC 9(8).
       01  WS-EXCP-DISP PIC 9(8).
       01  WS-CTRL-DISP PIC 9(8).
       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN OUTPUT SUMMARY-OUT EXCEPTION-OUT
           IF FS-SUMOUT NOT = "00" OR FS-EXCPOUT NOT = "00"
               DISPLAY "M5CTRL: OUTPUT OPEN FAILED"
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF
           OPEN INPUT M3SUM-IN M3EXCP-IN LOANQ-IN CLASS-IN
             PROV-IN PROVEXCP-IN EWS-IN EWSEXCP-IN
             ALERT-IN ALRTEXCP-IN
           IF FS-M3SUM NOT = "00" OR FS-M3EXCP NOT = "00"
             OR FS-LOANQ NOT = "00" OR FS-CLASS NOT = "00"
             OR FS-PROV NOT = "00" OR FS-PROVX NOT = "00"
             OR FS-EWS NOT = "00" OR FS-EWSX NOT = "00"
             OR FS-ALERT NOT = "00" OR FS-ALRTX NOT = "00"
               DISPLAY "M5CTRL: REQUIRED INPUT OPEN FAILED"
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF
           PERFORM 1000-READ-M3SUM
           PERFORM 1100-READ-M3EXCP
           PERFORM 1200-READ-LOANQ
           PERFORM 1300-READ-CLASS
           PERFORM 1400-READ-PROV
           PERFORM 1500-READ-PROVEXCP
           PERFORM 1600-READ-EWS
           PERFORM 1700-READ-EWSX
           PERFORM 1800-READ-ALERT
           PERFORM 1900-READ-ALRTX
           PERFORM 8000-CHECK-CONTROLS
           PERFORM 8100-WRITE-SUMMARY
           CLOSE M3SUM-IN M3EXCP-IN LOANQ-IN CLASS-IN
             PROV-IN PROVEXCP-IN EWS-IN EWSEXCP-IN
             ALERT-IN ALRTEXCP-IN SUMMARY-OUT EXCEPTION-OUT
           DISPLAY "M5CTRL LOANQ=" WS-LOANQ-COUNT
           DISPLAY "M5CTRL CLASS=" WS-CLASS-COUNT
           DISPLAY "M5CTRL CONTROL-ERRORS=" WS-CONTROL-ERRORS
           DISPLAY "M5CTRL EXCEPTIONS=" WS-EXCP-COUNT
           DISPLAY "M5CTRL GATES=BLOCKED"
           MOVE 4 TO RETURN-CODE
           GOBACK.
       1000-READ-M3SUM.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ M3SUM-IN
                 AT END MOVE "Y" TO WS-EOF
               END-READ
               IF WS-EOF NOT = "Y"
                   ADD 1 TO WS-M3SUM-COUNT
                   INSPECT REC-M3SUM TALLYING WS-RECON-HIT
                     FOR ALL "RECON=BLOCKED_POLICY_REQUIRED"
               END-IF
           END-PERFORM.
       1100-READ-M3EXCP.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ M3EXCP-IN
                 AT END MOVE "Y" TO WS-EOF
               END-READ
               IF WS-EOF NOT = "Y"
                   ADD 1 TO WS-M3EXCP-COUNT
               END-IF
           END-PERFORM.
       1200-READ-LOANQ.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ LOANQ-IN
                 AT END MOVE "Y" TO WS-EOF
               END-READ
               IF WS-EOF NOT = "Y"
                   ADD 1 TO WS-LOANQ-COUNT
               END-IF
           END-PERFORM.
       1300-READ-CLASS.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ CLASS-IN
                 AT END MOVE "Y" TO WS-EOF
               END-READ
               IF WS-EOF NOT = "Y"
                   ADD 1 TO WS-CLASS-COUNT
               END-IF
           END-PERFORM.
       1400-READ-PROV.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ PROV-IN
                 AT END MOVE "Y" TO WS-EOF
               END-READ
               IF WS-EOF NOT = "Y"
                   ADD 1 TO WS-PROV-COUNT
               END-IF
           END-PERFORM.
       1500-READ-PROVEXCP.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ PROVEXCP-IN
                 AT END MOVE "Y" TO WS-EOF
               END-READ
               IF WS-EOF NOT = "Y"
                   ADD 1 TO WS-PROVX-COUNT
               END-IF
           END-PERFORM.
       1600-READ-EWS.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ EWS-IN
                 AT END MOVE "Y" TO WS-EOF
               END-READ
               IF WS-EOF NOT = "Y"
                   ADD 1 TO WS-EWS-COUNT
               END-IF
           END-PERFORM.
       1700-READ-EWSX.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ EWSEXCP-IN
                 AT END MOVE "Y" TO WS-EOF
               END-READ
               IF WS-EOF NOT = "Y"
                   ADD 1 TO WS-EWSX-COUNT
               END-IF
           END-PERFORM.
       1800-READ-ALERT.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ ALERT-IN
                 AT END MOVE "Y" TO WS-EOF
               END-READ
               IF WS-EOF NOT = "Y"
                   ADD 1 TO WS-ALERT-COUNT
               END-IF
           END-PERFORM.
       1900-READ-ALRTX.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ ALRTEXCP-IN
                 AT END MOVE "Y" TO WS-EOF
               END-READ
               IF WS-EOF NOT = "Y"
                   ADD 1 TO WS-ALRTX-COUNT
               END-IF
           END-PERFORM.
       8000-CHECK-CONTROLS.
           IF WS-M3SUM-COUNT NOT = 1
               MOVE "M501" TO WS-CODE
               MOVE "M3 summary must contain one record" TO WS-DETAIL
               PERFORM 9000-WRITE-EXCEPTION
               ADD 1 TO WS-CONTROL-ERRORS
           END-IF
           IF WS-RECON-HIT = 0
               MOVE "M502" TO WS-CODE
               MOVE "M3 reconciliation status missing" TO WS-DETAIL
               PERFORM 9000-WRITE-EXCEPTION
               ADD 1 TO WS-CONTROL-ERRORS
           END-IF
           IF WS-M3EXCP-COUNT > 0
               MOVE "M503" TO WS-CODE
               MOVE "M3 validation exception rows present" TO WS-DETAIL
               PERFORM 9000-WRITE-EXCEPTION
               ADD 1 TO WS-CONTROL-ERRORS
           END-IF
           IF WS-LOANQ-COUNT NOT = WS-CLASS-COUNT
               MOVE "M504" TO WS-CODE
               MOVE "Loan and classification counts differ" TO WS-DETAIL
               PERFORM 9000-WRITE-EXCEPTION
               ADD 1 TO WS-CONTROL-ERRORS
           END-IF
           IF WS-PROVX-COUNT > 0
               MOVE "M505" TO WS-CODE
               MOVE "Provision test exceptions are present" TO WS-DETAIL
               PERFORM 9000-WRITE-EXCEPTION
           END-IF
           IF WS-EWSX-COUNT > 0
               MOVE "M506" TO WS-CODE
               MOVE "EWS test exceptions are present" TO WS-DETAIL
               PERFORM 9000-WRITE-EXCEPTION
           END-IF
           IF WS-ALRTX-COUNT > 0
               MOVE "M507" TO WS-CODE
               MOVE "Alert test exceptions are present" TO WS-DETAIL
               PERFORM 9000-WRITE-EXCEPTION
           END-IF
           MOVE "M508" TO WS-CODE
           MOVE "Production policies remain unapproved" TO WS-DETAIL
           PERFORM 9000-WRITE-EXCEPTION.
       8100-WRITE-SUMMARY.
           MOVE "INTERIM_BLOCKED" TO WS-STATUS
           IF WS-CONTROL-ERRORS > 0
               MOVE "CONTROL_EXCEPTION" TO WS-STATUS
           END-IF
           MOVE WS-LOANQ-COUNT TO WS-LOANQ-DISP
           MOVE WS-CLASS-COUNT TO WS-CLASS-DISP
           MOVE WS-M3EXCP-COUNT TO WS-M3EXCP-DISP
           MOVE WS-PROV-COUNT TO WS-PROV-DISP
           MOVE WS-PROVX-COUNT TO WS-PROVX-DISP
           MOVE WS-EWS-COUNT TO WS-EWS-DISP
           MOVE WS-EWSX-COUNT TO WS-EWSX-DISP
           MOVE WS-ALERT-COUNT TO WS-ALERT-DISP
           MOVE WS-ALRTX-COUNT TO WS-ALRTX-DISP
           MOVE WS-EXCP-COUNT TO WS-EXCP-DISP
           MOVE WS-CONTROL-ERRORS TO WS-CTRL-DISP
           MOVE SPACES TO REC-M5SUM
           STRING
             "M5SUMMARY|STATUS=" FUNCTION TRIM(WS-STATUS)
             "|LOANQ="
             WS-LOANQ-DISP "|CLASS=" WS-CLASS-DISP
             "|M3EXCP=" WS-M3EXCP-DISP
             "|PROV=" WS-PROV-DISP "|PROVEXCP=" WS-PROVX-DISP
             "|EWS=" WS-EWS-DISP "|EWSEXCP=" WS-EWSX-DISP
             "|ALERT=" WS-ALERT-DISP "|ALRTEXCP=" WS-ALRTX-DISP
             "|M5EXCP=" WS-EXCP-DISP "|CTRLERR=" WS-CTRL-DISP
             "|RECON=BLOCKED_POLICY_REQUIRED"
             DELIMITED BY SIZE INTO REC-M5SUM
           END-STRING
           WRITE REC-M5SUM.
       9000-WRITE-EXCEPTION.
           ADD 1 TO WS-EXCP-COUNT
           MOVE SPACES TO WS-OUT-TEXT
           STRING "M5CONTROL|" FUNCTION TRIM(WS-CODE) "|"
             FUNCTION TRIM(WS-DETAIL)
             DELIMITED BY SIZE INTO WS-OUT-TEXT
           END-STRING
           MOVE WS-OUT-TEXT TO REC-M5EXCP
           WRITE REC-M5EXCP.
