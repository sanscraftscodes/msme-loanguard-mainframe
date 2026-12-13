      ******************************************************************
      * CPYJOIN.CPY - JOINED APPLICATION / DECISION / SANCTION RECORD  *
      ******************************************************************
       01  JOINED-RECORD.
           05  JR-APP-ID             PIC X(10).
           05  JR-BORROWER-ID        PIC X(10).
           05  JR-GSTIN              PIC X(15).
           05  JR-PAN                PIC X(10).
           05  JR-BUSINESS-NAME      PIC X(40).
           05  JR-CONSTITUTION       PIC X(2).
           05  JR-MSME-CAT           PIC X(2).
           05  JR-INDUSTRY-CODE      PIC X(4).
           05  JR-REGN-DATE          PIC X(8).
           05  JR-REQ-AMOUNT         PIC 9(9)V99.
           05  JR-REQ-TENURE         PIC 9(3).
           05  JR-PURPOSE            PIC X(2).
           05  JR-APP-DATE           PIC X(8).
           05  JR-COLLATERAL-FLAG    PIC X(1).
           05  JR-COLLATERAL-VAL     PIC 9(9)V99.
           05  JR-SCORE              PIC 9(3).
           05  JR-BAND               PIC X(1).
           05  JR-DECISION           PIC X(12).
           05  JR-ELIGIBLE-LIMIT     PIC 9(9)V99.
           05  JR-ROI                PIC 9(2)V99.
           05  JR-REASON-CODES       PIC X(20).
           05  JR-DEC-SANCTION-DATE  PIC X(8).
           05  JR-SANCTION-AMT       PIC 9(9)V99.
           05  JR-SANCTION-DATE      PIC X(8).
           05  JR-COND-CLEARED       PIC X(1).
