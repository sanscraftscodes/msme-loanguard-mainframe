//M5TST    JOB (ACCT),'RUN M5 TEST',CLASS=A,MSGCLASS=X,
//             NOTIFY=&SYSUID
/*JOBPARM LINES=500
//         SET HLQ=&SYSUID
//         SET LOADLIB=&HLQ..LOAD
//         SET TST=&HLQ..LNGUARD.M3M4.TEST
//         SET RUNID=T261119A
//* ====================================================================
//* STEP 1: TEST PARMLOAD (S903 RERUN PROTECTION)
//* ====================================================================
//PARMLOAD EXEC PGM=PARMLOAD
//STEPLIB  DD DISP=SHR,DSN=&LOADLIB
//PARMCARD DD *
20261119DAILY     Y1050                                                         
/*
//PARMOUT  DD DSN=&TST..&RUNID..PARMOUT,
//         DISP=(NEW,CATLG,DELETE),SPACE=(TRK,(1,1),RLSE),
//         DCB=(RECFM=FB,LRECL=512,BLKSIZE=0)
//RUNHIST  DD DUMMY
//RUNHISTO DD DSN=&TST..&RUNID..HISTOUT,
//         DISP=(NEW,CATLG,DELETE),SPACE=(TRK,(1,1),RLSE),
//         DCB=(RECFM=FB,LRECL=512,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//* ====================================================================
//* STEP 2: TEST RPTGEN (RPT501 EXECUTIVE PORTFOLIO MIS)
//* ====================================================================
//RPTGEN   EXEC PGM=RPTGEN
//STEPLIB  DD DISP=SHR,DSN=&LOADLIB
//LOANMST  DD DISP=SHR,DSN=&TST..IN.LOAN
//AUDITIN  DD DUMMY
//RPT501   DD DSN=&TST..&RUNID..RPT501,
//         DISP=(NEW,CATLG,DELETE),SPACE=(TRK,(2,1),RLSE),
//         DCB=(RECFM=FB,LRECL=132,BLKSIZE=0)
//RPT502   DD DSN=&TST..&RUNID..RPT502,
//         DISP=(NEW,CATLG,DELETE),SPACE=(TRK,(2,1),RLSE),
//         DCB=(RECFM=FB,LRECL=132,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//* ====================================================================
//* STEP 3: TEST CTRLCHK (PIPELINE CONTROLS C1-C10)
//* ====================================================================
//CTRLCHK  EXEC PGM=CTRLCHK
//STEPLIB  DD DISP=SHR,DSN=&LOADLIB
//LOANMST  DD DISP=SHR,DSN=&TST..IN.LOAN
//LOANTXN  DD DISP=SHR,DSN=&TST..IN.TXN
//SCHEDULE DD DISP=SHR,DSN=&TST..IN.SCHED
//CTRLOUT  DD DSN=&TST..&RUNID..CTRLOUT,
//         DISP=(NEW,CATLG,DELETE),SPACE=(TRK,(2,1),RLSE),
//         DCB=(RECFM=FB,LRECL=512,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*