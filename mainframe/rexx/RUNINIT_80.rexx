/* REXX ============================================================= */
/* MSME LOANGUARD - BATCH RUN INITIALIZATION & DATASET AUDIT GATE    */
/* USAGE: %RUNINIT <DSNPREF> <RUNID> <RECOVER>                       */
/* PREVENTS REUSE OF COMPLETED RUNS AND BLOCKS UNGUARDED DELETIONS   */
/* ================================================================= */
PARSE UPPER ARG dsnpref runid recover
dsnpref = strip(strip(dsnpref), "B", "'")
runid   = strip(strip(runid), "B", "'")
recover = strip(strip(recover), "B", "'")

SAY "============================================================"
SAY "MSME LOANGUARD - BATCH RUN INITIALIZATION GATE (RUNINIT)"
SAY "DATASET PREFIX : " dsnpref
SAY "RUN IDENTIFIER : " runid
SAY "RECOVERY MODE  : " recover
SAY "============================================================"

/* 1. VALIDATE RUNID QUALIFIER SYNTAX */
IF length(runid) < 1 | length(runid) > 8 THEN DO
    SAY "FATAL (RC=16): RUNID LENGTH MUST BE BETWEEN 1 AND 8 CHARACTERS."
    EXIT 16
END

first_char = substr(runid, 1, 1)
IF datatype(first_char, 'M') = 0 & pos(first_char, "@#$") = 0 THEN DO
    SAY "FATAL (RC=16): RUNID MUST BEGIN WITH A-Z OR NATIONAL CHAR (@, #, $)."
    EXIT 16
END

DO i = 2 TO length(runid)
    ch = substr(runid, i, 1)
    IF datatype(ch, 'A') = 0 & datatype(ch, 'N') = 0 &,
       pos(ch, "@#$") = 0 THEN DO
        SAY "FATAL (RC=16): RUNID CONTAINS INVALID CHARACTER AT POS " i ": " ch
        EXIT 16
    END
END

/* 2. CHECK RUN CONTROL MASTER DATASET */
ctrl_dsn = "'" || strip(dsnpref) || ".RUN.CTRL'"
stat = sysdsn(ctrl_dsn)

IF stat = "OK" THEN DO
    "ALLOC FI(CTRLIN) DA(" || ctrl_dsn || ") SHR REUSE"
    "EXECIO * DISKR CTRLIN (STEM ctrl_stem. FINIS"
    "FREE FI(CTRLIN)"

    DO j = 1 TO ctrl_stem.0
        line = strip(ctrl_stem.j)
        PARSE VAR line rec_runid "|" rec_date "|" rec_mode "|" rec_stat "|" rest
        IF rec_runid = runid THEN DO
            IF rec_stat = "SUCCESS" |,
               rec_stat = "COMPLETED" |,
               rec_stat = "COMPLETED_WITH_REJECTS" THEN DO
                SAY "FATAL (RC=12): RUNID " || runid
                SAY "ALREADY COMPLETED SUCCESSFULLY."
                SAY "COMPLETED-RUN OUTPUTS ARE IMMUTABLE."
                SAY "RUN REUSE IS STRICTLY PROHIBITED."
                EXIT 12
            END
        END
    END
END

/* 3. CHECK FOR EXISTING CANDIDATE DATASETS (OWNERSHIP / COLLISION GATE) */
cand_joined = "'" || strip(dsnpref) || ".CAND." || strip(runid) || ".JOINED'"
stat_cand = sysdsn(cand_joined)

IF stat_cand = "OK" THEN DO
    IF recover <> "YES" THEN DO
        SAY "FATAL (RC=8): CANDIDATE DATASETS ALREADY EXIST."
        SAY "DATASET: " cand_joined
        SAY "UNSAFE DELETION BLOCKED."
        SAY "SET RECOVER=YES TO AUTHORIZE CLEANUP."
        SAY "CLEANUP OF TEMPORARY CANDIDATES FOR THIS SPECIFIC INCOMPLETE RUN."
        EXIT 8
    END
    ELSE DO
        SAY "NOTICE: RECOVER=YES SPECIFIED."
        SAY "RECOVERY OF INCOMPLETE RUN " || runid
    END
END

/* 4. LOG RUN INITIALIZATION AUDIT RECORD */
now_ts = date('S') || time('S')
audit_rec = runid || "|" || date('S') ||,
            "|BATCH|RUNNING|" || now_ts ||,
            "|||||||||||0|IN_PROGRESS"

IF stat = "OK" THEN DO
    "ALLOC FI(CTRLOUT) DA(" || ctrl_dsn || ") MOD REUSE"
    queue audit_rec
    "EXECIO 1 DISKW CTRLOUT (FINIS"
    "FREE FI(CTRLOUT)"
END

SAY "RUNID '" || runid || "' INITIALIZATION VERIFIED CLEANLY (RC=0)."
EXIT 0
