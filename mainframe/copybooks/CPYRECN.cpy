      ******************************************************************
      * CPYRECN.CPY - GST INVOICE RECONCILIATION RECORD (MEMBER 3)    *
      * 46-BYTE MATCH KEY: RECIPIENT(15) + SUPPLIER(15) + INV-NUM(16) *
      ******************************************************************
       01  GST-RECON-RECORD.
           05  GR-MATCH-KEY.
               10  GR-RECIPIENT-GSTIN  PIC X(15).
               10  GR-SUPPLIER-GSTIN   PIC X(15).
               10  GR-NORM-INV-NUM     PIC X(16).
           05  GR-INV-DATE             PIC X(8).
           05  GR-RETURN-PERIOD        PIC X(6).
           05  GR-PR-TAXABLE-VAL       PIC 9(9)V99.
           05  GR-PR-TAX-AMT           PIC 9(9)V99.
           05  GR-PR-ITC-AMT           PIC 9(9)V99.
           05  GR-GSTR2B-TAXABLE-VAL   PIC 9(9)V99.
           05  GR-GSTR2B-TAX-AMT       PIC 9(9)V99.
           05  GR-GSTR2B-ITC-AMT       PIC 9(9)V99.
           05  GR-MATCH-STATUS         PIC X(15).
               88  GR-STATUS-MATCHED   VALUE 'MATCHED'.
               88  GR-STATUS-VAL-MIS   VALUE 'VAL_MISMATCH'.
               88  GR-STATUS-PRD-MIS   VALUE 'PRD_MISMATCH'.
               88  GR-STATUS-MISS-2B   VALUE 'MISSING_IN_2B'.
               88  GR-STATUS-MISS-PR   VALUE 'MISSING_IN_PR'.
               88  GR-STATUS-PROBABLE  VALUE 'PROBABLE_MATCH'.
               88  GR-STATUS-DUPLICATE VALUE 'DUPLICATE'.
           05  GR-DAYS-DIFFERENCE      PIC S9(3).
           05  GR-ITC-AT-RISK          PIC 9(9)V99.
           05  GR-REASON-CODE          PIC X(6).
