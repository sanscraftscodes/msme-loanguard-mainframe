//PRCM5A    JOB (LNGUARD),'M5 AUDIT+CTRL RUN',CLASS=A,MSGCLASS=X,
//          MSGLEVEL=(1,1),REGION=0M,NOTIFY=&SYSUID
//*==================================================================
//* MSME LOANGUARD - MEMBER 5 AUDIT GENERATION AND CONTROL CHECKS
//* Programs: AUDITGEN, RPTGEN, CTRLCHK
//* Identity : USERHLQ  DO NOT USE USERHLQ
//* NOTE: Run only after all M1-M4 audit feeds are available
//*==================================================================
//*
//*------------------------------------------------------------------
//* STEP 1: MERGE AUDIT EVENTS FROM ALL MEMBERS (AUDITGEN)
//*------------------------------------------------------------------
//AUDITGEN  EXEC PGM=AUDITGEN
//STEPLIB   DD  DSN=&SYSUID..LNGUARD.LOAD,DISP=SHR
//M1AUDIT   DD  DSN=&SYSUID..LNGUARD.M1.AUDIT,DISP=SHR
//M2AUDIT   DD  DSN=&SYSUID..LNGUARD.M2.AUDIT,DISP=SHR
//M3AUDIT   DD  DSN=&SYSUID..LNGUARD.M3.AUDIT,DISP=SHR
//M4AUDIT   DD  DSN=&SYSUID..LNGUARD.M4.AUDIT,DISP=SHR
//ONAUDIT   DD  DSN=&SYSUID..LNGUARD.ONLINE.AUDIT,DISP=SHR
//AUDITOUT  DD  DSN=&SYSUID..LNGUARD.M5.AUDIT,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=250,BLKSIZE=25000),
//          SPACE=(CYL,(10,5),RLSE)
//SYSOUT    DD  SYSOUT=*
//SYSPRINT  DD  SYSOUT=*
//*
//*------------------------------------------------------------------
//* STEP 2: GENERATE REPORTS RPT501 + RPT502 (RPTGEN)
//*------------------------------------------------------------------
//RPTGEN    EXEC PGM=RPTGEN,COND=(4,LT,AUDITGEN)
//STEPLIB   DD  DSN=&SYSUID..LNGUARD.LOAD,DISP=SHR
//LOANMST   DD  DSN=&SYSUID..LNGUARD.LOAN.ACCOUNT,DISP=SHR
//AUDITOUT  DD  DSN=&SYSUID..LNGUARD.M5.AUDIT,DISP=SHR
//RPT501    DD  DSN=&SYSUID..LNGUARD.RPT501,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=132,BLKSIZE=13200),
//          SPACE=(CYL,(2,1),RLSE)
//RPT502    DD  DSN=&SYSUID..LNGUARD.RPT502,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=132,BLKSIZE=13200),
//          SPACE=(CYL,(2,1),RLSE)
//SYSOUT    DD  SYSOUT=*
//SYSPRINT  DD  SYSOUT=*
//*
//*------------------------------------------------------------------
//* STEP 3: PIPELINE INTEGRITY CONTROLS C1-C10 (CTRLCHK)
//* COND=(4,LT,...) intentional: runs even if RPTGEN returns RC=4
//*------------------------------------------------------------------
//CTRLCHK   EXEC PGM=CTRLCHK,COND=(4,LT,RPTGEN)
//STEPLIB   DD  DSN=&SYSUID..LNGUARD.LOAD,DISP=SHR
//LOANMST   DD  DSN=&SYSUID..LNGUARD.LOAN.ACCOUNT,DISP=SHR
//LOANTXN   DD  DSN=&SYSUID..LNGUARD.LOAN.TXN,DISP=SHR
//SCHEDULE  DD  DSN=&SYSUID..LNGUARD.REPAY.SCHEDULE,DISP=SHR
//M5CTRL    DD  DSN=&SYSUID..LNGUARD.M5.CTRL,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=250,BLKSIZE=25000),
//          SPACE=(CYL,(1,1),RLSE)
//SYSOUT    DD  SYSOUT=*
//SYSPRINT  DD  SYSOUT=*
//*==================================================================
//* END PRCM5A
//*==================================================================
