# Member 4 local outputs

Run `integration/scripts/run-member4-local.ps1 -AsOfDate yyyy-MM-dd` after Member 3, or use `integration/scripts/run-member3-member4-local.ps1 -AsOfDate yyyy-MM-dd`. The date is mandatory and is recorded as run metadata. DPD is read from the validated Member 2 loan-master snapshot; it is not recomputed from schedule dates because the approved as-of/arrears algorithm is unavailable.

| Output | Content |
|---|---|
| `M4-SUMMARY.json` | Run date, input/output counts, exceptions, policy versions, and blocked gates. |
| `M4-CLASSIFICATION.csv` | DPD bands, prior class, resulting class, and NPA cure status. |
| `M4-PROVISIONS.csv` | Calculations only when a caller-supplied policy fully defines the base components and rounding; otherwise per-loan BLOCKED rows. |
| `M4-EWS-SCORES.csv` | Bands for externally supplied, policy-versioned scores; no score is manufactured from missing indicators. |
| `M4-ALERTS.csv` | Transitions validated against an explicitly supplied transition policy. |
| `M4-EXCEPTIONS.csv` | Invalid sidecar records, missing bases, duplicate inputs, and rejected alert transitions. |
| `M4-TEST-EVIDENCE.json` | Results from the local Member 3/4 test harness. |

## Optional, caller-approved sidecar schemas

- NPA clearance: CSV columns `LoanId,ArrearsCleared,PolicyVersion`, with `ArrearsCleared` equal to `Y` or `N`. This is an external attestation; the program does not define the underlying cure test.
- EWS scores: CSV columns `LoanId,Score,PolicyVersion`. Scores are banded at `<35` GREEN, `35–59` AMBER, and `>=60` RED. Indicator selection, weights, caps, and score production remain caller policy.
- Provision policy: JSON object with `policyVersion`, `roundingMode` (`ToEven` or `AwayFromZero`), `decimalPlaces` (0–4), and `componentsByClass`. Each class maps to one or more `{ "base": "...", "rate": "..." }` components. Supported bases are `OutstandingPrincipal`, `OverduePrincipal`, `OverdueInterest`, `PenalDue`, `CollateralValue`, and externally supplied `UnsecuredAmount`. `UnsecuredAmount` additionally requires a CSV with `LoanId,UnsecuredAmount`. Rates, class mapping, and base are caller-owned policy; test-only values are not production approval.
- Alert policy: JSON object with `policyVersion`, `errorCode`, and `allowedTransitions`, a mapping from each source state to its permitted target states. Event CSV columns are `EventId,AlertId,LoanId,Trigger,FromState,ToState,EventDate`; dates use `yyyy-MM-dd`. Persistence/idempotency across separately supplied event histories is not implemented.

Unapproved policy results stay `BLOCKED`; do not treat them as production outputs. No Member 2 file is updated.
