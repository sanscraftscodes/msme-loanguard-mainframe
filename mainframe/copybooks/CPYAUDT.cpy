      ******************************************************************
      * CPYAUDT.CPY - CONSOLIDATED AUDIT EVENT RECORD (MEMBER 5)       *
      ******************************************************************
       01  AUDIT-EVENT-RECORD.
           05  AE-EVENT-TIMESTAMP      PIC X(19).
           05  AE-REQUEST-ID           PIC X(36).
           05  AE-USER-ID              PIC X(8).
           05  AE-MEMBER-ID            PIC X(2).
           05  AE-PROGRAM-ID           PIC X(8).
           05  AE-OPERATION            PIC X(16).
           05  AE-BUSINESS-KEY         PIC X(20).
           05  AE-BEFORE-STATUS        PIC X(10).
           05  AE-AFTER-STATUS         PIC X(10).
           05  AE-RETURN-CODE          PIC 9(4).
           05  AE-DESCRIPTION          PIC X(60).
