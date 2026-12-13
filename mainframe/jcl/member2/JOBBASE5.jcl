//JOBBASE5 JOB (ACCT),'BASE 500 JOIN',CLASS=A,MSGCLASS=X,
//         NOTIFY=&SYSUID
//*===================================================================*
//* MSME LOANGUARD - BASELINE 500-APPLICATION INTEGRATION JOIN        *
//* PROGRAM: LNJOIN                                                   *
//* INPUTS:                                                           *
//*   VALID:    USERHLQ.LNGUARD.APPLN.VALID (500 RECORDS)              *
//*   UWDEC:    USERHLQ.LNGUARD.TEST.UW.DECISION (500 RECORDS)         *
//*   SANCTION: USERHLQ.LNGUARD.TEST.INPUT.SANCTION (463 RECORDS)      *
//* OUTPUTS:                                                          *
//*   JOINED:   USERHLQ.LNGUARD.FULL.JOINED                            *
//*   JOINEXCP: USERHLQ.LNGUARD.FULL.JOINEXCP                          *
//* EXPECTED: RC=0000, 500 JOINED, 0 EXCEPTIONS                     *
//*===================================================================*
//         SET HLQ=&SYSUID
//         SET DSNPREF=&HLQ..LNGUARD
//         SET LOADLIB=&HLQ..LOAD
//*
//S00CLN   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE USERHLQ.LNGUARD.FULL.JOINED
  DELETE USERHLQ.LNGUARD.FULL.JOINEXCP
  IF MAXCC <= 8 THEN SET MAXCC = 0
/*
//*
//S01JOIN  EXEC PGM=LNJOIN
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//VALID    DD DSN=&DSNPREF..APPLN.VALID,DISP=SHR
//UWDEC    DD DSN=&DSNPREF..TEST.UW.DECISION,DISP=SHR
//SANCTION DD DSN=&DSNPREF..TEST.INPUT.SANCTION,DISP=SHR
//JOINED   DD DSN=&DSNPREF..FULL.JOINED,
//            DISP=(NEW,CATLG,DELETE),
//            SPACE=(TRK,(10,5),RLSE),
//            DCB=(RECFM=FB,LRECL=600,BLKSIZE=0)
//JOINEXCP DD DSN=&DSNPREF..FULL.JOINEXCP,
//            DISP=(NEW,CATLG,DELETE),
//            SPACE=(TRK,(5,2),RLSE),
//            DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//
