//PRCM2JCL JOB (ACCT),'MEMBER 2 SERVICING',CLASS=A,MSGCLASS=X,
//             NOTIFY=&SYSUID
//*===================================================================*
//* MSME LOANGUARD - MEMBER 2 LOAN SERVICING PIPELINE                *
//* AUTHOR: RITIKA (MEMBER 2 - LOAN SERVICING)                        *
//* SPECIFICATION: MAINFRAME V2.PDF (PAGES 8, 24-27, 42-44, 57)       *
//* BATCH FLOW:                                                       *
//*   STEP 01: S01JOIN  - APPLICATION / DECISION / SANCTION JOIN      *
//*   STEP 02: S02SCHD  - AMORTIZATION REPAYMENT SCHEDULE GENERATION  *
//*   STEP 03: S03CHK   - REXX SCHEDULE INTEGRITY AUDIT (SCHDCHK)     *
//*   STEP 04: S04DISB  - 10-GATE LOAN DISBURSEMENT & LEDGER POSTING  *
//*   STEP 05: S05SORT  - DFSORT REPAYMENTS FEED (LOAN/DATE/TXN)      *
//*   STEP 06: S06RPAY  - WATERFALL REPAYMENT POSTING (PENAL/INT/PRIN)*
//*   STEP 07: S07RPT1  - PORTFOLIO & DISBURSEMENT REGISTER (RPT201)  *
//*   STEP 08: S08RPT2  - COLLECTIONS & OVERDUE AGEING REPORT (RPT202)*
//*===================================================================*
//* SYMBOLIC PARAMETERS:                                              *
//*   HLQ: High-Level Qualifier for user datasets (default &SYSUID)   *
//*   DSNPREF: High-Level Qualifier for system datasets               *
//*            Default: &HLQ..LNGUARD                                 *
//*   LOADLIB: Load library containing Member 2 compiled modules      *
//*===================================================================*
//         EXPORT SYMLIST=*
//         SET HLQ=&SYSUID
//         SET DSNPREF=&HLQ..LNGUARD
//         SET LOADLIB=&HLQ..LOAD
//*
//*===================================================================*
//* STEP 01: JOIN APPLICATION, UNDERWRITING DECISION, AND SANCTION    *
//* Expected RC:                                                      *
//*   RC 0: All records valid and joined cleanly                      *
//*   RC 4: Completed with record-level rejects (written to JOINEXCP) *
//*   RC 8: Missing or empty required input files (halts pipeline)    *
//*===================================================================*
//S01JOIN  EXEC PGM=LNJOIN
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//VALID    DD DSN=&DSNPREF..APPLN.VALID,DISP=SHR
//UWDEC    DD DSN=&DSNPREF..UW.DECISION,DISP=SHR
//SANCTION DD DSN=&DSNPREF..INPUT.SANCTION,DISP=SHR
//JOINED   DD DSN=&DSNPREF..JOINED.APPLN,DISP=(NEW,CATLG,DELETE),
//            SPACE=(TRK,(15,5),RLSE),
//            DCB=(RECFM=FB,LRECL=600,BLKSIZE=0)
//JOINEXCP DD DSN=&DSNPREF..JEXCP,
//            DISP=(NEW,CATLG,DELETE),
//            SPACE=(TRK,(5,2),RLSE),
//            DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//*
//*===================================================================*
//* STEP 02: REPAYMENT AMORTIZATION SCHEDULE GENERATION               *
//* Skips if S01JOIN fails with RC >= 8                               *
//* Expected RC:                                                      *
//*   RC 0: All eligible loans scheduled                              *
//*   RC 4: Conditional/referred/declined loans held or rejected      *
//*===================================================================*
//S02SCHD  EXEC PGM=LNSCHED,COND=(4,LT,S01JOIN)
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//PARMCARD DD DSN=&DSNPREF..RUN.PARM,DISP=SHR
//JOINED   DD DSN=&DSNPREF..JOINED.APPLN,DISP=SHR
//SCHEDULE DD DSN=&DSNPREF..LOAN.SCHEDULE,DISP=SHR
//SYSOUT   DD SYSOUT=*
//*
//*===================================================================*
//* STEP 02B: EXPORT VSAM LOAN.SCHEDULE TO SEQUENTIAL SCHED.AUDIT     *
//* IDCAMS REPRO dumps KSDS LOAN.SCHEDULE to sequential for REXX      *
//* EXECIO compatibility (REXX EXECIO does not support VSAM KSDS).   *
//* Skips if S02SCHD fails (RC >= 8)                                  *
//*===================================================================*
//S02EXP   EXEC PGM=IDCAMS,COND=(4,LT,S02SCHD)
//SYSPRINT DD SYSOUT=*
//INVSAM   DD DSN=&DSNPREF..LOAN.SCHEDULE,DISP=SHR
//OUTSEQ   DD DSN=&DSNPREF..SCHED.AUDIT,
//            DISP=(NEW,CATLG,DELETE),
//            SPACE=(TRK,(60,20),RLSE),
//            DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//SYSIN    DD *
  REPRO INFILE(INVSAM) OUTFILE(OUTSEQ)
