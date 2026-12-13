# Member 5 interim handover and verification

## Status

**INTERIM HANDOVER — DEVELOPMENT/TEST CONTROLS AVAILABLE; PRODUCTION GATES BLOCKED.**

Member 5 adds portfolio-level controls for the validated M3/M4 outputs. It does not repair or reinterpret blocked upstream outputs. Its status must remain blocked until the project owner approves the relevant accounting, risk, and operational policies.

## Member 5 deliverables

- `mainframe/cobol/member5/M5CTRL.cbl` — counts M3/M4 outputs, verifies the M3 reconciliation marker, checks validated-loan/classification count parity, and writes a control summary and exception register. It always reports `INTERIM_BLOCKED` and returns RC 4 until production gates are approved.
- `mainframe/jcl/member5/M5C113.jcl` — compiles M5CTRL with the site's `IGYWCL` procedure into the isolated M3/M4 test load library.
- `mainframe/jcl/member5/M5R113.jcl` — runs controls against an M3 run and a separate M4 run; writes unique M5 summary/exception outputs.
- `mainframe/jcl/member5/PIPEM5T.jcl` — runs the full M3→M4→M5 fixture pipeline in a single job using a fresh run qualifier.
- `integration/scripts/LoanGuard.Member5.psm1` and `run-member5-control.ps1` — corresponding local evidence/control report.
- `tests/run-member5-tests.ps1` — validates blocked-gate preservation and loan/classification mismatch detection.

The M5 control program only counts records and checks control totals/status markers. It does not calculate balances, approve provisions, generate EWS scores, persist alert state, or promote datasets.

## Local verification

From the project root:

```powershell
.\tests\run-member3-member4-tests.ps1
.\tests\run-member5-tests.ps1
.\integration\scripts\run-member5-control.ps1
```

The current data should produce `INTERIM_BLOCKED`, a `BLOCKED` production gate, 169 validated loans, and 169 classifications. Exit code 4 is intentional for the interim gate; exit code 8 indicates a missing input or fatal runtime failure. The detailed report is written under `data/member5/output/`.

## Isolated z/OS verification

### Existing evidence

The previously executed M3/M4 test used user HLQ `USERHLQ` and isolated run `T261109A`. Captured jobs and datasets are recorded in `data/member5/output/zowe/EXECUTION-EVIDENCE.json`. It is not a production acceptance run.

### New M4/M5 test setup

The decks support either a complete pipeline or separate component tests:

1. `M5C113` compiles `M5CTRL` to the isolated `...T261109A.LOAD` library.
2. `PIPEM5T` runs M3, M4, then M5 within one job using run qualifier `T261113P`.
3. Optional component route: `M4R113` reads the existing M3 `LOANQ` and test-only Member 4 inputs, writing M4 results under `...T261113M.*`; `M5R113` then reads M3 outputs from `T261109A` and M4 outputs from `T261113M`, writing M5 outputs under `...T261113A.*`.

These run IDs are one-time test names. Do not submit both routes using the same output qualifiers or resubmit a deck whose output datasets already exist. For another run, choose new run qualifiers, confirm output datasets do not exist, and update the JCL symbols consistently. No cleanup or delete step is included.

### Zowe commands

The cached direct z/OSMF credentials returned HTTP 401 on 2026-11-13. SSH on port 22 is not enabled for this endpoint; Zowe talks to z/OSMF over HTTPS on port 10443. This connection uses direct z/OSMF authentication, so API ML login is not necessarily applicable. If your mainframe password is expired, first reset it through the system administrator. Then refresh Zowe's secure stored credential interactively; do not put the password in a command or project file:

```powershell
zowe config secure --global-config
zowe zosmf check status
```

If the status check still returns 401, stop and contact the mainframe administrator to reset or validate the account credentials/access. Do not retry SSH or submit jobs until the HTTPS status check succeeds. Then run these commands from the project root, checking each job status and `retcode` before continuing:

```powershell

# Check the member lists first. If any target member already exists, stop and
# choose a new member name rather than overwriting it.
zowe zos-files list all-members "USERHLQ.SOURCE"
zowe zos-files list all-members "USERHLQ.JCL"

# Upload only after confirming the target members are absent.
zowe zos-files upload file-to-data-set ".\mainframe\cobol\member5\M5CTRL.cbl" "USERHLQ.SOURCE(M5CTRL)"
zowe zos-files upload file-to-data-set ".\mainframe\jcl\member4\M4R113.jcl" "USERHLQ.JCL(M4R113)"
zowe zos-files upload file-to-data-set ".\mainframe\jcl\member5\M5C113.jcl" "USERHLQ.JCL(M5C113)"
zowe zos-files upload file-to-data-set ".\mainframe\jcl\member5\M5R113.jcl" "USERHLQ.JCL(M5R113)"
zowe zos-files upload file-to-data-set ".\mainframe\jcl\member5\PIPEM5T.jcl" "USERHLQ.JCL(PIPEM5T)"

# Compile M5CTRL; require CC 0000 and inspect SYSPRINT before proceeding.
zowe zos-jobs submit data-set "USERHLQ.JCL(M5C113)" --directory ".\data\member5\output\zowe\compile"

# Before submitting, verify that the T261113P output datasets do not exist.
# Then run the complete M3 -> M4 -> M5 fixture pipeline.
zowe zos-files list data-set "USERHLQ.LNGUARD.M3M4.TEST.T261113P.*"
zowe zos-jobs submit data-set "USERHLQ.JCL(PIPEM5T)" --directory ".\data\member5\output\zowe\pipeline"
```

For each submitted job, inspect `JESYSMSG`, program `SYSOUT`, compiler `SYSPRINT`, and the JES return code. A Zowe CLI process exit code of zero only confirms the REST request succeeded; it does not mean the JES job passed. `PIPEM5T` is expected to return CC 0004 because M5 must preserve the blocked production gates.

Download and verify the outputs (only after `PIPEM5T` reaches OUTPUT):

```powershell
zowe zos-files download data-set "USERHLQ.LNGUARD.M3M4.TEST.T261113P.M5SUM" --file ".\data\member5\output\zowe\M5SUM.txt"
zowe zos-files download data-set "USERHLQ.LNGUARD.M3M4.TEST.T261113P.M5EXCP" --file ".\data\member5\output\zowe\M5EXCP.txt"
```

Expected controls include `STATUS=INTERIM_BLOCKED`, `LOANQ=00000169`, `CLASS=00000169`, `CTRLERR=00000000`, `M5EXCP=00000004`, and `RECON=BLOCKED_POLICY_REQUIRED`. M5 exceptions identify test-fixture exceptions and the unapproved production gate; `CTRLERR=0` means control totals match, not that policies are approved. Record job IDs, step RCs, output counts, and spool in `data/member5/output/zowe/EXECUTION-EVIDENCE.json`.

## Acceptance boundaries

The current evidence does not approve:

- the M3 accounting identity or transaction status treatment;
- the 331-row disbursement-exception schema/reasons;
- DPD authority/as-of calculation or NPA cure rules;
- production provision bases, rates, doubtful categories, and rounding;
- EWS indicators, weights, normalization, or missing-data policy;
- alert persistence, history, restart, and duplicate-event behavior;
- production dataset layouts, promotion, or restart/recovery behavior.

Member 5 must keep these controls visible as blocked. Do not represent test-only fixture output as approved financial or risk decisions. Do not change Member 1/2 authoritative data.
