      ******************************************************************
      * CPYPARM.CPY - PARAMETER MASTER RECORD (MEMBER 5)               *
      ******************************************************************
       01  PARAM-MASTER-RECORD.
           05  PM-BUSINESS-DATE        PIC X(8).
           05  PM-PREV-BUSINESS-DATE   PIC X(8).
           05  PM-NEXT-BUSINESS-DATE   PIC X(8).
           05  PM-MONTH-END-FLAG       PIC X(1).
           05  PM-RUN-TYPE             PIC X(10).
               88  PM-RUN-DAILY        VALUE 'DAILY     '.
               88  PM-RUN-MONTHLY      VALUE 'MONTHLY   '.
           05  PM-RERUN-PERMITTED-FLAG PIC X(1).
           05  PM-BASE-ROI             PIC 9(2)V99.
           05  PM-PROV-RATE-STD        PIC 9(2)V99.
           05  PM-PROV-RATE-SUB-SEC    PIC 9(2)V99.
           05  PM-PROV-RATE-SUB-UNSEC  PIC 9(2)V99.
           05  PM-PROV-RATE-D1         PIC 9(2)V99.
           05  PM-PROV-RATE-D2         PIC 9(2)V99.
           05  PM-PROV-RATE-D3         PIC 9(2)V99.
           05  PM-EWS-THRESHOLD-AMBER  PIC 9(3).
           05  PM-EWS-THRESHOLD-RED    PIC 9(3).
           05  PM-SYSTEM-STATUS        PIC X(10).
