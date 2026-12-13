# MSME LoanGuard: Project Contract & Interface Specification (Version 2.0)
**Document ID**: `docs/contracts/PROJECT_CONTRACT_V2.md`  
**Governing Baseline**: Scope Extension: Option B Interactive Browser Connected to Mainframe Services  
**Effective Date**: 2026-11-16  
**Status**: APPROVED BASELINE & INTERFACE CONTRACT  

---

## 1. Project Objective & Scope Delineation

### 1.1 Original Mainframe Batch Scope (Mainframe v2.pdf)
The original MSME LoanGuard implementation is an enterprise IBM z/OS mainframe batch system built on Enterprise COBOL, JCL, DFSORT, DB2/VSAM, and REXX. It encompasses:
- **Member 1 (Intake & Underwriting)**: Application validation, Modulus-36 GSTIN verification, GST filing analytics, and 100-point scorecard credit underwriting.
- **Member 2 (Loan Servicing)**: Reducing-balance amortization schedule calculation, 10-gate disbursement engine, waterfall repayment posting, and daily portfolio accounting registers.
- **Member 3 (GST Invoice Reconciliation & Risk)**: Invoice-level matching of GSTR-2B against Purchase Registers, ITC-at-risk determination, supplier risk analysis, and reciprocal/circular invoicing detection.
- **Member 4 (Asset Quality, Provisioning & Early Warning)**: DPD calculation, IRAC loan asset classification (STD, SMA-0, SMA-1, SMA-2, NPA), prudential provisioning, 7-signal EWS risk engine, and alert lifecycle management.
- **Member 5 (Audit, Reports, Master Orchestration & Control)**: Parameter master loading, audit trail consolidation, executive portfolio MIS reports, master batch orchestration (`MASTERJB` daily, `MASTERMN` monthly), and C1–C10 end-to-end pipeline integrity control checks.

### 1.2 Option B Scope Extension (Interactive Mainframe Services)
Option B is a deliberate scope extension providing an interactive browser application (**CreditLens SPA**) connected directly to mainframe business services:
- **Mainframe-Led Primacy**: All authoritative business validation, calculations, decisions, and data persistence remain exclusively on the IBM z/OS mainframe.
- **Zero Client-Side Business Processing**: The browser client does NOT calculate EMI, credit scores, repayments, DPD, asset classification, provisions, or EWS risk scores.
- **Presentation Layer Only**: The frontend SPA (React + TypeScript) serves strictly as an operational user interface to query mainframe data, submit transactions, and monitor job cycles.
- **No PC-Side Shadow Engine**: PowerShell, Python, Node.js, and local databases are strictly prohibited from serving as financial calculation engines.

---

## 2. Core Architecture & Persistence Contract

### 2.1 Technology Stack & Responsibilities
- **COBOL (IBM Enterprise COBOL 6.3+)**: Authoritative validation, calculations, transactions, decisions, and persistence updates.
- **JCL & PROCs**: Batch orchestration, step dependency management, return-code (`RC 0/4/8/12`) handling, and dataset lifecycles.
- **DFSORT**: High-performance key preparation, record sorting, and dataset joins.
- **REXX**: Operational automation only (allocations, count checks, spool fetching, JCL submissions); strictly zero business logic.
- **Authoritative Persistence**: Single source of truth. VSAM KSDS cluster files managed via CICS File Control and QSAM batch datasets. (DB2 tables reserved for audit staging and future migration).
- **Client Presentation**: React 18 / TypeScript SPA communicating via versioned JSON schemas over HTTPS.

### 2.2 System Architecture Diagram

