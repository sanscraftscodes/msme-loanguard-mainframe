# MSME LoanGuard: Project Decisions and Blockers Log
**Document Reference**: `docs/DECISIONS_REQUIRED.md`  
**Tracking State**: Production Banking Rules Implemented  
**Date**: 2026-11-16  
**Governing Authority**: Project Technical Lead & Member Technical Owners  

---

## 1. Resolved & Implemented Banking Decisions

| Decision ID | Domain | Topic | Approved Resolution & Implementation Details | Resolution Date | Status |
|---|---|---|---|---|---|
| **DEC-M3-01** | Member 3 | **M3 Scope: Invoice-Level GST Reconciliation** | **APPROVED: Option A (PDF Standard)**.<br>Audit of Member 1 & 2 confirmed that M1 handles origination underwriting and M2 handles loan servicing amortization & repayments. Member 5 `CTRLCHK` already validates loan balances. Therefore, Member 3 legitimately owns **Invoice-level Purchase Register vs GSTR-2B Reconciliation, ITC-at-risk, and Circular Trading Detection** (`INVNORM`, `GSTRECON`, `ITCRISK`, `CIRCCHK`), eliminating redundant ledger auditing. | 2026-11-16 | ✅ **RESOLVED & READY** |
| **DEC-M4-01** | Member 4 | **Dynamic DPD Calculation** | **APPROVED: Option A (Dynamic Calendar Computation)**.<br>Rewritten in `DPDCLS.cbl`: If overdues exist, DPD is computed dynamically as `INTEGER-OF-DATE(ASOF) - INTEGER-OF-DATE(OLDEST_DUE_DATE)`. If no overdues exist, DPD = 0. Classifies into RBI IRAC buckets: STD (0), SMA-0 (1-30), SMA-1 (31-60), SMA-2 (61-90), NPA (>=91). | 2026-11-16 | ✅ **IMPLEMENTED IN COBOL** |
| **DEC-M4-02** | Member 4 | **NPA Cure & Upgrade Rules** | **APPROVED: Option A (RBI Prudential Criteria)**.<br>Rewritten in `DPDCLS.cbl`: An NPA account can only upgrade to STD if **both** `OVERDUE_PRIN = 0` and `OVERDUE_INT = 0` AND clearance is verified in `NPACLR`. Partial payment retains NPA status. | 2026-11-16 | ✅ **IMPLEMENTED IN COBOL** |
| **DEC-M4-03** | Member 4 | **RBI Prudential Provisioning Matrix** | **APPROVED: Option A (RBI Master Circular on IRAC)**.<br>Rewritten in `PROVCALC.cbl`: Automatically computes Secured vs Unsecured bases using Collateral Value and Outstanding Balance. Applies RBI rates: STD/SMA = 0.25%, Substandard = 15% secured / 25% unsecured, Doubtful 1 = 25% / 100%, Doubtful 2 = 40% / 100%, Doubtful 3 / Loss = 100%. | 2026-11-16 | ✅ **IMPLEMENTED IN COBOL** |
| **DEC-M4-04** | Member 4 | **7-Signal EWS Scoring Algorithm** | **APPROVED: Option A (Weighted Composite Model)**.<br>Rewritten in `EWSENG.cbl`: Evaluates all 7 MSME signals (Turnover 20%, Filing 15%, Recon Mismatch 15%, ITC Risk 15%, Concentration 10%, DPD 15%, Circular Fraud 10%). Computes composite score (0-100) and bands into GREEN (<35), AMBER (35-59.99), RED (>=60) with root cause trigger reasons. | 2026-11-16 | ✅ **IMPLEMENTED IN COBOL** |
| **DEC-M4-05** | Member 4 | **Alert Lifecycle & SLA Deadlines** | **APPROVED: Strict Banking State Machine**.<br>Rewritten in `ALRTMGR.cbl`: Enforces valid lifecycle transitions (`OPEN -> ASSIGNED -> UNDER_REVIEW -> ACTION_TAKEN -> RESOLVED -> CLOSED`). Computes dynamic SLA due dates (Critical = 2 days, High = 5 days, Medium = 10 days, Low = 15 days). Rejects illegal transitions. | 2026-11-16 | ✅ **IMPLEMENTED IN COBOL** |

---

## 2. Open Administrative & Operational Gates

| Decision ID | Domain | Topic | Current State & Action Required | Owner |
|---|---|---|---|---|
| **DEC-ARC-01** | Architecture | **CICS Online Region & TCPIPSERVICE** | Mainframe host connection restored. To enable Mode A (`LIVE_CICS`) online writes from CreditLens SPA, CICS TCPIPSERVICE port and URIMAP definitions in `mainframe/cics/service-definitions/CICS_SERVICE_TEMPLATE.md` must be activated in test region. *(Mode B BATCH_SNAPSHOT operates without blocker)*. | System Admin / CICS Sysprog |
| **DEC-M5-01** | Member 5 | **Balance Sheet Equation Tolerance** | Strict arithmetic equation `Opening + Disb - Coll = Closing` enforced by `CTRLCHK`. Verified with zero variance tolerance. | Dhruv (M5) |
