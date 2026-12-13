//JOBSET2  JOB (ACCT),'M2 VSAM SETUP',CLASS=A,MSGCLASS=X,NOTIFY=&SYSUID
//*********************************************************************
//* MSME LOANGUARD - MEMBER 2: RITIKA (LOAN SERVICING)                *
//* JOB: JOBSET2 - SAFE FIRST-TIME IDCAMS CLUSTER ALLOCATION          *
//* SPECIFICATION: MAINFRAME V2.PDF (PAGES 8, 26, 42, 57)             *
//* CLUSTERS DEFINED:                                                 *
//*   &DSNPREF..LOAN.MASTER   (VSAM KSDS, KEY=LOAN-ID, OFFSET 0, L=10)*
//*   &DSNPREF..LOAN.SCHEDULE (VSAM KSDS, KEY=LOAN-ID+INST, L=14)    *
//* TRANSACTION LOGS (PRE-ALLOCATION FOR DISP=MOD):                   *
//*   &DSNPREF..LOAN.TXN, &DSNPREF..REPAY.REJECT                      *
//* NOTE: STOPS WITH CC 8 IF CLUSTERS ALREADY EXIST (NON-DESTRUCTIVE) *
//*********************************************************************
//         EXPORT SYMLIST=*
//         SET HLQ=&SYSUID
//         SET DSNPREF=&HLQ..LNGUARD
//*
//* STEP 1: DEFINE VSAM KSDS CLUSTERS (LOAN.MASTER & LOAN.SCHEDULE)
//*
//S01DEF   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *,SYMBOLS=JCLONLY
  DEFINE CLUSTER (NAME(&DSNPREF..LOAN.MASTER) -
                  INDEXED -
                  KEYS(10 0) -
                  RECORDSIZE(350 350) -
                  FREESPACE(15 10) -
                  TRACKS(15 5) -
                  SHAREOPTIONS(2 3)) -
         DATA    (NAME(&DSNPREF..LOAN.MASTER.DATA)) -
         INDEX   (NAME(&DSNPREF..LOAN.MASTER.INDEX))

  DEFINE CLUSTER (NAME(&DSNPREF..LOAN.SCHEDULE) -
                  INDEXED -
                  KEYS(14 0) -
                  RECORDSIZE(200 200) -
                  FREESPACE(10 10) -
                  TRACKS(60 20) -
                  SHAREOPTIONS(2 3)) -
         DATA    (NAME(&DSNPREF..LOAN.SCHEDULE.DATA)) -
         INDEX   (NAME(&DSNPREF..LOAN.SCHEDULE.INDEX))
/*
//*
//* STEP 2: PRE-ALLOCATE MOD SEQUENTIAL LEDGERS
//*
//S02ALC   EXEC PGM=IEFBR14,COND=(0,LT,S01DEF)
//LOANTXN  DD DSN=&DSNPREF..LOAN.TXN,DISP=(MOD,CATLG),
//            SPACE=(TRK,(25,10),RLSE),
//            DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//REPREJ   DD DSN=&DSNPREF..REPAY.REJECT,DISP=(MOD,CATLG),
//            SPACE=(TRK,(5,2),RLSE),
//            DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//
