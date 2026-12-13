      ******************************************************************
      * CPYSCHD.CPY - REPAYMENT SCHEDULE RECORD (REPAY_SCHEDULE)       *
      ******************************************************************
       01  SCHED-RECORD.
           05  SR-LOAN-ID            PIC X(10).
           05  SR-INSTAL-NO          PIC 9(3).
           05  SR-DUE-DATE           PIC X(8).
           05  SR-OPEN-PRIN          PIC 9(9)V99.
           05  SR-EMI-AMT            PIC 9(9)V99.
           05  SR-PRIN-COMP          PIC 9(9)V99.
           05  SR-INT-COMP           PIC 9(9)V99.
           05  SR-PAID-AMT           PIC 9(9)V99.
           05  SR-PAID-DATE          PIC X(8).
           05  SR-STATUS             PIC X(1).
           05  SR-CLOSE-PRIN         PIC 9(9)V99.
