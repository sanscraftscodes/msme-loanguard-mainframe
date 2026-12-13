      *================================================================*
      * LNONINQ - CICS LOAN INQUIRY SERVICE STUB                     *
      * Member   : 2 (Online Extension)                               *
      * Function : Accept a loan-ID via COMMAREA, read LOAN.ACCOUNT   *
      *            VSAM KSDS, return 26-field pipe-delimited record    *
      *            plus repayment schedule rows via REXX bridge.       *
      * Status   : NOT_ACTIVE_PENDING_CICS_APPROVAL                   *
      *            See docs/ONLINE_CAPABILITY_ASSESSMENT.md            *
      *            and docs/DECISIONS_REQUIRED.md DEC-ARC-01          *
      * Compile  : Only after CICS TS region is provisioned and        *
      *            URIMAP/TCPIPSERVICE definitions are confirmed.       *
      * Identity : USERHLQ  DO NOT USE USERHLQ                           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. LNONINQ.
       AUTHOR. MSME-LOANGUARD-M2-ONLINE.

       ENVIRONMENT DIVISION.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
      *----------------------------------------------------------------
      * COMMAREA layout (must match client JSON → CICS bridge mapping)
      * Offset  Len  Field
      *   1       1  Request type: 'I'=Inquiry 'S'=Schedule
      *   2      12  Loan ID (left-justified, space-padded)
      *  14       4  Borrower ID (optional, used for auth check)
      *  18     200  Response area (pipe-delimited record on return)
      * 218       2  Return code: '00'=OK '04'=NotFound '08'=AuthFail
      * 220       1  Response type: 'L'=Loan 'S'=Schedule 'E'=Error
      * 221      80  Error message (space-filled if RC=00)
      *----------------------------------------------------------------
       01 WS-COMMAREA.
          05 WS-REQ-TYPE          PIC X(01).
          05 WS-LOAN-ID           PIC X(12).
          05 WS-BORROWER-ID       PIC X(04).
          05 WS-RESPONSE-DATA     PIC X(200).
          05 WS-RETURN-CODE       PIC X(02).
          05 WS-RESPONSE-TYPE     PIC X(01).
          05 WS-ERROR-MSG         PIC X(80).

       01 WS-STATUS               PIC X(08) VALUE SPACES.
       01 WS-RIDFLD               PIC X(12) VALUE SPACES.
       01 WS-MSG                  PIC X(80) VALUE SPACES.

      *----------------------------------------------------------------
      * STUB MARKER - this section is intentionally incomplete.
      * Full implementation requires:
      *   1. CICS EIBRESP/EIBRESP2 evaluation for VSAM READ
      *   2. LOAN.ACCOUNT VSAM KSDS defined in CICS FCT
      *   3. RACF/SAF VERIFY for the calling user's group
      *   4. JSON↔COMMAREA bridge (CICS Web Services or z/OS Connect)
      *   5. SYNCPOINT on write path (this stub is read-only inquiry)
      *   6. Signed approval from mainframe operations before deploy
      *----------------------------------------------------------------

       PROCEDURE DIVISION.
       MAIN-PARA.
      *
      * STUB BODY - NOT ACTIVE - DO NOT DEPLOY
      *
           MOVE 'STUB-PENDING-CICS' TO WS-STATUS
           MOVE '08'               TO WS-RETURN-CODE
           MOVE 'CICS RUNTIME NOT PROVISIONED - SEE DEC-ARC-01'
                                   TO WS-ERROR-MSG

      * When CICS is provisioned and authorized, replace stub body:
      *   EXEC CICS READ FILE('LOANACCT')
      *             INTO(WS-RESPONSE-DATA)
      *             RIDFLD(WS-LOAN-ID)
      *             RESP(EIBRESP)
      *   END-EXEC
      *
      * Then evaluate EIBRESP:
      *   DFHRESP(NORMAL)  -> WS-RETURN-CODE = '00'
      *   DFHRESP(NOTFND)  -> WS-RETURN-CODE = '04'
      *   Other            -> WS-RETURN-CODE = '12' (unexpected)

           EXEC CICS RETURN END-EXEC
           STOP RUN.
