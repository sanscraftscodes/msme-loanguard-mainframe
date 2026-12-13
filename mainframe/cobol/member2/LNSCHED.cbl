IDENTIFICATION DIVISION.
PROGRAM-ID. LNSCHED.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
REPOSITORY.
    FUNCTION ALL INTRINSIC.

INPUT-OUTPUT SECTION.
FILE-CONTROL.
    SELECT OPTIONAL JOINED-FILE ASSIGN TO "data/JOINED_APP.txt"
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS FS-JOINED.

    SELECT OPTIONAL PARM-FILE ASSIGN TO "data/RUN.PARM.txt"
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS FS-PARM.

    SELECT OPTIONAL SCHED-FILE ASSIGN TO "data/REPAY_SCHEDULE.txt"
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS FS-SCHED.

DATA DIVISION.
FILE SECTION.
FD  JOINED-FILE.
01  REC-JOINED          PIC X(600).

FD  PARM-FILE.
01  REC-PARM            PIC X(100).

FD  SCHED-FILE.
01  REC-SCHED           PIC X(200).

WORKING-STORAGE SECTION.
01  FS-JOINED           PIC X(2).
01  FS-PARM             PIC X(2).
01  FS-SCHED            PIC X(2).

01  WS-EOF-JOINED       PIC X VALUE 'N'.
01  WS-HAS-WARNINGS     PIC X VALUE 'N'.
01  WS-BUSINESS-DATE    PIC X(8) VALUE "20260128".

*> Parser variables
01  WS-RAW-LINE         PIC X(600).
01  WS-LINE-LEN         PIC 9(4).
01  WS-CHAR-IDX         PIC 9(4).
01  WS-FLD-COUNT        PIC 9(3).
01  WS-FLD-START        PIC 9(4).
01  WS-FLD-LEN          PIC 9(4).
01  WS-CLR-IDX          PIC 9(4).
01  WS-FIELDS.
    05  WS-F OCCURS 30 TIMES PIC X(60).

*> Joined record mapped fields
01  WS-APP-ID           PIC X(10).
01  WS-BORROWER-ID      PIC X(10).
01  WS-LOAN-ID          PIC X(10).
01  WS-DECISION         PIC X(12).
01  WS-COND-CLEARED     PIC X(1).
01  WS-SANCTION-AMT-TXT PIC X(15).
01  WS-SANCTION-DATE    PIC X(8).
01  WS-ROI-TXT          PIC X(6).
01  WS-TENURE-TXT       PIC X(5).

*> Loan calculation working variables
01  ws-principal        pic 9(9)v99 value 2500000.00.
01  ws-annual-rate      pic 99v9999 value 12.5000.
01  ws-months           pic 999 value 36.
01  ws-monthly-rate     pic 9v9(8).
01  ws-factor           pic 9v9(12).
01  ws-emi              pic 9(9)v99.
01  ws-balance          pic 9(9)v99.
01  ws-opening-balance  pic 9(9)v99.
01  ws-interest         pic 9(9)v99.
01  ws-principal-paid   pic 9(9)v99.
01  ws-month            pic 999.
01  ws-rounded-interest pic 9(9)v99.

*> Date calculation variables
01  WS-FIRST-DUE-DATE   PIC X(8).
01  WS-CURRENT-DUE-DATE PIC X(8).
01  WS-DATE-REQ         PIC X(10).
01  WS-DATE-IN          PIC X(8).
01  WS-DATE-OUT         PIC X(8).
01  WS-DATE-STAT        PIC X(2).
01  WS-OFFSET-STR       PIC X(8).
01  WS-SAN-DAY          PIC 99.

01  WS-FMT-OFFSET.
    05  WS-FMT-OFF-SIGN   PIC X VALUE "+".
    05  WS-FMT-OFF-DIGITS PIC 9(7).

*> Formatted amounts for schedule record
01  WS-FMT-OPEN-PRIN    PIC 9(9).99.
01  WS-FMT-EMI          PIC 9(9).99.
01  WS-FMT-PRIN-PAID    PIC 9(9).99.
01  WS-FMT-INTEREST     PIC 9(9).99.
01  WS-FMT-CLOSE-PRIN   PIC 9(9).99.

*> Output record formatting
01  WS-PROCESSED-COUNT  PIC 9(4) VALUE 0.

