      *================================================================*
      * MSME LOANGUARD - EMBEDDED DB2 AUDIT LEDGER LOADER (Z/OS BATCH) *
      * READS SEQUENTIAL LOAN.TXN LEDGER AND INSERTS INTO RELATIONAL   *
      * TABLE &SYSUID..LOANGUARD_AUDIT ON SUBSYSTEM DBDG (DB2 13).     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. LNAUDIT.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TXN-FILE ASSIGN TO LOANTXN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-TXN-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  TXN-FILE
           RECORDING MODE IS F.
       01  REC-TXN                     PIC X(200).

       WORKING-STORAGE SECTION.
       01  WS-TXN-STATUS               PIC X(02) VALUE '00'.
       01  WS-EOF                      PIC X(01) VALUE 'N'.
       01  WS-INS-COUNT                PIC 9(05) VALUE 0.
       01  WS-ERR-COUNT                PIC 9(05) VALUE 0.

      * DB2 SQL COMMUNICATIONS AREA
           EXEC SQL INCLUDE SQLCA END-EXEC.

      * DB2 HOST VARIABLES (MATCHING LOANGUARD_AUDIT SCHEMA)
       01  HOST-VARIABLES.
           05  H-LOAN-ID               PIC X(10).
           05  H-APP-ID                PIC X(10).
           05  H-BORROWER-ID           PIC X(10).
           05  H-EVENT-TYPE            PIC X(16).
           05  H-EVENT-DATE            PIC X(10).
           05  H-EVENT-AMOUNT          PIC S9(9)V99 COMP-3.
           05  H-OUTSTANDING-PRIN      PIC S9(9)V99 COMP-3.
           05  H-STATUS-CODE           PIC X(08).
           05  H-REASON-DESC           PIC X(64).

      * RECORD PARSING WORK FIELDS (10 PIPE-DELIMITED FIELDS)
       01  WS-PARSE-LINE               PIC X(200).
       01  WS-FLD-1                    PIC X(14).
       01  WS-FLD-2                    PIC X(10).
       01  WS-FLD-3                    PIC X(08).
       01  WS-FLD-4                    PIC X(16).
       01  WS-FLD-5                    PIC X(15).
       01  WS-FLD-6                    PIC X(15).
       01  WS-FLD-7                    PIC X(15).
       01  WS-FLD-8                    PIC X(15).
       01  WS-FLD-9                    PIC X(08).
       01  WS-FLD-10                   PIC X(30).
       01  WS-PTR                      PIC 9(04) VALUE 1.
       01  WS-DATE-VALID-FLAG          PIC X(01) VALUE 'Y'.

       PROCEDURE DIVISION.
       0000-MAIN.
           DISPLAY "LNAUDIT: STARTING DB2 AUDIT POPULATION (DBDG)"
           OPEN INPUT TXN-FILE
           IF WS-TXN-STATUS NOT = "00"
               DISPLAY "LNAUDIT ERROR: UNABLE TO OPEN LOANTXN: "
                       WS-TXN-STATUS
               MOVE 8 TO RETURN-CODE
               GOBACK
           END-IF

           PERFORM UNTIL WS-EOF = 'Y'
               READ TXN-FILE
                   AT END
                       MOVE 'Y' TO WS-EOF
                   NOT AT END
                       IF REC-TXN NOT = SPACES
                           PERFORM 1000-PROCESS-RECORD
                       END-IF
               END-READ
           END-PERFORM

           CLOSE TXN-FILE

           IF WS-ERR-COUNT > 0
               EXEC SQL ROLLBACK END-EXEC
               DISPLAY "LNAUDIT: ROLLBACK EXECUTED DUE TO ERRORS."
               MOVE 8 TO RETURN-CODE
           ELSE
               EXEC SQL COMMIT END-EXEC
               DISPLAY "LNAUDIT: COMMIT DONE. INSERTED: " WS-INS-COUNT
               MOVE 0 TO RETURN-CODE
           END-IF

           GOBACK.

       1000-PROCESS-RECORD.
           MOVE REC-TXN TO WS-PARSE-LINE
           MOVE 1 TO WS-PTR
           MOVE SPACES TO WS-FLD-1 WS-FLD-2 WS-FLD-3 WS-FLD-4
           MOVE SPACES TO WS-FLD-5 WS-FLD-6 WS-FLD-7 WS-FLD-8
           MOVE SPACES TO WS-FLD-9 WS-FLD-10

           UNSTRING WS-PARSE-LINE DELIMITED BY "|"
               INTO WS-FLD-1
                    WS-FLD-2
                    WS-FLD-3
                    WS-FLD-4
                    WS-FLD-5
                    WS-FLD-6
                    WS-FLD-7
                    WS-FLD-8
                    WS-FLD-9
                    WS-FLD-10
               WITH POINTER WS-PTR
           END-UNSTRING

      * VERIFY LOAN ID IS PRESENT
           IF WS-FLD-2 = SPACES
               DISPLAY "LNAUDIT ERROR: MISSING LOAN_ID IN TXN: "
                       WS-FLD-1
               ADD 1 TO WS-ERR-COUNT
               EXIT PARAGRAPH
           END-IF

           MOVE WS-FLD-2 TO H-LOAN-ID

      * DERIVE APP_ID AND BORROWER_ID FROM APPROVED CONTRACT:
      * IN MSME LOANGUARD SERVICING:
      * LOAN_ID 'LN0xxxxxxx' DERIVES FROM APPLICATION 'APP0xxxxxxx'
      * AND BORROWER 'BOR0xxxxxxx' UNDER 1:1 SERVICING BOUNDARY
           IF WS-FLD-2(1:2) = "LN"
               STRING "APP0" WS-FLD-2(4:7)
                   DELIMITED BY SIZE INTO H-APP-ID
               STRING "BOR0" WS-FLD-2(4:7)
                   DELIMITED BY SIZE INTO H-BORROWER-ID
           ELSE
               MOVE WS-FLD-2 TO H-APP-ID
               MOVE WS-FLD-2 TO H-BORROWER-ID
           END-IF

      * MAP EVENT TYPE: USE DESCRIPTIVE EVENT NAME IF PRESENT
           IF WS-FLD-10 NOT = SPACES
               MOVE WS-FLD-10 TO H-EVENT-TYPE
           ELSE
               MOVE WS-FLD-4  TO H-EVENT-TYPE
           END-IF

      * VALIDATE DATE (YYYYMMDD) BEFORE PASSING TO DB2 DATE()
           MOVE 'Y' TO WS-DATE-VALID-FLAG
           IF WS-FLD-3 NOT NUMERIC
               MOVE 'N' TO WS-DATE-VALID-FLAG
           ELSE
               IF WS-FLD-3(5:2) < "01" OR WS-FLD-3(5:2) > "12"
                   MOVE 'N' TO WS-DATE-VALID-FLAG
               END-IF
               IF WS-FLD-3(7:2) < "01" OR WS-FLD-3(7:2) > "31"
                   MOVE 'N' TO WS-DATE-VALID-FLAG
               END-IF
           END-IF

           IF WS-DATE-VALID-FLAG = 'N'
               DISPLAY "LNAUDIT ERROR: INVALID DATE FORMAT: "
                       WS-FLD-3 " TXN=" WS-FLD-1
               ADD 1 TO WS-ERR-COUNT
               EXIT PARAGRAPH
           END-IF

      * FORMAT YYYYMMDD INTO YYYY-MM-DD FOR DB2 DATE COLUMN
           STRING WS-FLD-3(1:4) "-" WS-FLD-3(5:2) "-" WS-FLD-3(7:2)
               DELIMITED BY SIZE INTO H-EVENT-DATE

      * CONVERT MONETARY FIELDS SAFELY
           MOVE FUNCTION NUMVAL(WS-FLD-5) TO H-EVENT-AMOUNT
           MOVE FUNCTION NUMVAL(WS-FLD-6) TO H-OUTSTANDING-PRIN

      * MAP STATUS CODE (FIELD 9)
           IF WS-FLD-9 NOT = SPACES
               MOVE WS-FLD-9 TO H-STATUS-CODE
           ELSE
               MOVE "POSTED" TO H-STATUS-CODE
           END-IF

      * STORE TXN IDENTIFIER IN REASON_DESC FOR TRACE & DEDUPLICATION
           MOVE SPACES TO H-REASON-DESC
           STRING "TXN:" FUNCTION TRIM(WS-FLD-1) "|"
                  FUNCTION TRIM(WS-FLD-10)
               DELIMITED BY SIZE INTO H-REASON-DESC

           EXEC SQL
               INSERT INTO LOANGUARD_AUDIT
               (
                   LOAN_ID,
                   APP_ID,
                   BORROWER_ID,
                   EVENT_TYPE,
                   EVENT_DATE,
                   EVENT_AMOUNT,
                   OUTSTANDING_PRIN,
                   STATUS_CODE,
                   REASON_DESC
               )
               VALUES
               (
                   :H-LOAN-ID,
                   :H-APP-ID,
                   :H-BORROWER-ID,
                   :H-EVENT-TYPE,
                   DATE(:H-EVENT-DATE),
                   :H-EVENT-AMOUNT,
                   :H-OUTSTANDING-PRIN,
                   :H-STATUS-CODE,
                   :H-REASON-DESC
               )
           END-EXEC

           IF SQLCODE = 0
               ADD 1 TO WS-INS-COUNT
           ELSE
               DISPLAY "LNAUDIT SQL ERROR: SQLCODE=" SQLCODE
                       " LOAN=" H-LOAN-ID
               ADD 1 TO WS-ERR-COUNT
           END-IF.
