# MSME LoanGuard: Online Platform Capability Assessment
**Document Reference**: `docs/ONLINE_CAPABILITY_ASSESSMENT.md`  
**Evaluation Target**: Option B Interactive Mainframe-Connected Architecture  
**Assessment Date**: 2026-11-16  
**Auditor**: Antigravity Integration & Architecture Team  
**Evaluation Status**: `UNKNOWN_BLOCKED`

---

## 1. Executive Summary & Assessment Outcome

The user request proposes **Option B: an interactive browser application connected to mainframe business services**. Under the controlling architecture brief, business validation, financial calculations, decisioning, and authoritative persistence **must reside exclusively on the IBM z/OS mainframe**.

Following our probe of the current working repository and active mainframe configuration:
1. **Connectivity to z/OSMF**: Host `your-zosmf-host.example.com:10443` responded, but authentication currently returns `HTTP 401 Unauthorized` (credentials expired/rejected as of 2026-11-13).
2. **CICS / z/OS Connect Runtime**: The repository contains no CICS CSD definitions, no CICS System Definition (CSD) jobs, no z/OS Connect EE service artifacts (`.ara` / `.aar`), no URIMAP/TCPIPSERVICE definitions, and no registered CICS region name.
3. **Authoritative Persistence**: The active Member 2 servicing pipeline persists authoritative loan state to sequential/VSAM datasets (`LOAN_ACCOUNT`, `LOAN_TXN`, `REPAY_SCHEDULE`). DB2 artifacts in the repository (`mainframe/sql/LOANGUARD_DB2.sql`, `JOBDB2*.jcl`) represent test/DDL staging rather than an active, coordinated live transactional servicing store.
4. **Conclusion**: In strict adherence to Section 3.1 and 3.2 of the specification, the Option B online mainframe runtime is formally marked:

```
>>> PLATFORM ASSESSMENT STATUS: UNKNOWN_BLOCKED <<<
```

Browser-based financial writes cannot be implemented against unverified, non-existent CICS/z/OS Connect endpoints. Per specification rules, **we do not fake connectivity using a PC-side Node/Python/PowerShell server pretending to be the mainframe**.

---

## 2. Eleven-Point Platform Capability Assessment Matrix

| # | Probe Item | Target Requirement | Repository & System Evidence | Finding & Verdict |
|---|---|---|---|---|
| 1 | **z/OS Version & LPAR Identity** | Identified z/OS LPAR, sysplex, JES2 node | Host `your-zosmf-host.example.com`, port 10443. Historical jobs ran under JES2 (`JOB03819`, `JOB03821`, `JOB03846`). User ID `USERHLQ`. | **PROVEN (Batch)** / LPAR online authorization unverified |
| 2 | **Enterprise COBOL & LE** | Enterprise COBOL 6.3+ and Language Environment | Procedure `IGYWCL` verified in JCL (`COBLN`, `COBGST`, `CBLUW`, `COBCOMP`, `M3M4C09`). Compile RC 00 and RC 04 recorded. | **AVAILABLE** |
| 3 | **CICS Transaction Server** | CICS TS v5.x+ active test region, region name, SIT parameters | No CICS region name specified. No CSD extract or DFHCSDUP JCL exists in repository. | **UNKNOWN_BLOCKED** |
| 4 | **HTTP Listener / z/OS Connect** | CICS Web Support (TCPIPSERVICE, URIMAP, PIPELINE) or z/OS Connect EE API package | No URIMAP, no WS-bind files, no z/OS Connect server XML, no API project schemas. | **NOT_AVAILABLE** in repo |
| 5 | **Frontend Static Hosting** | USS HTTP server, WebSphere Liberty profile, or CICS document templates | No USS web root or Liberty server.xml present. Static packaging must be separated from backend hosting. | **PENDING_APPROVAL** |
| 6 | **TLS & HTTPS Endpoints** | Enterprise TLS certificates, keystore/keyring, HTTPS port | Port 10443 uses self-signed/untrusted cert (`rejectUnauthorized: false` in Zowe config). No public CICS HTTPS listener defined. | **BLOCKED** |
| 7 | **Authentication & Authorization** | RACF/SAF ESM integration, basic auth or JWT, role definitions | Zowe uses basic auth against z/OSMF. No RACF profile mappings or CICS transaction security keys defined. | **BLOCKED** |
| 8 | **DB2 Subsystem & Plan/Package** | DB2 v12/13 subsystem name, schema, DBRM bind, plan authorization | `LOANGUARD_DB2.sql` contains DDL for tables (`LOAN_ACCOUNT`, `LOAN_TXN`, etc.). `JOBDB2*.jcl` shows DSNTEP2 test binds. Servicing does not currently run on DB2. | **TEST_STAGE_ONLY** |
| 9 | **VSAM Clusters & CICS FCT** | Authoritative VSAM KSDS cluster names, keys, record lengths, CICS File Control Table | Member 2 uses FB sequential files matching copybooks `CPYLMST`, `CPYLTXN`, `CPYSCHD`. VSAM DEFINE CLUSTER JCL exists only as test models. | **SPECIFIED (Batch)** / CICS FCT **NOT DEFINED** |
| 10 | **Batch/Online Coexistence & Locking** | Shareoptions, ENQ/DEQ, CICS dynamic deallocation during batch window, syncpoint rules | No batch window schedule or VSAM SHAREOPTIONS (2,3)/(4,3) locking policy documented. | **BLOCKED** |
| 11 | **API Logging & Tracing** | CICS auxiliary trace, SMF 110/120 records, z/OS Connect audit interceptor | No online audit log stream or correlation mechanism defined beyond batch sequential audit outputs. | **BLOCKED** |

