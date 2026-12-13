       IDENTIFICATION DIVISION.
       PROGRAM-ID. INVNORM.
      ******************************************************************
      * MSME LOANGUARD - MEMBER 3: GST INVOICE NORMALIZER              *
      * NORMALIZES INVOICE NUMBERS AND BUILDS 46-BYTE MATCH KEY:       *
      * RECIPIENT GSTIN (15) + SUPPLIER GSTIN (15) + NORM INV (16)     *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT RAW-INV-FILE ASSIGN TO RAWINV
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-RAW.
           SELECT NORM-INV-FILE ASSIGN TO NORMINV
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-NORM.
       DATA DIVISION.
       FILE SECTION.
       FD  RAW-INV-FILE
           RECORDING MODE IS F.
       01  RAW-INV-REC.
           05  RI-RECIPIENT-GSTIN      PIC X(15).
           05  RI-SUPPLIER-GSTIN       PIC X(15).
           05  RI-RAW-INV-NUM          PIC X(20).
           05  RI-INV-DATE             PIC X(8).
           05  RI-RETURN-PERIOD        PIC X(6).
           05  RI-TAXABLE-VAL          PIC 9(9)V99.
           05  RI-TAX-AMT              PIC 9(9)V99.
           05  RI-ITC-AMT              PIC 9(9)V99.
           05  RI-SOURCE-FEED          PIC X(2).
           05  FILLER                  PIC X(415).

       FD  NORM-INV-FILE
           RECORDING MODE IS F.
       01  NORM-INV-REC.
           05  NI-MATCH-KEY.
               10  NI-RECIPIENT-GSTIN  PIC X(15).
               10  NI-SUPPLIER-GSTIN   PIC X(15).
               10  NI-NORM-INV-NUM     PIC X(16).
           05  NI-ORIG-INV-NUM         PIC X(20).
           05  NI-INV-DATE             PIC X(8).
           05  NI-RETURN-PERIOD        PIC X(6).
           05  NI-TAXABLE-VAL          PIC 9(9)V99.
           05  NI-TAX-AMT              PIC 9(9)V99.
           05  NI-ITC-AMT              PIC 9(9)V99.
           05  NI-SOURCE-FEED          PIC X(2).
           05  FILLER                  PIC X(399).

       WORKING-STORAGE SECTION.
       01  FS-RAW                      PIC XX VALUE "00".
       01  FS-NORM                     PIC XX VALUE "00".
       01  WS-EOF                      PIC X VALUE "N".
       01  WS-REC-COUNT                PIC 9(7) VALUE 0.
       01  WS-NORM-COUNT               PIC 9(7) VALUE 0.

       01  WS-NORMALIZATION-WORK.
           05  WS-SRC-IDX              PIC 9(2).
           05  WS-DST-IDX              PIC 9(2).
           05  WS-CHAR                 PIC X.
           05  WS-CLEAN-TEMP           PIC X(20).
           05  WS-STRIP-ZERO-FLAG      PIC X VALUE "Y".

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT RAW-INV-FILE
           IF FS-RAW NOT = "00"
               DISPLAY "INVNORM: OPEN RAWINV ERROR " FS-RAW
               MOVE 12 TO RETURN-CODE
               STOP RUN
           END-IF

           OPEN OUTPUT NORM-INV-FILE
           IF FS-NORM NOT = "00"
               DISPLAY "INVNORM: OPEN NORMINV ERROR " FS-NORM
               CLOSE RAW-INV-FILE
               MOVE 12 TO RETURN-CODE
               STOP RUN
           END-IF

           PERFORM UNTIL WS-EOF = "Y"
               READ RAW-INV-FILE
                   AT END
                       MOVE "Y" TO WS-EOF
                   NOT AT END
                       ADD 1 TO WS-REC-COUNT
                       PERFORM 1000-NORMALIZE-RECORD
                       WRITE NORM-INV-REC
                       ADD 1 TO WS-NORM-COUNT
               END-READ
           END-PERFORM

           CLOSE RAW-INV-FILE NORM-INV-FILE

           DISPLAY "INVNORM: PROCESSED " WS-REC-COUNT " RECORDS."
           DISPLAY "INVNORM: NORMALIZED " WS-NORM-COUNT " RECORDS."
           MOVE 0 TO RETURN-CODE
           GOBACK.

       1000-NORMALIZE-RECORD.
           INITIALIZE NORM-INV-REC
           MOVE RI-RECIPIENT-GSTIN TO NI-RECIPIENT-GSTIN
           MOVE RI-SUPPLIER-GSTIN  TO NI-SUPPLIER-GSTIN
           MOVE RI-RAW-INV-NUM     TO NI-ORIG-INV-NUM
           MOVE RI-INV-DATE        TO NI-INV-DATE
           MOVE RI-RETURN-PERIOD   TO NI-RETURN-PERIOD
           MOVE RI-TAXABLE-VAL     TO NI-TAXABLE-VAL
           MOVE RI-TAX-AMT         TO NI-TAX-AMT
           MOVE RI-ITC-AMT         TO NI-ITC-AMT
           MOVE RI-SOURCE-FEED     TO NI-SOURCE-FEED

      * NORMALIZE INVOICE NUMBER: REMOVE '/', '-', SPACES, UPPERCASE
           MOVE SPACES TO WS-CLEAN-TEMP
           MOVE 1 TO WS-DST-IDX
           PERFORM VARYING WS-SRC-IDX FROM 1 BY 1
               UNTIL WS-SRC-IDX > 20
               MOVE RI-RAW-INV-NUM(WS-SRC-IDX:1) TO WS-CHAR
               IF WS-CHAR >= "a" AND WS-CHAR <= "z"
      * CONVERT LOWERCASE TO UPPERCASE
                   EVALUATE WS-CHAR
                       WHEN "a" MOVE "A" TO WS-CHAR
                       WHEN "b" MOVE "B" TO WS-CHAR
                       WHEN "c" MOVE "C" TO WS-CHAR
                       WHEN "d" MOVE "D" TO WS-CHAR
                       WHEN "e" MOVE "E" TO WS-CHAR
                       WHEN "f" MOVE "F" TO WS-CHAR
                       WHEN "g" MOVE "G" TO WS-CHAR
                       WHEN "h" MOVE "H" TO WS-CHAR
                       WHEN "i" MOVE "I" TO WS-CHAR
                       WHEN "j" MOVE "J" TO WS-CHAR
                       WHEN "k" MOVE "K" TO WS-CHAR
                       WHEN "l" MOVE "L" TO WS-CHAR
                       WHEN "m" MOVE "M" TO WS-CHAR
                       WHEN "n" MOVE "N" TO WS-CHAR
                       WHEN "o" MOVE "O" TO WS-CHAR
                       WHEN "p" MOVE "P" TO WS-CHAR
                       WHEN "q" MOVE "Q" TO WS-CHAR
                       WHEN "r" MOVE "R" TO WS-CHAR
                       WHEN "s" MOVE "S" TO WS-CHAR
                       WHEN "t" MOVE "T" TO WS-CHAR
                       WHEN "u" MOVE "U" TO WS-CHAR
                       WHEN "v" MOVE "V" TO WS-CHAR
                       WHEN "w" MOVE "W" TO WS-CHAR
                       WHEN "x" MOVE "X" TO WS-CHAR
                       WHEN "y" MOVE "Y" TO WS-CHAR
                       WHEN "z" MOVE "Z" TO WS-CHAR
                   END-EVALUATE
               END-IF

               IF (WS-CHAR >= "A" AND WS-CHAR <= "Z") OR
                  (WS-CHAR >= "0" AND WS-CHAR <= "9")
                   IF WS-DST-IDX <= 16
                       MOVE WS-CHAR TO WS-CLEAN-TEMP(WS-DST-IDX:1)
                       ADD 1 TO WS-DST-IDX
                   END-IF
               END-IF
           END-PERFORM

           MOVE WS-CLEAN-TEMP(1:16) TO NI-NORM-INV-NUM.
