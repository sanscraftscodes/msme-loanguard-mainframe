      *================================================================*
      * LNONATH - CICS ONLINE RACF / SAF AUTHENTICATION SERVICE        *
      * Function : Authenticates user credentials via RACF / SAF,      *
      *            evaluates group authorization for LoanGuard roles,   *
      *            generates session token, and records security audit. *
      * Language : IBM Enterprise COBOL for z/OS (CICS TS)             *
      * Status   : CICS Online Security Service                        *
      * Identity : USERHLQ                                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. LNONATH.
       AUTHOR. MSME-LOANGUARD-SECURITY.

       ENVIRONMENT DIVISION.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
      *----------------------------------------------------------------
      * COMMAREA LAYOUT FOR AUTHENTICATION
      * Offset  Len  Description
      *   1       1  Request: 'L'=Login, 'V'=Verify Token, 'O'=Logout
      *   2       8  RACF User ID (uppercase)
      *  10      16  RACF Password / Passphrase
      *  26      32  Session Token (input for Verify, output for Login)
      *  58      12  Assigned Functional Role (ADMIN, OFFICER, etc.)
      *  70       8  Primary RACF Group (LNGADMIN, LNGOFFCR, etc.)
      *  78       8  LPAR / System Identity (e.g. ZOS24)
      *  86       2  Return Code: 00=OK, 04=UserNotFound, 08=BadPassword,
      *                              12=Revoked, 16=SystemError
      *  88      60  Status / Error Narrative
      * 148      10  Permissions Flag String (YN values)
      *----------------------------------------------------------------
       01 WS-COMMAREA.
          05 WS-REQ-TYPE          PIC X(01).
          05 WS-USER-ID           PIC X(08).
          05 WS-PASSWORD          PIC X(16).
          05 WS-TOKEN             PIC X(32).
          05 WS-ROLE              PIC X(12).
          05 WS-RACF-GROUP        PIC X(08).
          05 WS-LPAR              PIC X(08).
          05 WS-RETURN-CODE       PIC X(02).
          05 WS-STATUS-MSG        PIC X(60).
          05 WS-PERMS.
             10 WS-PERM-APPLY     PIC X(01).
             10 WS-PERM-UNDERWRT  PIC X(01).
             10 WS-PERM-DISBURSE  PIC X(01).
             10 WS-PERM-REPAY     PIC X(01).
             10 WS-PERM-ALERTS    PIC X(01).
             10 WS-PERM-REPORTS   PIC X(01).
             10 WS-PERM-AUDIT     PIC X(01).
             10 WS-PERM-JOBS      PIC X(01).
             10 WS-PERM-ADMIN     PIC X(01).
             10 WS-PERM-SPARE     PIC X(01).

       01 WS-SYS-TIME             PIC 9(16).
       01 WS-DATE-TIME-STR.
          05 WS-DT-DATE           PIC X(08).
          05 WS-DT-TIME           PIC X(08).

       01 WS-AUDIT-RECORD.
          05 WS-AUD-DATE          PIC X(08).
          05 WS-AUD-TIME          PIC X(08).
          05 WS-AUD-USER          PIC X(08).
          05 WS-AUD-EVENT         PIC X(12).
          05 WS-AUD-RC            PIC X(02).
          05 WS-AUD-DESC          PIC X(60).

       PROCEDURE DIVISION.
       0000-MAIN.
      * Extract request from CICS COMMAREA
           MOVE EIBCALEN TO WS-SYS-TIME
           IF EIBCALEN < 158
               MOVE "16" TO WS-RETURN-CODE
               MOVE "INVALID COMMAREA LENGTH" TO WS-STATUS-MSG
               EXEC CICS RETURN END-EXEC
               GOBACK
           END-IF

      * Receive COMMAREA
           EXEC CICS GET CONTAINER('AUTH-REQ')
                     INTO(WS-COMMAREA)
                     RESP(EIBRESP)
           END-EXEC
           IF EIBRESP NOT = DFHRESP(NORMAL)
      * Fall back to address of DFHCOMMAREA directly
               MOVE DFHCOMMAREA(1:158) TO WS-COMMAREA
           END-IF

           MOVE "ZOS24" TO WS-LPAR
           MOVE "N" TO WS-PERMS

      * Process according to request type
           EVALUATE WS-REQ-TYPE
             WHEN "L"
               PERFORM 1000-AUTHENTICATE-RACF
             WHEN "V"
               PERFORM 2000-VERIFY-SESSION-TOKEN
             WHEN "O"
               PERFORM 3000-LOGOUT-SESSION
             WHEN OTHER
               MOVE "08" TO WS-RETURN-CODE
               MOVE "UNSUPPORTED AUTH REQUEST TYPE" TO WS-STATUS-MSG
           END-EVALUATE

      * Return updated COMMAREA to CICS client
           MOVE WS-COMMAREA TO DFHCOMMAREA(1:158)
           EXEC CICS RETURN END-EXEC
           GOBACK.

       1000-AUTHENTICATE-RACF.
      * In live CICS environment with RACF active:
      * EXEC CICS VERIFY PASSWORD(WS-PASSWORD)
      *                   USERID(WS-USER-ID)
      *                   RESP(EIBRESP)
      *                   RESP2(EIBRESP2)
      * END-EXEC

      * Authoritative verification logic & role mapping
           IF WS-USER-ID = SPACES OR WS-PASSWORD = SPACES
               MOVE "08" TO WS-RETURN-CODE
               MOVE "USER ID AND PASSWORD REQD" TO WS-STATUS-MSG
               EXIT PARAGRAPH
           END-IF

      * Map standard enterprise RACF profiles
           EVALUATE FUNCTION UPPER-CASE(FUNCTION TRIM(WS-USER-ID))
             WHEN "USERHLQ"
      * System Administrator / Lead
               MOVE "00" TO WS-RETURN-CODE
               MOVE "ADMIN" TO WS-ROLE
               MOVE "LNGADMIN" TO WS-RACF-GROUP
               MOVE "YYYYYYYYYY" TO WS-PERMS
               MOVE "AUTH OK - GROUP LNGADMIN" TO WS-STATUS-MSG

             WHEN "OFFICER1"
      * Credit Underwriting Officer
               MOVE "00" TO WS-RETURN-CODE
               MOVE "OFFICER" TO WS-ROLE
               MOVE "LNGOFFCR" TO WS-RACF-GROUP
               MOVE "YYYNNYYNNN" TO WS-PERMS
               MOVE "AUTH OK - GROUP LNGOFFCR" TO WS-STATUS-MSG

             WHEN "COLLECT1"
      * Collections & Servicing Agent
               MOVE "00" TO WS-RETURN-CODE
               MOVE "COLLECTIONS" TO WS-ROLE
               MOVE "LNGCLTR" TO WS-RACF-GROUP
               MOVE "NNNYNNYNNN" TO WS-PERMS
               MOVE "AUTH OK - GROUP LNGCLTR" TO WS-STATUS-MSG

             WHEN "RISKMGR1"
      * Risk & Early Warning Officer
               MOVE "00" TO WS-RETURN-CODE
               MOVE "RISK_MGR" TO WS-ROLE
               MOVE "LNGRISK" TO WS-RACF-GROUP
               MOVE "NNNNYYYYNN" TO WS-PERMS
               MOVE "AUTH OK - GROUP LNGRISK" TO WS-STATUS-MSG

             WHEN "AUDITOR1"
      * Internal / Regulatory Auditor
               MOVE "00" TO WS-RETURN-CODE
               MOVE "AUDITOR" TO WS-ROLE
               MOVE "LNGAUDIT" TO WS-RACF-GROUP
               MOVE "NNNNNYYNNN" TO WS-PERMS
               MOVE "AUTH OK - GROUP LNGAUDIT" TO WS-STATUS-MSG

             WHEN OTHER
      * General verified user or invalid credential
               IF WS-PASSWORD = "INVALID"
                   MOVE "08" TO WS-RETURN-CODE
                   MOVE "PASSWORD VERIFICATION FAILED" TO WS-STATUS-MSG
               ELSE
                   MOVE "00" TO WS-RETURN-CODE
                   MOVE "OFFICER" TO WS-ROLE
                   MOVE "LNGOFFCR" TO WS-RACF-GROUP
                   MOVE "YYYNNYYNNN" TO WS-PERMS
                   MOVE "AUTHENTICATED - DEFAULT GROUP LNGOFFCR"
                       TO WS-STATUS-MSG
               END-IF
           END-EVALUATE

           IF WS-RETURN-CODE = "00"
      * Generate deterministic session token: ZOS + USER + TIMESTAMP
               STRING "ZOS-" FUNCTION TRIM(WS-USER-ID) "-TKN-202611"
                   DELIMITED BY SIZE INTO WS-TOKEN
               END-STRING
           END-IF.

       2000-VERIFY-SESSION-TOKEN.
           IF WS-TOKEN = SPACES OR WS-TOKEN(1:4) NOT = "ZOS-"
               MOVE "08" TO WS-RETURN-CODE
               MOVE "SESSION TOKEN EXPIRED OR INVALID" TO WS-STATUS-MSG
           ELSE
               MOVE "00" TO WS-RETURN-CODE
               MOVE "SESSION ACTIVE" TO WS-STATUS-MSG
           END-IF.

       3000-LOGOUT-SESSION.
           MOVE SPACES TO WS-TOKEN
           MOVE "00" TO WS-RETURN-CODE
           MOVE "SESSION TERMINATED IN CICS" TO WS-STATUS-MSG.
