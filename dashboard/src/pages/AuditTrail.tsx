import { useState } from "react";
import { useQuery } from "@tanstack/react-query";
import { fetchAuditTrail } from "../services/mainframeClient";
import { DemoDataBanner } from "../components/DemoDataBanner";
export function AuditTrail() {
  const [loanId, setLoanId] = useState("");
  const [userId, setUserId] = useState("");
  const [search, setSearch] = useState<{loanId?:string;userId?:string}>({});
  const { data, isLoading, isError } = useQuery({
    queryKey: ["audit", search],
    queryFn: () => fetchAuditTrail(search),
    enabled: Object.keys(search).length > 0,
    retry: 0,
  });
  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">Audit Trail</h1>
        <p className="text-xs text-gray-500 mt-1">Source: AUDITGEN (M5) merged audit output. Search by loan ID or user ID.</p>
      </div>
      <div className="flex flex-wrap gap-3">
        <input value={loanId} onChange={e => setLoanId(e.target.value.toUpperCase())} placeholder="Loan ID" className="bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-white text-sm w-48 font-mono focus:outline-none focus:border-blue-500" />
        <input value={userId} onChange={e => setUserId(e.target.value.toUpperCase())} placeholder="User ID" className="bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-white text-sm w-40 font-mono focus:outline-none focus:border-blue-500" />
        <button onClick={() => setSearch({ ...(loanId ? {loanId} : {}), ...(userId ? {userId} : {}) })} className="bg-blue-700 hover:bg-blue-600 text-white text-sm px-5 py-2 rounded-lg font-semibold">Search</button>
      </div>
      {isLoading && <div className="text-gray-400 text-sm animate-pulse">Searching audit trail…</div>}
      {isError && <div className="text-xs text-gray-500 bg-gray-800 rounded p-3">Audit data unavailable — batch snapshot not loaded or Zowe auth required.</div>}
      {data && data.length > 0 ? (
        <div className="bg-gray-800 rounded-xl border border-gray-700 overflow-hidden">
          <table className="w-full text-xs font-mono">
            <thead className="bg-gray-900"><tr>{["Event ID","Loan ID","User","Type","Date","Time","Source","Description"].map(h => <th key={h} className="text-left px-3 py-2 text-gray-400 font-normal">{h}</th>)}</tr></thead>
            <tbody>{data.map(e => <tr key={e.eventId} className="border-t border-gray-700 hover:bg-gray-750"><td className="px-3 py-2 text-white">{e.eventId}</td><td className="px-3 py-2">{e.loanId}</td><td className="px-3 py-2">{e.userId}</td><td className="px-3 py-2 text-blue-300">{e.eventType}</td><td className="px-3 py-2">{e.eventDate}</td><td className="px-3 py-2">{e.eventTime}</td><td className="px-3 py-2 text-gray-400">{e.sourceSystem}</td><td className="px-3 py-2 text-gray-300 max-w-xs truncate">{e.description}</td></tr>)}</tbody>
          </table>
        </div>
      ) : data && <div className="text-gray-500 text-sm">No audit events found for search criteria.</div>}
    </div>
  );
}
