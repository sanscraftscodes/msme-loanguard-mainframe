       IDENTIFICATION DIVISION.
       PROGRAM-ID. DATEUTIL.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       REPOSITORY.
           FUNCTION ALL INTRINSIC.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-DATE-1-NUM        PIC 9(8).
       01  WS-DATE-2-NUM        PIC 9(8).
       01  WS-INT-1             PIC S9(9).
       01  WS-INT-2             PIC S9(9).
       01  WS-DIFF              PIC S9(9).
       01  WS-ABS-DIFF          PIC 9(7).
       01  WS-DOW               PIC 9.
       01  WS-RESULT-DATE       PIC 9(8).

       01  WS-OFFSET            PIC S9(9).
       01  WS-OFFSET-SIGN       PIC S9 VALUE 1.
       01  WS-IDX               PIC 99.
       01  WS-IDX-CHECK         PIC 99.
       01  WS-CHAR              PIC X.
       01  WS-DIGIT-COUNT       PIC 99.
       01  WS-SEEN-SIGN         PIC X.

       01  WS-YEAR              PIC 9(4).
       01  WS-MONTH             PIC 9(2).
       01  WS-DAY               PIC 9(2).
       01  WS-TARGET-YEAR       PIC S9(6).
       01  WS-TARGET-MONTH      PIC S9(4).
       01  WS-TARGET-DAY        PIC 9(2).
       01  WS-MAX-DAYS          PIC 9(2).
       01  WS-TOTAL-MONTHS      PIC S9(9).
       01  WS-LEAP-REM4         PIC 9(4).
       01  WS-LEAP-REM100       PIC 9(4).
       01  WS-LEAP-REM400       PIC 9(4).
       01  WS-IS-LEAP           PIC X.

       01  WS-DIFF-OUT.
           05  WS-DIFF-SIGN     PIC X.
           05  WS-DIFF-DIGITS   PIC 9(7).

       01  WS-DAYN-OUT.
           05  FILLER           PIC X(7) VALUE "0000000".
           05  WS-DAYN-DIGIT    PIC 9.

       01  WS-FORMATTED-DATE.
           05  WS-FMT-YEAR      PIC 9(4).
           05  WS-FMT-MONTH     PIC 9(2).
           05  WS-FMT-DAY       PIC 9(2).

       01  CONST-MIN-INT        PIC 9(8) VALUE 00000001.
       01  CONST-MAX-INT        PIC 9(8) VALUE 03067671.

       LINKAGE SECTION.
       01  LK-REQUEST           PIC X(10).
       01  LK-INPUT-DATE        PIC X(8).
       01  LK-OUTPUT-DATE       PIC X(8).
       01  LK-STATUS            PIC X(2).

       PROCEDURE DIVISION USING
           LK-REQUEST
           LK-INPUT-DATE
           LK-OUTPUT-DATE
           LK-STATUS.

       0000-MAIN.
           MOVE "00" TO LK-STATUS

           EVALUATE FUNCTION UPPER-CASE(FUNCTION TRIM(LK-REQUEST))
               WHEN "VALIDATE"
               WHEN "VALD"
                   PERFORM 1000-PROCESS-VALD
               WHEN "DAYN"
                   PERFORM 2000-PROCESS-DAYN
               WHEN "DIFF"
                   PERFORM 3000-PROCESS-DIFF
               WHEN "ADDD"
                   PERFORM 4000-PROCESS-ADDD
               WHEN "ADDM"
                   PERFORM 5000-PROCESS-ADDM
               WHEN OTHER
                   MOVE "99" TO LK-STATUS
           END-EVALUATE

           GOBACK.

       1000-PROCESS-VALD.
           PERFORM 8000-VALIDATE-INPUT-DATE
           MOVE SPACES TO LK-OUTPUT-DATE.

       2000-PROCESS-DAYN.
           PERFORM 8000-VALIDATE-INPUT-DATE
           IF LK-STATUS = "00"
               COMPUTE WS-INT-1 = INTEGER-OF-DATE(WS-DATE-1-NUM)
               COMPUTE WS-DOW = MOD(WS-INT-1 - 1, 7) + 1
               MOVE WS-DOW TO WS-DAYN-DIGIT
               MOVE WS-DAYN-OUT TO LK-OUTPUT-DATE
           ELSE
               MOVE SPACES TO LK-OUTPUT-DATE
           END-IF.

       3000-PROCESS-DIFF.
           PERFORM 8000-VALIDATE-INPUT-DATE
           IF LK-STATUS NOT = "00"
               MOVE SPACES TO LK-OUTPUT-DATE
               EXIT PARAGRAPH
           END-IF

           PERFORM 8100-VALIDATE-OUTPUT-AS-DATE2
           IF LK-STATUS NOT = "00"
               MOVE SPACES TO LK-OUTPUT-DATE
               EXIT PARAGRAPH
           END-IF

           COMPUTE WS-INT-1 = INTEGER-OF-DATE(WS-DATE-1-NUM)
           COMPUTE WS-INT-2 = INTEGER-OF-DATE(WS-DATE-2-NUM)
           COMPUTE WS-DIFF = WS-INT-2 - WS-INT-1

           IF WS-DIFF >= 0
               MOVE "+" TO WS-DIFF-SIGN
               MOVE WS-DIFF TO WS-DIFF-DIGITS
           ELSE
               MOVE "-" TO WS-DIFF-SIGN
               COMPUTE WS-ABS-DIFF = 0 - WS-DIFF
               MOVE WS-ABS-DIFF TO WS-DIFF-DIGITS
           END-IF

           MOVE WS-DIFF-OUT TO LK-OUTPUT-DATE
           MOVE "00" TO LK-STATUS.

       4000-PROCESS-ADDD.
           PERFORM 8000-VALIDATE-INPUT-DATE
           IF LK-STATUS NOT = "00"
               MOVE SPACES TO LK-OUTPUT-DATE
               EXIT PARAGRAPH
           END-IF

           PERFORM 8200-PARSE-OFFSET
           IF LK-STATUS NOT = "00"
               MOVE SPACES TO LK-OUTPUT-DATE
               EXIT PARAGRAPH
           END-IF

           COMPUTE WS-INT-1 = INTEGER-OF-DATE(WS-DATE-1-NUM)
           COMPUTE WS-INT-2 = WS-INT-1 + WS-OFFSET

           IF WS-INT-2 < CONST-MIN-INT OR WS-INT-2 > CONST-MAX-INT
               MOVE "03" TO LK-STATUS
               MOVE SPACES TO LK-OUTPUT-DATE
               EXIT PARAGRAPH
           END-IF

           COMPUTE WS-RESULT-DATE = DATE-OF-INTEGER(WS-INT-2)
           MOVE WS-RESULT-DATE TO LK-OUTPUT-DATE
           MOVE "00" TO LK-STATUS.

       5000-PROCESS-ADDM.
           PERFORM 8000-VALIDATE-INPUT-DATE
           IF LK-STATUS NOT = "00"
               MOVE SPACES TO LK-OUTPUT-DATE
               EXIT PARAGRAPH
           END-IF

           PERFORM 8200-PARSE-OFFSET
           IF LK-STATUS NOT = "00"
               MOVE SPACES TO LK-OUTPUT-DATE
               EXIT PARAGRAPH
           END-IF

           MOVE LK-INPUT-DATE(1:4) TO WS-YEAR
           MOVE LK-INPUT-DATE(5:2) TO WS-MONTH
           MOVE LK-INPUT-DATE(7:2) TO WS-DAY

           COMPUTE WS-TOTAL-MONTHS =
               (WS-YEAR * 12) + (WS-MONTH - 1) + WS-OFFSET

           COMPUTE WS-TARGET-YEAR = INTEGER(WS-TOTAL-MONTHS / 12)
           COMPUTE WS-TARGET-MONTH = MOD(WS-TOTAL-MONTHS, 12) + 1

           IF WS-TARGET-YEAR < 1601 OR WS-TARGET-YEAR > 9999
               MOVE "03" TO LK-STATUS
               MOVE SPACES TO LK-OUTPUT-DATE
               EXIT PARAGRAPH
           END-IF

           PERFORM 8300-DETERMINE-LEAP-YEAR
           PERFORM 8400-GET-DAYS-IN-TARGET-MONTH

           IF WS-DAY > WS-MAX-DAYS
               MOVE WS-MAX-DAYS TO WS-TARGET-DAY
           ELSE
               MOVE WS-DAY TO WS-TARGET-DAY
           END-IF

           MOVE WS-TARGET-YEAR TO WS-FMT-YEAR
           MOVE WS-TARGET-MONTH TO WS-FMT-MONTH
           MOVE WS-TARGET-DAY TO WS-FMT-DAY
           MOVE WS-FORMATTED-DATE TO LK-OUTPUT-DATE

           MOVE "00" TO LK-STATUS.

       8000-VALIDATE-INPUT-DATE.
           IF LK-INPUT-DATE NOT NUMERIC
               MOVE "01" TO LK-STATUS
               EXIT PARAGRAPH
           END-IF

           MOVE LK-INPUT-DATE TO WS-DATE-1-NUM
           IF TEST-DATE-YYYYMMDD(WS-DATE-1-NUM) NOT = 0
               MOVE "01" TO LK-STATUS
           ELSE
               MOVE "00" TO LK-STATUS
           END-IF.

       8100-VALIDATE-OUTPUT-AS-DATE2.
           IF LK-OUTPUT-DATE NOT NUMERIC
               MOVE "01" TO LK-STATUS
               EXIT PARAGRAPH
           END-IF

           MOVE LK-OUTPUT-DATE TO WS-DATE-2-NUM
           IF TEST-DATE-YYYYMMDD(WS-DATE-2-NUM) NOT = 0
               MOVE "01" TO LK-STATUS
           ELSE
               MOVE "00" TO LK-STATUS
           END-IF.

       8200-PARSE-OFFSET.
           MOVE 1 TO WS-OFFSET-SIGN
           MOVE 0 TO WS-OFFSET
           MOVE 0 TO WS-DIGIT-COUNT
           MOVE "N" TO WS-SEEN-SIGN

           PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 8
               MOVE LK-OUTPUT-DATE(WS-IDX:1) TO WS-CHAR
               IF WS-CHAR = SPACE
                   IF WS-DIGIT-COUNT > 0 OR WS-SEEN-SIGN = "Y"
                       PERFORM 8250-CHECK-REST-SPACES
                       IF LK-STATUS = "02"
                           EXIT PARAGRAPH
                       END-IF
                       EXIT PERFORM
                   END-IF
               ELSE
                   IF WS-CHAR = "+" AND WS-SEEN-SIGN = "N" AND
                      WS-DIGIT-COUNT = 0
                       MOVE "Y" TO WS-SEEN-SIGN
                       MOVE 1 TO WS-OFFSET-SIGN
                   ELSE
                       IF WS-CHAR = "-" AND WS-SEEN-SIGN = "N" AND
                          WS-DIGIT-COUNT = 0
                           MOVE "Y" TO WS-SEEN-SIGN
                           MOVE -1 TO WS-OFFSET-SIGN
                       ELSE
                           IF WS-CHAR >= "0" AND WS-CHAR <= "9"
                               ADD 1 TO WS-DIGIT-COUNT
                               COMPUTE WS-OFFSET =
                                   (WS-OFFSET * 10) + NUMVAL(WS-CHAR)
                           ELSE
                               MOVE "02" TO LK-STATUS
                               EXIT PARAGRAPH
                           END-IF
                       END-IF
                   END-IF
               END-IF
           END-PERFORM

           IF WS-DIGIT-COUNT = 0
               MOVE "02" TO LK-STATUS
               EXIT PARAGRAPH
           END-IF

           COMPUTE WS-OFFSET = WS-OFFSET * WS-OFFSET-SIGN
           MOVE "00" TO LK-STATUS.

       8250-CHECK-REST-SPACES.
           PERFORM VARYING WS-IDX-CHECK FROM WS-IDX BY 1
                   UNTIL WS-IDX-CHECK > 8
               IF LK-OUTPUT-DATE(WS-IDX-CHECK:1) NOT = SPACE
                   MOVE "02" TO LK-STATUS
                   EXIT PARAGRAPH
               END-IF
           END-PERFORM.

       8300-DETERMINE-LEAP-YEAR.
           COMPUTE WS-LEAP-REM4 = MOD(WS-TARGET-YEAR, 4)
           COMPUTE WS-LEAP-REM100 = MOD(WS-TARGET-YEAR, 100)
           COMPUTE WS-LEAP-REM400 = MOD(WS-TARGET-YEAR, 400)

           IF (WS-LEAP-REM4 = 0 AND WS-LEAP-REM100 NOT = 0) OR
              (WS-LEAP-REM400 = 0)
               MOVE "Y" TO WS-IS-LEAP
           ELSE
               MOVE "N" TO WS-IS-LEAP
           END-IF.

       8400-GET-DAYS-IN-TARGET-MONTH.
           EVALUATE WS-TARGET-MONTH
               WHEN 1  MOVE 31 TO WS-MAX-DAYS
               WHEN 2
                   IF WS-IS-LEAP = "Y"
                       MOVE 29 TO WS-MAX-DAYS
                   ELSE
                       MOVE 28 TO WS-MAX-DAYS
                   END-IF
               WHEN 3  MOVE 31 TO WS-MAX-DAYS
               WHEN 4  MOVE 30 TO WS-MAX-DAYS
               WHEN 5  MOVE 31 TO WS-MAX-DAYS
               WHEN 6  MOVE 30 TO WS-MAX-DAYS
               WHEN 7  MOVE 31 TO WS-MAX-DAYS
               WHEN 8  MOVE 31 TO WS-MAX-DAYS
               WHEN 9  MOVE 30 TO WS-MAX-DAYS
               WHEN 10 MOVE 31 TO WS-MAX-DAYS
               WHEN 11 MOVE 30 TO WS-MAX-DAYS
               WHEN 12 MOVE 31 TO WS-MAX-DAYS
               WHEN OTHER MOVE 0 TO WS-MAX-DAYS
           END-EVALUATE.

       END PROGRAM DATEUTIL.
