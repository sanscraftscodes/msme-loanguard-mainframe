       IDENTIFICATION DIVISION.
       PROGRAM-ID. GSTINCHK.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-BASE36-TABLE PIC X(36)
           VALUE "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ".
       01 WS-I PIC 99.
       01 WS-TABLE-INDEX PIC 99.
       01 WS-CHARACTER-FOUND PIC X.
       01 WS-CHARACTER-VALUE PIC 99.
       01 WS-CHAR PIC X.
       01 WS-PRODUCT PIC 999.
       01 WS-QUOTIENT PIC 99.
       01 WS-REMAINDER PIC 99.
       01 WS-SUM PIC 999.
       01 WS-CHECK-VALUE PIC 99.
       01 WS-EXPECTED-CHAR PIC X.

       LINKAGE SECTION.
       01 LK-GSTIN PIC X(15).
       01 LK-GSTIN-LENGTH PIC X(2).
       01 LK-STATUS PIC X.

       PROCEDURE DIVISION USING LK-GSTIN
           LK-GSTIN-LENGTH LK-STATUS.
       MAIN-PROCEDURE.
           MOVE "I" TO LK-STATUS
           IF LK-GSTIN-LENGTH NOT = "15" OR
              LK-GSTIN = SPACES
               GOBACK
           END-IF

           MOVE ZERO TO WS-SUM
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > 14
               MOVE LK-GSTIN(WS-I:1) TO WS-CHAR
               PERFORM LOOKUP-BASE36
               IF WS-CHARACTER-FOUND NOT = "Y"
                   GOBACK
               END-IF

               IF FUNCTION MOD(WS-I, 2) = 1
                   COMPUTE WS-PRODUCT = WS-CHARACTER-VALUE
               ELSE
                   COMPUTE WS-PRODUCT =
                       WS-CHARACTER-VALUE * 2
               END-IF

               COMPUTE WS-QUOTIENT =
                   FUNCTION INTEGER(WS-PRODUCT / 36)
               COMPUTE WS-REMAINDER =
                   FUNCTION MOD(WS-PRODUCT, 36)
               ADD WS-QUOTIENT TO WS-SUM
               ADD WS-REMAINDER TO WS-SUM
           END-PERFORM

           COMPUTE WS-CHECK-VALUE = FUNCTION MOD(
               36 - FUNCTION MOD(WS-SUM, 36), 36)
           MOVE WS-BASE36-TABLE(WS-CHECK-VALUE + 1:1)
               TO WS-EXPECTED-CHAR

           IF LK-GSTIN(15:1) = WS-EXPECTED-CHAR
               MOVE "V" TO LK-STATUS
           END-IF

           GOBACK.

       LOOKUP-BASE36.
           MOVE "N" TO WS-CHARACTER-FOUND
           MOVE ZERO TO WS-CHARACTER-VALUE
           PERFORM VARYING WS-TABLE-INDEX FROM 1 BY 1
               UNTIL WS-TABLE-INDEX > 36
               IF WS-CHAR =
                   WS-BASE36-TABLE(WS-TABLE-INDEX:1)
                   MOVE "Y" TO WS-CHARACTER-FOUND
                   COMPUTE WS-CHARACTER-VALUE =
                       WS-TABLE-INDEX - 1
                   EXIT PERFORM
               END-IF
           END-PERFORM.
