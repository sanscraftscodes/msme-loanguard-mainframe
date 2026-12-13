//JOBRPT2  JOB (ACCT),'M2 REPORTS',CLASS=A,MSGCLASS=X,NOTIFY=&SYSUID
//*===================================================================*
//* MSME LOANGUARD - TEST JOB: JOBRPT2                                *
//* ACCEPTANCE SUITE E: PORTFOLIO & OVERDUE REPORTING                 *
//* PROGRAMS: RPT201, RPT202                                          *
//*===================================================================*
//* SCENARIOS VERIFIED:                                               *
//*   RPT201: Portfolio & Disbursement Register (133-col line report) *
//*           Verifies total active loans, total disbursed principal, *
//*           and total collateral valuations.                        *
//*   RPT202: Collections & Overdue Ageing Report                     *
//*           Verifies outstanding balance, overdue principal,        *
//*           overdue interest, penal charges, DPD, asset class.      *
//* Expected RC: 0 (Both reports format cleanly)                      *
//*===================================================================*
//         SET HLQ=&SYSUID
//         SET DSNPREF=&HLQ..LNGUARD
//         SET LOADLIB=&HLQ..LOAD
//*
//S01RPT1  EXEC PGM=RPT201
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//LOANMST  DD DSN=&DSNPREF..LOAN.MASTER,DISP=SHR
//RPT201   DD DSN=&DSNPREF..RPT.RPT201,DISP=(NEW,CATLG,DELETE),
//            SPACE=(TRK,(5,2),RLSE),
//            DCB=(RECFM=FBA,LRECL=133,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//*
//S02RPT2  EXEC PGM=RPT202,COND=(0,NE,S01RPT1)
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//LOANMST  DD DSN=&DSNPREF..LOAN.MASTER,DISP=SHR
//RPT202   DD DSN=&DSNPREF..RPT.RPT202,DISP=(NEW,CATLG,DELETE),
//            SPACE=(TRK,(5,2),RLSE),
//            DCB=(RECFM=FBA,LRECL=133,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//
