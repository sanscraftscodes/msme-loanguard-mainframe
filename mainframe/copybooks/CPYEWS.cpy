      ******************************************************************
      * CPYEWS.CPY - EARLY WARNING SCORE RECORD (MEMBER 4)             *
      * 7 SIGNALS: TURNOVER, FILING, RECON, ITC, CONC, EMI, CIRCULAR  *
      ******************************************************************
       01  EWS-SCORE-RECORD.
           05  EW-BORROWER-ID          PIC X(10).
           05  EW-AS-OF-DATE           PIC X(8).
           05  EW-SIG1-TURNOVER-SCORE  PIC 9(2)V99.
           05  EW-SIG2-FILING-SCORE    PIC 9(2)V99.
           05  EW-SIG3-RECON-SCORE     PIC 9(2)V99.
           05  EW-SIG4-ITC-SCORE       PIC 9(2)V99.
           05  EW-SIG5-CONC-SCORE      PIC 9(2)V99.
           05  EW-SIG6-EMI-SCORE       PIC 9(2)V99.
           05  EW-SIG7-CIRCULAR-SCORE  PIC 9(2)V99.
           05  EW-TOTAL-SCORE          PIC 9(3)V99.
           05  EW-BAND                 PIC X(5).
               88  EW-BAND-GREEN       VALUE 'GREEN'.
               88  EW-BAND-AMBER       VALUE 'AMBER'.
               88  EW-BAND-RED         VALUE 'RED  '.
           05  EW-TRIGGER-REASON       PIC X(30).
           05  EW-POLICY-VERSION       PIC X(8).
