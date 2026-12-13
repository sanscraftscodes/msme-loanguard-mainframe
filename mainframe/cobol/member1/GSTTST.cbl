       IDENTIFICATION DIVISION.
       PROGRAM-ID. GSTTST.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-GSTIN          PIC X(15).
       01 WS-GSTIN-LENGTH   PIC X(2).
       01 WS-STATUS         PIC X.
       01 WS-EXPECTED       PIC X.
       01 WS-TEST-NAME      PIC X(32).
       01 WS-RESULT         PIC X(4).
       01 WS-CALL-NAME      PIC X(8) VALUE "GSTINCHK".
       01 WS-FAILURES       PIC 9(4) COMP VALUE ZERO.
       PROCEDURE DIVISION.
       MAIN-PROCEDURE.
      * Vector derived using the PDF p. 39 base-36 checksum algorithm:
      * weighted quotient/remainder sum is 180; 180 mod 36 is 0,
      * so the check character is 0. This proves checksum only, not
      * GST registration or positional validity.
           MOVE "27ABCDE1234F1Z0" TO WS-GSTIN
           MOVE "15" TO WS-GSTIN-LENGTH
           MOVE "V" TO WS-EXPECTED
           MOVE "VALID CHECKSUM VECTOR" TO WS-TEST-NAME
           PERFORM RUN-TEST

           MOVE "27ABCDE1234F1Z1" TO WS-GSTIN
           MOVE "15" TO WS-GSTIN-LENGTH
           MOVE "I" TO WS-EXPECTED
           MOVE "CHANGED CHECK CHARACTER" TO WS-TEST-NAME
           PERFORM RUN-TEST

           MOVE "27ABCDE1234F?Z0" TO WS-GSTIN
           MOVE "15" TO WS-GSTIN-LENGTH
           MOVE "I" TO WS-EXPECTED
           MOVE "NON-BASE36 BODY CHARACTER" TO WS-TEST-NAME
           PERFORM RUN-TEST

           MOVE SPACES TO WS-GSTIN
           MOVE "15" TO WS-GSTIN-LENGTH
           MOVE "I" TO WS-EXPECTED
           MOVE "BLANK GSTIN" TO WS-TEST-NAME
           PERFORM RUN-TEST

           MOVE "27ABCDE1234F1Z0" TO WS-GSTIN
           MOVE "14" TO WS-GSTIN-LENGTH
           MOVE "I" TO WS-EXPECTED
           MOVE "INCORRECT LENGTH VALUE" TO WS-TEST-NAME
           PERFORM RUN-TEST

           IF WS-FAILURES > ZERO
               MOVE 1 TO RETURN-CODE
           ELSE
               MOVE 0 TO RETURN-CODE
           END-IF
           STOP RUN.

       RUN-TEST.
           MOVE SPACE TO WS-STATUS
           CALL WS-CALL-NAME USING
               WS-GSTIN
               WS-GSTIN-LENGTH
               WS-STATUS
           IF WS-STATUS = WS-EXPECTED
               MOVE "PASS" TO WS-RESULT
           ELSE
               MOVE "FAIL" TO WS-RESULT
               ADD 1 TO WS-FAILURES
           END-IF
           DISPLAY FUNCTION TRIM(WS-TEST-NAME)
               " EXPECTED=" WS-EXPECTED
               " ACTUAL=" WS-STATUS
               " " FUNCTION TRIM(WS-RESULT).
