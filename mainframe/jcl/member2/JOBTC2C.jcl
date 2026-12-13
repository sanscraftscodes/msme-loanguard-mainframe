//JOBTC2C  JOB (ACCT),'TC2C REPAY WTRF',CLASS=A,MSGCLASS=X,
//         NOTIFY=&SYSUID
//*===================================================================*
//* MSME LOANGUARD - TEST JOB: JOBTC2C                                *
//* ACCEPTANCE SUITE C: WATERFALL REPAYMENT POSTING & IDEMPOTENCY     *
//* REQUIREMENTS: TC207, TC208, TC209, TC210, TC211, TC212, I14, I15 *
//* PROGRAM: LNREPAY                                                  *
//*===================================================================*
//* SCENARIOS VERIFIED:                                               *
//*   TC207: Exact EMI on due date -> Installment status 'D' (Paid)   *
//*   TC208: Partial payment -> Installment status 'T', interest first*
//*   TC209: Unknown loan ID -> Exception code L301 (I15)             *
//*   TC210: Duplicate payment transaction ID -> Exception L304 (I14)*
//*   TC211: Part-prepayment -> Direct principal reduction            *
//*   TC212: Full foreclosure payment -> Loan closed (status 'CL')    *
//* Expected RC: 4 (Clean postings alongside rejected L301/L304 txns) *
//*===================================================================*
//         SET HLQ=&SYSUID
//         SET DSNPREF=&HLQ..LNGUARD
//         SET LOADLIB=&HLQ..LOAD
//*
//S01RPAY  EXEC PGM=LNREPAY
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//PARMCARD DD *
BUSINESS_DATE=20260305
/*
//* Repayment transactions test stream:
//* 1: Exact EMI for LN00000008 (TC207)
//* 2: Partial payment for LN00000002 (TC208)
//* 3: Unknown loan LN99999999 -> L301 (TC209, I15)
//* 4: Duplicate txn TXN0000000001 -> L304 (TC210, I14)
//* 5: Part-prepayment for LN00000008 (TC211)
//* 6: Foreclosure for LN00000002 (TC212)
//REPAYFD  DD *
TXN0000000001|LN00000008|20260305|83634.07|EMI
TXN0000000002|LN00000002|20260305|40000.00|PART
TXN0000000099|LN99999999|20260305|50000.00|EMI
TXN0000000001|LN00000008|20260305|83634.07|EMI
TXN0000000005|LN00000008|20260310|200000.00|PREP
TXN0000000006|LN00000002|20260315|960000.00|FORE
/*
//LOANMST  DD DSN=&&TESTLMST,DISP=(NEW,PASS),
//            SPACE=(TRK,(5,2),RLSE),DCB=(RECFM=FB,LRECL=350,BLKSIZE=0)
//SCHEDULE DD DSN=&&TESTSCHD,DISP=(NEW,PASS),
//            SPACE=(TRK,(5,2),RLSE),DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//LOANTXN  DD DSN=&&TESTTXN,DISP=(NEW,PASS),
//            SPACE=(TRK,(5,2),RLSE),DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//REPREJ   DD DSN=&&TESTREJ,DISP=(NEW,PASS),
//            SPACE=(TRK,(2,1),RLSE),DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//
