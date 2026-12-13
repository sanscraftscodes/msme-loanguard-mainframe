# Member 3 / Member 4 Interface Contract — Draft for Approval

Status: **Draft. Not approved for production execution.**

## 1. Existing source files (read-only)

| Logical input | Actual local path in supplied ZIP | Format / known layout |
|---|---|---|
| Loan master | `data/member2/output/transactions/LOAN_ACCOUNT.txt` | Pipe-delimited local extract; 26 fields documented in `handoff_member3.md`; loan key is field 1. |
| Transaction ledger | `data/member2/output/transactions/LOAN_TXN.txt` | Pipe-delimited local extract; 10 fields documented in `handoff_member3.md`; transaction key is field 1, loan key field 2. |
| Repayment schedule | `data/member2/output/schedules/REPAY_SCHEDULE.txt` | Pipe-delimited local extract; 11 fields documented in `handoff_member3.md`; compound key loan ID + installment number. |
| Portfolio report | `data/member2/output/reports/RPT201.txt` | Report text; not a machine interface until exact report layout is documented. |
| Collections report | `data/member2/output/reports/RPT202.txt` | Report text; not a machine interface until exact report layout is documented. |
| Disbursement exceptions | `data/member2/output/rejects/DISB_EXCEPTIONS.txt` | Pipe-delimited exception extract; verify exact fields and count. |

The handoff document uses `outputs/member2/...` for these paths, while the supplied ZIP contains them under `data/member2/output/...`. The local repository paths in the table above reflect the actual ZIP. Keep both the documentation discrepancy and the chosen runtime path explicit.

## 2. Existing copybooks

Shared copybooks are under `mainframe/copybooks/`:
- `CPYLMST.cpy`
- `CPYLTXN.cpy`
- `CPYSCHD.cpy`
- `CPYJOIN.cpy`

Do not change their field definitions without approval. Verify their byte lengths, numeric encodings, and actual z/OS dataset layouts before using them to read mainframe files. A copybook's declared fields are not proof that a particular dataset was written in that physical format.

## 3. Member 3 local outputs

The local runner `integration/scripts/run-member3-local.ps1` writes isolated files under `data/member3/output/`:
- `M3-SUMMARY.json` — input counts, SHA-256 identities, validation status, and blocked gates.
- `M3-EXCEPTIONS.csv` — source, line, business key, reason code, and detail.
- `M3-LOAN-QUALITY.csv` — valid, unique loan records for Member 4.
- `M3-LEDGER-CONTROL.csv` — counts and totals by transaction type/status.
- `M3-TEST-EVIDENCE.json` — local test results.

These are local PowerShell text outputs, not z/OS dataset layouts. Financial reconciliation remains blocked until transaction/status semantics and the accounting identity are approved. Disbursement-exception rows are counted but not interpreted because their schema is not documented. Member 2 outputs are read-only.

## 4. Member 4 local inputs and outputs

`integration/scripts/run-member4-local.ps1` requires an explicit `-AsOfDate yyyy-MM-dd` and reads the Member 3 validated snapshot. DPD is taken from the M2 loan-master DPD field; it is not recalculated from schedules.

Outputs under `data/member4/output/` are `M4-SUMMARY.json`, `M4-CLASSIFICATION.csv`, `M4-PROVISIONS.csv`, `M4-EWS-SCORES.csv`, `M4-ALERTS.csv`, `M4-EXCEPTIONS.csv`, and `M4-TEST-EVIDENCE.json`.

Provision policies, unsecured balances, EWS scores, NPA clearance attestations, and alert policies are optional explicit sidecars. The code validates and applies only supplied values; it does not manufacture missing rules. Sidecar schemas are documented in `data/member4/output/README.md`. The checked-in test policy is test-only and must not be used for production.

## 5. Decisions required before production code

1. What is the authoritative z/OS HLQ and which input datasets are accessible to user `USERHLQ`?
2. Will Member 3 run against local pipe-delimited extracts, fixed-block sequential datasets, VSAM via a dedicated extract, or more than one mode?
3. Which transaction types/statuses count in each financial reconciliation equation? The handoff's simplified identity must be validated against actual posting semantics.
4. How is DPD derived when the loan master has stale DPD/oldest-due-date fields and the schedule has paid/unpaid entries?
5. What exact condition clears NPA and what prior-state data is persisted?
6. What is the provision base and secured/unsecured allocation for each category? What are the doubtful thresholds and rounding rules?
7. What are the EWS indicators, weights, caps, missing-data treatment, and versioning rules?
8. Where are alert states persisted and how are duplicate alerts prevented on rerun?
9. What exact return codes should each module return for warning, validation failure, and fatal environment failure?
10. Which reports are data interfaces versus presentation-only reports?

Until these decisions are resolved, affected production tests must be marked BLOCKED, not PASS.
