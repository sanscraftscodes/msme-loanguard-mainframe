# Member 3 local outputs

Run `integration/scripts/run-member3-local.ps1` or the Member 3/4 integration runner from the repository root. The implementation reads only the local pipe-delimited Member 2 snapshot and writes only to this directory.

| Output | Content |
|---|---|
| `M3-SUMMARY.json` | Measured input counts, SHA-256 input identities, validation status, ledger controls, and blocked gates. |
| `M3-EXCEPTIONS.csv` | Malformed rows, duplicate keys, invalid dates/amounts, and orphan references. |
| `M3-LOAN-QUALITY.csv` | Unique, structurally and field-valid loan records. Member 4 consumes this filtered snapshot. |
| `M3-LEDGER-CONTROL.csv` | Transaction count and amount totals grouped by transaction type and status. |
| `M3-TEST-EVIDENCE.json` | Results from the local Member 3/4 test harness. |

The script does not infer a financial accounting equation from transaction labels. `financialReconciliation` remains `BLOCKED_UNAPPROVED_TRANSACTION_SEMANTICS` until posting rules are approved. Disbursement exception rows are counted, but not interpreted, because their schema is not defined. Exit code 4 means validation found exceptions or a required policy gate remains blocked; exit code 8 means an input/environment failure.

These are local text interfaces, not proof of the physical z/OS VSAM/FB layout. Member 2 source files are never overwritten.
