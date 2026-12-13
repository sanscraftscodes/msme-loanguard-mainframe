      ******************************************************************
      * CPYPROV.CPY - PRUDENTIAL PROVISIONING LEDGER (MEMBER 4)        *
      ******************************************************************
       01  PROVISION-RECORD.
           05  PR-AS-OF-DATE           PIC X(8).
           05  PR-LOAN-ID              PIC X(10).
           05  PR-ASSET-CLASS          PIC X(5).
           05  PR-DOUBTFUL-CATEGORY    PIC X(3).
               88  PR-CAT-NA           VALUE 'NA '.
               88  PR-CAT-D1           VALUE 'D1 '.
               88  PR-CAT-D2           VALUE 'D2 '.
               88  PR-CAT-D3           VALUE 'D3 '.
           05  PR-TOTAL-OUTSTANDING    PIC 9(9)V99.
           05  PR-COLLATERAL-VALUE     PIC 9(9)V99.
           05  PR-SECURED-PORTION      PIC 9(9)V99.
           05  PR-UNSECURED-PORTION    PIC 9(9)V99.
           05  PR-SECURED-RATE         PIC 9(2)V99.
           05  PR-UNSECURED-RATE       PIC 9(2)V99.
           05  PR-SECURED-PROV         PIC 9(9)V99.
           05  PR-UNSECURED-PROV       PIC 9(9)V99.
           05  PR-TOTAL-PROVISION      PIC 9(9)V99.
           05  PR-POLICY-VERSION       PIC X(8).
