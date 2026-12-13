//COBCOMP  JOB (ACCT),'COMPILE M2 COBOL',CLASS=A,MSGCLASS=X,
//             NOTIFY=&SYSUID
/*JOBPARM LINES=100
//*===================================================================*
//* MSME LOANGUARD - MEMBER 2 COBOL COMPILE AND LINK-EDIT JCL         *
//* SITE PROCEDURE: IGYWCL (ENTERPRISE COBOL COMPILER & LINK-EDIT)    *
//* VERIFIED AGAINST EXISTING WORKING JCL: &SYSUID..JCL(A5RUN, JCL2)   *
//* COMPILER AND BINDER BEHAVIOR AUDIT:                               *
//*   1. COBOL step compiles source; sets RC (0=clean, 4=warn, 8=err).*
//*   2. Built-in IGYWCL condition (COND=(8,LE,COBOL)) skips LKED on  *
//*      compilation error, preventing corrupt module binding.        *
//*   3. DISP=SHR on LKED.SYSLMOD permits shared dataset allocation; *
//*      it DOES NOT prevent member replacement if LKED runs.         *
//*      Operator must review JES MAXCC <= 4 before running PRCM2PRD. *
//*   4. DATEUTIL statically resolved via LKED.LOADLIB INCLUDE in     *
//*      LNSCHED step; /*JOBPARM LINES=100 prevents JES2 S722 abend.   *
//*===================================================================*
//         EXPORT SYMLIST=*
//         SET HLQ=&SYSUID
//         SET SRCLIB=&HLQ..SOURCE
//         SET LOADLIB=&HLQ..LOAD
//*
//*-------------------------------------------------------------------*
//* STEP 00: COMPILE AND LINK DATEUTIL (DATE UTILITY SUBPROGRAM)      *
//*-------------------------------------------------------------------*
//CBLDATE  EXEC IGYWCL
//COBOL.SYSIN  DD DISP=SHR,DSN=&SRCLIB(DATEUTIL)
//LKED.SYSLMOD DD DISP=SHR,DSN=&LOADLIB(DATEUTIL)
//*
//*-------------------------------------------------------------------*
//* STEP 01: COMPILE AND LINK LNJOIN (APPLICATION/DECISION/SANCTION)   *
//*-------------------------------------------------------------------*
//CBLJOIN  EXEC IGYWCL
//COBOL.SYSIN  DD DISP=SHR,DSN=&SRCLIB(LNJOIN)
//LKED.SYSLMOD DD DISP=SHR,DSN=&LOADLIB(LNJOIN)
//*
//*-------------------------------------------------------------------*
//* STEP 02: COMPILE AND LINK LNSCHED (AMORTIZATION SCHEDULE ENGINE)  *
//*-------------------------------------------------------------------*
//CBLSCHD  EXEC IGYWCL
//COBOL.SYSIN  DD DISP=SHR,DSN=&SRCLIB(LNSCHED)
//LKED.SYSLMOD DD DISP=SHR,DSN=&LOADLIB(LNSCHED)
//LKED.LOADLIB DD DISP=SHR,DSN=&LOADLIB
//LKED.SYSIN   DD *
  INCLUDE LOADLIB(DATEUTIL)
/*
//*
//*-------------------------------------------------------------------*
//* STEP 03: COMPILE AND LINK LNDISB (10-GATE LOAN DISBURSEMENT)       *
//*-------------------------------------------------------------------*
//CBLDISB  EXEC IGYWCL
//COBOL.SYSIN  DD DISP=SHR,DSN=&SRCLIB(LNDISB)
//LKED.SYSLMOD DD DISP=SHR,DSN=&LOADLIB(LNDISB)
//*
//*-------------------------------------------------------------------*
//* STEP 04: COMPILE AND LINK LNREPAY (WATERFALL REPAYMENT POSTING)   *
//*-------------------------------------------------------------------*
//CBLRPAY  EXEC IGYWCL
//COBOL.SYSIN  DD DISP=SHR,DSN=&SRCLIB(LNREPAY)
//LKED.SYSLMOD DD DISP=SHR,DSN=&LOADLIB(LNREPAY)
//*
//*-------------------------------------------------------------------*
//* STEP 05: COMPILE AND LINK RPT201 (PORTFOLIO REGISTER REPORT)      *
//*-------------------------------------------------------------------*
//CBLRPT1  EXEC IGYWCL
//COBOL.SYSIN  DD DISP=SHR,DSN=&SRCLIB(RPT201)
//LKED.SYSLMOD DD DISP=SHR,DSN=&LOADLIB(RPT201)
//*
//*-------------------------------------------------------------------*
//* STEP 06: COMPILE AND LINK RPT202 (COLLECTIONS AGING REPORT)       *
//*-------------------------------------------------------------------*
//CBLRPT2  EXEC IGYWCL
//COBOL.SYSIN  DD DISP=SHR,DSN=&SRCLIB(RPT202)
//LKED.SYSLMOD DD DISP=SHR,DSN=&LOADLIB(RPT202)
//*
//
