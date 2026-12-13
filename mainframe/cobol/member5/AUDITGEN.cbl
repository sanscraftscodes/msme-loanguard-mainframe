       IDENTIFICATION DIVISION.
       PROGRAM-ID. AUDITGEN.
      ******************************************************************
      * MSME LOANGUARD - MEMBER 5: CONSOLIDATED AUDIT TRAIL GENERATOR  *
      * MERGES AUDIT EVENT STREAMS FROM MEMBERS 1 THROUGH 4 AND ONLINE *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT M1-AUDIT ASSIGN TO M1AUD
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-M1.
           SELECT M2-AUDIT ASSIGN TO M2AUD
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-M2.
           SELECT M3-AUDIT ASSIGN TO M3AUD
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-M3.
           SELECT M4-AUDIT ASSIGN TO M4AUD
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-M4.
           SELECT CONSOL-OUT ASSIGN TO AUDITALL
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS FS-OUT.
       DATA DIVISION.
       FILE SECTION.
       FD  M1-AUDIT RECORDING MODE IS F.
       01  M1-REC                      PIC X(512).
       FD  M2-AUDIT RECORDING MODE IS F.
       01  M2-REC                      PIC X(512).
       FD  M3-AUDIT RECORDING MODE IS F.
       01  M3-REC                      PIC X(512).
       FD  M4-AUDIT RECORDING MODE IS F.
       01  M4-REC                      PIC X(512).
       FD  CONSOL-OUT RECORDING MODE IS F.
       01  CONSOL-REC                  PIC X(512).

       WORKING-STORAGE SECTION.
       01  FS-M1                       PIC XX VALUE "00".
       01  FS-M2                       PIC XX VALUE "00".
       01  FS-M3                       PIC XX VALUE "00".
       01  FS-M4                       PIC XX VALUE "00".
       01  FS-OUT                      PIC XX VALUE "00".

       01  WS-EOF                      PIC X VALUE "N".
       01  WS-TOTAL-EVENTS             PIC 9(7) VALUE 0.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN OUTPUT CONSOL-OUT

      * PROCESS M1 AUDIT
           OPEN INPUT M1-AUDIT
           IF FS-M1 = "00"
               MOVE "N" TO WS-EOF
               PERFORM UNTIL WS-EOF = "Y"
                   READ M1-AUDIT
                       AT END MOVE "Y" TO WS-EOF
                       NOT AT END
                           MOVE M1-REC TO CONSOL-REC
                           WRITE CONSOL-REC
                           ADD 1 TO WS-TOTAL-EVENTS
                   END-READ
               END-PERFORM
               CLOSE M1-AUDIT
           END-IF

      * PROCESS M2 AUDIT
           OPEN INPUT M2-AUDIT
           IF FS-M2 = "00"
               MOVE "N" TO WS-EOF
               PERFORM UNTIL WS-EOF = "Y"
                   READ M2-AUDIT
                       AT END MOVE "Y" TO WS-EOF
                       NOT AT END
                           MOVE M2-REC TO CONSOL-REC
                           WRITE CONSOL-REC
                           ADD 1 TO WS-TOTAL-EVENTS
                   END-READ
               END-PERFORM
               CLOSE M2-AUDIT
           END-IF

      * PROCESS M3 AUDIT
           OPEN INPUT M3-AUDIT
           IF FS-M3 = "00"
               MOVE "N" TO WS-EOF
               PERFORM UNTIL WS-EOF = "Y"
                   READ M3-AUDIT
                       AT END MOVE "Y" TO WS-EOF
                       NOT AT END
                           MOVE M3-REC TO CONSOL-REC
                           WRITE CONSOL-REC
                           ADD 1 TO WS-TOTAL-EVENTS
                   END-READ
               END-PERFORM
               CLOSE M3-AUDIT
           END-IF

      * PROCESS M4 AUDIT
           OPEN INPUT M4-AUDIT
           IF FS-M4 = "00"
               MOVE "N" TO WS-EOF
               PERFORM UNTIL WS-EOF = "Y"
                   READ M4-AUDIT
                       AT END MOVE "Y" TO WS-EOF
                       NOT AT END
                           MOVE M4-REC TO CONSOL-REC
                           WRITE CONSOL-REC
                           ADD 1 TO WS-TOTAL-EVENTS
                   END-READ
               END-PERFORM
               CLOSE M4-AUDIT
           END-IF

           CLOSE CONSOL-OUT
           DISPLAY "AUDITGEN: MERGED " WS-TOTAL-EVENTS " AUDIT EVENTS."
           MOVE 0 TO RETURN-CODE
           GOBACK.
