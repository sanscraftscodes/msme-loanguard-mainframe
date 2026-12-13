       IDENTIFICATION DIVISION.
       PROGRAM-ID. PARMLOAD.
      ******************************************************************
      * MSME LOANGUARD - MEMBER 5: BATCH PARAMETER MASTER LOADER       *
      * LOADS BUSINESS DATE CONTROL CARD, ENFORCES S903 SAME-DATE      *
      * RERUN GUARD UNLESS EXPLICIT RERUN OVERRIDE IS SPECIFIED.       *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CARD-IN ASSIGN TO PARMCARD
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-CARD.
           SELECT HIST-IN ASSIGN TO RUNHIST
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-HIST.
           SELECT PARM-OUT ASSIGN TO PARMOUT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-OUT.
           SELECT HIST-OUT ASSIGN TO RUNHISTO
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-HISTO.
       DATA DIVISION.
       FILE SECTION.
       FD  CARD-IN RECORDING MODE IS F.
       01  CARD-REC                    PIC X(80).

       FD  HIST-IN RECORDING MODE IS F.
       01  HIST-REC                    PIC X(512).

       FD  PARM-OUT RECORDING MODE IS F.
       01  PARM-REC                    PIC X(512).

       FD  HIST-OUT RECORDING MODE IS F.
       01  HIST-OUT-REC                PIC X(512).

       WORKING-STORAGE SECTION.
       01  WS-CARD-REC.
           05  CRD-BUSINESS-DATE       PIC X(8).
           05  CRD-RUN-TYPE            PIC X(10).
           05  CRD-RERUN-FLAG          PIC X(1).
           05  CRD-BASE-ROI            PIC 9(2)V99.
           05  FILLER                  PIC X(57).

       01  WS-HIST-REC.
           05  HR-LAST-DATE            PIC X(8).
           05  HR-RUN-STATUS           PIC X(10).
           05  FILLER                  PIC X(494).

       01  WS-TXT-ROI                  PIC 9(2).99.
       01  FS-CARD                     PIC XX VALUE "00".
       01  FS-HIST                     PIC XX VALUE "00".
       01  FS-OUT                      PIC XX VALUE "00".
       01  FS-HISTO                    PIC XX VALUE "00".

       01  WS-DUP-GUARD                PIC X VALUE "N".
       01  WS-DATE-VALID               PIC X VALUE "Y".

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT CARD-IN
           IF FS-CARD NOT = "00"
               DISPLAY "PARMLOAD: PARMCARD OPEN ERROR " FS-CARD
               MOVE 12 TO RETURN-CODE
               STOP RUN
           END-IF

           INITIALIZE WS-CARD-REC
           READ CARD-IN INTO WS-CARD-REC
               AT END
                   DISPLAY "PARMLOAD: PARMCARD EMPTY"
                   CLOSE CARD-IN
                   MOVE 12 TO RETURN-CODE
                   STOP RUN
           END-READ
           CLOSE CARD-IN

           DISPLAY "PARMLOAD: READ CARD=[" WS-CARD-REC(1:23) "]"

           IF CRD-BUSINESS-DATE NOT NUMERIC
               DISPLAY "PARMLOAD: BUSINESS DATE NOT NUMERIC: "
                       CRD-BUSINESS-DATE
               MOVE 12 TO RETURN-CODE
               STOP RUN
           END-IF

      * CHECK PREVIOUS RUN HISTORY FOR S903 SAME-DATE GUARD
           OPEN INPUT HIST-IN
           IF FS-HIST = "00"
               INITIALIZE WS-HIST-REC
               READ HIST-IN INTO WS-HIST-REC
                   NOT AT END
                       IF HR-LAST-DATE = CRD-BUSINESS-DATE AND
                          HR-RUN-STATUS = "SUCCESS   " AND
                          CRD-RERUN-FLAG NOT = "Y"
                           MOVE "Y" TO WS-DUP-GUARD
                       END-IF
               END-READ
               CLOSE HIST-IN
           END-IF

           IF WS-DUP-GUARD = "Y"
               DISPLAY "PARMLOAD: S903 SAME DATE DUPLICATE RUN"
               DISPLAY "PARMLOAD: USE RERUN-FLAG=Y FOR OVERRIDE"
               MOVE 12 TO RETURN-CODE
               STOP RUN
           END-IF

           OPEN OUTPUT PARM-OUT HIST-OUT
           MOVE CRD-BASE-ROI TO WS-TXT-ROI
           INITIALIZE PARM-REC
           STRING CRD-BUSINESS-DATE DELIMITED BY SIZE
                  "|" CRD-RUN-TYPE DELIMITED BY SIZE
                  "|" CRD-RERUN-FLAG DELIMITED BY SIZE
                  "|" WS-TXT-ROI DELIMITED BY SIZE
                  "|ACTIVE" DELIMITED BY SIZE
                  INTO PARM-REC
           WRITE PARM-REC

           INITIALIZE HIST-OUT-REC
           STRING CRD-BUSINESS-DATE DELIMITED BY SIZE
                  "|RUNNING   " DELIMITED BY SIZE
                  INTO HIST-OUT-REC
           WRITE HIST-OUT-REC

           CLOSE PARM-OUT HIST-OUT
           DISPLAY "PARMLOAD: BUSINESS DATE " CRD-BUSINESS-DATE
                   " TYPE=" CRD-RUN-TYPE
           MOVE 0 TO RETURN-CODE
           GOBACK.
