# Member 3 / Member 4 Implementation and Test Report

## Result

The local Member 3 to Member 4 path is implemented and tested against the supplied pipe-delimited snapshot. The focused suite passed **33/33 assertions**. The baseline contains **169 validated loans, 172 transactions, 5,052 schedule rows, and 331 disbursement-exception rows**; Member 3 reported zero malformed, duplicate, or orphan records.

The local end-to-end status is **PASS_WITH_BLOCKED_GATES** (expected exit code 4), not production PASS. The isolated z/OS compile and test run also completed; its job and output evidence is recorded below. Production accounting semantics and Member 4 policies remain unresolved. No Member 1/2 inputs or authoritative outputs were changed.

## Implemented files

- `integration/scripts/LoanGuard.Member3.psm1`
- `integration/scripts/LoanGuard.Member4.psm1`
- `integration/scripts/run-member3-local.ps1`
- `integration/scripts/run-member4-local.ps1`
- `integration/scripts/run-member3-member4-local.ps1`
- `tests/run-member3-member4-tests.ps1`
- Local output contracts in `data/member3/output/README.md` and `data/member4/output/README.md`

The local `mainframe/cobol/member3` and `member4` folders contain source downloaded from the user's existing `USERHLQ.SOURCE` members; `mainframe/jcl/member3` contains isolated compile/run decks. These sources use the observed FB 512 pipe-delimited test inputs. Member-specific copybooks were not created because these programs parse the test format directly. This proves the isolated test setup, not an approved production physical interface.

## Local input checks

| File | Measured rows | Format | Result |
|---|---:|---|---|
| `data/member2/output/transactions/LOAN_ACCOUNT.txt` | 169 | 26 pipe-delimited fields | 169 valid, 0 rejected |
| `data/member2/output/transactions/LOAN_TXN.txt` | 172 | 10 pipe-delimited fields | 172 valid, 0 rejected |
| `data/member2/output/schedules/REPAY_SCHEDULE.txt` | 5,052 | 11 pipe-delimited fields | 5,052 valid, 0 rejected |
| `data/member2/output/rejects/DISB_EXCEPTIONS.txt` | 331 | 3 pipe-delimited fields observed | Counted; schema interpretation blocked |

Baseline checks found no duplicate loan IDs, transaction IDs, or loan/installment schedule keys, and no orphan transaction or schedule loan references. Ledger controls report 169 `DISB/POSTED` records totaling 358,390,000.00 and 3 `EMI/PARTIAL` records totaling 264,334.07 (principal 191,580.00; interest 72,754.07). These are grouped controls only, not a financial reconciliation conclusion.

## Member 4 local behavior

- The DPD thresholds 0, 1, 30, 31, 60, 61, 90, and 91 are tested. The local runner takes DPD from the Member 2 loan-master snapshot and records the explicit as-of date; it does not calculate DPD from schedule dates.
- When a prior class is NPA, the runner retains NPA absent explicit arrears-clearance attestation. A supplied attestation can be applied only with its policy version.
- EWS banding for supplied scores is implemented and tested; EWS score generation is not implemented without indicator/weight rules.
- Provision arithmetic and rounding are enabled only by a caller-supplied policy; a test-only policy was used in isolated fixture tests. No test policy is approved for production.
- Alert transitions are checked against caller-supplied allowed transitions and error code. State persistence and cross-run alert idempotency are not provided.

## Validation evidence

- `tests/run-member3-member4-tests.ps1`: 33 passed, 0 failed.
- Tests cover baseline counts, malformed field count/date/amount, duplicate and orphan keys, required missing/empty inputs, deterministic reruns, DPD/EWS boundaries, NPA hold/clearance attestation, policy-configured provision calculation, alert transitions, and unchanged Member 2 input hashes.
- All 11 tested M3/M4 business output hashes remained stable across two end-to-end reruns using as-of date `2026-11-04`.
- PowerShell parser reported no syntax errors in the 6 new modules, runners, and test files.
- Output evidence: `data/member3/output/M3-SUMMARY.json`, `M3-EXCEPTIONS.csv`, `M3-LOAN-QUALITY.csv`, `M3-LEDGER-CONTROL.csv`; `data/member4/output/M4-SUMMARY.json`, `M4-CLASSIFICATION.csv`, `M4-PROVISIONS.csv`, `M4-EWS-SCORES.csv`, `M4-ALERTS.csv`, `M4-EXCEPTIONS.csv`, `M3-M4-INTEGRATION-SUMMARY.json`, and `M3-M4-TEST-EVIDENCE.json`.

## Remaining blockers

