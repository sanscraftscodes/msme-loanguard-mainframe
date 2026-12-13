import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { fetchLoan, fetchTransactions } from '../services/mainframeClient';
import type { LoanAccount } from '../types/mainframe';
import { DemoDataBanner } from '../components/DemoDataBanner';
import { StatusBadge } from '../components/StatusBadge';
import { useAppStore } from '../store/appStore';

const LOAN_FIELDS: Array<{ label: string; key: keyof LoanAccount; note?: string }> = [
  { label: 'Loan ID',              key: 'loanId' },
  { label: 'Borrower ID',          key: 'borrowerId' },
  { label: 'App ID',               key: 'appId' },
  { label: 'Product Code',         key: 'prodCode' },
  { label: 'Sanction Amount (₹)',  key: 'sanctionAmt' },
  { label: 'Disbursed Amount (₹)', key: 'disbursedAmt' },
  { label: 'Outstanding Prin (₹)', key: 'outstandingPrin', note: 'Authoritative — COBOL' },
  { label: 'Overdue Principal (₹)',key: 'overduePrin' },
  { label: 'Overdue Interest (₹)', key: 'overdueInt' },
  { label: 'Penal Due (₹)',        key: 'penalDue' },
  { label: 'ROI (%)',              key: 'roi' },
  { label: 'Tenure (months)',      key: 'tenure' },
  { label: 'EMI Amount (₹)',       key: 'emiAmt', note: 'COBOL-calculated' },
  { label: 'EMI Day',             key: 'emiDay' },
  { label: 'Disbursement Date',    key: 'disbDate' },
  { label: 'First EMI Date',       key: 'firstEmiDate' },
  { label: 'Maturity Date',        key: 'maturityDate' },
  { label: 'Status',              key: 'status' },
  { label: 'Secured',             key: 'secured' },
  { label: 'Collateral Value (₹)', key: 'collateralVal' },
  { label: 'Last Paid Date',      key: 'lastPaidDate' },
  { label: 'Oldest Due Date',     key: 'oldestDueDate' },
  { label: 'DPD (days)',          key: 'dpd' },
  { label: 'Asset Class',         key: 'assetClass', note: 'DPDCLS (M4)' },
  { label: 'Class Date',          key: 'classDate' },
  { label: 'NPA Date',            key: 'npaDate' },
];

export function LoanBook() {
  const [inputId, setInputId] = useState('');
  const [searchId, setSearchId] = useState('');
  const { dataMode, snapshotInfo } = useAppStore();

  const { data: loan, isLoading, error } = useQuery<LoanAccount>({
    queryKey: ['loan', searchId],
    queryFn: () => fetchLoan(searchId),
    enabled: searchId.length > 0,
    retry: 0,
  });

  const { data: txns } = useQuery({
    queryKey: ['txns', searchId],
    queryFn: () => fetchTransactions(searchId),
    enabled: searchId.length > 0 && !!loan,
    retry: 0,
  });

  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">Loan Book</h1>
        <p className="text-xs text-gray-500 mt-1">Source: LOAN_ACCOUNT.txt — 26-field authoritative layout (LNJOIN/LNDISB M2)</p>
      </div>

      <div className="flex gap-3">
        <input
          value={inputId}
          onChange={e => setInputId(e.target.value.toUpperCase())}
          onKeyDown={e => e.key === 'Enter' && setSearchId(inputId)}
          placeholder="Enter Loan ID"
          className="bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-white text-sm w-56 font-mono focus:outline-none focus:border-blue-500"
        />
        <button
          onClick={() => setSearchId(inputId)}
          className="bg-blue-700 hover:bg-blue-600 text-white text-sm px-5 py-2 rounded-lg font-semibold transition-colors">
          Inquire
        </button>
        {searchId && (
          <div className="text-xs text-gray-500 self-center font-mono">
            Mode: <span className={dataMode === 'LIVE_CICS' ? 'text-green-400' : 'text-amber-400'}>{dataMode}</span>
            {snapshotInfo && <span className="ml-2">Run: {snapshotInfo.runId}</span>}
          </div>
        )}
      </div>

      {isLoading && <div className="text-gray-400 text-sm animate-pulse">Fetching from mainframe…</div>}
      {error && (
        <div className="bg-red-900/30 border border-red-700 rounded-lg p-4 text-red-300 text-sm">
          {String(error)}
        </div>
      )}

      {loan && (
        <div className="bg-gray-800 rounded-xl border border-gray-700 overflow-hidden">
          <div className="bg-gray-700 px-4 py-2 flex gap-6 text-xs font-mono items-center">
            <span className="font-bold text-white">{loan.loanId}</span>
            <StatusBadge status={loan.assetClass} />
            <StatusBadge status={loan.status} />
            <span className="ml-auto text-gray-400">
              {dataMode === 'LIVE_CICS' ? '🟢 LIVE' : '🟡 BATCH SNAPSHOT'}
            </span>
          </div>
          <dl className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-4">
            {LOAN_FIELDS.map(({ label, key, note }) => (
              <div key={key} className="px-4 py-3 border-b border-r border-gray-700/50">
                <dt className="text-xs text-gray-500 mb-0.5">{label}{note && <span className="ml-1 text-blue-500">({note})</span>}</dt>
                <dd className="text-sm text-white font-mono">{String(loan[key] ?? '—')}</dd>
              </div>
            ))}
          </dl>
        </div>
      )}

      {txns && txns.length > 0 && (
        <div className="bg-gray-800 rounded-xl border border-gray-700 overflow-hidden">
          <div className="bg-gray-700 px-4 py-2 font-semibold text-sm">Transaction Ledger (LOAN_TXN.txt)</div>
          <div className="overflow-x-auto">
            <table className="w-full text-xs font-mono">
              <thead className="bg-gray-900">
                <tr>
                  {['TXN ID','Date','Type','Amount (₹)','Principal (₹)','Interest (₹)','Penal (₹)','Status','Description'].map(h => (
                    <th key={h} className="text-left px-3 py-2 text-gray-400 font-normal">{h}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {txns.map(t => (
                  <tr key={t.txnId} className="border-t border-gray-700 hover:bg-gray-750">
                    <td className="px-3 py-2 text-white">{t.txnId}</td>
                    <td className="px-3 py-2">{t.txnDate}</td>
                    <td className="px-3 py-2">{t.txnType}</td>
                    <td className="px-3 py-2 text-right">{t.txnAmt}</td>
                    <td className="px-3 py-2 text-right">{t.prinAmt}</td>
                    <td className="px-3 py-2 text-right">{t.intAmt}</td>
                    <td className="px-3 py-2 text-right">{t.penalAmt}</td>
                    <td className="px-3 py-2"><StatusBadge status={t.status} /></td>
                    <td className="px-3 py-2 text-gray-400 max-w-xs truncate">{t.description}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
}
