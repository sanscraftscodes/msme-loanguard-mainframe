-- ===================================================================
-- MSME LOANGUARD - RELATIONAL AUDIT LEDGER TEARDOWN (DB2 FOR Z/OS)
-- SUBSYSTEM: DBDG (DB2 13 FOR Z/OS)
-- SCHEMA/DATABASE: &SYSUID (CONFIGURABLE AT EXECUTION TIME)
-- RUNNER: DSNTEP2 / PLAN DSNTEPD1 VIA IKJEFT01
-- ===================================================================

DROP TABLE &SYSUID..LOANGUARD_AUDIT;

COMMIT;
