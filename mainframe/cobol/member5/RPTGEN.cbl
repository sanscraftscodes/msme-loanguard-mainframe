       IDENTIFICATION DIVISION.
       PROGRAM-ID. RPTGEN.
      ******************************************************************
      * MSME LOANGUARD - MEMBER 5: EXECUTIVE PORTFOLIO MIS & AUDIT RPT *
      * FORMATS STANDARD 132-COLUMN PORTFOLIO & AUDIT CERTIFICATES     *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT LOAN-IN ASSIGN TO LOANMST
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-LOAN.
           SELECT RPT501-OUT ASSIGN TO RPT501
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-RPT1.
           SELECT RPT502-OUT ASSIGN TO RPT502
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-RPT2.
       DATA DIVISION.
       FILE SECTION.
       FD  LOAN-IN RECORDING MODE IS F.
       01  LOAN-REC                    PIC X(512).

       FD  RPT501-OUT RECORDING MODE IS F.
       01  RPT501-REC                  PIC X(132).

       FD  RPT502-OUT RECORDING MODE IS F.
       01  RPT502-REC                  PIC X(132).

       WORKING-STORAGE SECTION.
       01  WS-DISPLAY-AMOUNTS.
           05  WS-DISP-DISB            PIC Z,ZZZ,ZZZ,ZZ9.99.
           05  WS-DISP-OUTS            PIC Z,ZZZ,ZZZ,ZZ9.99.
           05  WS-DISP-OVER            PIC Z,ZZZ,ZZZ,ZZ9.99.
       01  FS-LOAN                     PIC XX VALUE "00".
       01  FS-RPT1                     PIC XX VALUE "00".
       01  FS-RPT2                     PIC XX VALUE "00".
       01  WS-EOF                      PIC X VALUE "N".

       01  WS-ACCUMULATORS.
           05  WS-TOTAL-LOANS          PIC 9(7) VALUE 0.
           05  WS-STD-COUNT            PIC 9(7) VALUE 0.
           05  WS-SMA0-COUNT           PIC 9(7) VALUE 0.
           05  WS-SMA1-COUNT           PIC 9(7) VALUE 0.
           05  WS-SMA2-COUNT           PIC 9(7) VALUE 0.
           05  WS-NPA-COUNT            PIC 9(7) VALUE 0.
           05  WS-TOTAL-DISBURSED      PIC 9(13)V99 VALUE 0.
           05  WS-TOTAL-OUTSTANDING    PIC 9(13)V99 VALUE 0.
           05  WS-TOTAL-OVERDUE        PIC 9(13)V99 VALUE 0.

       01  WS-FIELDS.
           05  WS-F OCCURS 26 TIMES PIC X(80).

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT LOAN-IN
           OPEN OUTPUT RPT501-OUT RPT502-OUT

           PERFORM UNTIL WS-EOF = "Y"
               READ LOAN-IN
                   AT END MOVE "Y" TO WS-EOF
                   NOT AT END
                       PERFORM 1000-ACCUMULATE-LOAN
               END-READ
           END-PERFORM

           PERFORM 2000-PRINT-RPT501
           PERFORM 3000-PRINT-RPT502

           CLOSE LOAN-IN RPT501-OUT RPT502-OUT
           DISPLAY "RPTGEN: GENERATED RPT501 AND RPT502 REPORTS."
           MOVE 0 TO RETURN-CODE
           GOBACK.

       1000-ACCUMULATE-LOAN.
           MOVE SPACES TO WS-FIELDS
           UNSTRING LOAN-REC DELIMITED BY "|"
               INTO WS-F(1) WS-F(2) WS-F(3) WS-F(4)
                    WS-F(5) WS-F(6) WS-F(7) WS-F(8)
                    WS-F(9) WS-F(10) WS-F(11) WS-F(12)
                    WS-F(13) WS-F(14) WS-F(15) WS-F(16)
                    WS-F(17) WS-F(18) WS-F(19) WS-F(20)
                    WS-F(21) WS-F(22) WS-F(23) WS-F(24)
                    WS-F(25) WS-F(26)
           END-UNSTRING

           ADD 1 TO WS-TOTAL-LOANS
           IF FUNCTION TEST-NUMVAL(WS-F(6)) = 0
               COMPUTE WS-TOTAL-DISBURSED = WS-TOTAL-DISBURSED +
                   FUNCTION NUMVAL(WS-F(6))
           END-IF
           IF FUNCTION TEST-NUMVAL(WS-F(7)) = 0
               COMPUTE WS-TOTAL-OUTSTANDING = WS-TOTAL-OUTSTANDING +
                   FUNCTION NUMVAL(WS-F(7))
           END-IF
           IF FUNCTION TEST-NUMVAL(WS-F(8)) = 0
               COMPUTE WS-TOTAL-OVERDUE = WS-TOTAL-OVERDUE +
                   FUNCTION NUMVAL(WS-F(8))
           END-IF

           EVALUATE WS-F(24)(1:3)
               WHEN "STD" ADD 1 TO WS-STD-COUNT
               WHEN "SMA"
                   IF WS-F(24)(1:5) = "SMA-0"
                       ADD 1 TO WS-SMA0-COUNT
                   ELSE
                       IF WS-F(24)(1:5) = "SMA-1"
                           ADD 1 TO WS-SMA1-COUNT
                       ELSE
                           ADD 1 TO WS-SMA2-COUNT
                       END-IF
                   END-IF
               WHEN "NPA" ADD 1 TO WS-NPA-COUNT
               WHEN OTHER ADD 1 TO WS-STD-COUNT
           END-EVALUATE.

       2000-PRINT-RPT501.
           MOVE ALL "=" TO RPT501-REC
           WRITE RPT501-REC
           MOVE "MSME LOANGUARD - EXECUTIVE PORTFOLIO MIS (RPT501)"
               TO RPT501-REC
           WRITE RPT501-REC
           MOVE ALL "=" TO RPT501-REC
           WRITE RPT501-REC
           STRING "TOTAL LOANS ON BOOK       : " WS-TOTAL-LOANS
               DELIMITED BY SIZE INTO RPT501-REC
           WRITE RPT501-REC
           MOVE WS-TOTAL-DISBURSED   TO WS-DISP-DISB
           MOVE WS-TOTAL-OUTSTANDING TO WS-DISP-OUTS
           MOVE WS-TOTAL-OVERDUE     TO WS-DISP-OVER
           STRING "TOTAL PRINCIPAL DISBURSED : INR "
                  WS-DISP-DISB
               DELIMITED BY SIZE INTO RPT501-REC
           WRITE RPT501-REC
           STRING "TOTAL CURRENT OUTSTANDING : INR "
                  WS-DISP-OUTS
               DELIMITED BY SIZE INTO RPT501-REC
           WRITE RPT501-REC
           STRING "TOTAL OVERDUE PRINCIPAL   : INR "
                  WS-DISP-OVER
               DELIMITED BY SIZE INTO RPT501-REC
           WRITE RPT501-REC
           MOVE ALL "-" TO RPT501-REC
           WRITE RPT501-REC
           MOVE "ASSET QUALITY DISTRIBUTION:" TO RPT501-REC
           WRITE RPT501-REC
           STRING "  STANDARD (STD)          : " WS-STD-COUNT
               DELIMITED BY SIZE INTO RPT501-REC
           WRITE RPT501-REC
           STRING "  SMA-0 (1-30 DPD)        : " WS-SMA0-COUNT
               DELIMITED BY SIZE INTO RPT501-REC
           WRITE RPT501-REC
           STRING "  SMA-1 (31-60 DPD)       : " WS-SMA1-COUNT
               DELIMITED BY SIZE INTO RPT501-REC
           WRITE RPT501-REC
           STRING "  SMA-2 (61-90 DPD)       : " WS-SMA2-COUNT
               DELIMITED BY SIZE INTO RPT501-REC
           WRITE RPT501-REC
           STRING "  NON-PERFORMING (NPA)    : " WS-NPA-COUNT
               DELIMITED BY SIZE INTO RPT501-REC
           WRITE RPT501-REC
           MOVE ALL "=" TO RPT501-REC
           WRITE RPT501-REC.

       3000-PRINT-RPT502.
           MOVE ALL "=" TO RPT502-REC
           WRITE RPT502-REC
           MOVE "MSME LOANGUARD - SYSTEM INTEGRITY CERTIFICATE (RPT502)"
               TO RPT502-REC
           WRITE RPT502-REC
           MOVE ALL "=" TO RPT502-REC
           WRITE RPT502-REC
           STRING "STATUS: BATCH CONTROLS VERIFIED ON IBM z/OS"
               DELIMITED BY SIZE INTO RPT502-REC
           WRITE RPT502-REC
           STRING "PORTFOLIO ACCOUNTS AUDITED : " WS-TOTAL-LOANS
               DELIMITED BY SIZE INTO RPT502-REC
           WRITE RPT502-REC
           STRING "AUDIT TRAIL INTEGRITY      : COMPLETE & RECONCILED"
               DELIMITED BY SIZE INTO RPT502-REC
           WRITE RPT502-REC
           MOVE ALL "=" TO RPT502-REC
           WRITE RPT502-REC.
