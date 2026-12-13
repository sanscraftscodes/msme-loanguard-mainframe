//CRAPPIN  JOB (ACCT),'ALLOC APPIN',CLASS=A,MSGCLASS=X,NOTIFY=&SYSUID
//         EXPORT SYMLIST=*
//         SET HLQ=&SYSUID
//* Clean up existing APPIN if present to allow idempotent re-execution
//CLEAN    EXEC PGM=IEFBR14
//DELAPP   DD DSN=&HLQ..APPIN,
//            DISP=(MOD,DELETE,DELETE),SPACE=(TRK,(1,1))
//* Allocate fresh APPIN dataset (LRECL 300 matches LNAPPVAL input-record)
//ALLOC    EXEC PGM=IEFBR14
//APPIN    DD DSN=&HLQ..APPIN,
//            DISP=(NEW,CATLG,DELETE),
//            SPACE=(TRK,(2,1),RLSE),
//            DCB=(DSORG=PS,RECFM=FB,LRECL=300,BLKSIZE=0)
//
