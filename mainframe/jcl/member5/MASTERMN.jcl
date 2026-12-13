//MASTERMN  JOB (LNGUARD),'MONTHLY GST CYCLE',CLASS=A,MSGCLASS=X,
//          MSGLEVEL=(1,1),REGION=0M,NOTIFY=&SYSUID,
//          TYPRUN=HOLD
//*==================================================================
//* MSME LOANGUARD - MONTHLY GST RECONCILIATION MASTER JOB
//* MEMBER 5 ORCHESTRATION - MONTHLY CYCLE
//* RUN PROFILE : Last business day of month after M3 daily complete
//* TYPRUN=HOLD  : Remove HOLD when authorized by batch operations
//* HLQ         : &SYSUID (resolved at submit time)
//* IDENTITY    : USERHLQ (DO NOT USE USERHLQ - stale HLQ)
//*==================================================================
//*
//* STEP SEQUENCE:
//*  MNPARM   - Load monthly business parameters (PARMLOAD)
//*  MNGSTIN  - Run GSTINGST full GSTIN master refresh
//*  MNK      - INVNORM + DFSORT sort for monthly invoice key-prep
//*  MNR      - GSTRECON monthly full-volume reconciliation
//*  MNS      - ITCRISK + CIRCCHK monthly supplier risk analysis
//*  MNAUDIT  - AUDITGEN merge all member events (monthly scope)
//*  MNRPT    - RPTGEN produce RPT501 MIS + RPT502 Audit Certificate
//*  MNCTRL   - CTRLCHK C1-C10 monthly pipeline integrity controls
//*
//*==================================================================
//MNPARM    EXEC PGM=PARMLOAD
//STEPLIB   DD  DSN=&SYSUID..LNGUARD.LOAD,DISP=SHR
//PARMFILE  DD  DSN=&SYSUID..LNGUARD.PARM(MONTHLY),DISP=SHR
//BUSPARM   DD  DSN=&SYSUID..LNGUARD.BUSPARM,DISP=SHR
//SYSOUT    DD  SYSOUT=*
//SYSPRINT  DD  SYSOUT=*
//*
//*------------------------------------------------------------------
//* MONTHLY GSTIN MASTER REFRESH
//*------------------------------------------------------------------
//MNGSTIN   EXEC PGM=GSTINGST,COND=(0,LT,MNPARM)
//STEPLIB   DD  DSN=&SYSUID..LNGUARD.LOAD,DISP=SHR
//GSTINMST  DD  DSN=&SYSUID..LNGUARD.GSTIN.MASTER,DISP=SHR
//GSTINRPT  DD  DSN=&SYSUID..LNGUARD.M1.GSTINRPT,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=132,BLKSIZE=13200),
//          SPACE=(CYL,(1,1),RLSE)
//SYSOUT    DD  SYSOUT=*
//SYSPRINT  DD  SYSOUT=*
//*
//*------------------------------------------------------------------
//* M3 KEY PREP: INVNORM + DFSORT SORT (MONTHLY VOLUME)
//*------------------------------------------------------------------
//MNK       EXEC PGM=INVNORM,COND=(0,LT,MNGSTIN)
//STEPLIB   DD  DSN=&SYSUID..LNGUARD.LOAD,DISP=SHR
//PURCHASE  DD  DSN=&SYSUID..LNGUARD.M3.PURCHASE.MONTHLY,DISP=SHR
//GSTR2B    DD  DSN=&SYSUID..LNGUARD.M3.GSTR2B.MONTHLY,DISP=SHR
//NORMPURCH DD  DSN=&&NORMPURCH,DISP=(NEW,PASS),
//          DCB=(RECFM=FB,LRECL=200,BLKSIZE=20000),
//          SPACE=(CYL,(5,2),RLSE)
//NORMGST2B DD  DSN=&&NORMGST2B,DISP=(NEW,PASS),
//          DCB=(RECFM=FB,LRECL=200,BLKSIZE=20000),
//          SPACE=(CYL,(5,2),RLSE)
//SYSOUT    DD  SYSOUT=*
//SYSPRINT  DD  SYSOUT=*
//*
//MNKSORT1  EXEC PGM=SORT,COND=(0,LT,MNK)
//SORTIN    DD  DSN=&&NORMPURCH,DISP=(OLD,DELETE)
//SORTOUT   DD  DSN=&&SPRPURCH,DISP=(NEW,PASS),
//          DCB=(RECFM=FB,LRECL=200,BLKSIZE=20000),
//          SPACE=(CYL,(5,2),RLSE)
//SYSIN     DD  *
  SORT FIELDS=(1,46,CH,A)
  SUM FIELDS=NONE