```mermaid
flowchart TD
    subgraph ClientLayer ["Client Presentation Layer (Browser SPA)"]
        UI["CreditLens Interactive SPA\n(React 18 + TypeScript)"]
        State["Client State & Idempotency Key Gen"]
    end

    subgraph GatewayLayer ["Mainframe Service Gateway"]
        GW["API Gateway / z/OSMF / CICS Web Support\n(HTTPS / Port 10443)"]
        Auth["RACF / SAF Identity & Role Auth"]
        Val["Request Validation & Idempotency Cache"]
    end

    subgraph OnlineMainframe ["Mainframe Online Services (CICS TS)"]
        LNONAPP["LNONAPP: Application Service"]
        LNONINQ["LNONINQ: Loan & Schedule Inquiry"]
        LNONRPY["LNONRPY: Repayment Posting Service"]
        LNONALR["LNONALR: Alert Workbench Service"]
    end

    subgraph BatchMainframe ["Mainframe Batch Core (JCL / DFSORT / COBOL)"]
        M1["Member 1: LNAPPVAL / UWSCORE / GSTINGST"]
        M2["Member 2: LNJOIN / LNSCHED / LNDISB / LNREPAY"]
        M3["Member 3: INVNORM / GSTRECON / ITCRISK / CIRCCHK"]
        M4["Member 4: DPDCLS / PROVCALC / EWSENG / ALRTMGR"]
        M5["Member 5: PARMLOAD / AUDITGEN / RPTGEN / CTRLCHK"]
    end

    subgraph Persistence ["Authoritative Persistence (VSAM / Datasets)"]
        VSAM_LOAN["VSAM KSDS: LOAN_ACCOUNT"]
        VSAM_SCHD["VSAM KSDS: REPAY_SCHEDULE"]
        VSAM_TXN["VSAM KSDS: LOAN_TXN"]
        VSAM_ALRT["VSAM KSDS: ALERT_MASTER"]
        AUDIT_DS["Consolidated Audit Trail"]
    end

    UI -->|HTTPS JSON Request| GW
    GW --> Auth
    Auth --> Val
    Val -->|EXEC CICS LINK| OnlineMainframe

    LNONINQ -->|READ / BROWSE| VSAM_LOAN
    LNONINQ -->|READ / BROWSE| VSAM_SCHD
    LNONRPY -->|READ UPDATE / REWRITE| VSAM_LOAN
    LNONRPY -->|WRITE JOURNAL| VSAM_TXN
    LNONRPY -->|REWRITE| VSAM_SCHD
    LNONRPY -->|EMIT AUDIT| AUDIT_DS

    BatchMainframe -->|Daily / Monthly Processing| Persistence
```

---

## 3. Data Flow & Transaction Sequences

### 3.1 Online Repayment Posting Sequence

```mermaid
sequenceDiagram
    autonumber
    actor User as Bank Loan Officer
    participant Browser as CreditLens SPA
    participant Gateway as Mainframe Gateway (HTTPS)
    participant CICS as CICS COBOL (LNONRPY)
    participant COBOL as LNREPAY Engine
    participant Store as VSAM File Control
    participant Audit as Audit Subsystem

    User->>Browser: Enter Repayment (Loan, Amount, Ref)
    Browser->>Browser: Generate Client Request ID
    Browser->>Gateway: POST /api/v1/repayments (RequestId, LoanId, Amount, Date)
    Gateway->>Gateway: Verify Bearer Token & RACF Role
    Gateway->>Gateway: Check Idempotency Key Cache
    alt Duplicate Request ID with Identical Payload
        Gateway-->>Browser: Return Cached Response (No Reposting)
    else Conflicting Request ID
        Gateway-->>Browser: Reject with HTTP 409 CONFLICT
    end

    Gateway->>CICS: Dispatch LNONRPY Container / Commarea
    CICS->>Store: READ with Record Lock (ENQ on LOAN_ID)
    CICS->>COBOL: Call Repayment Waterfall Logic
    COBOL->>COBOL: Allocate: Penalty -> Interest -> Principal
    COBOL->>COBOL: Recalculate Outstanding & Overdue Balance
    CICS->>Store: REWRITE LOAN_ACCOUNT
    CICS->>Store: WRITE LOAN_TXN Record
    CICS->>Store: REWRITE Updated REPAY_SCHEDULE Rows
    CICS->>Audit: WRITE AUDIT EVENT (User, Loan, Txn, Allocation)
    CICS->>Store: EXEC CICS SYNCPOINT (Commit)
    CICS-->>Gateway: Response: COMMITTED, TxnId, Allocations, New Balance
    Gateway-->>Browser: HTTP 200 OK + Authoritative Confirmation
    Browser-->>User: Display Receipt & Updated Account Summary
```

---

## 4. Deliverable Matrix: 20 COBOL Programs & 20 Logical Entities

