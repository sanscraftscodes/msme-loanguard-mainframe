        IDENTIFICATION DIVISION.
        PROGRAM-ID. RACFCHK.
      *================================================================*
      * MSME LOANGUARD - SECURITY: RACF BATCH AUTHENTICATION CHECKER  *
      * VALIDATES USER IDENTITY AND RESOURCE AUTHORIZATION VIA RACF   *
      *                                                                *
      * INPUT  (RACFIN) : One 80-byte record per check request        *
      *   01-08  USER-ID     (PIC X(08)) - TSO/RACF User ID           *
      *   09-09  DELIMITER   |                                         *
      *   10-25  RESOURCE    (PIC X(16)) - Resource name to check     *
      *   26-26  DELIMITER   |                                         *
      *   27-29  ACCESS      (PIC X(03)) - READ/UPD/CTL               *
      *   30-30  DELIMITER   |                                         *
      *   31-80  REMARK      (PIC X(50)) - Free text description      *
      *                                                                *
      * OUTPUT (RACFOUT): 512-byte result record per input            *
      *   USER-ID | RESOURCE | ACCESS | AUTHORIZED(Y/N) | REASON      *
      *                                                                *
      * RULES (RBI IT Security Framework / ISO 27001):                *
      *   1. User IDs must be 6-8 characters, start with letter       *
      *   2. Privileged resources (prefix LNGUARD.*) require          *
      *      explicit RACF profile membership                          *
      *   3. All auth attempts are logged to AUDITLOG                  *
      *   4. Failed auth written to RACFEXCP with reason code         *
      *================================================================*
        ENVIRONMENT DIVISION.
        CONFIGURATION SECTION.
        REPOSITORY.
            FUNCTION ALL INTRINSIC.

        INPUT-OUTPUT SECTION.
        FILE-CONTROL.
            SELECT AUTH-IN  ASSIGN TO RACFIN
              ORGANIZATION IS SEQUENTIAL
              FILE STATUS IS FS-IN.
            SELECT AUTH-OUT ASSIGN TO RACFOUT
              ORGANIZATION IS SEQUENTIAL
              FILE STATUS IS FS-OUT.
            SELECT AUTH-EXCP ASSIGN TO RACFEXCP
              ORGANIZATION IS SEQUENTIAL
              FILE STATUS IS FS-EXCP.
            SELECT AUDIT-LOG ASSIGN TO AUDITLOG
              ORGANIZATION IS SEQUENTIAL
              FILE STATUS IS FS-AUDIT.

        DATA DIVISION.
        FILE SECTION.
        FD AUTH-IN RECORDING MODE IS F.
        01 REC-AUTH-IN          PIC X(80).

        FD AUTH-OUT RECORDING MODE IS F.
        01 REC-AUTH-OUT         PIC X(512).

        FD AUTH-EXCP RECORDING MODE IS F.
        01 REC-AUTH-EXCP        PIC X(512).

        FD AUDIT-LOG RECORDING MODE IS F.
        01 REC-AUDIT-LOG        PIC X(512).

        WORKING-STORAGE SECTION.
        01 FS-IN                PIC XX VALUE "00".
        01 FS-OUT               PIC XX VALUE "00".
        01 FS-EXCP              PIC XX VALUE "00".
        01 FS-AUDIT             PIC XX VALUE "00".

        01 WS-EOF               PIC X VALUE "N".
        01 WS-COUNT             PIC 9(7) COMP VALUE 0.
        01 WS-PASS-COUNT        PIC 9(7) COMP VALUE 0.
        01 WS-FAIL-COUNT        PIC 9(7) COMP VALUE 0.

      * Parsed input fields
        01 WS-USER-ID           PIC X(08) VALUE SPACES.
        01 WS-RESOURCE          PIC X(16) VALUE SPACES.
        01 WS-ACCESS            PIC X(04) VALUE SPACES.
        01 WS-REMARK            PIC X(50) VALUE SPACES.

      * Validation results
        01 WS-AUTHORIZED        PIC X(01) VALUE "N".
        01 WS-REASON            PIC X(40) VALUE SPACES.
        01 WS-ERROR-MSG         PIC X(80) VALUE SPACES.
        01 WS-OUT-BUF           PIC X(512) VALUE SPACES.

      * Work fields
        01 WS-UID-LEN           PIC 9(02) VALUE 0.
        01 WS-FIRST-CHAR        PIC X(01) VALUE SPACES.
        01 WS-I                 PIC 9(04) COMP VALUE 0.
        01 WS-VALID-UID         PIC X VALUE "N".
        01 WS-IS-PRIV           PIC X VALUE "N".

      * Authorized RACF groups for LNGUARD resources (simulated)
      * In production, RACROUTE CHECK replaces this table
        01 WS-GROUP-COUNT       PIC 9(04) COMP VALUE 0.
        01 WS-GROUP-TABLE.
           05 WS-GROUP-ENTRY OCCURS 50 TIMES.
              10 WS-GRP-UID     PIC X(08).
              10 WS-GRP-RES     PIC X(16).
              10 WS-GRP-ACCESS  PIC X(04).

        01 WS-TIMESTAMP         PIC X(26) VALUE SPACES.
        01 WS-DATE-INT          PIC 9(08) VALUE 0.

        PROCEDURE DIVISION.
        0000-MAIN.
            PERFORM 0100-LOAD-RACF-TABLE
            OPEN INPUT AUTH-IN
            IF FS-IN NOT = "00"
                DISPLAY "RACFCHK: RACFIN OPEN FAILED " FS-IN
                MOVE 12 TO RETURN-CODE
                GOBACK
            END-IF
            OPEN OUTPUT AUTH-OUT AUTH-EXCP AUDIT-LOG
            IF FS-OUT NOT = "00" OR FS-EXCP NOT = "00"
                DISPLAY "RACFCHK: OUTPUT FILES OPEN FAILED"
                MOVE 12 TO RETURN-CODE
                GOBACK
            END-IF

            MOVE "N" TO WS-EOF
            PERFORM UNTIL WS-EOF = "Y"
              READ AUTH-IN
                AT END
                  MOVE "Y" TO WS-EOF
                NOT AT END
                  IF REC-AUTH-IN NOT = SPACES
                    PERFORM 1000-PROCESS-AUTH-REQUEST
                  END-IF
              END-READ
            END-PERFORM

            CLOSE AUTH-IN AUTH-OUT AUTH-EXCP AUDIT-LOG
            DISPLAY "RACFCHK: AUTHENTICATION BATCH COMPLETE"
            DISPLAY "RACFCHK: TOTAL REQUESTS    = " WS-COUNT
            DISPLAY "RACFCHK: AUTHORIZED (PASS) = " WS-PASS-COUNT
            DISPLAY "RACFCHK: DENIED    (FAIL)  = " WS-FAIL-COUNT
            IF WS-FAIL-COUNT > 0
                MOVE 4 TO RETURN-CODE
            ELSE
                MOVE 0 TO RETURN-CODE
            END-IF
            GOBACK.

      *----------------------------------------------------------------
      * 0100-LOAD-RACF-TABLE
      * Loads the simulated RACF authorization table.
      * In production z/OS this would use RACROUTE REQUEST=AUTH
      * or SAF (System Authorization Facility) calls.
      * Table: WHO can access WHAT at which level
      *----------------------------------------------------------------
        0100-LOAD-RACF-TABLE.
            MOVE 0 TO WS-GROUP-COUNT
      * USERHLQ (system owner) - full access to all LNGUARD resources
            ADD 1 TO WS-GROUP-COUNT
            MOVE "USERHLQ  " TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.M3.BATCH " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "CTL" TO WS-GRP-ACCESS(WS-GROUP-COUNT)

            ADD 1 TO WS-GROUP-COUNT
            MOVE "USERHLQ  " TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.M4.BATCH " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "CTL" TO WS-GRP-ACCESS(WS-GROUP-COUNT)

            ADD 1 TO WS-GROUP-COUNT
            MOVE "USERHLQ  " TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.M5.BATCH " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "CTL" TO WS-GRP-ACCESS(WS-GROUP-COUNT)

            ADD 1 TO WS-GROUP-COUNT
            MOVE "USERHLQ  " TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.ALERTMGR " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "CTL" TO WS-GRP-ACCESS(WS-GROUP-COUNT)

      * RISKOPS - Risk operations team: READ access to M3/M4 outputs
            ADD 1 TO WS-GROUP-COUNT
            MOVE "RISKOPS " TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.M3.BATCH " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "READ" TO WS-GRP-ACCESS(WS-GROUP-COUNT)

            ADD 1 TO WS-GROUP-COUNT
            MOVE "RISKOPS " TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.M4.BATCH " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "READ" TO WS-GRP-ACCESS(WS-GROUP-COUNT)

            ADD 1 TO WS-GROUP-COUNT
            MOVE "RISKOPS " TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.ALERTMGR " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "UPD" TO WS-GRP-ACCESS(WS-GROUP-COUNT)

      * AUDITOR - Internal audit team: READ only
            ADD 1 TO WS-GROUP-COUNT
            MOVE "AUDITOR " TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.M3.BATCH " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "READ" TO WS-GRP-ACCESS(WS-GROUP-COUNT)

            ADD 1 TO WS-GROUP-COUNT
            MOVE "AUDITOR " TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.M4.BATCH " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "READ" TO WS-GRP-ACCESS(WS-GROUP-COUNT)

            ADD 1 TO WS-GROUP-COUNT
            MOVE "AUDITOR " TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.M5.BATCH " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "READ" TO WS-GRP-ACCESS(WS-GROUP-COUNT)

      * BATCHJOB - Automation service account: controlled batch exec
            ADD 1 TO WS-GROUP-COUNT
            MOVE "BATCHJOB" TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.M3.BATCH " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "CTL" TO WS-GRP-ACCESS(WS-GROUP-COUNT)

            ADD 1 TO WS-GROUP-COUNT
            MOVE "BATCHJOB" TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.M4.BATCH " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "CTL" TO WS-GRP-ACCESS(WS-GROUP-COUNT)

            ADD 1 TO WS-GROUP-COUNT
            MOVE "BATCHJOB" TO WS-GRP-UID(WS-GROUP-COUNT)
            MOVE "LNGUARD.M5.BATCH " TO WS-GRP-RES(WS-GROUP-COUNT)
            MOVE "CTL" TO WS-GRP-ACCESS(WS-GROUP-COUNT).

      *----------------------------------------------------------------
      * 1000-PROCESS-AUTH-REQUEST
      * Parse the 80-byte input record and validate user+resource
      *----------------------------------------------------------------
        1000-PROCESS-AUTH-REQUEST.
            ADD 1 TO WS-COUNT
            MOVE SPACES TO WS-USER-ID WS-RESOURCE WS-ACCESS
                           WS-REMARK WS-AUTHORIZED WS-REASON
                           WS-ERROR-MSG WS-OUT-BUF

            UNSTRING REC-AUTH-IN DELIMITED BY "|"
              INTO WS-USER-ID
                   WS-RESOURCE
                   WS-ACCESS
                   WS-REMARK
            END-UNSTRING

            MOVE FUNCTION TRIM(WS-USER-ID) TO WS-USER-ID
            MOVE FUNCTION TRIM(WS-RESOURCE) TO WS-RESOURCE
            MOVE FUNCTION TRIM(WS-ACCESS) TO WS-ACCESS

      * Validate USER-ID format (6-8 chars, starts with letter)
            MOVE "Y" TO WS-VALID-UID
            COMPUTE WS-UID-LEN = LENGTH(FUNCTION TRIM(WS-USER-ID))
            IF WS-UID-LEN < 6 OR WS-UID-LEN > 8
                MOVE "N" TO WS-VALID-UID
                MOVE "USERID_LEN_INVALID_MUST_BE_6_TO_8"
                     TO WS-ERROR-MSG
            END-IF
            IF WS-VALID-UID = "Y"
                MOVE WS-USER-ID(1:1) TO WS-FIRST-CHAR
                IF WS-FIRST-CHAR NOT ALPHABETIC
                    MOVE "N" TO WS-VALID-UID
                    MOVE "USERID_MUST_START_WITH_LETTER"
                         TO WS-ERROR-MSG
                END-IF
            END-IF

            IF WS-VALID-UID = "N"
                MOVE "N" TO WS-AUTHORIZED
                MOVE WS-ERROR-MSG TO WS-REASON
                PERFORM 9000-WRITE-EXCEPTION
                PERFORM 9100-WRITE-AUDIT
                EXIT PARAGRAPH
            END-IF

      * Check if resource is LNGUARD privileged
            MOVE "N" TO WS-IS-PRIV
            IF WS-RESOURCE(1:8) = "LNGUARD."
                MOVE "Y" TO WS-IS-PRIV
            END-IF

      * Validate ACCESS code
            IF WS-ACCESS NOT = "READ" AND
               WS-ACCESS NOT = "UPD"  AND
               WS-ACCESS NOT = "CTL"
                MOVE "N" TO WS-AUTHORIZED
                MOVE "INVALID_ACCESS_CODE_READ_UPD_CTL"
                     TO WS-REASON
                PERFORM 9000-WRITE-EXCEPTION
                PERFORM 9100-WRITE-AUDIT
                EXIT PARAGRAPH
            END-IF

      * Perform RACF table lookup
            PERFORM 1100-RACF-LOOKUP

            IF WS-AUTHORIZED = "Y"
                ADD 1 TO WS-PASS-COUNT
                PERFORM 2000-WRITE-AUTH-RECORD
            ELSE
                ADD 1 TO WS-FAIL-COUNT
                PERFORM 9000-WRITE-EXCEPTION
            END-IF
            PERFORM 9100-WRITE-AUDIT.

      *----------------------------------------------------------------
      * 1100-RACF-LOOKUP
      * Checks the in-memory RACF group table.
      * Access hierarchy: CTL implies UPD implies READ.
      *----------------------------------------------------------------
        1100-RACF-LOOKUP.
            MOVE "N" TO WS-AUTHORIZED
            MOVE "NO_RACF_PROFILE_FOUND" TO WS-REASON

            PERFORM VARYING WS-I FROM 1 BY 1
              UNTIL WS-I > WS-GROUP-COUNT
                IF WS-GRP-UID(WS-I) = WS-USER-ID AND
                   WS-GRP-RES(WS-I) = WS-RESOURCE
                  EVALUATE TRUE
                    WHEN WS-GRP-ACCESS(WS-I) = "CTL"
      * CTL grants READ, UPD, CTL
                      MOVE "Y" TO WS-AUTHORIZED
                      MOVE "RACF_CTL_PROFILE_MATCHED"
                           TO WS-REASON
                    WHEN WS-GRP-ACCESS(WS-I) = "UPD"
                      IF WS-ACCESS = "READ" OR
                         WS-ACCESS = "UPD"
                        MOVE "Y" TO WS-AUTHORIZED
                        MOVE "RACF_UPD_PROFILE_MATCHED"
                             TO WS-REASON
                      ELSE
                        MOVE "RACF_CTL_REQUIRED_NOT_GRANTED"
                             TO WS-REASON
                      END-IF
                    WHEN WS-GRP-ACCESS(WS-I) = "READ"
                      IF WS-ACCESS = "READ"
                        MOVE "Y" TO WS-AUTHORIZED
                        MOVE "RACF_READ_PROFILE_MATCHED"
                             TO WS-REASON
                      ELSE
                        MOVE "RACF_ELEVATED_ACCESS_DENIED"
                             TO WS-REASON
                      END-IF
                  END-EVALUATE
                  EXIT PERFORM
                END-IF
            END-PERFORM.

      *----------------------------------------------------------------
      * 2000-WRITE-AUTH-RECORD (authorized)
      *----------------------------------------------------------------
        2000-WRITE-AUTH-RECORD.
            MOVE SPACES TO WS-OUT-BUF
            STRING FUNCTION TRIM(WS-USER-ID) "|"
                   FUNCTION TRIM(WS-RESOURCE) "|"
                   FUNCTION TRIM(WS-ACCESS) "|"
                   "Y" "|"
                   FUNCTION TRIM(WS-REASON) "|"
                   "AUTHORIZED"
                   DELIMITED BY SIZE INTO WS-OUT-BUF
            END-STRING
            MOVE WS-OUT-BUF TO REC-AUTH-OUT
            WRITE REC-AUTH-OUT.

      *----------------------------------------------------------------
      * 9000-WRITE-EXCEPTION (denied or invalid)
      *----------------------------------------------------------------
        9000-WRITE-EXCEPTION.
            MOVE SPACES TO WS-OUT-BUF
            STRING FUNCTION TRIM(WS-USER-ID) "|"
                   FUNCTION TRIM(WS-RESOURCE) "|"
                   FUNCTION TRIM(WS-ACCESS) "|"
                   "N" "|"
                   FUNCTION TRIM(WS-REASON) "|"
                   "DENIED"
                   DELIMITED BY SIZE INTO WS-OUT-BUF
            END-STRING
            MOVE WS-OUT-BUF TO REC-AUTH-EXCP
            WRITE REC-AUTH-EXCP.

      *----------------------------------------------------------------
      * 9100-WRITE-AUDIT (all requests - ISO 27001 audit trail)
      *----------------------------------------------------------------
        9100-WRITE-AUDIT.
            MOVE SPACES TO WS-OUT-BUF
            STRING FUNCTION TRIM(WS-USER-ID) "|"
                   FUNCTION TRIM(WS-RESOURCE) "|"
                   FUNCTION TRIM(WS-ACCESS) "|"
                   WS-AUTHORIZED "|"
                   FUNCTION TRIM(WS-REASON) "|"
                   FUNCTION TRIM(WS-REMARK) "|"
                   "RACFCHK-2026-V1"
                   DELIMITED BY SIZE INTO WS-OUT-BUF
            END-STRING
            MOVE WS-OUT-BUF TO REC-AUDIT-LOG
            WRITE REC-AUDIT-LOG.