PROCEDURE DIVISION.
0000-MAIN.
    DISPLAY "MSME LOANGUARD - LOAN SCHEDULE GENERATION"
    DISPLAY "-----------------------------------------"

    PERFORM 0500-READ-BUSINESS-DATE

    OPEN INPUT JOINED-FILE
    IF FS-JOINED NOT = "00"
        DISPLAY "INFO: data/JOINED_APP.txt NOT FOUND."
        DISPLAY "RUNNING IN STANDALONE PROTOTYPE MODE"
        PERFORM 7000-RUN-STANDALONE-DEFAULT
        MOVE 0 TO RETURN-CODE
        STOP RUN
    END-IF

    OPEN OUTPUT SCHED-FILE

    PERFORM UNTIL WS-EOF-JOINED = 'Y'
        READ JOINED-FILE
            AT END
                MOVE 'Y' TO WS-EOF-JOINED
            NOT AT END
                IF FUNCTION TRIM(REC-JOINED) NOT = SPACES
                    MOVE REC-JOINED TO WS-RAW-LINE
                    PERFORM 8000-PARSE-FIELDS
                    PERFORM 1000-PROCESS-JOINED-RECORD
                END-IF
        END-READ
    END-PERFORM

    CLOSE JOINED-FILE
    CLOSE SCHED-FILE

    DISPLAY " "
    DISPLAY "SCHEDULE GENERATION COMPLETE. PROCESSED: "
            WS-PROCESSED-COUNT

    IF WS-HAS-WARNINGS = 'Y'
        MOVE 4 TO RETURN-CODE
    ELSE
        MOVE 0 TO RETURN-CODE
    END-IF

    STOP RUN.

0500-READ-BUSINESS-DATE.
    OPEN INPUT PARM-FILE
    IF FS-PARM = "00"
        READ PARM-FILE
            AT END
                CONTINUE
            NOT AT END
                IF REC-PARM(1:14) = "BUSINESS_DATE="
                    MOVE REC-PARM(15:8) TO WS-BUSINESS-DATE
                ELSE
                    IF FUNCTION LENGTH(FUNCTION TRIM(REC-PARM)) >= 8
                        MOVE FUNCTION TRIM(REC-PARM)(1:8)
                            TO WS-BUSINESS-DATE
                    END-IF
                END-IF
        END-READ
        CLOSE PARM-FILE
    END-IF
    DISPLAY "BATCH BUSINESS DATE: " WS-BUSINESS-DATE.

1000-PROCESS-JOINED-RECORD.
    MOVE WS-F(1)  TO WS-APP-ID
    MOVE WS-F(2)  TO WS-BORROWER-ID
    MOVE WS-F(11) TO WS-TENURE-TXT
    MOVE WS-F(18) TO WS-DECISION
    MOVE WS-F(20) TO WS-ROI-TXT
    MOVE WS-F(23) TO WS-SANCTION-AMT-TXT
    MOVE WS-F(24) TO WS-SANCTION-DATE
    MOVE WS-F(25) TO WS-COND-CLEARED

    STRING "LN0" WS-APP-ID(4:7) DELIMITED BY SIZE INTO WS-LOAN-ID

    DISPLAY "--------------------------------------------------"
    DISPLAY "PROCESSING APPLICATION: " WS-APP-ID
            " (LOAN: " WS-LOAN-ID ")"
    DISPLAY "DECISION: " WS-DECISION

    EVALUATE FUNCTION TRIM(WS-DECISION)
        WHEN "UW_APPROVED"
            PERFORM 2000-GENERATE-SCHEDULE
        WHEN "UW_COND"
            IF WS-COND-CLEARED = 'Y'
                DISPLAY "CONDITION CLEARED: Y - PROCEEDING"
                PERFORM 2000-GENERATE-SCHEDULE
            ELSE
                DISPLAY "HELD: UW_COND CONDITION NOT CLEARED ("
                        WS-COND-CLEARED ") - NO SCHEDULE CREATED"
                MOVE 'Y' TO WS-HAS-WARNINGS
            END-IF
        WHEN "UW_REFER"
            DISPLAY "HELD: UW_REFER MANUAL REVIEW REQUIRED "
                    "- NO SCHEDULE CREATED"
            MOVE 'Y' TO WS-HAS-WARNINGS
        WHEN "UW_DECLINED"
            DISPLAY "REJECTED: UW_DECLINED (L305) - NO SCHEDULE CREATED"
            MOVE 'Y' TO WS-HAS-WARNINGS
        WHEN OTHER
            DISPLAY "REJECTED: INVALID DECISION (" WS-DECISION
                    ") - NO SCHEDULE CREATED"
            MOVE 'Y' TO WS-HAS-WARNINGS
    END-EVALUATE.