| Member | Program ID | Source Type | Function / Business Capability | Primary Input Entity | Primary Output Entity | Owner |
|---|---|---|---|---|---|---|
| **M1** | `LNAPPVAL` | Batch COBOL | Application validation (V101–V109), PAN match | `APPIN` | `VALOUT`, `REJOUT` | Rehan |
| **M1** | `GSTINCHK` | Subprogram | Modulus-36 GSTIN checksum validation | `GSTIN` (15-char) | Status (`V`/`I`) | Rehan |
| **M1** | `GSTINGST` | Batch COBOL | GST return ingestion, metrics & filing check | `GSTRAW`, `GSTENRCH` | `GST-SUMMARY` | Rehan |
| **M1** | `UWSCORE` | Batch COBOL | 100-point credit underwriting & reason codes | `VALOUT`, `GST-SUMMARY` | `UW-DECISION`, `SANCTION` | Rehan |
| **M2** | `LNJOIN` | Batch COBOL | 3-way dataset join (App, UW, Sanction) | `VALOUT`, `UW-DEC`, `SANCT` | `JOIN-OUTPUT` | Ritika |
| **M2** | `LNSCHED` | Batch COBOL | Reducing-balance schedule & residual rounding | `JOIN-OUTPUT` | `REPAY_SCHEDULE` | Ritika |
| **M2** | `LNDISB` | Batch COBOL | 10-gate disbursement engine & account creation | `JOIN-OUTPUT`, `COLLATERAL` | `LOAN_ACCOUNT`, `DISB_EXCP` | Ritika |
| **M2** | `LNREPAY` | Batch COBOL | Waterfall repayment posting & overdue rolls | `repay-feed`, `LOAN_ACCOUNT` | `LOAN_TXN`, `REPAY_REJECT` | Ritika |
| **M3** | `INVNORM` | Batch COBOL | GST invoice number & reference normalization | Raw Purchase Register | Normalized PR | Sanskruti |
| **M3** | `GSTRECON`| Batch COBOL | GSTR-2B vs PR 2-pass matching (46-byte key) | Normalized PR, GSTR-2B | `RECON_RESULT` | Sanskruti |
| **M3** | `ITCRISK`  | Batch COBOL | Hard ITC exposure & supplier risk scoring | `RECON_RESULT` | `SUPPLIER_RISK` | Sanskruti |
| **M3** | `CIRCCHK`  | Batch COBOL | Reciprocal invoicing & circular trade detection | Match Ledger | `CIRCULAR_FLAGS` | Sanskruti |
| **M4** | `DPDCLS`   | Batch COBOL | DPD calculation & IRAC asset classification | `LOAN_ACCOUNT`, Date | `DPD_CLASSIFICATION_SNAP`| Umesh |
| **M4** | `PROVCALC` | Batch COBOL | Prudential provisioning & doubtful tiers | `DPD_CLASSIFICATION_SNAP` | `PROVISION_LEDGER` | Umesh |
| **M4** | `EWSENG`   | Batch COBOL | 7-signal Early Warning risk scoring engine | M1, M2, M3 risk feeds | `EWS_SCORE_HIST` | Umesh |
| **M4** | `ALRTMGR`  | Batch COBOL | Alert lifecycle, escalation & S906 enforcement | Risk events, Alert DB | `ALERT_MASTER_HIST` | Umesh |
| **M5** | `PARMLOAD` | Batch COBOL | Business date & parameter master ingestion | Parameter card, S903 | `PARAM_MASTER` | Dhruv |
| **M5** | `AUDITGEN` | Batch COBOL | Multi-member audit log merge & consolidation | Member audit streams | `CONSOLIDATED_AUDIT_LOG` | Dhruv |
| **M5** | `RPTGEN`   | Batch COBOL | Portfolio MIS & 132-column report formatter | Servicing / Risk ledgers| `RPT501`, `RPT502` | Dhruv |
| **M5** | `CTRLCHK`  | Batch COBOL | End-to-end C1–C10 pipeline integrity controls | All member output registers| `CONTROL_REGISTER` | Dhruv |

---

## 5. Interface Map & Data Dictionary

### 5.1 Member 2 to Member 4 Handoff (`LOAN_ACCOUNT`)
- **Format**: Pipe-delimited FB 512 / Sequential or VSAM KSDS.
- **Record Layout (26 fields)**:
  `LOAN_ID(10) | BORROWER_ID(10) | APP_ID(10) | PROD_CODE(4) | SANCTION_AMT(13.2) | DISBURSED_AMT(13.2) | OUTSTANDING_PRIN(13.2) | OVERDUE_PRIN(13.2) | OVERDUE_INT(13.2) | PENAL_DUE(13.2) | ROI(5.2) | TENURE(3) | EMI_AMT(11.2) | EMI_DAY(2) | DISB_DATE(8) | FIRST_EMI_DATE(8) | MATURITY_DATE(8) | STATUS(10) | SECURED(1) | COLLATERAL_VAL(13.2) | LAST_PAID_DATE(8) | OLDEST_DUE_DATE(8) | DPD(3) | CLASS(4) | CLASS_DATE(8) | NPA_DATE(8)`

### 5.2 Member 2 Repayment Transaction Handoff (`LOAN_TXN`)
- **Record Layout (10 fields)**:
  `TXN_ID(12) | LOAN_ID(10) | TXN_DATE(8) | TXN_TYPE(4) | TXN_AMT(13.2) | PRIN_AMT(13.2) | INT_AMT(13.2) | PENAL_AMT(13.2) | STATUS(10) | DESCRIPTION(40)`