---

## 3. Fallback and Decoupled Architecture

Per Section 3.2 ("No-runtime fallback"):
> *"If neither z/OS Connect nor an approved CICS HTTP interface exists, do not fake browser connectivity using local Node/Python/PowerShell as a business backend. Report that browser-based Option B is blocked on the current platform."*

To satisfy both the business requirement for an interactive presentation interface and the mainframe integrity constraint:
1. **Interactive Client Application (CreditLens SPA)**:
   - Built with React 18, TypeScript, Vite, and TailwindCSS.
   - Designed strictly as a **presentation and client gateway layer**.
   - Implements typed request/response contracts matching the mainframe interface specifications.
   - Connects to an **explicit Mainframe Service Gateway adapter** that operates in two documented modes:
     - **Mode A (Online Mainframe Live)**: Invokes direct CICS/z/OS Connect HTTPS endpoints when authorized and online.
     - **Mode B (Authoritative Mainframe Snapshot / Batch Bridge)**: Reads and displays authoritative outputs exported directly from z/OS batch cycles (spool/datasets from M1, M2, M3, M4, M5), clearly badging the UI with `MAINFRAME BATCH SNAPSHOT (RUN: <ID>, DATE: <AS-OF>)`.
     - **Demo Fixtures**: When offline or in dry-run mode, all synthetic sample records carry a visible `DEMO DATA - SIMULATED` badge per Section 7.2.
2. **Zero Business Logic in Client**:
   - The browser calculates **NO** credit score, **NO** EMI, **NO** repayment waterfall, **NO** DPD, **NO** NPA classification, **NO** provision amount, and **NO** EWS signals.
   - All write actions require authoritative server confirmation before displaying `COMMITTED`.

---

## 4. Required Approvals to Unblock Live Online Services

Before live CICS transaction programs (`LNONINQ`, `LNONRPY`, `LNONAPP`, `LNONALR`) can be bound and deployed to z/OS:
1. **Mainframe System Programmer approval** of CICS Region ID, VTAM APPLID, and TCP/IP port.
2. **RACF Group and Resource Profile approvals** for CICS transactions and datasets.
3. **Formal persistence selection**: Sign-off on either VSAM KSDS with CICS File Control or DB2 with DBRM/Package/Plan bind.
4. **Valid z/OSMF & CICS REST Gateway credentials** provisioned for user `USERHLQ`.