2000-GENERATE-SCHEDULE.
    COMPUTE ws-principal = FUNCTION NUMVAL(WS-SANCTION-AMT-TXT)
    COMPUTE ws-annual-rate = FUNCTION NUMVAL(WS-ROI-TXT)
    COMPUTE ws-months = FUNCTION NUMVAL(WS-TENURE-TXT)

    IF ws-principal <= 0 OR ws-months < 6 OR ws-months > 120 OR
       ws-annual-rate <= 0
        DISPLAY "ERROR: INVALID LOAN PARAMETERS FOR " WS-APP-ID
        DISPLAY "PRINCIPAL=" ws-principal " TENURE=" ws-months
                " RATE=" ws-annual-rate
        MOVE 'Y' TO WS-HAS-WARNINGS
        EXIT PARAGRAPH
    END-IF

    PERFORM 3000-DETERMINE-FIRST-DUE-DATE

    compute ws-monthly-rate rounded =
        ws-annual-rate / 1200

    compute ws-factor =
        (1 + ws-monthly-rate) ** ws-months

    compute ws-emi rounded =
        ws-principal * ws-monthly-rate * ws-factor
        / (ws-factor - 1)

    move ws-principal to ws-balance

    display "PRINCIPAL: " ws-principal
    display "ANNUAL RATE (%): " ws-annual-rate
    display "TENURE (MONTHS): " ws-months
    display "MONTHLY EMI: " ws-emi
    display "FIRST DUE DATE: " WS-FIRST-DUE-DATE
    display " "
    display "MONTH  DUE-DATE   OPENING BAL    INTEREST   PRINCIPAL  CLOSING BAL"

    perform varying ws-month from 1 by 1
        until ws-month > ws-months

        MOVE ws-balance TO ws-opening-balance

        compute ws-interest rounded =
            ws-balance * ws-monthly-rate

        compute ws-principal-paid =
            ws-emi - ws-interest

        if ws-month = ws-months
            move ws-balance to ws-principal-paid
            compute ws-emi = ws-principal-paid + ws-interest
        end-if

        compute ws-balance =
            ws-balance - ws-principal-paid

        if ws-balance < 0
            move 0 to ws-balance
        end-if

        PERFORM 3500-CALCULATE-INSTAL-DUE-DATE

        display ws-month "    "
                WS-CURRENT-DUE-DATE "  "
                ws-opening-balance "  "
                ws-interest "  "
                ws-principal-paid "  "
                ws-balance

        PERFORM 4000-WRITE-SCHEDULE-RECORD
    end-perform

    ADD 1 TO WS-PROCESSED-COUNT.

3000-DETERMINE-FIRST-DUE-DATE.
    MOVE NUMVAL(WS-SANCTION-DATE(7:2)) TO WS-SAN-DAY
    IF WS-SAN-DAY <= 5
        MOVE "+0000001" TO WS-OFFSET-STR
    ELSE
        MOVE "+0000002" TO WS-OFFSET-STR
    END-IF

    MOVE "ADDM" TO WS-DATE-REQ
    MOVE WS-SANCTION-DATE TO WS-DATE-IN
    MOVE WS-OFFSET-STR TO WS-DATE-OUT
    CALL "DATEUTIL" USING WS-DATE-REQ
                          WS-DATE-IN
                          WS-DATE-OUT
                          WS-DATE-STAT

    IF WS-DATE-STAT NOT = "00"
        DISPLAY "WARNING: DATEUTIL ADDM FAILED: " WS-DATE-STAT
        MOVE WS-SANCTION-DATE TO WS-FIRST-DUE-DATE
    ELSE
        STRING WS-DATE-OUT(1:6) "05" DELIMITED BY SIZE
            INTO WS-FIRST-DUE-DATE
    END-IF.

3500-CALCULATE-INSTAL-DUE-DATE.
    IF ws-month = 1
        MOVE WS-FIRST-DUE-DATE TO WS-CURRENT-DUE-DATE
    ELSE
        COMPUTE WS-FMT-OFF-DIGITS = ws-month - 1
        MOVE "+" TO WS-FMT-OFF-SIGN
        MOVE WS-FMT-OFFSET TO WS-OFFSET-STR

        MOVE "ADDM" TO WS-DATE-REQ
        MOVE WS-FIRST-DUE-DATE TO WS-DATE-IN
        MOVE WS-OFFSET-STR TO WS-DATE-OUT
        CALL "DATEUTIL" USING WS-DATE-REQ
                              WS-DATE-IN
                              WS-DATE-OUT
                              WS-DATE-STAT

        IF WS-DATE-STAT = "00"
            STRING WS-DATE-OUT(1:6) "05" DELIMITED BY SIZE
                INTO WS-CURRENT-DUE-DATE
        ELSE
            MOVE WS-FIRST-DUE-DATE TO WS-CURRENT-DUE-DATE
        END-IF
    END-IF.

