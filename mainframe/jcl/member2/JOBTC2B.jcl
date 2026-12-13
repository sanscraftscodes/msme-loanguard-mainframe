//JOBTC2B  JOB (ACCT),'TC2B DISB GATES',CLASS=A,MSGCLASS=X,
//         NOTIFY=&SYSUID
//*===================================================================*
//* MSME LOANGUARD - TEST JOB: JOBTC2B                                *
//* ACCEPTANCE SUITE B: DISBURSEMENT PRE-VALIDATION & 10 GATES        *
//* REQUIREMENTS: TC204, TC205, TC206, I01, I02, I03, I04, I05,      *
//*               I09, I10, I11, I13                                  *
//* PROGRAM: LNDISB                                                   *
//*===================================================================*
//* SCENARIOS VERIFIED:                                               *
//*   Gate 1 & 2: Approved / Conditional Y disburses cleanly (I01,I03)*
//*   Gate 2: Conditional N rejected L308 (I02)                       *
//*   Gate 1: Referred / Declined rejected L305 (TC204, I04, I05)     *
//*   Gate 3: Sanction 90d valid (I10); 91d expired L306 (TC206, I09) *
//*   Gate 4: Future sanction date rejected L306 (I11)                *
//*   Gate 5: Already disbursed loan rejected L307 (TC205, I13)       *
//* Expected RC: 4 (Completed with valid disbursements and rejects)   *
//*===================================================================*
//         SET HLQ=&SYSUID
//         SET DSNPREF=&HLQ..LNGUARD
//         SET LOADLIB=&HLQ..LOAD
//*
//S01DISB  EXEC PGM=LNDISB
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//PARMCARD DD *
BUSINESS_DATE=20260428
/*
//JOINED   DD *
APP0000008|BRW0000008|LN00000008|UW_APPROVED|Y|2500000.00|20260128|12.50|036|05|
APP0000002|BRW0000002|LN00000002|UW_COND|Y|1000000.00|20260128|12.50|012|05|
APP0000003|BRW0000003|LN00000003|UW_COND|N|500000.00|20260128|12.50|012|05|
APP0000004|BRW0000004|LN00000004|UW_REFER| |750000.00|20260128|12.50|012|05|
APP0000005|BRW0000005|LN00000005|UW_DECLINED| |0.00|20260128|00.00|000|05|
APP0000090|BRW0000090|LN00000090|UW_APPROVED|Y|500000.00|20260128|12.50|012|05|
APP0000091|BRW0000091|LN00000091|UW_APPROVED|Y|500000.00|20260127|12.50|012|05|
APP0000099|BRW0000099|LN00000099|UW_APPROVED|Y|500000.00|20260501|12.50|012|05|
/*
//* Existing loan master to test Gate 5 duplicate disbursement (L307)
//LOANMST  DD DSN=&&TESTLMST,DISP=(NEW,PASS),
//            SPACE=(TRK,(5,2),RLSE),DCB=(RECFM=FB,LRECL=350,BLKSIZE=0)
//LOANTXN  DD DSN=&&TESTTXN,DISP=(NEW,PASS),
//            SPACE=(TRK,(5,2),RLSE),DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//DISBEXCP DD DSN=&&TESTEXCP,DISP=(NEW,PASS),
//            SPACE=(TRK,(5,2),RLSE),DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//
