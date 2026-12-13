# MSME LoanGuard: Member Ownership & Folder Plan
**Document ID**: `docs/MEMBER_OWNERSHIP_AND_FOLDER_PLAN.md`  
**Governing Standard**: Enterprise z/OS Mainframe Modular Ownership  
**Date**: 2026-11-16  
**Auditor**: Antigravity Technical Lead  

---

## 1. Governance & Ownership Matrix

Each of the five team members has strict, isolated code ownership and deliverable accountability. No member may overwrite another member's code, copybooks, or output datasets.

| Member | Name | Subsystem & Functional Scope | COBOL Count | JCL Count | REXX Count | Report Count | Test Count | Viva Count | UI Pages Owned |
|---|---|---|---:|---:|---:|---:|---:|---:|---|
| **Member 1** | Rehan | Intake, GST Ingestion & Credit Underwriting | 4 | 4 | 1 | 2 | 12 | 6 | Applications (`/applications`), Underwriting (`/underwriting`) |
| **Member 2** | Ritika | Mainframe Loan Servicing & Amortization | 4 | 4 | 1 | 2 | 12 | 6 | Loan Book (`/loans`), Schedules (`/schedules`) |
| **Member 3** | Sanskruti | GST Reconciliation & Supplier Risk | 4 | 4 | 1 | 2 | 12 | 6 | GST Reconciliation (`/gst-recon`), Supplier Risk (`/supplier-risk`) |
| **Member 4** | Umesh | Asset Quality, Provisioning & Early Warning | 4 | 4 | 1 | 2 | 12 | 6 | Asset Quality (`/asset-quality`), Early Warning / Alert Workbench (`/early-warning`, `/alert-workbench`) |
| **Member 5** | Dhruv | Audit Consolidation, Master Jobs & Pipeline Controls | 4 | 4 | 1 | 2 | 12 | 6 | Overview (`/`), Job Console (`/jobs`), Audit Trail (`/audit`), Reports Hub (`/reports`) + Dashboard Shell |
| **TOTAL** | | | **20** | **20** | **5** | **10** | **60** | **30** | **15 Screen Views** |

---

## 2. Directory Layout & Organization Plan

```text
MSME-LoanGuard-M1-M2_integrated/
├── data/                                 # Centralized input/output data directory
│   ├── member1/ {input, output}          # M1 synthetic & validated application/GST data
│   ├── member2/ {input, output}          # M2 servicing inputs, ledgers, schedules, reports
│   ├── member3/ {input, output}          # M3 invoice reconciliation & risk outputs
│   ├── member4/ {input, output}          # M4 classification, provision & alert outputs
│   └── member5/ {input, output}          # M5 control registers, audit logs & MIS summaries
│
├── mainframe/                            # Authoritative z/OS Mainframe Sources
│   ├── cobol/
│   │   ├── member1/                      # LNAPPVAL, GSTINCKF, GSTINGST, UWSCORE (+ local variants)
│   │   ├── member2/                      # DATEUTIL, LNJOIN, LNSCHED, LNDISB, LNREPAY, RPT201, RPT202
│   │   ├── member3/                      # INVNORM, GSTRECON, ITCRISK, CIRCCHK (+ M3AUDIT)
│   │   ├── member4/                      # DPDCLS, PROVCALC, EWSENG, ALRTMGR
│   │   └── member5/                      # PARMLOAD, AUDITGEN, RPTGEN, CTRLCHK (+ M5CTRL)
│   ├── copybooks/                        # Shared & member-specific copybooks (CPYLMST, CPYLTXN, etc.)
│   ├── jcl/
│   │   ├── member1/                      # M1 compile & execution decks
│   │   ├── member2/                      # M2 batch servicing decks
│   │   ├── member3/                      # PRCM3K, PRCM3R, PRCM3S, M3ALL
│   │   ├── member4/                      # PRCM4D, PRCM4P, PRCM4E, PRCM4A
│   │   ├── member5/                      # MASTERJB, MASTERMN, PRCM5A, PRCM5C
│   │   └── online/                       # CICS transaction definitions & compile decks
│   ├── rexx/
│   │   ├── ALLOCALL.rexx                 # M1 dataset allocation utility
│   │   ├── SCHDCHK.rexx                  # M2 amortization schedule verification utility
│   │   ├── RECONSUM.rexx                 # M3 reconciliation count check utility
│   │   ├── ASOFSET.rexx                  # M4 as-of date control card generator
│   │   └── RUNBATCH.rexx                 # M5 batch submission, spool polling & archive utility
│   ├── cics/                             # Online transaction definitions & maps (when authorized)
│   └── api/                              # OpenAPI schemas & data exchange definitions
│
├── dashboard/                            # Option B Client Presentation SPA (CreditLens)
│   ├── src/                              # React 18 + TypeScript source code
│   │   ├── components/                   # Navigation, layout, tables, cards, badges
│   │   ├── pages/                        # 15 domain screens mapped to Member 1-5 ownership
│   │   ├── services/                     # Mainframe API client & snapshot bridge
│   │   └── types/                        # Strongly typed contracts matching copybooks
│   ├── public/                           # Static assets, branding, and manifest
│   ├── tests/                            # Client-side presentation & contract unit tests
│   ├── package.json                      # Build scripts (Vite, TypeScript, React)
│   └── vite.config.ts                    # Build & packaging configuration
│
├── docs/                                 # Specifications, contracts & decision logs
│   ├── contracts/                        # PROJECT_CONTRACT_V2.md, INTERFACE_CONTRACT.md
│   ├── decisions/                        # DECISIONS_REQUIRED.md
│   ├── ONLINE_CAPABILITY_ASSESSMENT.md   # Platform runtime audit & status
│   └── M1_M2_SOURCE_ASSESSMENT.md        # Member 1 & 2 source variant assessment
│
├── evidence/                             # z/OS Execution Evidence & Captured JES Spool
│   ├── member1/                          # M1 compiler listings, step RCs, and test logs
│   ├── member2/                          # M2 compiler listings, step RCs, and test logs
│   ├── member3/                          # M3 compiler listings, step RCs, and test logs
│   ├── member4/                          # M4 compiler listings, step RCs, and test logs
│   └── member5/                          # M5 master batch runs, spool, and C1-C10 reports
│
└── tests/                                # Native test runners & assertion suites
    ├── member1/                          # 12 test cases for Member 1
    ├── member2/                          # 12 test cases for Member 2
    ├── member3/                          # 12 test cases for Member 3
    ├── member4/                          # 12 test cases for Member 4
    ├── member5/                          # 12 test cases for Member 5
    └── integration/                      # End-to-end integration test suites
```
