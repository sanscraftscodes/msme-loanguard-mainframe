import { useQuery } from "@tanstack/react-query";
import { fetchJobStatus } from "../services/mainframeClient";
import { DemoDataBanner } from "../components/DemoDataBanner";
import { StatusBadge } from "../components/StatusBadge";
const WATCHED_JOBS = ["MASTERJB","MASTERMN","PRCM3K","PRCM3R","PRCM3S","PRCM4D","PRCM4P","PRCM4E","PRCM4A","PRCM5C","PRCM5A"];
export function JobConsole() {
  const { data, isLoading, isError, refetch } = useQuery({ queryKey: ["jobs-console"], queryFn: () => fetchJobStatus(), retry: 0 });
  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Job Console</h1>
          <p className="text-xs text-gray-500 mt-1">Source: Zowe CLI job status (read-only). MASTERJB, MASTERMN and member compile/run jobs. Zowe auth required.</p>
        </div>
        <button onClick={() => refetch()} className="text-xs bg-gray-700 hover:bg-gray-600 text-white px-4 py-2 rounded-lg">↻ Refresh</button>
      </div>
      {isLoading && <div className="text-gray-400 text-sm animate-pulse">Querying Zowe…</div>}
      {isError && (
        <div className="bg-amber-900/30 border border-amber-700 rounded-xl p-5 text-sm">
          <p className="text-amber-200 font-bold mb-2">⚠ Zowe authentication required</p>
          <p className="text-amber-300/70 text-xs">HTTP 401 — credentials expired. See <code className="text-amber-300">docs/ZOWE_CONNECTION_GUIDE.md</code> for reauthentication steps.</p>
          <p className="text-gray-500 text-xs mt-2">Historical evidence: JOB03819 (CC 0000 alloc), JOB03821 (CC 0004 compile), JOB03846 (CC 0004 run) under run ID T261109A</p>
        </div>
      )}
      {data && (
        <div className="bg-gray-800 rounded-xl border border-gray-700 overflow-hidden">
          <div className="bg-gray-700 px-4 py-2 font-semibold text-sm">Active / Recent Jobs</div>
          <table className="w-full text-xs font-mono">
            <thead className="bg-gray-900"><tr>{["Job Name","Job ID","Status","RC","Submitted","Completed","Run ID"].map(h => <th key={h} className="text-left px-3 py-2 text-gray-400 font-normal">{h}</th>)}</tr></thead>
            <tbody>{data.map(j => <tr key={j.jobId} className="border-t border-gray-700"><td className="px-3 py-2 text-white font-bold">{j.jobName}</td><td className="px-3 py-2">{j.jobId}</td><td className="px-3 py-2"><StatusBadge status={j.status} /></td><td className="px-3 py-2 font-bold">{j.returnCode}</td><td className="px-3 py-2 text-gray-400">{j.submittedAt}</td><td className="px-3 py-2 text-gray-400">{j.completedAt || "—"}</td><td className="px-3 py-2 text-blue-400">{j.runId || "—"}</td></tr>)}</tbody>
          </table>
        </div>
      )}
      <div className="bg-gray-800 rounded-xl border border-gray-700 p-4">
        <div className="text-xs font-semibold text-gray-400 mb-2">Monitored Jobs</div>
        <div className="flex flex-wrap gap-2">{WATCHED_JOBS.map(j => <span key={j} className="font-mono text-xs bg-gray-700 text-gray-300 px-2 py-1 rounded">{j}</span>)}</div>
      </div>
    </div>
  );
}