1. **Member 3 reconciliation:** Approve transaction types/statuses and the accounting identity, including partial repayments and excluded records.
2. **Disbursement exceptions:** Provide the exact record schema and reason-code meanings.
3. **DPD:** Confirm whether the supplied master DPD is authoritative for the chosen as-of date or supply the approved schedule-based calculation.
4. **NPA cure:** Define the arrears-clearance test and source of persisted prior state. The local code accepts an attestation; it does not define the test.
5. **Provisions:** Approve provision base, secured/unsecured allocation, doubtful categories/thresholds, rates per class, rounding, and policy version.
6. **EWS:** Approve indicators, weights, caps, missing-data behavior, normalization, and versioning.
7. **Alerts:** Approve lifecycle edges, error code (including whether `S906` applies), event-history completeness, persistence, and rerun/idempotency behavior.
8. **z/OS production deployment:** The `USERHLQ` test HLQ, compiler procedure, isolated load library, job card, and test output names were exercised successfully. Production DCB/record layouts, VSAM keys, restart behavior, and deployment approvals still require confirmation. Existing handoff documentation also references `USERHLQ`, which is not the current user's test HLQ.
9. **Policy source:** `Mainframe v2.pdf` was not present in the workspace.

## Mainframe connectivity and actions

Zowe CLI 8.37.0 connected as `USERHLQ` to z/OSMF on port 10443. Read-only inspection found the pre-existing Member 3/4 source in `USERHLQ.SOURCE` and test inputs under `USERHLQ.LNGUARD.M3M4.TEST.IN.*`. The sources were downloaded into the local `mainframe/cobol/member3` and `mainframe/cobol/member4` folders. Existing source members and Member 2 datasets were not modified.

An isolated PDSE load library, `USERHLQ.LNGUARD.M3M4.TEST.T261109A.LOAD`, was allocated by `JOB03819` (**CC 0000**). New test JCL members `M3M4L09`, `M3M4C09`, and `M3M4R09` use this run ID and separate output datasets.

Compile job `JOB03821` (`M3M4C09`) ended **CC 0004**: all five programs compiled and link-edited; `M3AUDIT` had three `IGYCB7310-W` warnings because its capacity-error paragraph terminates with `STOP RUN`, so its performed calls cannot return. The other four COBOL compile and link-edit steps returned RC 00. This warning is on the fatal over-capacity path; the baseline execution did not take that path.

Run job `JOB03846` (`M3M4R09`) ended **CC 0004**. Step return codes: `M3AUDIT` 00, `DPDCLS` 00, `PROVCAL` 04, `EWSENG` 04, `ALRTMGR` 04. The three Member 4 RC 04 results correspond to exception records in test fixtures, not a clean production-policy result. Spool messages reported 169 loans, 172 transactions, 5,052 schedules, 331 disbursement-exception rows, and zero M3 validation exceptions.

Downloaded outputs under `data/member3/output/zowe/T261109A/datasets/` were checked: `LOANQ` 169 rows, `M3EXCP` 0, `M3SUM` 1, `CLASS` 169, `PROVOUT` 1, `PROVEXCP` 1, `EWSOUT` 4, `EWSEXCP` 1, `ALRTOUT` 1, and `ALRTEXCP` 2. The summary explicitly reports `RECON=BLOCKED_POLICY_REQUIRED`; all policy fixture outputs are marked test-only. Compile and run spool are retained under `data/member3/output/zowe/T261109A/compile/` and `data/member3/output/zowe/T261109A/run/JOB03846/`.

The original compile warning and test return codes are retained as evidence and are not represented as a clean production pass. The run did not delete or overwrite prior `T261108A` outputs or modify the staged input datasets.

## Member 5 interim control and handover

Member 5 now has an executable local control module, `mainframe/cobol/member5/M5CTRL.cbl`, compile/run decks, and a single-job M3→M4→M5 fixture deck at `mainframe/jcl/member5/PIPEM5T.jcl`. The M5 program compares the validated loan and classification row counts, checks the M3 reconciliation marker, counts exception outputs, and emits `INTERIM_BLOCKED`; it does not calculate or approve business policy.

The local control suite passed **7/7 assertions**. The baseline control report found **169 validated loan rows and 169 classifications**, zero M3 validation exceptions, and eight visible blocked gates. The control runner returns exit code 4 intentionally. The M3/M4 regression suite remains **33/33**.

M5 COBOL/JCL are prepared locally but are **not yet compiled or submitted to z/OS**. Current Zowe calls fail with HTTP 401 because the saved credentials were rejected; SSH on port 22 also closes the connection and is not the configured access path. After restoring z/OSMF authentication, verify target member names are absent before uploading and use the exact compile/full-pipeline sequence in `docs/member5-handover.md`. The prepared full pipeline uses new output qualifier `T261113P`; check the catalog first and choose another unused qualifier if it already exists.

## Next approval

Provide the approved business rules and isolated z/OS target details before production policy results or COBOL/JCL deployment are implemented. Until then, the current local outputs correctly mark the affected gates `BLOCKED`.
