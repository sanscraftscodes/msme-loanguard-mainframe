//* Temporary sequential dataset allocation/write/delete smoke test.
//* Replace ACCOUNT only if the site requires a real accounting value.
//* &&LGTEST is job-scoped and is removed by JES at job completion.
//TESTDS  JOB (ACCOUNT),'LG DATASET TEST'
//ALLOC   EXEC PGM=IEFBR14
//TESTDATA DD DSN=&&LGTEST,DISP=(NEW,PASS,DELETE),
//            SPACE=(TRK,(1,1)),
//            DCB=(DSORG=PS,RECFM=FB,LRECL=80,BLKSIZE=0)
//* TESTJCL verified IEFBR14; this test also requires IEBGENER.
// IF (ALLOC.RC = 0) THEN
//WRITE   EXEC PGM=IEBGENER
//SYSUT1  DD *
LoanGuard temporary dataset allocation/write/cleanup smoke test
/*
//SYSUT2  DD DSN=&&LGTEST,DISP=(OLD,PASS,DELETE)
//SYSPRINT DD SYSOUT=*
//SYSIN   DD DUMMY
//* EVEN permits the cleanup step to run after a write-step abend.
//CLEANUP EXEC PGM=IEFBR14,COND=EVEN
//TESTDATA DD DSN=&&LGTEST,DISP=(OLD,DELETE,DELETE)
// ENDIF
