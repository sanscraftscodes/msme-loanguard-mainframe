//* Minimal JES smoke-test template for the LoanGuard course project.
//* The site JES defaults supply job and message classes.
//* Replace ACCOUNT if the site requires a real accounting value.
//TESTJCL JOB (ACCOUNT),'LG SMOKE'
//* IEFBR14 is IBM-supplied and performs no application work.
//* The step checks basic job submission/execution. No DD statements,
//* LoanGuard programs, datasets, DB2, or application inputs are used.
//SMOKE    EXEC PGM=IEFBR14
