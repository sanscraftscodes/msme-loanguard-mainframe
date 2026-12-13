# MSME LoanGuard: Member 1 & Member 2 Source Variant & Compile Deck Assessment
**Document ID**: `docs/M1_M2_SOURCE_ASSESSMENT.md`  
**Governing Standard**: Enterprise COBOL 6.3+ on z/OS vs GnuCOBOL 3.2+ Local Compatibility  
**Date**: 2026-11-16  
**Auditor**: Antigravity Technical Lead  

---

## 1. Executive Summary

A critical finding of our repository inspection is that `mainframe/cobol/member1/` and `mainframe/cobol/member2/` contain **dual source variants**:
- **Baseline / Standard Variants** (e.g. `LNAPPVAL.cbl`, `GSTINGST.cbl`, `UWSCORE.cbl`, `LNJOIN.cbl`, `LNDISB.cbl`, `LNREPAY.cbl`, `LNSCHED.cbl`): Developed for local GnuCOBOL execution, test harnesses, or free/standard source formats.
- **Enterprise COBOL Target Variants** (marked with `-IBM.cbl` or `_ZOS.cbl`): Formatted with fixed sequence margins (columns 1-6), indicator area (col 7), Area A (cols 8-11), Area B (cols 12-72), external DD names, standard QSAM FB file handling, and Enterprise COBOL compiler intrinsics.

Per Section 2.1 and 2.2 of the brief, **these variants must not be merged blindly or arbitrarily replaced**. The approved mainframe compile decks upload and compile the `-IBM` / `_ZOS` variants.

---

## 2. File-by-File Detailed Assessment

### 2.1 Member 1: Intake & Underwriting

| File Name | Size (Bytes) | Dialect & Format | Production Compile Target | Assessment & Role |
|---|---:|---|---|---|
| `LNAPPVAL-IBM.cbl` | 17,430 | Fixed format (Area A/B), QSAM FB, DD: APPIN/VALOUT/REJOUT | **Target for z/OS `LNAPPVAL-MAINFRAME.jcl`** (Uploaded to `&HLQ..SOURCE(LNAPPVAL)`) | **Approved z/OS Source**: LRECL 300 in, LRECL 500 valid out, LRECL 320 reject out. Contains full V101–V109 validation rules. |
| `LNAPPVAL.cbl` | 13,689 | Free/Standard format, variable line lengths | Local GnuCOBOL / PC-runner | Preserved for local unit testing (`run-member1.ps1`). |
| `GSTINCKF.cbl` | 2,535 | Fixed format, linkage section subprogram | **Target for z/OS `LNAPPVAL-MAINFRAME.jcl`** (Compiled as separate load module `GSTINCHK`) | **Approved z/OS Subprogram**: Pure Modulus-36 checksum calculation using 36-base lookup table. |
| `GSTINCHK.cbl` | 1,957 | Free/Standard format subprogram | Local GnuCOBOL subprogram | Local variant matching `GSTINCKF`. Shared callable algorithm. |
| `GSTINGST-IBM.cbl` | 30,621 | Fixed format, QSAM FB, DD: RAWIN/ENRICH/GSTVAL/GSTREJ/SUMOUT/SUMREJ | **Target for z/OS `GSTINGST-RUN.jcl`** (Uploaded to `&HLQ..SOURCE(GSTINGST)`) | **Approved z/OS Source**: Ingests raw and enriched GST returns, calculates turnover consistency, concentration, and filing regularity. |
| `GSTINGST.cbl` | 20,711 | Standard format | Local GnuCOBOL / PC-runner | Preserved for local unit testing. |
| `UWSCORE_ZOS.cbl` | 64,291 | Fixed format, QSAM FB, DD: UWCTRL/UWAPP/UWGST/UWBRW/UWCAP/UWREL/UWSMA/UWDEC/UWERR/UWAUD | **Target for z/OS `UWSCORE-MAINFRAME.jcl`** (Uploaded to `&HLQ..SOURCE(UWSCORE)`) | **Approved z/OS Source**: 100-point credit scorecard engine. Computes 8 factors, outputs U201–U210 reason codes, sanction limits, and base interest rate. |
| `UWSCORE.cbl` | 54,607 | Standard format | Local GnuCOBOL / PC-runner | Preserved for local testing. |
| `GSTTST.cbl` | 2,451 | Fixed format test harness | Local & Batch unit test driver | Unit test driver for `GSTINCHK`. |
| `HELLOM.cbl` | 167 | Minimal COBOL program | Smoke test | Mainframe environment sanity verification program. |

