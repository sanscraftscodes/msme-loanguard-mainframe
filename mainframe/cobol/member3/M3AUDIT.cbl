       IDENTIFICATION DIVISION.
       PROGRAM-ID. M3AUDIT.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT LOAN-IN ASSIGN TO LOANMST
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-LOAN.
           SELECT TXN-IN ASSIGN TO LOANTXN
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-TXN.
           SELECT SCHED-IN ASSIGN TO SCHEDULE
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-SCHED.
           SELECT DISB-IN ASSIGN TO DISBEXCP
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-DISB.
           SELECT LOAN-OUT ASSIGN TO LOANQ
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-LOAN-OUT.
           SELECT EXCP-OUT ASSIGN TO M3EXCP
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-EXCP.
           SELECT SUMMARY-OUT ASSIGN TO M3SUM
             ORGANIZATION IS SEQUENTIAL
             FILE STATUS IS FS-SUM.
       DATA DIVISION.
       FILE SECTION.
       FD  LOAN-IN
           RECORDING MODE IS F.
       01  REC-LOAN-IN                 PIC X(512).
       FD  TXN-IN
           RECORDING MODE IS F.
       01  REC-TXN-IN                  PIC X(512).
       FD  SCHED-IN
           RECORDING MODE IS F.
       01  REC-SCHED-IN                PIC X(512).
       FD  DISB-IN
           RECORDING MODE IS F.
       01  REC-DISB-IN                 PIC X(512).
       FD  LOAN-OUT
           RECORDING MODE IS F.
       01  REC-LOAN-OUT                PIC X(512).
       FD  EXCP-OUT
           RECORDING MODE IS F.
       01  REC-EXCP-OUT                PIC X(512).
       FD  SUMMARY-OUT
           RECORDING MODE IS F.
       01  REC-SUMMARY-OUT             PIC X(512).
       WORKING-STORAGE SECTION.
       01  FS-LOAN                     PIC XX.
       01  FS-TXN                      PIC XX.
       01  FS-SCHED                    PIC XX.
       01  FS-DISB                     PIC XX.
       01  FS-LOAN-OUT                 PIC XX.
       01  FS-EXCP                     PIC XX.
       01  FS-SUM                      PIC XX.
       01  WS-EOF                      PIC X VALUE "N".
       01  WS-I                        PIC 9(5) COMP.
       01  WS-J                        PIC 9(5) COMP.
       01  WS-DELIMS                   PIC 9(4) COMP.
       01  WS-LOAN-COUNT               PIC 9(5) COMP-5 VALUE 0.
       01  WS-TXN-COUNT                PIC 9(5) COMP-5 VALUE 0.
       01  WS-SCHED-COUNT              PIC 9(5) COMP-5 VALUE 0.
       01  WS-DISB-COUNT               PIC 9(5) COMP-5 VALUE 0.
       01  WS-EXCP-COUNT               PIC 9(5) COMP-5 VALUE 0.
       01  WS-LOAN-NUM                 PIC 9(5).
       01  WS-TXN-NUM                  PIC 9(5).
       01  WS-SCHED-NUM                PIC 9(5).
       01  WS-DISB-NUM                 PIC 9(5).
       01  WS-EXCP-NUM                 PIC 9(5).
       01  WS-FIELDS.
           05 WS-FIELD OCCURS 26 TIMES PIC X(80).
       01  WS-LOAN-TABLE.
           05 WS-LOAN-ENTRY OCCURS 1000 TIMES.
              10 WS-LOAN-ID            PIC X(10).
              10 WS-LOAN-VALID         PIC X.
              10 WS-LOAN-RAW           PIC X(512).
       01  WS-TXN-TABLE.
           05 WS-TXN-ENTRY OCCURS 10000 TIMES PIC X(13).
       01  WS-SCHED-TABLE.
           05 WS-SCHED-ENTRY OCCURS 20000 TIMES.
              10 WS-SCHED-LOAN         PIC X(10).
              10 WS-SCHED-INST         PIC X(3).
       01  WS-SOURCE                   PIC X(12).
       01  WS-KEY                      PIC X(40).
       01  WS-CODE                     PIC X(32).
       01  WS-DETAIL                   PIC X(80).
       01  WS-OUT-TEXT                 PIC X(512).
       01  WS-HIT                      PIC X.
       01  WS-STATUS-TEXT              PIC X(8).
       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN OUTPUT LOAN-OUT EXCP-OUT SUMMARY-OUT
           IF FS-LOAN-OUT NOT = "00" OR FS-EXCP NOT = "00"
             OR FS-SUM NOT = "00"
               DISPLAY "M3AUDIT: OUTPUT OPEN FAILED"
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF
           OPEN INPUT LOAN-IN
           IF FS-LOAN NOT = "00"
               DISPLAY "M3AUDIT: LOANMST OPEN FAILED " FS-LOAN
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF
           OPEN INPUT TXN-IN
           IF FS-TXN NOT = "00"
               DISPLAY "M3AUDIT: LOANTXN OPEN FAILED " FS-TXN
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF
           OPEN INPUT SCHED-IN
           IF FS-SCHED NOT = "00"
               DISPLAY "M3AUDIT: SCHEDULE OPEN FAILED " FS-SCHED
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF
           OPEN INPUT DISB-IN
           IF FS-DISB NOT = "00"
               DISPLAY "M3AUDIT: DISBEXCP OPEN FAILED " FS-DISB
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF
           PERFORM 1000-READ-LOANS
           PERFORM 2000-READ-TRANSACTIONS
           PERFORM 3000-READ-SCHEDULES
           PERFORM 4000-COUNT-DISB-EXCEPTIONS
           PERFORM 5000-WRITE-VALID-LOANS
           PERFORM 6000-WRITE-SUMMARY
           CLOSE LOAN-IN TXN-IN SCHED-IN DISB-IN
           CLOSE LOAN-OUT EXCP-OUT SUMMARY-OUT
           DISPLAY "M3AUDIT LOANS=" WS-LOAN-COUNT
           DISPLAY "M3AUDIT TXNS=" WS-TXN-COUNT
           DISPLAY "M3AUDIT SCHEDULES=" WS-SCHED-COUNT
           DISPLAY "M3AUDIT DISB-EXCEPTIONS=" WS-DISB-COUNT
           DISPLAY "M3AUDIT EXCEPTIONS=" WS-EXCP-COUNT
           IF WS-EXCP-COUNT > 0
               MOVE 4 TO RETURN-CODE
           ELSE
               MOVE 0 TO RETURN-CODE
           END-IF
           GOBACK.
       1000-READ-LOANS.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ LOAN-IN
                 AT END MOVE "Y" TO WS-EOF
                 NOT AT END
                   IF REC-LOAN-IN NOT = SPACES
                       PERFORM 1100-CHECK-LOAN
                   END-IF
               END-READ
           END-PERFORM
           IF WS-LOAN-COUNT = 0
               MOVE "LOAN_ACCOUNT" TO WS-SOURCE
               MOVE "M300_EMPTY_INPUT" TO WS-CODE
               MOVE "Required loan input is empty" TO WS-DETAIL
               MOVE SPACES TO WS-KEY
               PERFORM 9000-WRITE-EXCEPTION
           END-IF.
       1100-CHECK-LOAN.
           ADD 1 TO WS-LOAN-COUNT
           IF WS-LOAN-COUNT > 1000
               PERFORM 9900-CAPACITY-ERROR
           END-IF
           MOVE 0 TO WS-DELIMS
           INSPECT REC-LOAN-IN TALLYING WS-DELIMS FOR ALL "|"
           MOVE REC-LOAN-IN TO WS-LOAN-RAW(WS-LOAN-COUNT)
           MOVE "Y" TO WS-LOAN-VALID(WS-LOAN-COUNT)
           IF WS-DELIMS NOT = 25
               MOVE "N" TO WS-LOAN-VALID(WS-LOAN-COUNT)
               MOVE "LOAN_ACCOUNT" TO WS-SOURCE
               MOVE "M301_FIELD_COUNT" TO WS-CODE
               MOVE "Expected 26 loan fields" TO WS-DETAIL
               MOVE SPACES TO WS-KEY
               PERFORM 9000-WRITE-EXCEPTION
           END-IF
           MOVE SPACES TO WS-FIELDS
           UNSTRING REC-LOAN-IN DELIMITED BY "|"
             INTO WS-FIELD(1) WS-FIELD(2) WS-FIELD(3)
                  WS-FIELD(4) WS-FIELD(5) WS-FIELD(6)
                  WS-FIELD(7) WS-FIELD(8) WS-FIELD(9)
                  WS-FIELD(10) WS-FIELD(11) WS-FIELD(12)
                  WS-FIELD(13) WS-FIELD(14) WS-FIELD(15)
                  WS-FIELD(16) WS-FIELD(17) WS-FIELD(18)
                  WS-FIELD(19) WS-FIELD(20) WS-FIELD(21)
                  WS-FIELD(22) WS-FIELD(23) WS-FIELD(24)
                  WS-FIELD(25) WS-FIELD(26)
           END-UNSTRING
           MOVE WS-FIELD(1)(1:10) TO WS-LOAN-ID(WS-LOAN-COUNT)
           IF WS-LOAN-ID(WS-LOAN-COUNT) = SPACES
               MOVE "N" TO WS-LOAN-VALID(WS-LOAN-COUNT)
               MOVE "LOAN_ACCOUNT" TO WS-SOURCE
               MOVE "M302_MISSING_KEY" TO WS-CODE
               MOVE "Loan ID is blank" TO WS-DETAIL
               MOVE SPACES TO WS-KEY
               PERFORM 9000-WRITE-EXCEPTION
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I >= WS-LOAN-COUNT
               IF WS-LOAN-ID(WS-I) =
                  WS-LOAN-ID(WS-LOAN-COUNT)
                   MOVE "N" TO WS-LOAN-VALID(WS-I)
                   MOVE "N" TO WS-LOAN-VALID(WS-LOAN-COUNT)
                   MOVE "LOAN_ACCOUNT" TO WS-SOURCE
                   MOVE WS-LOAN-ID(WS-LOAN-COUNT) TO WS-KEY
                   MOVE "M306_DUPLICATE_LOAN" TO WS-CODE
                   MOVE "Duplicate loan ID" TO WS-DETAIL
                   PERFORM 9000-WRITE-EXCEPTION
                   EXIT PERFORM
               END-IF
           END-PERFORM.
       2000-READ-TRANSACTIONS.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ TXN-IN
                 AT END MOVE "Y" TO WS-EOF
                 NOT AT END
                   IF REC-TXN-IN NOT = SPACES
                       PERFORM 2100-CHECK-TRANSACTION
                   END-IF
               END-READ
           END-PERFORM
           IF WS-TXN-COUNT = 0
               MOVE "LOAN_TXN" TO WS-SOURCE
               MOVE "M300_EMPTY_INPUT" TO WS-CODE
               MOVE "Required transaction input is empty" TO WS-DETAIL
               MOVE SPACES TO WS-KEY
               PERFORM 9000-WRITE-EXCEPTION
           END-IF.
       2100-CHECK-TRANSACTION.
           ADD 1 TO WS-TXN-COUNT
           IF WS-TXN-COUNT > 10000
               PERFORM 9900-CAPACITY-ERROR
           END-IF
           MOVE 0 TO WS-DELIMS
           INSPECT REC-TXN-IN TALLYING WS-DELIMS FOR ALL "|"
           MOVE SPACES TO WS-FIELDS
           UNSTRING REC-TXN-IN DELIMITED BY "|"
             INTO WS-FIELD(1) WS-FIELD(2) WS-FIELD(3)
                  WS-FIELD(4) WS-FIELD(5) WS-FIELD(6)
                  WS-FIELD(7) WS-FIELD(8) WS-FIELD(9)
                  WS-FIELD(10)
           END-UNSTRING
           MOVE WS-FIELD(1)(1:13) TO
             WS-TXN-ENTRY(WS-TXN-COUNT)
           IF WS-DELIMS NOT = 9
               MOVE "LOAN_TXN" TO WS-SOURCE
               MOVE "M301_FIELD_COUNT" TO WS-CODE
               MOVE "Expected 10 transaction fields" TO WS-DETAIL
               MOVE WS-TXN-ENTRY(WS-TXN-COUNT) TO WS-KEY
               PERFORM 9000-WRITE-EXCEPTION
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I >= WS-TXN-COUNT
               IF WS-TXN-ENTRY(WS-I) =
                  WS-TXN-ENTRY(WS-TXN-COUNT)
                   MOVE "LOAN_TXN" TO WS-SOURCE
                   MOVE "M307_DUPLICATE_TXN" TO WS-CODE
                   MOVE "Duplicate transaction ID" TO WS-DETAIL
                   MOVE WS-TXN-ENTRY(WS-TXN-COUNT) TO WS-KEY
                   PERFORM 9000-WRITE-EXCEPTION
                   EXIT PERFORM
               END-IF
           END-PERFORM
           MOVE "N" TO WS-HIT
           PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I > WS-LOAN-COUNT
               IF WS-LOAN-VALID(WS-I) = "Y" AND
                  WS-LOAN-ID(WS-I) = WS-FIELD(2)(1:10)
                   MOVE "Y" TO WS-HIT
                   EXIT PERFORM
               END-IF
           END-PERFORM
           IF WS-HIT = "N"
               MOVE "LOAN_TXN" TO WS-SOURCE
               MOVE "M309_ORPHAN_TXN" TO WS-CODE
               MOVE "Transaction loan ID not found" TO WS-DETAIL
               MOVE WS-TXN-ENTRY(WS-TXN-COUNT) TO WS-KEY
               PERFORM 9000-WRITE-EXCEPTION
           END-IF.
       3000-READ-SCHEDULES.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ SCHED-IN
                 AT END MOVE "Y" TO WS-EOF
                 NOT AT END
                   IF REC-SCHED-IN NOT = SPACES
                       PERFORM 3100-CHECK-SCHEDULE
                   END-IF
               END-READ
           END-PERFORM
           IF WS-SCHED-COUNT = 0
               MOVE "REPAY_SCHEDULE" TO WS-SOURCE
               MOVE "M300_EMPTY_INPUT" TO WS-CODE
               MOVE "Required schedule input is empty" TO WS-DETAIL
               MOVE SPACES TO WS-KEY
               PERFORM 9000-WRITE-EXCEPTION
           END-IF.
       3100-CHECK-SCHEDULE.
           ADD 1 TO WS-SCHED-COUNT
           IF WS-SCHED-COUNT > 20000
               PERFORM 9900-CAPACITY-ERROR
           END-IF
           MOVE 0 TO WS-DELIMS
           INSPECT REC-SCHED-IN TALLYING WS-DELIMS FOR ALL "|"
           MOVE SPACES TO WS-FIELDS
           UNSTRING REC-SCHED-IN DELIMITED BY "|"
             INTO WS-FIELD(1) WS-FIELD(2) WS-FIELD(3)
                  WS-FIELD(4) WS-FIELD(5) WS-FIELD(6)
                  WS-FIELD(7) WS-FIELD(8) WS-FIELD(9)
                  WS-FIELD(10) WS-FIELD(11)
           END-UNSTRING
           MOVE WS-FIELD(1)(1:10) TO
             WS-SCHED-LOAN(WS-SCHED-COUNT)
           MOVE WS-FIELD(2)(1:3) TO
             WS-SCHED-INST(WS-SCHED-COUNT)
           IF WS-DELIMS NOT = 10
               MOVE "REPAY_SCHEDULE" TO WS-SOURCE
               MOVE "M301_FIELD_COUNT" TO WS-CODE
               MOVE "Expected 11 schedule fields" TO WS-DETAIL
               MOVE WS-SCHED-LOAN(WS-SCHED-COUNT) TO WS-KEY
               PERFORM 9000-WRITE-EXCEPTION
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I >= WS-SCHED-COUNT
               IF WS-SCHED-LOAN(WS-I) =
                    WS-SCHED-LOAN(WS-SCHED-COUNT) AND
                  WS-SCHED-INST(WS-I) =
                    WS-SCHED-INST(WS-SCHED-COUNT)
                   MOVE "REPAY_SCHEDULE" TO WS-SOURCE
                   MOVE "M308_DUPLICATE_SCHED" TO WS-CODE
                   MOVE "Duplicate loan/installment" TO WS-DETAIL
                   MOVE WS-SCHED-LOAN(WS-SCHED-COUNT) TO WS-KEY
                   PERFORM 9000-WRITE-EXCEPTION
                   EXIT PERFORM
               END-IF
           END-PERFORM
           MOVE "N" TO WS-HIT
           PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I > WS-LOAN-COUNT
               IF WS-LOAN-VALID(WS-I) = "Y" AND
                  WS-LOAN-ID(WS-I) =
                    WS-SCHED-LOAN(WS-SCHED-COUNT)
                   MOVE "Y" TO WS-HIT
                   EXIT PERFORM
               END-IF
           END-PERFORM
           IF WS-HIT = "N"
               MOVE "REPAY_SCHEDULE" TO WS-SOURCE
               MOVE "M310_ORPHAN_SCHED" TO WS-CODE
               MOVE "Schedule loan ID not found" TO WS-DETAIL
               MOVE WS-SCHED-LOAN(WS-SCHED-COUNT) TO WS-KEY
               PERFORM 9000-WRITE-EXCEPTION
           END-IF.
       4000-COUNT-DISB-EXCEPTIONS.
           MOVE "N" TO WS-EOF
           PERFORM UNTIL WS-EOF = "Y"
               READ DISB-IN
                 AT END MOVE "Y" TO WS-EOF
                 NOT AT END
                   IF REC-DISB-IN NOT = SPACES
                       ADD 1 TO WS-DISB-COUNT
                   END-IF
               END-READ
           END-PERFORM.
       5000-WRITE-VALID-LOANS.
           PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I > WS-LOAN-COUNT
               IF WS-LOAN-VALID(WS-I) = "Y"
                   MOVE WS-LOAN-RAW(WS-I) TO REC-LOAN-OUT
                   WRITE REC-LOAN-OUT
               END-IF
           END-PERFORM.
       6000-WRITE-SUMMARY.
           MOVE WS-LOAN-COUNT TO WS-LOAN-NUM
           MOVE WS-TXN-COUNT TO WS-TXN-NUM
           MOVE WS-SCHED-COUNT TO WS-SCHED-NUM
           MOVE WS-DISB-COUNT TO WS-DISB-NUM
           MOVE WS-EXCP-COUNT TO WS-EXCP-NUM
           MOVE SPACES TO REC-SUMMARY-OUT
           STRING "M3SUMMARY|LOANS=" WS-LOAN-NUM
             "|TXNS=" WS-TXN-NUM
             "|SCHEDULES=" WS-SCHED-NUM
             "|DISBEXCP=" WS-DISB-NUM
             "|EXCEPTIONS=" WS-EXCP-NUM
             "|RECON=BLOCKED_POLICY_REQUIRED"
             DELIMITED BY SIZE INTO REC-SUMMARY-OUT
           END-STRING
           WRITE REC-SUMMARY-OUT.
       9000-WRITE-EXCEPTION.
           ADD 1 TO WS-EXCP-COUNT
           MOVE SPACES TO REC-EXCP-OUT
           STRING FUNCTION TRIM(WS-SOURCE) "|"
             FUNCTION TRIM(WS-CODE) "|"
             FUNCTION TRIM(WS-KEY) "|"
             FUNCTION TRIM(WS-DETAIL)
             DELIMITED BY SIZE INTO REC-EXCP-OUT
           END-STRING
           WRITE REC-EXCP-OUT.
       9900-CAPACITY-ERROR.
           DISPLAY "M3AUDIT: TABLE CAPACITY EXCEEDED"
           MOVE 8 TO RETURN-CODE
           STOP RUN.
