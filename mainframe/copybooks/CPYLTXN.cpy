      ******************************************************************
      * CPYLTXN.CPY - LOAN TRANSACTION RECORD                          *
      ******************************************************************
       01  LOAN-TXN-RECORD.
           05  LT-TXN-ID             PIC X(13).
           05  LT-LOAN-ID            PIC X(10).
           05  LT-TXN-DATE           PIC X(8).
           05  LT-TXN-TYPE           PIC X(4).
           05  LT-AMOUNT             PIC 9(9)V99.
           05  LT-PRIN-PART          PIC 9(9)V99.
           05  LT-INT-PART           PIC 9(9)V99.
           05  LT-PENAL-PART         PIC 9(7)V99.
           05  LT-STATUS             PIC X(8).
           05  LT-REASON             PIC X(20).