### 2.2 Member 2: Loan Servicing

| File Name | Size (Bytes) | Dialect & Format | Production Compile Target | Assessment & Role |
|---|---:|---|---|---|
| `DATEUTIL.cbl` | 10,676 | Fixed format, callable subprogram | **Target for z/OS `COBCOMP.jcl` (Step 00)** | **Sole Authoritative Date Routine**: Leap year, day-of-week, days between dates, end-of-month roll. Static include in `LNSCHED`. |
| `LNJOIN_ZOS.cbl` | 24,346 | Fixed format, QSAM FB, DD: APPIN/UWDEC/SANCTN/JOINOUT/REJOUT | **Target for z/OS `COBCOMP.jcl` (Step 01)** | **Approved z/OS Source**: 3-way join of Validated Application, UW Decision, and Sanction Authorization into `CPYJOIN` format. |
| `LNJOIN.cbl` | 18,176 | Standard format | Local GnuCOBOL / PC-runner | Local pipeline variant. |
| `LNSCHED_ZOS.cbl` | 14,799 | Fixed format, QSAM FB, DD: JOININ/SCHEDOUT | **Target for z/OS `COBCOMP.jcl` (Step 02)** | **Approved z/OS Source**: Reducing-balance EMI amortization schedule generator. Calls `DATEUTIL`. Absorbs rounding residual on final installment. |
| `LNSCHED.cbl` | 12,774 | Standard format | Local GnuCOBOL / PC-runner | Local pipeline variant. |
| `LNDISB_ZOS.cbl` | 21,381 | Fixed format, QSAM FB, DD: JOININ/COLLAT/LOANOUT/DISBEXCP | **Target for z/OS `COBCOMP.jcl` (Step 03)** | **Approved z/OS Source**: 10-gate loan disbursement engine. Creates initial `LOAN_ACCOUNT` (26 fields) and rejects to `DISB_EXCEPTIONS`. |
| `LNDISB.cbl` | 19,643 | Standard format | Local GnuCOBOL / PC-runner | Local pipeline variant. |
| `LNREPAY_ZOS.cbl` | 34,993 | Fixed format, QSAM FB, DD: REPAYIN/LOANIN/LOANOUT/TXNOUT/REJOUT | **Target for z/OS `COBCOMP.jcl` (Step 04)** | **Approved z/OS Source**: Waterfall repayment posting (Penalty -> Interest -> Principal). Enforces duplicate transaction checks (L304/L304C). |
| `LNREPAY.cbl` | 28,637 | Standard format | Local GnuCOBOL / PC-runner | Local pipeline variant. |
| `RPT201_ZOS.cbl` | 8,889 | Fixed format, 132-col report | **Target for z/OS `COBCOMP.jcl` (Step 05)** | Portfolio Register report generator. |
| `RPT201.cbl` | 6,755 | Standard format | Local GnuCOBOL / PC-runner | Local report generator. |
| `RPT202_ZOS.cbl` | 9,615 | Fixed format, 132-col report | **Target for z/OS `COBCOMP.jcl` (Step 06)** | Collections & Overdue Aging report generator. |
| `RPT202.cbl` | 7,211 | Standard format | Local GnuCOBOL / PC-runner | Local report generator. |
| `LNAUDIT_ZOS.cbl` | 7,870 | Fixed format, audit emitter | Target for z/OS audit compilation | Servicing audit event formatting module. |

---

## 3. Preservation & Compile Guard Policy

1. **Strict Preservation**: Neither the baseline files nor the z/OS target files will be modified, renamed, or reformatted.
2. **Compile Deck Verification**: Compile JCL decks (`COBCOMP.jcl`, `LNAPPVAL-MAINFRAME.jcl`, `GSTINGST-RUN.jcl`, `UWSCORE-MAINFRAME.jcl`) reference the approved z/OS member names.
3. **No Mixed Inclusions**: In z/OS compiles, `DATEUTIL` is compiled first to `&LOADLIB(DATEUTIL)` and explicitly bound via binder `INCLUDE` control statements in `LNSCHED` link-edit steps.
