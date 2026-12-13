      *================================================================*
      * LNONALR - CICS ALERT WORKBENCH SERVICE STUB                   *
      * Member   : 4 (Online Extension)                               *
      * Function : Accept alert assign/transition requests.           *
      *            All transition policy validation (ALRTMGR) runs    *
      *            on the mainframe. Browser may NOT approve alerts.  *
      * Status   : NOT_ACTIVE_PENDING_CICS_APPROVAL                   *
      *            Blocked also by DEC-M4-05 (SLA/idempotency rules)  *
      * Identity : USERHLQ  DO NOT USE USERHLQ                           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. LNONALR.
       AUTHOR. MSME-LOANGUARD-M4-ONLINE.

       ENVIRONMENT DIVISION.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
      *----------------------------------------------------------------
      * COMMAREA layout
      * Offset  Len  Field
      *   1       1  'T'=Transition 'Q'=Query
      *   2      12  Alert ID
      *  14      02  From-state
      *  16      02  To-state
      *  18      08  Assigned-to user ID
      *  26      80  Remark / narrative
      * 106     200  Response (updated alert record on RC=00)
      * 306       2  Return code: 00/04/06/08/12
      * 308       1  Response type: 'A'=Alert 'E'=Error
      * 309      80  Error message
      *----------------------------------------------------------------
       01 WS-COMMAREA.
          05 WS-REQ-TYPE          PIC X(01).
          05 WS-ALERT-ID          PIC X(12).
          05 WS-FROM-STATE        PIC X(02).
          05 WS-TO-STATE          PIC X(02).
          05 WS-ASSIGNED-TO       PIC X(08).
          05 WS-REMARK            PIC X(80).
          05 WS-RESPONSE-DATA     PIC X(200).
          05 WS-RETURN-CODE       PIC X(02).
          05 WS-RESPONSE-TYPE     PIC X(01).
          05 WS-ERROR-MSG         PIC X(80).

      *----------------------------------------------------------------
      * STUB MARKER
      * Full implementation requires:
      *   1. RACF group check: LNGUARD.ALERTMGR
      *   2. CALL 'ALRTMGR' with transition request
      *   3. ALRTMGR validates against policy table
      *   4. VSAM write for persistent state/history (DEC-M4-05)
      *   5. SYNCPOINT before RETURN
      *   6. Idempotency key check: same alert+transition within 60s
      *      must return prior result, not double-post
      *----------------------------------------------------------------

       PROCEDURE DIVISION.
       MAIN-PARA.
      *
      * STUB BODY - NOT ACTIVE - DO NOT DEPLOY
      *
           MOVE '08'               TO WS-RETURN-CODE
           MOVE 'CICS RUNTIME NOT PROVISIONED - SEE DEC-ARC-02'
                                   TO WS-ERROR-MSG
           EXEC CICS RETURN END-EXEC
           STOP RUN.
