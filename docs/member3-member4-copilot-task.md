# Member 3 / Member 4 Local Execution

The local implementation is in `integration/scripts/LoanGuard.Member3.psm1` and `LoanGuard.Member4.psm1`. It consumes the checked-in pipe-delimited M2 extracts; it is not a z/OS COBOL/JCL implementation.

## Commands

Run from the repository root:

```powershell
.\tests\run-member3-member4-tests.ps1
.\integration\scripts\run-member3-local.ps1
.\integration\scripts\run-member4-local.ps1 -AsOfDate 2026-11-04
.\integration\scripts\run-member3-member4-local.ps1 -AsOfDate 2026-11-04
```

Test evidence and Member 3/4 outputs are written only under `data/member3/output/` and `data/member4/output/`. Exit code 4 indicates a validation failure or an explicitly blocked policy gate; exit code 8 indicates a missing input or fatal runtime error.

## Current verified result

- 33 local assertions passed.
- Baseline measured: 169 loans, 172 transactions, 5,052 schedule rows, and 331 disbursement-exception rows.
- Member 2 input hashes remained unchanged.
- Local M3-to-M4 execution completed with `PASS_WITH_BLOCKED_GATES`, not production PASS.
- z/OS isolated compile completed as `JOB03821` (overall CC 0004, with all five programs linked); isolated M3/M4 test completed as `JOB03846` (CC 0004, expected fixture exceptions).
- Fresh output counts and spool are retained under `data/member3/output/zowe/T261109A/`.
- Existing source members, M2 datasets, and staged test inputs were not modified.

## Do not bypass these gates

Member 3 reconciliation, disbursement-exception interpretation, DPD derivation from schedules, NPA cure, production provision bases/rounding/doubtful classes, EWS scoring, and alert lifecycle persistence require approved business rules. The isolated test run validates the existing delimited test interfaces only; it does not approve production deployment or policy behavior. Do not promote test outputs or modify authoritative Member 2 data.