4000-WRITE-SCHEDULE-RECORD.
    MOVE ws-opening-balance TO WS-FMT-OPEN-PRIN
    MOVE ws-emi TO WS-FMT-EMI
    MOVE ws-principal-paid TO WS-FMT-PRIN-PAID
    MOVE ws-interest TO WS-FMT-INTEREST
    MOVE ws-balance TO WS-FMT-CLOSE-PRIN

    MOVE SPACES TO REC-SCHED
    STRING FUNCTION TRIM(WS-LOAN-ID) "|"
           ws-month "|"
           WS-CURRENT-DUE-DATE "|"
           WS-FMT-OPEN-PRIN "|"
           WS-FMT-EMI "|"
           WS-FMT-PRIN-PAID "|"
           WS-FMT-INTEREST "|000000000.00|        |P|"
           WS-FMT-CLOSE-PRIN
        DELIMITED BY SIZE INTO REC-SCHED
    WRITE REC-SCHED.

7000-RUN-STANDALONE-DEFAULT.
    compute ws-monthly-rate rounded =
        ws-annual-rate / 1200

    compute ws-factor =
        (1 + ws-monthly-rate) ** ws-months

    compute ws-emi rounded =
        ws-principal * ws-monthly-rate * ws-factor
        / (ws-factor - 1)

    move ws-principal to ws-balance

    display "PRINCIPAL: " ws-principal
    display "ANNUAL RATE (%): " ws-annual-rate
    display "TENURE (MONTHS): " ws-months
    display "MONTHLY EMI: " ws-emi
    display " "
    display "MONTH  OPENING BALANCE  INTEREST  PRINCIPAL  CLOSING BALANCE"

    perform varying ws-month from 1 by 1
        until ws-month > ws-months

        MOVE ws-balance TO ws-opening-balance

        compute ws-interest rounded =
            ws-balance * ws-monthly-rate

        compute ws-principal-paid =
            ws-emi - ws-interest

        if ws-month = ws-months
            move ws-balance to ws-principal-paid
        end-if

        compute ws-balance =
            ws-balance - ws-principal-paid

        if ws-balance < 0
            move 0 to ws-balance
        end-if

        display ws-month "  "
             ws-opening-balance "  "
            ws-interest "  "
            ws-principal-paid "  "
            ws-balance
    end-perform.

    display " "
    display "SCHEDULE GENERATION COMPLETE".

8000-PARSE-FIELDS.
    PERFORM VARYING WS-CLR-IDX FROM 1 BY 1 UNTIL WS-CLR-IDX > 30
        MOVE SPACES TO WS-F(WS-CLR-IDX)
    END-PERFORM

    MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-RAW-LINE)) TO WS-LINE-LEN
    MOVE 1 TO WS-FLD-COUNT
    MOVE 1 TO WS-FLD-START
    MOVE 0 TO WS-FLD-LEN

    PERFORM VARYING WS-CHAR-IDX FROM 1 BY 1
            UNTIL WS-CHAR-IDX > WS-LINE-LEN
        IF WS-RAW-LINE(WS-CHAR-IDX:1) = "|"
            IF WS-FLD-LEN > 0
                MOVE WS-RAW-LINE(WS-FLD-START:WS-FLD-LEN)
                    TO WS-F(WS-FLD-COUNT)
            ELSE
                MOVE SPACES TO WS-F(WS-FLD-COUNT)
            END-IF
            ADD 1 TO WS-FLD-COUNT
            COMPUTE WS-FLD-START = WS-CHAR-IDX + 1
            MOVE 0 TO WS-FLD-LEN
        ELSE
            ADD 1 TO WS-FLD-LEN
            IF WS-CHAR-IDX = WS-LINE-LEN
                MOVE WS-RAW-LINE(WS-FLD-START:WS-FLD-LEN)
                    TO WS-F(WS-FLD-COUNT)
            END-IF
        END-IF
    END-PERFORM.

END PROGRAM LNSCHED.
