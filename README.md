# MSME LoanGuard

MSME LoanGuard is a five-member IBM z/OS loan-processing project with a React and TypeScript operations dashboard named **CreditLens**. The repository contains COBOL batch programs, JCL and REXX utilities, API contracts, integration scripts, project documentation, and the dashboard.

The mainframe is the intended authority for validation, underwriting, servicing, risk calculations, and persistence. CreditLens is a presentation layer; it must not be treated as a financial calculation engine or a production banking system.

## Follow one account through the system

```mermaid
flowchart TD
    A[Application and GST feeds] --> B[Underwriting]
    B --> C[Loan servicing]
    C --> D[Days past due and asset quality]
    A --> E[Invoice reconciliation]
    E --> F[Supplier risk and credit exposure]
    D --> G[Audit and reporting]
    F --> G
    G --> H[CreditLens snapshot]
```

**Synthetic walkthrough.** Suppose a purchase ledger shows an invoice for INR 10,000 and the corresponding supplier record is missing. Review the invoice exception and any input tax credit at risk. Then check repayment history separately. An invoice discrepancy alone does not establish that a loan is overdue.

To review the implementation, start with the [integration cases](tests/integration/member3-member4-integration-matrix.json), compare the [asset quality cases](tests/member4/test-matrix-m4.json), then inspect the [audit query](mainframe/sql/test_audit_query.sql). Use the local snapshot to demonstrate the UI without connecting to a live mainframe.

## Capabilities

| Member | Area | Examples |
|---|---|---|
| 1 | Application intake and underwriting | Application validation, GST data processing, credit decisions |
| 2 | Loan servicing | Amortization schedules, disbursement, repayment processing, reports |
| 3 | GST reconciliation and supplier risk | Invoice matching, ITC exposure, circular-invoice checks |
| 4 | Asset quality and early warning | DPD classification, provisioning, risk alerts |
| 5 | Audit, reporting, and orchestration | Audit consolidation, portfolio reports, pipeline controls |

CreditLens provides dashboard screens for applications, loans, schedules, reconciliation, supplier risk, asset quality, alerts, audit, jobs, and reports. The interface supports a batch-snapshot development mode and defines contracts for a future online mainframe gateway.

## Architecture and status

- **Mainframe source:** Enterprise COBOL, JCL, REXX, copybooks, and SQL artifacts are under `mainframe/`.
- **Dashboard:** React 18, TypeScript, Vite, and Tailwind CSS are under `dashboard/`.
- **Integration utilities:** PowerShell adapters and batch orchestration scripts are under `integration/`.
- **Contracts and operational documentation:** See `docs/` and `mainframe/api/`.
- **Online CICS/z/OS Connect access:** Not configured as a production service. Live transactions require approved endpoints, authentication, and mainframe-side setup. Local authentication/snapshot behavior is for development only.

## Run the dashboard

Requirements: Node.js 18 or later and npm.

```powershell
cd dashboard
npm install
npm run dev
```

Open the local URL printed by Vite. To create a production build:

```powershell
npm run build
```

The local Vite snapshot adapter can read loan snapshots from the `data/` paths referenced in `dashboard/vite.config.ts`. Real account data is intentionally not included in this repository; use authorized synthetic test fixtures locally.

## Mainframe development

Mainframe source, compile/run JCL, copybooks, schemas, and supporting scripts are organized by member in `mainframe/`, `integration/`, and `tests/`. Review the project contracts and test guidance in `docs/` before running jobs.

Zowe settings are environment-specific. `integration/configs/user-config.example.json` is a sanitized template; create a local `integration/configs/user-config.json` for your authorized environment. Do not put passwords, tokens, private keys, live customer data, or production connection details in Git. Use your organization's approved secure credential store and deployment procedures.

The PowerShell test runners are:

```powershell
.\tests\run-member3-member4-tests.ps1
.\tests\run-member5-tests.ps1
```

Check each test guide for required local tooling and environment setup before running.

## Repository layout

```text
dashboard/       CreditLens web application
data/            Local data workspace; payloads are excluded from Git
docs/            Project contracts, assessments, runbooks, and test guidance
integration/     PowerShell adapters, configuration templates, and scripts
mainframe/       COBOL, copybooks, JCL, REXX, SQL, and API definitions
tests/           Member and integration test runners and matrices
```

## Data and security

This repository intentionally excludes environment files, machine-specific Zowe configuration, loan/application data payloads, generated execution output, dependency folders, and build artifacts. The `.gitignore` rules are a safety net, not a substitute for review: inspect staged files before publishing and never commit customer data or credentials.

This project is not a production-ready banking system. Do not connect it to live financial services or use it to make real lending decisions without formal security, compliance, operational, and platform approval.