/*
//*
//*===================================================================*
//* STEP 03: REXX SCHEDULE INTEGRITY AUDIT (SCHDCHK)                  *
//* Runs TSO batch to audit reducing-balance schedule mathematics:    *
//*   1. Continuous installment numbering (1..N, no gaps)             *
//*   2. Row continuity (Opening N+1 = Closing N)                     *
//*   3. Row balance math (Open - Prin = Close)                       *
//*   4. Principal sum equals sanction principal                      *
//*   5. Final closing balance strictly 0.00                          *
//* Audits sequential extract produced by S02EXP.                     *
//* Skips if S01JOIN, S02SCHD, or S02EXP fails (RC >= 8)              *
//*===================================================================*
//S03CHK   EXEC PGM=IKJEFT01,
//            COND=((4,LT,S01JOIN),(4,LT,S02SCHD),(4,LT,S02EXP))
//SYSPROC  DD DSN=&DSNPREF..REXX,DISP=SHR
//SYSTSPRT DD SYSOUT=*
//SYSTSIN  DD *,SYMBOLS=JCLONLY
  %SCHDCHK '&DSNPREF..SCHED.AUDIT'
/*
//*
//*===================================================================*
//* STEP 04: LOAN DISBURSEMENT & MASTER ACCOUNT CREATION              *
//* Enforces 10 pre-validation disbursement gates:                    *
//*   G1: Underwriting Approval Check (UW_APPROVED or UW_COND)        *
//*   G2: Conditional Sanction Clearance (COND-CLEARED = 'Y')         *
//*   G3: Sanction Expiration Check (Sanction Age <= 90 days)         *
//*   G4: Future Sanction Date Check (Sanction Date <= Business Date) *
//*   G5: Duplicate Disbursement Check (No active loan on master)     *
//*   G6: Collateral Documentation Check                              *
//*   G7: Sanction Amount Limit Check                                 *
//*   G8: Tenure Range Check                                          *
//*   G9: Interest Rate Range Check                                   *
//*   G10: Product Code Eligibility Check                             *
//* Output exception codes: L305, L306, L307, L308                   *
//* Skips if earlier critical step failed (RC >= 8)                   *
//*===================================================================*
//S04DISB  EXEC PGM=LNDISB,
//            COND=((4,LT,S01JOIN),(4,LT,S02SCHD),(4,LT,S03CHK))
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//PARMCARD DD DSN=&DSNPREF..RUN.PARM,DISP=SHR
//JOINED   DD DSN=&DSNPREF..JOINED.APPLN,DISP=SHR
//LOANMST  DD DSN=&DSNPREF..LOAN.MASTER,DISP=SHR
//LOANTXN  DD DSN=&DSNPREF..LOAN.TXN,DISP=(MOD,CATLG),
//            SPACE=(TRK,(25,10),RLSE),
//            DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//DISBEXCP DD DSN=&DSNPREF..DEXCP,
//            DISP=(NEW,CATLG,DELETE),
//            SPACE=(TRK,(5,2),RLSE),
//            DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//*
//*===================================================================*
//* STEP 05: DFSORT REPAYMENT FEED (DETERMINISTIC WATERFALL ORDER)    *
//* Sort Keys: LOAN-ID (pos 15, len 10, Ascending)                    *
//*            PAY-DATE (pos 26, len 8, Ascending)                    *
//*            TXN-ID   (pos 1, len 14, Ascending)                    *
//* Writes sorted stream to temporary dataset &&REPAYSRT              *
//*===================================================================*
//S05SORT  EXEC PGM=SORT,
//            COND=((4,LT,S01JOIN),(4,LT,S04DISB))
//SORTIN   DD DSN=&DSNPREF..INPUT.REPAY,DISP=SHR
//SORTOUT  DD DSN=&&REPAYSRT,DISP=(NEW,PASS),
//            SPACE=(TRK,(10,5),RLSE),
//            DCB=(RECFM=FB,LRECL=150,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//SYSIN    DD *
  SORT FIELDS=(15,10,CH,A,26,8,CH,A,1,14,CH,A)
/*
//*
//*===================================================================*
//* STEP 06: WATERFALL REPAYMENT POSTING                              *
//* Strict 3-tier waterfall allocation:                               *
//*   Tier 1: Penal Charges Due                                       *
//*   Tier 2: Overdue / Current Interest                              *
//*   Tier 3: Principal Reduction (Oldest Due Date First)             *
//* Idempotency: Rejects duplicate TXN-ID with L304                   *
//* Unknown loan: Rejects invalid LOAN-ID with L301                   *
//* Updates LOAN.MASTER, LOAN.SCHEDULE, LOAN.TXN                      *
//*===================================================================*
//S06RPAY  EXEC PGM=LNREPAY,
//            COND=((4,LT,S01JOIN),(4,LT,S04DISB),(4,LT,S05SORT))
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//PARMCARD DD DSN=&DSNPREF..RUN.PARM,DISP=SHR
//REPAYFD  DD DSN=&&REPAYSRT,DISP=(OLD,DELETE)
//LOANMST  DD DSN=&DSNPREF..LOAN.MASTER,DISP=SHR
//SCHEDULE DD DSN=&DSNPREF..LOAN.SCHEDULE,DISP=SHR
//LOANTXN  DD DSN=&DSNPREF..LOAN.TXN,DISP=(MOD,CATLG)
//REPREJ   DD DSN=&DSNPREF..REPAY.REJECT,DISP=(MOD,CATLG),
//            SPACE=(TRK,(5,2),RLSE),
//            DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//*
//*===================================================================*
//* STEP 07: PORTFOLIO & DISBURSEMENT REGISTER (RPT201)               *
//* Generates 133-character carriage-control report of active loans,  *
//* disbursed totals, and collateral valuations.                      *
//*===================================================================*
//S07RPT1  EXEC PGM=RPT201,
//            COND=((4,LT,S01JOIN),(4,LT,S04DISB))
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//LOANMST  DD DSN=&DSNPREF..LOAN.MASTER,DISP=SHR
//RPT201   DD DSN=&DSNPREF..RPT.RPT201,DISP=(NEW,CATLG,DELETE),
//            SPACE=(TRK,(10,5),RLSE),
//            DCB=(RECFM=FBA,LRECL=133,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//*
//*===================================================================*
//* STEP 08: COLLECTIONS & OVERDUE AGEING REPORT (RPT202)             *
//* Generates 133-character carriage-control report of outstanding    *
//* balances, overdue aging, penal charges, and asset classification. *
//*===================================================================*
//S08RPT2  EXEC PGM=RPT202,
//            COND=((4,LT,S01JOIN),(4,LT,S04DISB))
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//LOANMST  DD DSN=&DSNPREF..LOAN.MASTER,DISP=SHR
//RPT202   DD DSN=&DSNPREF..RPT.RPT202,DISP=(NEW,CATLG,DELETE),
//            SPACE=(TRK,(10,5),RLSE),
//            DCB=(RECFM=FBA,LRECL=133,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//
