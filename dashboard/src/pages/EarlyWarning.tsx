import { useQuery } from "@tanstack/react-query";
import { fetchAlerts } from "../services/mainframeClient";
import { DemoDataBanner } from "../components/DemoDataBanner";
import { StatusBadge } from "../components/StatusBadge";
export function EarlyWarning() {
  const { data: alerts, isError } = useQuery({ queryKey: ["alerts"], queryFn: () => fetchAlerts(), retry: 0 });
  const bands = ["GREEN","AMBER","RED"] as const;
  const byBand = (b: string) => alerts?.filter(a => a.ewsBand === b) ?? [];
  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">Early Warning System</h1>
        <p className="text-xs text-gray-500 mt-1">Source: EWSENG (M4). GREEN/AMBER/RED board. BLOCKED on DEC-M4-03 (EWS signal weights).</p>
      </div>
      <div className="bg-amber-900/30 border border-amber-700 rounded-xl p-4 text-xs text-amber-200">
        <strong>DEC-M4-03 unresolved.</strong> EWSENG currently bands a pre-calculated score. The 7-signal weighted score calculation is not yet implemented.
      </div>
      {isError && <div className="text-xs text-gray-500 bg-gray-800 rounded p-3">EWS data unavailable — batch snapshot not loaded or Zowe auth required.</div>}
      <div className="grid grid-cols-3 gap-4">
        {bands.map(b => {
          const count = byBand(b).length;
          const color = b === "GREEN" ? "border-green-700 bg-green-950/40" : b === "AMBER" ? "border-amber-700 bg-amber-950/40" : "border-red-700 bg-red-950/40";
          const tc = b === "GREEN" ? "text-green-300" : b === "AMBER" ? "text-amber-300" : "text-red-300";
          return (
            <div key={b} className={`rounded-xl border p-6 text-center ${color}`}>
              <div className={`text-3xl font-bold font-mono ${tc}`}>{count || "—"}</div>
              <div className={`text-sm font-bold mt-1 ${tc}`}>{b}</div>
              <div className="text-xs text-gray-500 mt-1">accounts</div>
            </div>
          );
        })}
      </div>
      {alerts && alerts.length > 0 && (
        <div className="bg-gray-800 rounded-xl border border-gray-700 overflow-hidden">
          <table className="w-full text-xs font-mono">
            <thead className="bg-gray-900"><tr>{["Alert ID","Loan ID","Band","Score","State","Assigned To","SLA"].map(h => <th key={h} className="text-left px-3 py-2 text-gray-400 font-normal">{h}</th>)}</tr></thead>
            <tbody>{alerts.map(a => <tr key={a.alertId} className="border-t border-gray-700"><td className="px-3 py-2 text-white">{a.alertId}</td><td className="px-3 py-2">{a.loanId}</td><td className="px-3 py-2"><StatusBadge status={a.ewsBand} /></td><td className="px-3 py-2">{a.ewsScore}</td><td className="px-3 py-2">{a.currentState}</td><td className="px-3 py-2">{a.assignedTo}</td><td className="px-3 py-2 text-gray-400">{a.slaDeadline}</td></tr>)}</tbody>
          </table>
        </div>
      )}
    </div>
  );
}
