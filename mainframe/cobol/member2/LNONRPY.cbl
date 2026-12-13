      *================================================================*
      * LNONRPY - CICS REPAYMENT POSTING SERVICE STUB                 *
      * Member   : 2 (Online Extension)                               *
      * Function : Accept repayment amount + loan ID, verify server-  *
      *            calculated waterfall (COBOL-only), post to TXN     *
      *            dataset with CICS SYNCPOINT before returning.       *
      * Status   : NOT_ACTIVE_PENDING_CICS_APPROVAL                   *
      * CRITICAL : Financial write path. SYNCPOINT is mandatory.       *
      *            Do NOT return before SYNCPOINT completes.           *
      *            Timeout handling: query transaction, never retry.   *
      * Identity : USERHLQ  DO NOT USE USERHLQ                           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. LNONRPY.
       AUTHOR. MSME-LOANGUARD-M2-ONLINE.

       ENVIRONMENT DIVISION.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
      *----------------------------------------------------------------
      * COMMAREA layout
      * Offset  Len  Field
      *   1       1  'R' = Repayment post request
      *   2      12  Loan ID
      *  14      15  Payment amount (PIC 9(13)V99 as DISPLAY)
      *  29      08  Payment date  YYYYMMDD
      *  37      10  Payer reference (cheque / NEFT / UPI)
      *  47     200  Response (server-stamped TXN record on RC=00)
      * 247       2  Return code: 00/04/08/12
      * 249       1  Response type: 'T'=TXN 'E'=Error
      * 250      80  Error message
      *----------------------------------------------------------------
       01 WS-COMMAREA.
          05 WS-REQ-TYPE          PIC X(01).
          05 WS-LOAN-ID           PIC X(12).
          05 WS-PAY-AMOUNT        PIC X(15).
          05 WS-PAY-DATE          PIC X(08).
          05 WS-PAY-REF           PIC X(10).
          05 WS-RESPONSE-DATA     PIC X(200).
          05 WS-RETURN-CODE       PIC X(02).
          05 WS-RESPONSE-TYPE     PIC X(01).
          05 WS-ERROR-MSG         PIC X(80).

       01 WS-STATUS               PIC X(08) VALUE SPACES.

      *----------------------------------------------------------------
      * STUB MARKER
      * Full implementation requires:
      *   1. RACF/SAF VERIFY - caller must hold LNGUARD.REPAY resource
      *   2. COBOL waterfall logic: PENAL → INT → PRIN (server-side)
      *      The browser MUST NOT send individual component amounts.
      *      The browser sends total payment amount only.
      *   3. VSAM KSDS write to LOAN.TXN cluster
      *   4. VSAM path update on LOAN.ACCOUNT for outstanding balance
      *   5. EXEC CICS SYNCPOINT immediately before RETURN
      *   6. After timeout: client queries TXN status by reference,
      *      does NOT resubmit the payment
      *   7. Signed approval from mainframe operations before deploy
      *----------------------------------------------------------------

       PROCEDURE DIVISION.
       MAIN-PARA.
      *
      * STUB BODY - NOT ACTIVE - DO NOT DEPLOY
      *
           MOVE '08'               TO WS-RETURN-CODE
           MOVE 'CICS RUNTIME NOT PROVISIONED - SEE DEC-ARC-01'
                                   TO WS-ERROR-MSG

      * When authorized, structure will be:
      *   PERFORM VERIFY-CALLER
      *   PERFORM CALCULATE-WATERFALL
      *   PERFORM WRITE-TXN-RECORD
      *   EXEC CICS SYNCPOINT RESP(EIBRESP) END-EXEC
      *   IF EIBRESP NOT = DFHRESP(NORMAL)
      *     EXEC CICS SYNCPOINT ROLLBACK END-EXEC
      *     MOVE '12' TO WS-RETURN-CODE
      *   END-IF

           EXEC CICS RETURN END-EXEC
           STOP RUN.
