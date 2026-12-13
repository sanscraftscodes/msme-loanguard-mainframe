      ******************************************************************
      * CPYALRT.CPY - ALERT MASTER & TRANSITION HISTORY (MEMBER 4)     *
      ******************************************************************
       01  ALERT-MASTER-RECORD.
           05  AM-ALERT-ID             PIC X(12).
           05  AM-LOAN-ID              PIC X(10).
           05  AM-BORROWER-ID          PIC X(10).
           05  AM-ALERT-TYPE           PIC X(10).
           05  AM-SEVERITY             PIC X(8).
               88  AM-SEV-CRITICAL     VALUE 'CRITICAL'.
               88  AM-SEV-HIGH         VALUE 'HIGH    '.
               88  AM-SEV-MEDIUM       VALUE 'MEDIUM  '.
               88  AM-SEV-LOW          VALUE 'LOW     '.
           05  AM-CURRENT-STATUS       PIC X(12).
               88  AM-STAT-OPEN        VALUE 'OPEN        '.
               88  AM-STAT-ASSIGNED    VALUE 'ASSIGNED    '.
               88  AM-STAT-UNDER-REV   VALUE 'UNDER_REVIEW'.
               88  AM-STAT-ACTION-TKN  VALUE 'ACTION_TAKEN'.
               88  AM-STAT-ESCALATED   VALUE 'ESCALATED   '.
               88  AM-STAT-RESOLVED    VALUE 'RESOLVED    '.
               88  AM-STAT-CLOSED      VALUE 'CLOSED      '.
           05  AM-ASSIGNED-TO          PIC X(8).
           05  AM-CREATED-DATE         PIC X(8).
           05  AM-SLA-DUE-DATE         PIC X(8).
           05  AM-LAST-UPDATED-DATE    PIC X(8).
           05  AM-RESOLUTION-NOTE      PIC X(60).
