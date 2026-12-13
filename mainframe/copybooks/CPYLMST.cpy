      ******************************************************************
      * CPYLMST.CPY - LOAN ACCOUNT MASTER RECORD                       *
      ******************************************************************
       01  LOAN-ACCOUNT-RECORD.
           05  LA-LOAN-ID            PIC X(10).
           05  LA-BORROWER-ID        PIC X(10).
           05  LA-APP-ID             PIC X(10).
           05  LA-PRODUCT-CODE       PIC X(4).
           05  LA-SANCTION-AMT       PIC 9(9)V99.
           05  LA-DISBURSED-AMT      PIC 9(9)V99.
           05  LA-OUTSTANDING-PRIN   PIC 9(9)V99.
           05  LA-OVERDUE-PRIN       PIC 9(9)V99.
           05  LA-OVERDUE-INT        PIC 9(9)V99.
           05  LA-PENAL-DUE          PIC 9(7)V99.
           05  LA-ROI-ANNUAL         PIC 9(2)V99.
           05  LA-TENURE-MTHS        PIC 9(3).
           05  LA-EMI-AMT            PIC 9(9)V99.
           05  LA-EMI-DUE-DAY        PIC 9(2).
           05  LA-DISB-DATE          PIC X(8).
           05  LA-FIRST-EMI-DATE     PIC X(8).
           05  LA-MATURITY-DATE      PIC X(8).
           05  LA-LOAN-STATUS        PIC X(2).
           05  LA-SECURED-FLAG       PIC X(1).
           05  LA-COLLATERAL-VALUE   PIC 9(9)V99.
           05  LA-LAST-PAID-DATE     PIC X(8).
           05  LA-OLDEST-DUE-DATE    PIC X(8).
           05  LA-DPD                PIC 9(4).
           05  LA-ASSET-CLASS        PIC X(3).
           05  LA-CLASS-DATE         PIC X(8).
           05  LA-NPA-DATE           PIC X(8).