### 5.3 Member 2 Amortization Schedule Handoff (`REPAY_SCHEDULE`)
- **Record Layout (11 fields)**:
  `LOAN_ID(10) | INSTAL_NO(3) | DUE_DATE(8) | OPEN_PRIN(13.2) | EMI_AMT(11.2) | PRIN_COMP(11.2) | INT_COMP(11.2) | PAID_AMT(13.2) | PAID_DATE(8) | STATUS(10) | CLOSE_PRIN(13.2)`

### 5.4 Member 3 Reconciliation Handoff (`RECON_RESULT`)
- **Record Layout (12 fields)**:
  `RECON_ID(12) | BORROWER_GSTIN(15) | SUPPLIER_GSTIN(15) | INV_NUM(16) | INV_DATE(8) | TAXABLE_VAL(13.2) | TAX_AMT(13.2) | ITC_AMT(13.2) | MATCH_STATUS(12) | DAYS_DIFF(3) | ITC_AT_RISK(13.2) | REASON_CODE(6)`
  - `MATCH_STATUS` values: `MATCHED`, `VAL_MISMATCH`, `PRD_MISMATCH`, `MISSING_2B`, `MISSING_PR`, `PROBABLE_MATCH`, `DUPLICATE`

### 5.5 Member 4 Asset Classification & Provision Ledger (`M4_CLASSIFICATION` & `M4_PROVISIONS`)
- **Classification Layout (8 fields)**:
  `AS_OF_DATE(8) | LOAN_ID(10) | BORROWER_ID(10) | DPD(3) | ASSET_CLASS(6) | PREV_CLASS(6) | CLASS_DATE(8) | NPA_REASON(20)`
- **Provision Ledger Layout (9 fields)**:
  `AS_OF_DATE(8) | LOAN_ID(10) | ASSET_CLASS(6) | OUTSTANDING_PRIN(13.2) | SECURED_AMT(13.2) | UNSECURED_AMT(13.2) | PROV_RATE(5.2) | PROV_AMOUNT(13.2) | POLICY_VER(6)`

### 5.6 Member 5 Audit Event Contract (`AUDIT_EVENT`)
- **Record Layout (10 fields)**:
  `EVENT_TIMESTAMP(19) | REQUEST_ID(36) | USER_ID(8) | MEMBER_ID(2) | PROGRAM_ID(8) | OPERATION(16) | BUSINESS_KEY(20) | BEFORE_STATUS(10) | AFTER_STATUS(10) | RETURN_CODE(4)`

---

## 6. Online API Service Catalog & JSON Specifications

### 6.1 Repayment Request Transport
```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "RepaymentPostingRequest",
  "type": "object",
  "required": ["requestId", "loanId", "transactionId", "paymentDate", "amount", "paymentReference"],
  "properties": {
    "requestId": { "type": "string", "format": "uuid" },
    "loanId": { "type": "string", "pattern": "^LN[0-9]{8}$" },
    "transactionId": { "type": "string", "maxLength": 16 },
    "paymentDate": { "type": "string", "pattern": "^[0-9]{4}-[0-9]{2}-[0-9]{2}$" },
    "amount": { "type": "string", "pattern": "^[0-9]+\\.[0-9]{2}$" },
    "paymentReference": { "type": "string", "maxLength": 30 }
  }
}
```

### 6.2 Repayment Response Transport
```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "RepaymentPostingResponse",
  "type": "object",
  "required": ["requestId", "transactionStatus", "transactionId", "receiptReference", "allocation", "outstandingPrincipal"],
  "properties": {
    "requestId": { "type": "string" },
    "transactionStatus": { "type": "string", "enum": ["COMMITTED", "REJECTED", "PENDING"] },
    "transactionId": { "type": "string" },
    "receiptReference": { "type": "string" },
    "allocation": {
      "type": "object",
      "required": ["penalty", "interest", "principal"],
      "properties": {
        "penalty": { "type": "string" },
        "interest": { "type": "string" },
        "principal": { "type": "string" }
      }
    },
    "outstandingPrincipal": { "type": "string" },
    "errorCode": { "type": ["string", "null"] }
  }
}
```

---

## 7. Operational Coexistence & Concurrency Rules

1. **Batch Window Exclusive Locking**: During `MASTERJB` execution (23:00 - 02:00), online write operations receive `HTTP 503 Service Unavailable: Batch Window Active`.
2. **Online Record Locking**: Any online transaction updating `LOAN_ACCOUNT` acquires a CICS `READ UPDATE` lock to prevent race conditions.
3. **Idempotency Guarantee**: Every write contains a client `requestId`. Reposting the identical request ID returns the prior authoritative result without re-executing the financial waterfall.
4. **Disbursement Maker-Checker**: Disbursement creation sets status `PENDING_APPROVAL`; a separate checker authorization is required before loan activation.
