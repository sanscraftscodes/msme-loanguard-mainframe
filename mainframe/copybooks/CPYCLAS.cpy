      ******************************************************************
      * CPYCLAS.CPY - ASSET QUALITY AND CLASSIFICATION (MEMBER 4)      *
      ******************************************************************
       01  ASSET-CLASS-RECORD.
           05  AC-AS-OF-DATE           PIC X(8).
           05  AC-LOAN-ID              PIC X(10).
           05  AC-BORROWER-ID          PIC X(10).
           05  AC-OLDEST-DUE-DATE      PIC X(8).
           05  AC-DPD                  PIC 9(4).
           05  AC-ASSET-CLASS          PIC X(5).
               88  AC-CLASS-STD        VALUE 'STD  '.
               88  AC-CLASS-SMA0       VALUE 'SMA-0'.
               88  AC-CLASS-SMA1       VALUE 'SMA-1'.
               88  AC-CLASS-SMA2       VALUE 'SMA-2'.
               88  AC-CLASS-NPA        VALUE 'NPA  '.
           05  AC-PREV-CLASS           PIC X(5).
           05  AC-CLASS-DATE           PIC X(8).
           05  AC-NPA-DATE             PIC X(8).
           05  AC-NPA-UPGRADE-FLAG     PIC X(1).
               88  AC-UPGRADED-YES     VALUE 'Y'.
               88  AC-UPGRADED-NO      VALUE 'N'.
           05  AC-OVERDUE-PRIN         PIC 9(9)V99.
           05  AC-OVERDUE-INT          PIC 9(9)V99.
           05  AC-PENAL-DUE            PIC 9(7)V99.
