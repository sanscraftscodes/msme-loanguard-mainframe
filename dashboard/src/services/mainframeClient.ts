/**
 * MSME LoanGuard – Mainframe API Client (dual-mode)
 *
 * Mode A: LIVE_CICS   – real CICS HTTPS endpoint (requires DEC-ARC-01 approval)
 * Mode B: BATCH_SNAPSHOT – local JSON snapshots of authoritative batch output (current operational mode)
 *
 * THE BROWSER PERFORMS ZERO BUSINESS CALCULATIONS.
 * All amounts, decisions, classifications and scores come from mainframe COBOL.
 */

import axios, { AxiosInstance } from 'axios';
import type {
  LoanAccount,
  LoanTransaction,
  RepaySchedule,
  EWSAlert,
  AuditEvent,
  JobStatus,
  GSTReconSummary,
  RepaymentRequest,
  RepaymentResponse,
} from '../types/mainframe';

export type { DataMode } from '../types/mainframe';

export interface ClientConfig {
  mode: 'LIVE_CICS' | 'BATCH_SNAPSHOT';
  /** Mode A: base URL of CICS HTTPS listener, e.g. https://your-zosmf-host.example.com:44300 */
  cicsBaseUrl?: string;
  /** Mode B: base URL of snapshot proxy, e.g. /api/snapshot */
  snapshotBaseUrl?: string;
  authToken?: string;
}

let _config: ClientConfig = {
  mode: 'BATCH_SNAPSHOT',
  snapshotBaseUrl: '/api/snapshot',
};

let _http: AxiosInstance = axios.create({ baseURL: _config.snapshotBaseUrl, timeout: 30000 });

export function configureClient(cfg: ClientConfig): void {
  _config = cfg;
  _http = axios.create({
    baseURL: cfg.mode === 'LIVE_CICS' ? cfg.cicsBaseUrl : cfg.snapshotBaseUrl,
    headers: cfg.authToken ? { Authorization: `Bearer ${cfg.authToken}` } : {},
    timeout: 30000,
  });
}

export function getMode(): 'LIVE_CICS' | 'BATCH_SNAPSHOT' { return _config.mode; }

function requireLiveCICS(operation: string): void {
  if (_config.mode !== 'LIVE_CICS') {
    throw new Error(
      `${operation} requires LIVE_CICS mode. Current mode: BATCH_SNAPSHOT. ` +
      'Online runtime is BLOCKED pending DEC-ARC-01 approval. ' +
      'See docs/ONLINE_CAPABILITY_ASSESSMENT.md'
    );
  }
}

export async function fetchLoan(loanId: string): Promise<LoanAccount> {
  if (_config.mode === 'LIVE_CICS') {
    const r = await _http.get<LoanAccount>(`/lnguard/v1/loans/${loanId}`);
    return r.data;
  }
  const r = await _http.get<LoanAccount>(`/loans/${loanId}`);
  return { ...r.data, dataMode: 'BATCH_SNAPSHOT' };
}

export async function fetchTransactions(loanId: string): Promise<LoanTransaction[]> {
  if (_config.mode === 'LIVE_CICS') {
    const r = await _http.get<LoanTransaction[]>(`/lnguard/v1/loans/${loanId}/transactions`);
    return r.data;
  }
  const r = await _http.get<LoanTransaction[]>(`/transactions/${loanId}`);
  return r.data.map(t => ({ ...t, dataMode: 'BATCH_SNAPSHOT' as const }));
}

export async function fetchSchedule(loanId: string): Promise<RepaySchedule[]> {
  if (_config.mode === 'LIVE_CICS') {
    const r = await _http.get<RepaySchedule[]>(`/lnguard/v1/loans/${loanId}/schedule`);
    return r.data;
  }
  const r = await _http.get<RepaySchedule[]>(`/schedules/${loanId}`);
  return r.data.map(s => ({ ...s, dataMode: 'BATCH_SNAPSHOT' as const }));
}

export async function postRepayment(payload: RepaymentRequest): Promise<RepaymentResponse> {
  requireLiveCICS('Repayment posting');
  const r = await _http.post<RepaymentResponse>(
    `/lnguard/v1/loans/${payload.loanId}/repayments`,
    payload
  );
  return r.data;
}

export async function fetchApplication(appId: string): Promise<unknown> {
  if (_config.mode === 'LIVE_CICS') {
    const r = await _http.get(`/lnguard/v1/applications/${appId}`);
    return r.data;
  }
  const r = await _http.get(`/applications/${appId}`);
  return { ...r.data as object, dataMode: 'BATCH_SNAPSHOT' };
}

export async function submitApplication(payload: object): Promise<unknown> {
  requireLiveCICS('Application submission');
  const r = await _http.post('/lnguard/v1/applications', payload);
  return r.data;
}

export async function fetchAlerts(params?: { loanId?: string; band?: string }): Promise<EWSAlert[]> {
  if (_config.mode === 'LIVE_CICS') {
    const r = await _http.get<EWSAlert[]>('/lnguard/v1/alerts', { params });
    return r.data;
  }
  const r = await _http.get<EWSAlert[]>('/alerts', { params });
  return r.data.map(a => ({ ...a, dataMode: 'BATCH_SNAPSHOT' as const }));
}

export async function transitionAlert(payload: {
  alertId: string; fromState: string; toState: string;
  assignedTo: string; remark: string; idempotencyKey: string;
}): Promise<unknown> {
  requireLiveCICS('Alert transition');
  const r = await _http.post(`/lnguard/v1/alerts/${payload.alertId}/transitions`, payload);
  return r.data;
}

export async function fetchAuditTrail(params: {
  loanId?: string; userId?: string; requestId?: string; dateFrom?: string; dateTo?: string;
}): Promise<AuditEvent[]> {
  const r = await _http.get<AuditEvent[]>(
    _config.mode === 'LIVE_CICS' ? '/lnguard/v1/audit' : '/audit',
    { params }
  );
  return r.data;
}

export async function fetchJobStatus(jobName?: string): Promise<JobStatus[]> {
  const r = await _http.get<JobStatus[]>('/jobs', { params: jobName ? { jobName } : undefined });
  return r.data;
}

export async function fetchReports(): Promise<{ name: string; datasetName: string; generatedAt: string }[]> {
  const r = await _http.get('/reports');
  return r.data as { name: string; datasetName: string; generatedAt: string }[];
}

export async function fetchGSTRecon(params?: { gstin?: string; period?: string }): Promise<GSTReconSummary> {
  const r = await _http.get<GSTReconSummary>('/gst-recon', { params });
  return { ...r.data, dataMode: 'BATCH_SNAPSHOT' };
}

export async function fetchSupplierRisk(supplierGstin: string): Promise<unknown> {
  const r = await _http.get(`/supplier-risk/${supplierGstin}`);
  return { ...r.data as object, dataMode: 'BATCH_SNAPSHOT' };
}

export async function fetchAssetQuality(loanId: string): Promise<unknown> {
  const r = await _http.get(`/asset-quality/${loanId}`);
  return { ...r.data as object, dataMode: 'BATCH_SNAPSHOT' };
}
