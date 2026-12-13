       IDENTIFICATION DIVISION.
       PROGRAM-ID. LNJOIN.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL APP-FILE ASSIGN TO "VALID"
               FILE STATUS IS FS-APP.

           SELECT OPTIONAL DEC-FILE ASSIGN TO "UWDEC"
               FILE STATUS IS FS-DEC.

           SELECT OPTIONAL SAN-FILE ASSIGN TO "SANCTION"
               FILE STATUS IS FS-SAN.

           SELECT JOINED-FILE ASSIGN TO "JOINED"
               FILE STATUS IS FS-OUT.

           SELECT EXCEPT-FILE ASSIGN TO "JOINEXCP"
               FILE STATUS IS FS-ERR.

       DATA DIVISION.
       FILE SECTION.
       FD  APP-FILE
           RECORDING MODE IS F.
       01  REC-APP               PIC X(500).

       FD  DEC-FILE
           RECORDING MODE IS F.
       01  REC-DEC               PIC X(500).

       FD  SAN-FILE
           RECORDING MODE IS F.
       01  REC-SAN               PIC X(500).

       FD  JOINED-FILE
           RECORDING MODE IS F.
       01  REC-JOINED            PIC X(600).

       FD  EXCEPT-FILE
           RECORDING MODE IS F.
       01  REC-EXCEPT            PIC X(200).

       WORKING-STORAGE SECTION.
       01  FS-APP                PIC X(2).
       01  FS-DEC                PIC X(2).
       01  FS-SAN                PIC X(2).
       01  FS-OUT                PIC X(2).
       01  FS-ERR                PIC X(2).

       01  WS-EOF-APP            PIC X VALUE 'N'.
       01  WS-EOF-DEC            PIC X VALUE 'N'.
       01  WS-EOF-SAN            PIC X VALUE 'N'.
       01  WS-HAS-ERRORS         PIC X VALUE 'N'.
       01  WS-FATAL-ERROR        PIC X VALUE 'N'.

       01  WS-APP-LINES-READ     PIC 9(4) VALUE 0.
       01  WS-DEC-LINES-READ     PIC 9(4) VALUE 0.
       01  WS-SAN-LINES-READ     PIC 9(4) VALUE 0.

       01  WS-APP-COUNT          PIC 9(4) VALUE 0.
       01  WS-DEC-COUNT          PIC 9(4) VALUE 0.
       01  WS-SAN-COUNT          PIC 9(4) VALUE 0.
       01  WS-SEARCH-IDX         PIC 9(4) VALUE 0.
       01  WS-STORE-IDX          PIC 9(4) VALUE 0.
       01  WS-JOIN-IDX           PIC 9(4) VALUE 0.
       01  WS-FOUND-IDX          PIC 9(4) VALUE 0.
       01  WS-CLR-IDX            PIC 9(4) VALUE 0.

       01  WS-APP-TABLE.
           05  WS-ENTRY OCCURS 1000 TIMES.
               10  WE-APP-ID          PIC X(10).
               10  WE-BORROWER-ID     PIC X(10).
               10  WE-GSTIN           PIC X(15).
               10  WE-PAN             PIC X(10).
               10  WE-BUS-NAME        PIC X(40).
               10  WE-CONSTITUTION    PIC X(2).
               10  WE-MSME-CAT        PIC X(2).
               10  WE-IND-CODE        PIC X(4).
               10  WE-REGN-DATE       PIC X(8).
               10  WE-REQ-AMT         PIC X(15).
               10  WE-REQ-TENURE      PIC X(5).
               10  WE-PURPOSE         PIC X(2).
               10  WE-APP-DATE        PIC X(8).
               10  WE-COLL-FLAG       PIC X(1).
               10  WE-COLL-VAL        PIC X(15).
               10  WE-VALID-FLAG      PIC X(1).
      *        Decision fields
               10  WE-DEC-MATCHED     PIC X(1) VALUE 'N'.
               10  WE-SCORE           PIC X(5).
               10  WE-BAND            PIC X(1).
               10  WE-DECISION        PIC X(12).
               10  WE-ELIG-LIMIT      PIC X(15).
               10  WE-ROI             PIC X(6).
               10  WE-REASON-CODES    PIC X(20).
               10  WE-DEC-SAN-DATE    PIC X(8).
      *        Sanction fields
               10  WE-SAN-MATCHED     PIC X(1) VALUE 'N'.
               10  WE-SAN-AMT         PIC X(15).
               10  WE-SAN-DATE        PIC X(8).
               10  WE-COND-CLEARED    PIC X(1).

      * Parser variables
       01  WS-RAW-LINE           PIC X(500).
       01  WS-LINE-LEN           PIC 9(4).
       01  WS-CHAR-IDX           PIC 9(4).
       01  WS-FLD-COUNT          PIC 9(3).
       01  WS-FLD-START          PIC 9(4).
       01  WS-FLD-LEN            PIC 9(4).
       01  WS-FIELDS.
           05  WS-F OCCURS 25 TIMES PIC X(60).

       01  WS-SAN-NUM            PIC 9(9)V99.
       01  WS-ELIG-NUM           PIC 9(9)V99.

       PROCEDURE DIVISION.
       0000-MAIN.
           DISPLAY
               "MSME LOANGUARD - APPLICATION/DECISION/SANCTION JOIN"
           DISPLAY
               "----------------------------------------------------"

           OPEN OUTPUT JOINED-FILE
           OPEN OUTPUT EXCEPT-FILE

           DISPLAY "TRACE: BEFORE READ APPLICATIONS"
           PERFORM 1000-READ-APPLICATIONS
           DISPLAY "TRACE: AFTER READ APPLICATIONS"

           IF WS-FATAL-ERROR NOT = 'Y'
               DISPLAY "TRACE: BEFORE READ DECISIONS"
               PERFORM 2000-READ-DECISIONS
               DISPLAY "TRACE: AFTER READ DECISIONS"
           END-IF

           IF WS-FATAL-ERROR NOT = 'Y'
               DISPLAY "TRACE: BEFORE READ SANCTIONS"
               PERFORM 3000-READ-SANCTIONS
               DISPLAY "TRACE: AFTER READ SANCTIONS"
           END-IF

           IF WS-FATAL-ERROR NOT = 'Y'
               DISPLAY "TRACE: BEFORE FINALIZE JOIN"
               PERFORM 4000-FINALIZE-JOIN
               DISPLAY "TRACE: AFTER FINALIZE JOIN"
           END-IF

           CLOSE JOINED-FILE
           CLOSE EXCEPT-FILE

           IF WS-FATAL-ERROR = 'Y'
               MOVE 8 TO RETURN-CODE
               DISPLAY
                   "FATAL ERROR: MISSING INPUT FILE (RC=8)"
           ELSE
               IF WS-HAS-ERRORS = 'Y'
                   MOVE 4 TO RETURN-CODE
                   DISPLAY
                       "JOIN COMPLETED WITH WARNINGS (RC=4)"
               ELSE
                   MOVE 0 TO RETURN-CODE
                   DISPLAY "JOIN COMPLETED CLEANLY (RC=0)"
               END-IF
           END-IF

           STOP RUN.

       1000-READ-APPLICATIONS.
           OPEN INPUT APP-FILE
           IF FS-APP NOT = "00"
               DISPLAY "FATAL: REQUIRED FILE VALID NOT FOUND (RC=8)"
               MOVE 'Y' TO WS-FATAL-ERROR
               EXIT PARAGRAPH
           END-IF

           MOVE 0 TO WS-APP-LINES-READ
           PERFORM UNTIL WS-EOF-APP = 'Y'
               READ APP-FILE
                   AT END
                       MOVE 'Y' TO WS-EOF-APP
                   NOT AT END
                       IF FUNCTION TRIM(REC-APP) NOT = SPACES
                           ADD 1 TO WS-APP-LINES-READ
                           MOVE REC-APP TO WS-RAW-LINE
                           PERFORM 8000-PARSE-FIELDS
                           IF WS-FLD-COUNT NOT = 15
                               MOVE 'Y' TO WS-HAS-ERRORS
                               MOVE SPACES TO REC-EXCEPT
                               STRING FUNCTION TRIM(WS-F(1))
                                      "|V108|MALFORMED_APPLN_RECORD"
                                   DELIMITED BY SIZE INTO REC-EXCEPT
                               WRITE REC-EXCEPT
                           ELSE
                               PERFORM 1100-STORE-APPLICATION
                           END-IF
                       END-IF
               END-READ
               IF FS-APP NOT = "00" AND FS-APP NOT = "04" AND
                  FS-APP NOT = "10"
                   DISPLAY "FATAL: I/O ERROR ON APP-FILE FS=" FS-APP
                   MOVE 'Y' TO WS-FATAL-ERROR
                   MOVE 'Y' TO WS-EOF-APP
               END-IF
           END-PERFORM

           CLOSE APP-FILE

           IF WS-APP-LINES-READ = 0
               DISPLAY "FATAL: REQUIRED FILE VALID IS EMPTY (RC=8)"
               MOVE 'Y' TO WS-FATAL-ERROR
           ELSE
               DISPLAY "TRACE: APPLICATION RECORDS PROCESSED: "
                       WS-APP-LINES-READ
           END-IF.

       1100-STORE-APPLICATION.
           MOVE 0 TO WS-FOUND-IDX
           PERFORM VARYING WS-SEARCH-IDX FROM 1 BY 1
                   UNTIL WS-SEARCH-IDX > WS-APP-COUNT
               IF WE-APP-ID(WS-SEARCH-IDX) = WS-F(1)
                   MOVE WS-SEARCH-IDX TO WS-FOUND-IDX
               END-IF
           END-PERFORM

           IF WS-FOUND-IDX > 0
               MOVE 'Y' TO WS-HAS-ERRORS
               MOVE 'D' TO WE-VALID-FLAG(WS-FOUND-IDX)
               MOVE SPACES TO REC-EXCEPT
               STRING FUNCTION TRIM(WS-F(1))
                      "|V107|DUPLICATE_APPLICATION"
                   DELIMITED BY SIZE INTO REC-EXCEPT
               WRITE REC-EXCEPT
           ELSE
               IF WS-APP-COUNT >= 1000
                   DISPLAY
                       "FATAL: APPLICATION TABLE OVERFLOW"
                   MOVE 'Y' TO WS-FATAL-ERROR
                   EXIT PARAGRAPH
               END-IF
               ADD 1 TO WS-APP-COUNT
               MOVE WS-APP-COUNT TO WS-STORE-IDX
               MOVE WS-F(1)  TO WE-APP-ID(WS-STORE-IDX)
               MOVE WS-F(2)  TO WE-BORROWER-ID(WS-STORE-IDX)
               MOVE WS-F(3)  TO WE-GSTIN(WS-STORE-IDX)
               MOVE WS-F(4)  TO WE-PAN(WS-STORE-IDX)
               MOVE WS-F(5)  TO WE-BUS-NAME(WS-STORE-IDX)
               MOVE WS-F(6)  TO WE-CONSTITUTION(WS-STORE-IDX)
               MOVE WS-F(7)  TO WE-MSME-CAT(WS-STORE-IDX)
               MOVE WS-F(8)  TO WE-IND-CODE(WS-STORE-IDX)
               MOVE WS-F(9)  TO WE-REGN-DATE(WS-STORE-IDX)
               MOVE WS-F(10) TO WE-REQ-AMT(WS-STORE-IDX)
               MOVE WS-F(11) TO WE-REQ-TENURE(WS-STORE-IDX)
               MOVE WS-F(12) TO WE-PURPOSE(WS-STORE-IDX)
               MOVE WS-F(13) TO WE-APP-DATE(WS-STORE-IDX)
               MOVE WS-F(14) TO WE-COLL-FLAG(WS-STORE-IDX)
               MOVE WS-F(15) TO WE-COLL-VAL(WS-STORE-IDX)
               MOVE 'Y'      TO WE-VALID-FLAG(WS-STORE-IDX)
               MOVE 'N'      TO WE-DEC-MATCHED(WS-STORE-IDX)
               MOVE 'N'      TO WE-SAN-MATCHED(WS-STORE-IDX)
           END-IF.

       2000-READ-DECISIONS.
           OPEN INPUT DEC-FILE
           IF FS-DEC NOT = "00"
               DISPLAY
                   "FATAL: REQUIRED FILE UW-DECISION NOT FOUND (RC=8)"
               MOVE 'Y' TO WS-FATAL-ERROR
               EXIT PARAGRAPH
           END-IF

           MOVE 0 TO WS-DEC-LINES-READ
           PERFORM UNTIL WS-EOF-DEC = 'Y'
               READ DEC-FILE
                   AT END
                       MOVE 'Y' TO WS-EOF-DEC
                   NOT AT END
                       IF FUNCTION TRIM(REC-DEC) NOT = SPACES
                           ADD 1 TO WS-DEC-LINES-READ
                           IF FUNCTION MOD(WS-DEC-LINES-READ, 100) = 0
                               DISPLAY "PROGRESS: READ "
                                       WS-DEC-LINES-READ
                                       " DECISION RECORDS"
                           END-IF
                           MOVE REC-DEC TO WS-RAW-LINE
                           PERFORM 8000-PARSE-FIELDS
                           IF WS-FLD-COUNT < 7 OR WS-FLD-COUNT > 8
                               MOVE 'Y' TO WS-HAS-ERRORS
                               MOVE SPACES TO REC-EXCEPT
                               STRING FUNCTION TRIM(WS-F(1))
                                      "|U211|MALFORMED_DECISION_RECORD"
                                   DELIMITED BY SIZE INTO REC-EXCEPT
                               WRITE REC-EXCEPT
                           ELSE
                               IF WS-FLD-COUNT = 7
                                   MOVE SPACES TO WS-F(8)
                               END-IF
                               ADD 1 TO WS-DEC-COUNT
                               PERFORM 2100-MATCH-DECISION
                           END-IF
                       END-IF
               END-READ
               IF FS-DEC NOT = "00" AND FS-DEC NOT = "04" AND
                  FS-DEC NOT = "10"
                   DISPLAY "FATAL: I/O ERROR ON DEC-FILE FS=" FS-DEC
                   MOVE 'Y' TO WS-FATAL-ERROR
                   MOVE 'Y' TO WS-EOF-DEC
               END-IF
           END-PERFORM

           CLOSE DEC-FILE

           IF WS-DEC-LINES-READ = 0
               DISPLAY
                   "FATAL: REQUIRED FILE UW-DECISION IS EMPTY (RC=8)"
               MOVE 'Y' TO WS-FATAL-ERROR
           ELSE
               DISPLAY "TRACE: DECISION RECORDS PROCESSED: "
                       WS-DEC-LINES-READ
           END-IF.

       2100-MATCH-DECISION.
           MOVE 0 TO WS-FOUND-IDX
           PERFORM VARYING WS-SEARCH-IDX FROM 1 BY 1
                   UNTIL WS-SEARCH-IDX > WS-APP-COUNT
                      OR WS-FOUND-IDX > 0
               IF WE-APP-ID(WS-SEARCH-IDX) = WS-F(1)
                   MOVE WS-SEARCH-IDX TO WS-FOUND-IDX
               END-IF
           END-PERFORM

           IF WS-FOUND-IDX = 0
               MOVE 'Y' TO WS-HAS-ERRORS
               MOVE SPACES TO REC-EXCEPT
               STRING FUNCTION TRIM(WS-F(1))
                      "|L305|ORPHAN_DECISION_NO_APPLICATION"
                   DELIMITED BY SIZE INTO REC-EXCEPT
               WRITE REC-EXCEPT
           ELSE
               IF WE-DEC-MATCHED(WS-FOUND-IDX) = 'Y'
                   MOVE 'Y' TO WS-HAS-ERRORS
                   MOVE 'D' TO WE-VALID-FLAG(WS-FOUND-IDX)
                   MOVE SPACES TO REC-EXCEPT
                   STRING FUNCTION TRIM(WS-F(1))
                          "|U211|DUPLICATE_DECISION_RECORD"
                       DELIMITED BY SIZE INTO REC-EXCEPT
                   WRITE REC-EXCEPT
               ELSE
                   MOVE 'Y'     TO WE-DEC-MATCHED(WS-FOUND-IDX)
                   MOVE WS-F(2) TO WE-SCORE(WS-FOUND-IDX)
                   MOVE WS-F(3) TO WE-BAND(WS-FOUND-IDX)
                   MOVE WS-F(4) TO WE-DECISION(WS-FOUND-IDX)
                   MOVE WS-F(5) TO WE-ELIG-LIMIT(WS-FOUND-IDX)
                   MOVE WS-F(6) TO WE-ROI(WS-FOUND-IDX)
                   MOVE WS-F(7) TO WE-REASON-CODES(WS-FOUND-IDX)
                   MOVE WS-F(8) TO WE-DEC-SAN-DATE(WS-FOUND-IDX)
               END-IF
           END-IF.

       3000-READ-SANCTIONS.
           OPEN INPUT SAN-FILE
           IF FS-SAN NOT = "00"
               DISPLAY "FATAL: REQUIRED FILE SANCTION NOT FOUND (RC=8)"
               MOVE 'Y' TO WS-FATAL-ERROR
               EXIT PARAGRAPH
           END-IF

           MOVE 0 TO WS-SAN-LINES-READ
           PERFORM UNTIL WS-EOF-SAN = 'Y'
               READ SAN-FILE
                   AT END
                       MOVE 'Y' TO WS-EOF-SAN
                   NOT AT END
                       IF FUNCTION TRIM(REC-SAN) NOT = SPACES
                           ADD 1 TO WS-SAN-LINES-READ
                           IF FUNCTION MOD(WS-SAN-LINES-READ, 100) = 0
                               DISPLAY "PROGRESS: READ "
                                       WS-SAN-LINES-READ
                                       " SANCTION RECORDS"
                           END-IF
                           MOVE REC-SAN TO WS-RAW-LINE
                           PERFORM 8000-PARSE-FIELDS
                           IF WS-FLD-COUNT NOT = 4
                               MOVE 'Y' TO WS-HAS-ERRORS
                               MOVE SPACES TO REC-EXCEPT
                               STRING FUNCTION TRIM(WS-F(1))
                                      "|L312|MALFORMED_SANCTION_RECORD"
                                   DELIMITED BY SIZE INTO REC-EXCEPT
                               WRITE REC-EXCEPT
                           ELSE
                               ADD 1 TO WS-SAN-COUNT
                               PERFORM 3100-MATCH-SANCTION
                           END-IF
                       END-IF
               END-READ
               IF FS-SAN NOT = "00" AND FS-SAN NOT = "04" AND
                  FS-SAN NOT = "10"
                   DISPLAY "FATAL: I/O ERROR ON SAN-FILE FS=" FS-SAN
                   MOVE 'Y' TO WS-FATAL-ERROR
                   MOVE 'Y' TO WS-EOF-SAN
               END-IF
           END-PERFORM

           CLOSE SAN-FILE

           IF WS-SAN-LINES-READ = 0
               DISPLAY
                   "FATAL: REQUIRED FILE SANCTION IS EMPTY (RC=8)"
               MOVE 'Y' TO WS-FATAL-ERROR
           ELSE
               DISPLAY "TRACE: SANCTION RECORDS PROCESSED: "
                       WS-SAN-LINES-READ
           END-IF.

       3100-MATCH-SANCTION.
           MOVE 0 TO WS-FOUND-IDX
           PERFORM VARYING WS-SEARCH-IDX FROM 1 BY 1
                   UNTIL WS-SEARCH-IDX > WS-APP-COUNT
                      OR WS-FOUND-IDX > 0
               IF WE-APP-ID(WS-SEARCH-IDX) = WS-F(1)
                   MOVE WS-SEARCH-IDX TO WS-FOUND-IDX
               END-IF
           END-PERFORM

           IF WS-FOUND-IDX = 0
               MOVE 'Y' TO WS-HAS-ERRORS
               MOVE SPACES TO REC-EXCEPT
               STRING FUNCTION TRIM(WS-F(1))
                      "|L305|ORPHAN_SANCTION_NO_APPLICATION"
                   DELIMITED BY SIZE INTO REC-EXCEPT
               WRITE REC-EXCEPT
           ELSE
               IF WE-SAN-MATCHED(WS-FOUND-IDX) = 'Y'
                   MOVE 'Y' TO WS-HAS-ERRORS
                   MOVE 'D' TO WE-VALID-FLAG(WS-FOUND-IDX)
                   MOVE SPACES TO REC-EXCEPT
                   STRING FUNCTION TRIM(WS-F(1))
                          "|L312|DUPLICATE_SANCTION_RECORD"
                       DELIMITED BY SIZE INTO REC-EXCEPT
                   WRITE REC-EXCEPT
               ELSE
                   MOVE 'Y'     TO WE-SAN-MATCHED(WS-FOUND-IDX)
                   MOVE WS-F(2) TO WE-SAN-AMT(WS-FOUND-IDX)
                   MOVE WS-F(3) TO WE-SAN-DATE(WS-FOUND-IDX)
                   MOVE WS-F(4) TO WE-COND-CLEARED(WS-FOUND-IDX)
               END-IF
           END-IF.

       4000-FINALIZE-JOIN.
           PERFORM VARYING WS-JOIN-IDX FROM 1 BY 1
                   UNTIL WS-JOIN-IDX > WS-APP-COUNT
               IF WE-VALID-FLAG(WS-JOIN-IDX) = 'Y'
                   IF WE-DEC-MATCHED(WS-JOIN-IDX) NOT = 'Y'
                       MOVE 'Y' TO WS-HAS-ERRORS
                       MOVE SPACES TO REC-EXCEPT
                       STRING FUNCTION TRIM(WE-APP-ID(WS-JOIN-IDX))
                              "|U212|MISSING_DECISION_RECORD"
                           DELIMITED BY SIZE INTO REC-EXCEPT
                       WRITE REC-EXCEPT
                   ELSE
                       EVALUATE FUNCTION TRIM(WE-DECISION(WS-JOIN-IDX))
                           WHEN "UW_APPROVED"
                           WHEN "UW_COND"
                               IF WE-SAN-MATCHED(WS-JOIN-IDX) NOT = 'Y'
                                   MOVE 'Y' TO WS-HAS-ERRORS
                                   MOVE SPACES TO REC-EXCEPT
                                   STRING FUNCTION TRIM(
                                       WE-APP-ID(WS-JOIN-IDX))
                                       "|L313|MISSING_SANCTION_RECORD"
                                       DELIMITED BY SIZE
                                       INTO REC-EXCEPT
                                   WRITE REC-EXCEPT
                               ELSE
                                   COMPUTE WS-SAN-NUM =
                                       FUNCTION NUMVAL(
                                           WE-SAN-AMT(WS-JOIN-IDX))
                                   COMPUTE WS-ELIG-NUM =
                                       FUNCTION NUMVAL(
                                           WE-ELIG-LIMIT(WS-JOIN-IDX))
                                   IF WS-SAN-NUM > WS-ELIG-NUM
                                       MOVE 'Y' TO WS-HAS-ERRORS
                                       MOVE SPACES TO REC-EXCEPT
                                       STRING FUNCTION TRIM(
                                              WE-APP-ID(WS-JOIN-IDX))
                                           "|L310|SANCTION_AMT_LIMIT"
                                           DELIMITED BY SIZE
                                           INTO REC-EXCEPT
                                       WRITE REC-EXCEPT
                                   ELSE
                                       PERFORM 4100-WRITE-JOINED-ROW
                                   END-IF
                               END-IF
                           WHEN "UW_REFER"
                           WHEN "UW_DECLINED"
                               PERFORM 4100-WRITE-JOINED-ROW
                           WHEN OTHER
                               MOVE 'Y' TO WS-HAS-ERRORS
                               MOVE SPACES TO REC-EXCEPT
                               STRING FUNCTION TRIM(
                                      WE-APP-ID(WS-JOIN-IDX))
                                      "|L305|UNKNOWN_UW_DECISION"
                                   DELIMITED BY SIZE INTO REC-EXCEPT
                               WRITE REC-EXCEPT
                       END-EVALUATE
                   END-IF
               END-IF
           END-PERFORM.

       4100-WRITE-JOINED-ROW.
           MOVE SPACES TO REC-JOINED
           STRING FUNCTION TRIM(WE-APP-ID(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-BORROWER-ID(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-GSTIN(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-PAN(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-BUS-NAME(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-CONSTITUTION(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-MSME-CAT(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-IND-CODE(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-REGN-DATE(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-REQ-AMT(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-REQ-TENURE(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-PURPOSE(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-APP-DATE(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-COLL-FLAG(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-COLL-VAL(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-SCORE(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-BAND(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-DECISION(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-ELIG-LIMIT(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-ROI(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-REASON-CODES(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-DEC-SAN-DATE(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-SAN-AMT(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-SAN-DATE(WS-JOIN-IDX)) "|"
                  FUNCTION TRIM(WE-COND-CLEARED(WS-JOIN-IDX))
               DELIMITED BY SIZE INTO REC-JOINED
           WRITE REC-JOINED.
      
       8000-PARSE-FIELDS.
           PERFORM VARYING WS-CLR-IDX FROM 1 BY 1
                   UNTIL WS-CLR-IDX > 25
               MOVE SPACES TO WS-F(WS-CLR-IDX)
           END-PERFORM

           COMPUTE WS-LINE-LEN =
               FUNCTION LENGTH(FUNCTION TRIM(WS-RAW-LINE))

           MOVE 1 TO WS-FLD-COUNT
           MOVE 1 TO WS-FLD-START
           MOVE 0 TO WS-FLD-LEN

           PERFORM VARYING WS-CHAR-IDX FROM 1 BY 1
                   UNTIL WS-CHAR-IDX > WS-LINE-LEN
               IF WS-RAW-LINE(WS-CHAR-IDX:1) = "|"
                   IF WS-FLD-COUNT <= 25
                       IF WS-FLD-LEN > 0
                           MOVE WS-RAW-LINE(
                               WS-FLD-START:WS-FLD-LEN)
                               TO WS-F(WS-FLD-COUNT)
                       END-IF
                   END-IF

                   ADD 1 TO WS-FLD-COUNT
                   COMPUTE WS-FLD-START = WS-CHAR-IDX + 1
                   MOVE 0 TO WS-FLD-LEN
               ELSE
                   ADD 1 TO WS-FLD-LEN
                   IF WS-CHAR-IDX = WS-LINE-LEN
                       IF WS-FLD-COUNT <= 25
                           MOVE WS-RAW-LINE(
                               WS-FLD-START:WS-FLD-LEN)
                               TO WS-F(WS-FLD-COUNT)
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.

       END PROGRAM LNJOIN.
