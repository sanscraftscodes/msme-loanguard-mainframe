import { useQuery } from '@tanstack/react-query';
import { fetchJobStatus } from '../services/mainframeClient';
import { useAppStore } from '../store/appStore';
import { DemoDataBanner } from '../components/DemoDataBanner';
import { StatusBadge } from '../components/StatusBadge';

const KPI_CARDS = [
  { label: 'Total Loans', value: '169', sub: 'From LOAN_ACCOUNT batch extract (M2)' },
  { label: 'Portfolio Outstanding', value: '—', sub: 'CTRLCHK C2 verified sum' },
  { label: 'NPA Accounts', value: '—', sub: 'CLASS=NPA from DPDCLS (M4)' },
  { label: 'Active EWS Alerts', value: '—', sub: 'ALRTMGR state ≠ CLOSED (M4)' },
  { label: 'Approved Applications', value: '169', sub: 'UWSCORE approved (M1 baseline)' },
  { label: 'Conditional', value: '294', sub: 'UWSCORE conditional (M1 baseline)' },
  { label: 'Referred', value: '37', sub: 'UWSCORE referred (M1 baseline)' },
  { label: 'Repay Schedules', value: '5,052', sub: 'LNSCHED rows (M2 baseline)' },
];

export function Overview() {
  const { businessDate, dataMode, snapshotInfo } = useAppStore();
  const { data: jobs, isError } = useQuery({
    queryKey: ['jobs'],
    queryFn: () => fetchJobStatus(),
    retry: 0,
  });

  return (
    <div className="space-y-6">
      <DemoDataBanner />

      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-white">Portfolio Overview</h1>
          <p className="text-sm text-gray-400 mt-1">M5 Master View — business date, service health, KPIs, batch status</p>
        </div>
        <div className="bg-gray-800 rounded-lg px-4 py-3 text-xs font-mono space-y-1 border border-gray-700">
          <div>Business Date: <span className="text-white font-bold">{businessDate || 'Not set — run PARMLOAD'}</span></div>
          <div>Mode: <span className={dataMode === 'LIVE_CICS' ? 'text-green-400' : 'text-amber-400'}>{dataMode}</span></div>
          {snapshotInfo && <div>Run ID: <span className="text-white">{snapshotInfo.runId}</span></div>}
        </div>
      </div>

      {/* KPI Grid */}
      <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
        {KPI_CARDS.map(card => (
          <div key={card.label} className="bg-gray-800 rounded-xl p-4 border border-gray-700">
            <div className="text-xs text-gray-400 mb-1">{card.label}</div>
            <div className="text-2xl font-bold text-white font-mono">{card.value}</div>
            <div className="text-xs text-gray-500 mt-1 leading-tight">{card.sub}</div>
          </div>
        ))}
      </div>

      {/* Batch Status */}
      <div className="bg-gray-800 rounded-xl border border-gray-700 overflow-hidden">
        <div className="bg-gray-700 px-4 py-2 flex items-center gap-2">
          <span className="font-semibold text-sm">⚙️ Batch Job Status</span>
          <span className="text-xs text-gray-400">MASTERJB / MASTERMN via Zowe CLI</span>
        </div>
        <div className="p-4">
          {isError && (
            <div className="text-amber-400 text-sm bg-amber-900/20 rounded p-3">
              Job status unavailable — Zowe credentials required (HTTP 401).{' '}
              See <code className="text-amber-300">docs/ZOWE_CONNECTION_GUIDE.md</code>.
            </div>
          )}
          {jobs && jobs.length > 0 ? (
            <table className="w-full text-xs font-mono">
              <thead>
                <tr className="text-gray-400 border-b border-gray-700">
                  <th className="text-left pb-2">Job Name</th>
                  <th className="text-left pb-2">Job ID</th>
                  <th className="text-left pb-2">Status</th>
                  <th className="text-left pb-2">RC</th>
                  <th className="text-left pb-2">Run ID</th>
                </tr>
              </thead>
              <tbody>
                {jobs.map(j => (
                  <tr key={j.jobId} className="border-b border-gray-800">
                    <td className="py-1.5 text-white">{j.jobName}</td>
                    <td className="py-1.5">{j.jobId}</td>
                    <td className="py-1.5"><StatusBadge status={j.status} /></td>
                    <td className="py-1.5">{j.returnCode}</td>
                    <td className="py-1.5 text-gray-400">{j.runId ?? '—'}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          ) : !isError ? (
            <p className="text-gray-500 text-sm">No job data — authenticate Zowe to see MASTERJB status.</p>
          ) : null}
        </div>
      </div>

      {/* Online Runtime Status */}
      <div className="bg-red-950/40 border border-red-800 rounded-xl p-4">
        <h2 className="font-semibold text-red-300 mb-2">🔴 Online Runtime Status: UNKNOWN_BLOCKED</h2>
        <ul className="text-xs text-gray-400 space-y-1 list-disc list-inside">
          <li>z/OSMF returned HTTP 401 — credentials expired</li>
          <li>No CICS region/URIMAP/TCPIPSERVICE definitions confirmed</li>
          <li>DEC-ARC-01 (CICS runtime approval) is unresolved</li>
          <li>Write operations (repayment, application submit, alert transition) are disabled</li>
          <li>Current operational mode: <strong className="text-amber-300">BATCH_SNAPSHOT</strong></li>
        </ul>
      </div>
    </div>
  );
}
