import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { fetchSchedule } from '../services/mainframeClient';
import type { RepaySchedule } from '../types/mainframe';
import { DemoDataBanner } from '../components/DemoDataBanner';
import { StatusBadge } from '../components/StatusBadge';

export function EMISchedules() {
  const [inputId, setInputId] = useState('');
  const [searchId, setSearchId] = useState('');

  const { data: schedule, isLoading, error } = useQuery<RepaySchedule[]>({
    queryKey: ['schedule', searchId],
    queryFn: () => fetchSchedule(searchId),
    enabled: searchId.length > 0,
    retry: 0,
  });

  const paidCount = schedule?.filter(r => r.status === 'PAID').length ?? 0;
  const openCount = schedule?.filter(r => r.status === 'OPEN').length ?? 0;

  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">EMI Repayment Schedules</h1>
        <p className="text-xs text-gray-500 mt-1">Source: REPAY_SCHEDULE.txt — 11-field authoritative layout (LNSCHED M2). 5,052 schedule rows in M2 baseline.</p>
      </div>

      <div className="flex gap-3">
        <input
          value={inputId}
          onChange={e => setInputId(e.target.value.toUpperCase())}
          onKeyDown={e => e.key === 'Enter' && setSearchId(inputId)}
          placeholder="Enter Loan ID"
          className="bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-white text-sm w-56 font-mono focus:outline-none focus:border-blue-500"
        />
        <button onClick={() => setSearchId(inputId)}
          className="bg-blue-700 hover:bg-blue-600 text-white text-sm px-5 py-2 rounded-lg font-semibold transition-colors">
          Load Schedule
        </button>
      </div>

      {isLoading && <div className="text-gray-400 text-sm animate-pulse">Loading schedule…</div>}
      {error && <div className="bg-red-900/30 border border-red-700 rounded-lg p-4 text-red-300 text-sm">{String(error)}</div>}

      {schedule && (
        <>
          <div className="flex gap-4 text-sm">
            <span className="bg-green-900/50 text-green-300 px-3 py-1 rounded">Paid: {paidCount}</span>
            <span className="bg-blue-900/50 text-blue-300 px-3 py-1 rounded">Open: {openCount}</span>
            <span className="bg-gray-800 text-gray-300 px-3 py-1 rounded">Total: {schedule.length}</span>
          </div>
          <div className="bg-gray-800 rounded-xl border border-gray-700 overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full text-xs font-mono">
                <thead className="bg-gray-900">
                  <tr>
                    {['#','Due Date','Open Prin (₹)','EMI (₹)','Principal (₹)','Interest (₹)','Paid (₹)','Paid Date','Close Prin (₹)','Status'].map(h => (
                      <th key={h} className="text-left px-3 py-2 text-gray-400 font-normal whitespace-nowrap">{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {schedule.map(r => (
                    <tr key={r.instalNo} className={`border-t border-gray-700 hover:bg-gray-750 ${r.status === 'PAID' ? 'opacity-60' : ''}`}>
                      <td className="px-3 py-2 text-gray-400">{r.instalNo}</td>
                      <td className="px-3 py-2 text-white">{r.dueDate}</td>
                      <td className="px-3 py-2 text-right">{r.openPrin}</td>
                      <td className="px-3 py-2 text-right font-bold text-blue-300">{r.emiAmt}</td>
                      <td className="px-3 py-2 text-right">{r.prinComp}</td>
                      <td className="px-3 py-2 text-right">{r.intComp}</td>
                      <td className="px-3 py-2 text-right text-green-300">{r.paidAmt}</td>
                      <td className="px-3 py-2 text-gray-400">{r.paidDate || '—'}</td>
                      <td className="px-3 py-2 text-right">{r.closePrin}</td>
                      <td className="px-3 py-2"><StatusBadge status={r.status} /></td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </>
      )}
    </div>
  );
}
