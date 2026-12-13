      ******************************************************************
      * CPYCTRL.CPY - PIPELINE INTEGRITY CONTROL RECORD (MEMBER 5)     *
      * CONTROLS C1 THROUGH C10                                        *
      ******************************************************************
       01  CONTROL-CHECK-RECORD.
           05  CC-CONTROL-ID           PIC X(4).
               88  CC-C1-APP-COUNT     VALUE 'C1  '.
               88  CC-C2-UW-COUNT      VALUE 'C2  '.
               88  CC-C3-DISB-COUNT    VALUE 'C3  '.
               88  CC-C4-REPAY-COUNT   VALUE 'C4  '.
               88  CC-C5-BAL-EQUATION  VALUE 'C5  '.
               88  CC-C6-RECON-TOTALS  VALUE 'C6  '.
               88  CC-C7-CLASS-COVER   VALUE 'C7  '.
               88  CC-C8-PROV-COVER    VALUE 'C8  '.
               88  CC-C9-EWS-DISTRIB   VALUE 'C9  '.
               88  CC-C10-AUDIT-COMP   VALUE 'C10 '.
           05  CC-CONTROL-NAME         PIC X(32).
           05  CC-EXPECTED-VALUE       PIC X(20).
           05  CC-ACTUAL-VALUE         PIC X(20).
           05  CC-VARIANCE             PIC X(20).
           05  CC-STATUS               PIC X(6).
               88  CC-STATUS-PASS      VALUE 'PASS  '.
               88  CC-STATUS-WARN      VALUE 'WARN  '.
               88  CC-STATUS-FAIL      VALUE 'FAIL  '.
           05  CC-MESSAGE              PIC X(60).
