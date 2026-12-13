# MSME LoanGuard – API Catalog v1.0
## Status: BATCH_SNAPSHOT Mode Operational · LIVE_CICS Mode BLOCKED (DEC-ARC-01)

> [!IMPORTANT]
> All write endpoints require LIVE_CICS mode. Online runtime is `UNKNOWN_BLOCKED`.  
> Read endpoints in BATCH_SNAPSHOT mode serve last-batch extracted data.  
> JSON schemas are in `mainframe/api/schemas/`.

---

## Base URLs

| Mode | Base URL |
|------|----------|
| LIVE_CICS (Mode A) | `https://<CICS-HOST>:44300` — Not provisioned. See ONLINE_CAPABILITY_ASSESSMENT.md |
| BATCH_SNAPSHOT (Mode B) | `/api/snapshot` — Proxy to local snapshot server on port 3001 |

---

## Endpoints

### GET /lnguard/v1/loans/{loanId}
**Program**: LNONINQ (CICS) | Mode A only for real-time; Mode B uses batch extract  
**Description**: Loan account inquiry. Returns 26-field LOAN_ACCOUNT record.  
**Response schema**: `loan-inquiry-response.schema.json`  
**Status**: 🔴 CICS BLOCKED (DEC-ARC-01) | 🟡 Batch snapshot available via `/api/snapshot/loans/{loanId}`

### GET /lnguard/v1/loans/{loanId}/schedule
**Program**: LNONINQ (CICS) | REPAY_SCHEDULE.txt in batch  
**Description**: EMI repayment schedule. Returns array of 11-field schedule rows.  
**Status**: 🔴 CICS BLOCKED | 🟡 Batch snapshot available

### POST /lnguard/v1/loans/{loanId}/repayments
**Program**: LNONRPY (CICS)  
**Description**: Post repayment. COBOL waterfall: PENAL → INT → PRIN. Atomic with SYNCPOINT.  
**Request schema**: `repayment-request.schema.json`  
**Response schema**: `repayment-response.schema.json`  
**Status**: 🔴 CICS BLOCKED (DEC-ARC-01). Write path unavailable in batch mode.

| Field | Constraint |
|-------|-----------|
| `paymentAmount` | Total only. No component breakdown from client. |
| `idempotencyKey` | UUID v4. Required. Mainframe checks within 60s to prevent double-post. |
| Retry behavior | After timeout: query TXN by payerReference. Do NOT resubmit without new idempotencyKey. |

### POST /lnguard/v1/applications
**Program**: LNONAPP (CICS)  
**Description**: Submit new loan application. LNAPPVAL validates; UWSCORE scores. Decision is mainframe-authoritative.  
**Request schema**: `application-submit-request.schema.json`  
**Status**: 🔴 CICS BLOCKED (DEC-ARC-01)

### GET /lnguard/v1/applications/{appId}
**Program**: LNONAPP (CICS) query path  
**Description**: Query application status and UW decision.  
**Status**: 🔴 CICS BLOCKED | 🟡 Batch snapshot available

### GET /lnguard/v1/alerts
**Program**: LNONALR (CICS) query  
**Description**: List EWS alerts. Filter by loanId or ewsBand.  
**Status**: 🔴 CICS BLOCKED | 🟡 Batch snapshot available (EWSENG output)

### POST /lnguard/v1/alerts/{alertId}/transitions
**Program**: LNONALR (CICS)  
**Description**: Transition alert state per ALRTMGR server-side policy.  
**Request schema**: `alert-transition-request.schema.json`  
**Status**: 🔴 DOUBLE BLOCKED — DEC-ARC-02 (CICS) + DEC-M4-05 (persistent state)

### GET /lnguard/v1/audit
**Program**: AUDITGEN (M5) batch output  
**Description**: Search audit events by loanId, userId, requestId, dateFrom, dateTo.  
**Status**: 🟡 Batch snapshot only

### GET /lnguard/v1/jobs
**Program**: Zowe CLI job status  
**Description**: MASTERJB and MASTERMN job status.  
**Status**: 🔴 Zowe auth expired (HTTP 401)

### GET /lnguard/v1/reports
**Description**: List available batch reports (RPT201–RPT502).  
**Status**: 🟡 Batch snapshot only

---

## Error Response

All endpoints return the standard error shape from `error-response.schema.json`:

```json
{
  "returnCode": "08",
  "errorCode": "AUTH_FAIL",
  "errorMessage": "RACF authorization failed for LNGUARD.REPAY",
  "requestId": "uuid-v4-echo",
  "retryable": false
}
```

Return code semantics:

| RC | Meaning |
|----|---------|
| 00 | OK |
| 04 | Not found |
| 06 | Idempotent duplicate — previous result returned |
| 08 | Authorization failure |
| 12 | System/CICS error |
| 16 | Pipeline/control check failure |
| 24 | Mainframe ABEND |

---

## Versioning

API version: **v1**  
Contract version: **PROJECT_CONTRACT_V2.md**  
Breaking changes require a new `/v2/` prefix and project owner approval.
