# CICS Service Definition Template
## Status: TEMPLATE ONLY — Not Deployable Until Runtime Approved

> [!CAUTION]
> These definitions are **templates**, not deployed configurations.  
> Online runtime status = `UNKNOWN_BLOCKED` per `docs/ONLINE_CAPABILITY_ASSESSMENT.md`.  
> Decision `DEC-ARC-01` and `DEC-ARC-02` must be approved before any CICS resource is defined.  
> Identity: **USERHLQ** — never use USERHLQ in any resource definition.

---

## TCPIPSERVICE Definition Template

```
CEDA DEFINE TCPIPSERVICE(LNGHTTPS)
  GROUP(LNGUARD)
  DESCRIPTION(MSME LOANGUARD HTTPS LISTENER)
  PORT(44300)
  PROTOCOL(HTTPS)
  CERTIFICATE(LNGUARD-TLS-CERT)
  CIPHERS(TLS_AES_128_GCM_SHA256)
  STATUS(OPEN)
  AUTHENTICATE(RACF)
  BACKLOG(10)
```

**Prerequisite checks before activating:**
1. Port 44300 is allocated and not in use by another TCPIPSERVICE
2. Certificate `LNGUARD-TLS-CERT` exists in RACF keyring
3. CICS region has TCP/IP address space authority
4. Network team has opened firewall from browser tier to LPAR

---

## URIMAP Definitions (One Per Service Program)

### LNONINQ — Loan Inquiry (GET)
```
CEDA DEFINE URIMAP(LNGINQ01)
  GROUP(LNGUARD)
  DESCRIPTION(LOAN INQUIRY - GET BY LOAN ID)
  HOST(*)
  PATH(/lnguard/v1/loans/*)
  USAGE(SERVER)
  STATUS(ENABLED)
  SCHEME(HTTPS)
  TCPIPSERVICE(LNGHTTPS)
  TRANSACTION(LNGI)
  WEBSERVICE(LNGINQWS)
  PROGRAM(LNONINQ)
  METHOD(GET)
```

### LNONRPY — Repayment Post (POST)
```
CEDA DEFINE URIMAP(LNGRPY01)
  GROUP(LNGUARD)
  DESCRIPTION(REPAYMENT POST - ATOMIC FINANCIAL WRITE)
  HOST(*)
  PATH(/lnguard/v1/loans/*/repayments)
  USAGE(SERVER)
  STATUS(ENABLED)
  SCHEME(HTTPS)
  TCPIPSERVICE(LNGHTTPS)
  TRANSACTION(LNGR)
  WEBSERVICE(LNGRPYWS)
  PROGRAM(LNONRPY)
  METHOD(POST)
```

### LNONAPP — Application Submit/Query
```
CEDA DEFINE URIMAP(LNGAPP01)
  GROUP(LNGUARD)
  DESCRIPTION(LOAN APPLICATION SUBMIT AND QUERY)
  HOST(*)
  PATH(/lnguard/v1/applications)
  USAGE(SERVER)
  STATUS(ENABLED)
  SCHEME(HTTPS)
  TCPIPSERVICE(LNGHTTPS)
  TRANSACTION(LNGA)
  WEBSERVICE(LNGAPPWS)
  PROGRAM(LNONAPP)
  METHOD(POST)
```

### LNONALR — Alert Workbench Transition
```
CEDA DEFINE URIMAP(LNGALR01)
  GROUP(LNGUARD)
  DESCRIPTION(ALERT WORKBENCH TRANSITION)
  HOST(*)
  PATH(/lnguard/v1/alerts/*/transitions)
  USAGE(SERVER)
  STATUS(ENABLED)
  SCHEME(HTTPS)
  TCPIPSERVICE(LNGHTTPS)
  TRANSACTION(LNGW)
  WEBSERVICE(LNGALRWS)
  PROGRAM(LNONALR)
  METHOD(POST)
```

---

## CICS File (FCT) Definition Templates

### LOAN.ACCOUNT VSAM KSDS
```
CEDA DEFINE FILE(LOANACCT)
  GROUP(LNGUARD)
  DSNAME(USERHLQ.LNGUARD.LOAN.ACCOUNT)
  REMOTESYSTEM()
  STATUS(ENABLED)
  OPENTIME(STARTUP)
  DISPOSITION(SHARE)
  READINTEG(UNCOMMITTED)
  DSNSHARING(ALLREQS)
  LSRPOOLID(1)
  STRINGS(10)
  ADD(NO)
  BROWSE(YES)
  DELETE(NO)
  READ(YES)
  UPDATE(NO)
```

> [!NOTE]
> `ADD=NO`, `UPDATE=NO`, `DELETE=NO` for inquiry-only file.  
> Write path in LNONRPY requires a **separate FCT entry** with `UPDATE(YES)` on LOAN.TXN, approved by DB administrator.

---

## Transaction Definitions

| TRANSID | Program   | Description          | Approval Status              |
|---------|-----------|----------------------|------------------------------|
| LNGI    | LNONINQ   | Loan Inquiry         | BLOCKED — awaiting DEC-ARC-01 |
| LNGR    | LNONRPY   | Repayment Post       | BLOCKED — awaiting DEC-ARC-01 |
| LNGA    | LNONAPP   | Application Submit   | BLOCKED — awaiting DEC-ARC-01 |
| LNGW    | LNONALR   | Alert Transition     | BLOCKED — awaiting DEC-ARC-02 |

---

## Deployment Checklist (Do Not Skip Any Item)

- [ ] DEC-ARC-01 approved by project owner and mainframe operations
- [ ] CICS TS region name confirmed (capability assessment item 3)
- [ ] TLS certificate installed in RACF keyring
- [ ] FCT entries reviewed by DB/VSAM administrator
- [ ] RACF resource classes `LNGUARD.*` defined and permissions granted
- [ ] Batch/online coexistence rules confirmed (ENQ, file-share, batch windows)
- [ ] Stub programs compiled with approved Enterprise COBOL 6.3+
- [ ] Stub programs replaced with full implementations (not stub bodies)
- [ ] All four URIMAP definitions installed in test region only first
- [ ] Penetration test completed on HTTPS endpoint before production use
