      *================================================================*
      * LNONAPP - CICS APPLICATION SUBMISSION/QUERY STUB              *
      * Member   : 1 (Online Extension)                               *
      * Function : Accept a new loan application or query existing    *
      *            application status via COMMAREA.                   *
      *            All validation rules (LNAPPVAL) and UW score        *
      *            (UWSCORE) must be executed on the mainframe.        *
      * Status   : NOT_ACTIVE_PENDING_CICS_APPROVAL                   *
      * Identity : USERHLQ  DO NOT USE USERHLQ                           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. LNONAPP.
       AUTHOR. MSME-LOANGUARD-M1-ONLINE.

       ENVIRONMENT DIVISION.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
      *----------------------------------------------------------------
      * COMMAREA layout
      * Offset  Len  Field
      *   1       1  'A'=Submit 'Q'=Query
      *   2      10  App ID (space-filled for new submission)
      *  12      15  GSTIN
      *  27      15  Loan amount requested (PIC 9(13)V99 DISPLAY)
      *  42       3  Tenure months
      *  45      15  Collateral value
      *  60      01  Secured flag Y/N
      *  61     200  Response (app record or status text)
      * 261       2  Return code: 00=OK 04=Fail 08=Auth 12=Error
      * 263       1  Response type: 'A'=App 'D'=Decision 'E'=Error
      * 264      80  Error/validation message
      *----------------------------------------------------------------
       01 WS-COMMAREA.
          05 WS-REQ-TYPE          PIC X(01).
          05 WS-APP-ID            PIC X(10).
          05 WS-GSTIN             PIC X(15).
          05 WS-LOAN-AMT          PIC X(15).
          05 WS-TENURE            PIC X(03).
          05 WS-COLLAT-VAL        PIC X(15).
          05 WS-SECURED           PIC X(01).
          05 WS-RESPONSE-DATA     PIC X(200).
          05 WS-RETURN-CODE       PIC X(02).
          05 WS-RESPONSE-TYPE     PIC X(01).
          05 WS-ERROR-MSG         PIC X(80).

      *----------------------------------------------------------------
      * STUB MARKER
      * Full implementation requires:
      *   1. RACF group check: submitter must hold LNGUARD.APPLY
      *   2. CALL 'LNAPPVAL' USING validated input fields
      *   3. CALL 'UWSCORE'  USING validated input fields
      *   4. Write application record to LOAN.APP VSAM KSDS
      *   5. SYNCPOINT before RETURN on write path
      *   6. Query path is read-only (no SYNCPOINT needed)
      *----------------------------------------------------------------

       PROCEDURE DIVISION.
       MAIN-PARA.
      *
      * STUB BODY - NOT ACTIVE - DO NOT DEPLOY
      *
           MOVE '08'               TO WS-RETURN-CODE
           MOVE 'CICS RUNTIME NOT PROVISIONED - SEE DEC-ARC-01'
                                   TO WS-ERROR-MSG
           EXEC CICS RETURN END-EXEC
           STOP RUN.
