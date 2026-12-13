      ******************************************************************
      * CPYSUPP.CPY - SUPPLIER RISK AND CIRCULAR TRADING (MEMBER 3)    *
      ******************************************************************
       01  SUPPLIER-RISK-RECORD.
           05  SR-SUPPLIER-GSTIN       PIC X(15).
           05  SR-SUPPLIER-NAME        PIC X(40).
           05  SR-FILING-STATUS        PIC X(10).
           05  SR-CANCELLED-FLAG       PIC X(1).
           05  SR-CANCEL-DATE          PIC X(8).
           05  SR-TOTAL-INVOICES       PIC 9(6).
           05  SR-MATCHED-INVOICES     PIC 9(6).
           05  SR-MISMATCH-INVOICES    PIC 9(6).
           05  SR-MISMATCH-RATE        PIC 9(3)V99.
           05  SR-TOTAL-ITC-CLAIMED    PIC 9(9)V99.
           05  SR-HARD-ITC-AT-RISK     PIC 9(9)V99.
           05  SR-RISK-SCORE           PIC 9(3).
           05  SR-RISK-BAND            PIC X(6).
               88  SR-BAND-LOW         VALUE 'LOW'.
               88  SR-BAND-MEDIUM      VALUE 'MEDIUM'.
               88  SR-BAND-HIGH        VALUE 'HIGH'.
           05  SR-CIRCULAR-FLAG        PIC X(1).
               88  SR-CIRCULAR-YES     VALUE 'Y'.
               88  SR-CIRCULAR-NO      VALUE 'N'.
           05  SR-RECIPROCAL-TURNOVER  PIC 9(9)V99.
           05  SR-CIRCULAR-VARIANCE    PIC 9(3)V99.
