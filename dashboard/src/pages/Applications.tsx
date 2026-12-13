import { useState } from "react";
import { useQuery } from "@tanstack/react-query";
import { fetchApplication } from "../services/mainframeClient";
import { DemoDataBanner } from "../components/DemoDataBanner";
import { StatusBadge } from "../components/StatusBadge";
import { useAppStore } from "../store/appStore";

export function Applications() {
  const { dataMode } = useAppStore();
  const [inputId, setInputId] = useState("");
  const [searchId, setSearchId] = useState("");
  const { data, isLoading, error } = useQuery({
    queryKey: ["app", searchId],
    queryFn: () => fetchApplication(searchId),
    enabled: searchId.length > 0,
    retry: 0,
  });
  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">Loan Applications</h1>
        <p className="text-xs text-gray-500 mt-1">Source: LNAPPVAL (M1) batch output. 500 applications in baseline run. Submit requires LIVE_CICS mode via LNONAPP.</p>
      </div>
      {dataMode !== "LIVE_CICS" && (
        <div className="bg-amber-900/30 border border-amber-700 rounded-xl p-4 text-xs text-amber-200">
          <strong>BATCH SNAPSHOT MODE</strong> — New application submission is disabled. Query existing applications by App ID from last batch run.
        </div>
      )}
      <div className="flex gap-3">
        <input value={inputId} onChange={e => setInputId(e.target.value.toUpperCase())} onKeyDown={e => e.key === "Enter" && setSearchId(inputId)} placeholder="Enter App ID" className="bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-white text-sm w-56 font-mono focus:outline-none focus:border-blue-500" />
        <button onClick={() => setSearchId(inputId)} className="bg-blue-700 hover:bg-blue-600 text-white text-sm px-5 py-2 rounded-lg font-semibold">Query</button>
      </div>
      {isLoading && <div className="text-gray-400 text-sm animate-pulse">Querying…</div>}
      {error && <div className="bg-red-900/30 border border-red-700 rounded-lg p-4 text-red-300 text-sm">{String(error)}</div>}
      {data != null && <pre className="bg-gray-800 rounded-xl border border-gray-700 p-4 text-xs text-green-300 font-mono overflow-x-auto">{JSON.stringify(data, null, 2)}</pre>}
      <div className="bg-gray-800 rounded-xl border border-gray-700 p-6">
        <h2 className="font-semibold text-sm mb-3 text-gray-200">Baseline Run Summary (M1)</h2>
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4 text-xs">
          {[["Total","500"],["Valid","500"],["Rejected","0"],["GSTIN Rows","6,000"]].map(([l,v]) => (
            <div key={l} className="bg-gray-900 rounded-lg p-3">
              <div className="text-gray-400">{l}</div>
              <div className="text-xl font-bold font-mono text-white mt-1">{v}</div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
