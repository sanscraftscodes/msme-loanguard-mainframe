//JOBTSTD  JOB (ACCT),'M2 DAILY TEST',CLASS=A,MSGCLASS=X,
//         NOTIFY=&SYSUID
//*===================================================================*
//* MSME LOANGUARD - MEMBER 2: RITIKA (LOAN SERVICING)                *
//* JOB: JOBTSTD - DAILY TEST BATCH EXECUTION OF MEMBER 2 SERVICING   *
//* SPECIFICATION: MAINFRAME V2.PDF (PAGES 8, 24, 25, 57)             *
//* INVOKES PROCS:                                                    *
//*   ST01SCHD: EXEC PRCM2S (SCHEDULE GEN + REXX SCHDCHK)             *
//*   ST02DISB: EXEC PRCM2P (SORT + DISB + REPAY + RPT201 + RPT202)   *
//*===================================================================*
//PROCLIB  JCLLIB ORDER=(&SYSUID..LNGUARD.PROCLIB)
//*
//         SET HLQ=&SYSUID
//         SET DSNPREF=&HLQ..LNGUARD
//         SET LOADLIB=&HLQ..LOAD
//*
//ST01SCHD EXEC PRCM2S,DSNPREF=&DSNPREF,LOADLIB=&LOADLIB
//*
//ST02DISB EXEC PRCM2P,DSNPREF=&DSNPREF,LOADLIB=&LOADLIB,
//            COND=((4,LT,ST01SCHD.S01SCHED),(4,LT,ST01SCHD.S02CHECK))
//