/*
//*
//MNKSORT2  EXEC PGM=SORT,COND=(0,LT,MNKSORT1)
//SORTIN    DD  DSN=&&NORMGST2B,DISP=(OLD,DELETE)
//SORTOUT   DD  DSN=&&SPRGST2B,DISP=(NEW,PASS),
//          DCB=(RECFM=FB,LRECL=200,BLKSIZE=20000),
//          SPACE=(CYL,(5,2),RLSE)
//SYSIN     DD  *
  SORT FIELDS=(1,46,CH,A)
  SUM FIELDS=NONE
/*
//*
//*------------------------------------------------------------------
//* M3 RECONCILIATION: GSTRECON MONTHLY FULL PASS
//*------------------------------------------------------------------
//MNR       EXEC PGM=GSTRECON,COND=(0,LT,MNKSORT2)
//STEPLIB   DD  DSN=&SYSUID..LNGUARD.LOAD,DISP=SHR
//PURCHASE  DD  DSN=&&SPRPURCH,DISP=(OLD,DELETE)
//GSTR2B    DD  DSN=&&SPRGST2B,DISP=(OLD,DELETE)
//RECON     DD  DSN=&SYSUID..LNGUARD.M3.RECON.MONTHLY,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=250,BLKSIZE=25000),
//          SPACE=(CYL,(10,2),RLSE)
//M3EXCP    DD  DSN=&SYSUID..LNGUARD.M3.EXCEPTIONS.MONTHLY,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=200,BLKSIZE=20000),
//          SPACE=(CYL,(2,1),RLSE)
//M3SUM     DD  DSN=&SYSUID..LNGUARD.M3.SUMMARY.MONTHLY,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=132,BLKSIZE=13200),
//          SPACE=(TRK,(1,1),RLSE)
//SYSOUT    DD  SYSOUT=*
//SYSPRINT  DD  SYSOUT=*
//*
//*------------------------------------------------------------------
//* M3 SUPPLIER RISK: ITCRISK + CIRCCHK MONTHLY
//*------------------------------------------------------------------
//MNITCRSK  EXEC PGM=ITCRISK,COND=(0,LT,MNR)
//STEPLIB   DD  DSN=&SYSUID..LNGUARD.LOAD,DISP=SHR
//RECON     DD  DSN=&SYSUID..LNGUARD.M3.RECON.MONTHLY,DISP=SHR
//ITCRPT    DD  DSN=&SYSUID..LNGUARD.M3.RPT301.MONTHLY,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=132,BLKSIZE=13200),
//          SPACE=(CYL,(2,1),RLSE)
//SYSOUT    DD  SYSOUT=*
//SYSPRINT  DD  SYSOUT=*
//*
//MNCIRC    EXEC PGM=CIRCCHK,COND=(0,LT,MNITCRSK)
//STEPLIB   DD  DSN=&SYSUID..LNGUARD.LOAD,DISP=SHR
//RECON     DD  DSN=&SYSUID..LNGUARD.M3.RECON.MONTHLY,DISP=SHR
//CIRCRPT   DD  DSN=&SYSUID..LNGUARD.M3.RPT302.MONTHLY,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=132,BLKSIZE=13200),
//          SPACE=(CYL,(1,1),RLSE)
//SYSOUT    DD  SYSOUT=*
//SYSPRINT  DD  SYSOUT=*
//*
//*------------------------------------------------------------------
//* M5 AUDIT MERGE: AUDITGEN MONTHLY SCOPE
//*------------------------------------------------------------------
//MNAUDIT   EXEC PGM=AUDITGEN,COND=(0,LT,MNCIRC)
//STEPLIB   DD  DSN=&SYSUID..LNGUARD.LOAD,DISP=SHR
//M1AUDIT   DD  DSN=&SYSUID..LNGUARD.M1.AUDIT,DISP=SHR
//M2AUDIT   DD  DSN=&SYSUID..LNGUARD.M2.AUDIT,DISP=SHR
//M3AUDIT   DD  DSN=&SYSUID..LNGUARD.M3.AUDIT,DISP=SHR
//M4AUDIT   DD  DSN=&SYSUID..LNGUARD.M4.AUDIT,DISP=SHR
//ONAUDIT   DD  DSN=&SYSUID..LNGUARD.ONLINE.AUDIT,DISP=SHR
//AUDITOUT  DD  DSN=&SYSUID..LNGUARD.M5.AUDIT.MONTHLY,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=250,BLKSIZE=25000),
//          SPACE=(CYL,(10,5),RLSE)
//SYSOUT    DD  SYSOUT=*
//SYSPRINT  DD  SYSOUT=*
//*
//*------------------------------------------------------------------
//* M5 REPORT GENERATION: MONTHLY RPT501 + RPT502
//*------------------------------------------------------------------
//MNRPT     EXEC PGM=RPTGEN,COND=(0,LT,MNAUDIT)
//STEPLIB   DD  DSN=&SYSUID..LNGUARD.LOAD,DISP=SHR
//LOANMST   DD  DSN=&SYSUID..LNGUARD.LOAN.ACCOUNT,DISP=SHR
//AUDITOUT  DD  DSN=&SYSUID..LNGUARD.M5.AUDIT.MONTHLY,DISP=SHR
//RPT501    DD  DSN=&SYSUID..LNGUARD.RPT501.MONTHLY,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=132,BLKSIZE=13200),
//          SPACE=(CYL,(2,1),RLSE)
//RPT502    DD  DSN=&SYSUID..LNGUARD.RPT502.MONTHLY,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=132,BLKSIZE=13200),
//          SPACE=(CYL,(2,1),RLSE)
//SYSOUT    DD  SYSOUT=*
//SYSPRINT  DD  SYSOUT=*
//*
//*------------------------------------------------------------------
//* M5 CONTROL CHECKS: CTRLCHK C1-C10 MONTHLY PIPELINE INTEGRITY
//*------------------------------------------------------------------
//MNCTRL    EXEC PGM=CTRLCHK,COND=(4,LT,MNRPT)
//STEPLIB   DD  DSN=&SYSUID..LNGUARD.LOAD,DISP=SHR
//LOANMST   DD  DSN=&SYSUID..LNGUARD.LOAN.ACCOUNT,DISP=SHR
//LOANTXN   DD  DSN=&SYSUID..LNGUARD.LOAN.TXN,DISP=SHR
//SCHEDULE  DD  DSN=&SYSUID..LNGUARD.REPAY.SCHEDULE,DISP=SHR
//M5CTRL    DD  DSN=&SYSUID..LNGUARD.M5.CTRL.MONTHLY,
//          DISP=(NEW,CATLG,DELETE),
//          DCB=(RECFM=FB,LRECL=250,BLKSIZE=25000),
//          SPACE=(CYL,(1,1),RLSE)
//SYSOUT    DD  SYSOUT=*
//SYSPRINT  DD  SYSOUT=*
//*==================================================================
//* END MASTERMN - MONTHLY GST CYCLE
//*==================================================================
