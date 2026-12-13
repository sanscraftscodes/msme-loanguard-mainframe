/**
 * TypeScript interfaces matching mainframe authoritative field layouts.
 *
 * LOAN_ACCOUNT: 26-field pipe-delimited (LOAN_ACCOUNT.txt).
 * LOAN_TXN:     10-field pipe-delimited (LOAN_TXN.txt).
 * REPAY_SCHEDULE: 11-field pipe-delimited (REPAY_SCHEDULE.txt).
 *
 * Field order is authoritative per PROJECT_CONTRACT_V2.md.
 * Do NOT reorder or rename fields without updating the mainframe copybooks.
 */

export type DataMode = 'LIVE_CICS' | 'BATCH_SNAPSHOT';
export type AssetClass = 'STD' | 'SMA-0' | 'SMA-1' | 'SMA-2' | 'NPA';
export type EWSBand = 'GREEN' | 'AMBER' | 'RED';

export interface LoanAccount {
  loanId: string;           // Field 1  LOAN_ID
  borrowerId: string;       // Field 2  BORROWER_ID
  appId: string;            // Field 3  APP_ID
  prodCode: string;         // Field 4  PROD_CODE
  sanctionAmt: string;      // Field 5  decimal 2dp
  disbursedAmt: string;     // Field 6  decimal 2dp
  outstandingPrin: string;  // Field 7  decimal 2dp
  overduePrin: string;      // Field 8  decimal 2dp
  overdueInt: string;       // Field 9  decimal 2dp
  penalDue: string;         // Field 10 decimal 2dp
  roi: string;              // Field 11 rate percent 2dp
  tenure: number;           // Field 12 months
  emiAmt: string;           // Field 13 decimal 2dp
  emiDay: number;           // Field 14 day of month 1-31
  disbDate: string;         // Field 15 YYYY-MM-DD
  firstEmiDate: string;     // Field 16 YYYY-MM-DD
  maturityDate: string;     // Field 17 YYYY-MM-DD
  status: string;           // Field 18
  secured: 'Y' | 'N';      // Field 19
  collateralVal: string;    // Field 20 decimal 2dp
  lastPaidDate: string;     // Field 21 YYYY-MM-DD or empty
  oldestDueDate: string;    // Field 22 YYYY-MM-DD or empty
  dpd: number;              // Field 23
  assetClass: AssetClass;   // Field 24
  classDate: string;        // Field 25 YYYY-MM-DD
  npaDate: string;          // Field 26 YYYY-MM-DD or empty
  dataMode?: DataMode;
  snapshotRunId?: string;
  snapshotAsOf?: string;
}

export interface LoanTransaction {
  txnId: string;        // Field 1
  loanId: string;       // Field 2
  txnDate: string;      // Field 3  YYYY-MM-DD
  txnType: string;      // Field 4
  txnAmt: string;       // Field 5  decimal 2dp
  prinAmt: string;      // Field 6  decimal 2dp
  intAmt: string;       // Field 7  decimal 2dp
  penalAmt: string;     // Field 8  decimal 2dp
  status: string;       // Field 9
  description: string;  // Field 10
  dataMode?: DataMode;
}

export interface RepaySchedule {
  loanId: string;    // Field 1
  instalNo: number;  // Field 2
  dueDate: string;   // Field 3  YYYY-MM-DD
  openPrin: string;  // Field 4  decimal 2dp
  emiAmt: string;    // Field 5  decimal 2dp
  prinComp: string;  // Field 6  decimal 2dp
  intComp: string;   // Field 7  decimal 2dp
  paidAmt: string;   // Field 8  decimal 2dp
  paidDate: string;  // Field 9  YYYY-MM-DD or empty
  status: string;    // Field 10
  closePrin: string; // Field 11 decimal 2dp
  dataMode?: DataMode;
}

export interface EWSAlert {
  alertId: string;
  loanId: string;
  ewsBand: EWSBand;
  ewsScore: number;
  currentState: string;
  assignedTo: string;
  createdDate: string;
  slaDeadline: string;
  dataMode?: DataMode;
}

export interface AuditEvent {
  eventId: string;
  loanId: string;
  userId: string;
  requestId: string;
  eventType: string;
  eventDate: string;
  eventTime: string;
  description: string;
  sourceSystem: string;
  dataMode?: DataMode;
}

export interface JobStatus {
  jobName: string;
  jobId: string;
  status: 'ACTIVE' | 'INPUT' | 'OUTPUT' | 'COMPLETED' | 'FAILED' | 'HELD' | 'UNKNOWN';
  returnCode: string;
  submittedAt: string;
  completedAt?: string;
  runId?: string;
}

export interface BatchSnapshotInfo {
  runId: string;
  businessDate: string;
  snapshotGeneratedAt: string;
  membersCovered: string[];
  freshnessMins: number;
}

export interface GSTReconSummary {
  period: string;
  totalPR: number;
  totalGSTR2B: number;
  matched: number;
  prOnly: number;
  gst2bOnly: number;
  mismatch: number;
  probableMatch: number;
  itcAtRisk: string;
  dataMode?: DataMode;
}

export interface RepaymentRequest {
  loanId: string;
  paymentAmount: string;
  paymentDate: string;
  payerReference: string;
  idempotencyKey: string;
}

export interface RepaymentResponse {
  returnCode: string;
  transactionId?: string;
  loanId: string;
  paymentDate: string;
  totalPaid: string;
  principalComponent?: string;
  interestComponent?: string;
  penalComponent?: string;
  outstandingPrincipal?: string;
  runId?: string;
  errorMessage?: string;
}

export type UserRole = 'ADMIN' | 'OFFICER' | 'COLLECTIONS' | 'RISK_MGR' | 'AUDITOR';

export interface CurrentUser {
  userId: string;
  displayName: string;
  role: UserRole;
  racfGroup: string;
  lpar: string;
  token?: string;
  lastLogin: string;
  permissions: string[];
}

export interface AuthRequest {
  userId: string;
  password: string;
  lpar?: string;
}

export interface AuthResponse {
  returnCode: string;
  userId: string;
  displayName: string;
  role: UserRole;
  racfGroup: string;
  lpar: string;
  token?: string;
  permissions: string[];
  statusMessage?: string;
}
