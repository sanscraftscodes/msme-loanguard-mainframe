import { useQuery } from "@tanstack/react-query";
import { fetchReports } from "../services/mainframeClient";
import { DemoDataBanner } from "../components/DemoDataBanner";
const REPORT_REGISTRY = [
  { name: "RPT201", member: "M2", desc: "Loan Master Summary Report" },
  { name: "RPT202", member: "M2", desc: "Transaction Detail Report" },
  { name: "RPT301", member: "M3", desc: "ITC Risk Analysis Report (BLOCKED DEC-M3-01)" },
  { name: "RPT302", member: "M3", desc: "Circular Trading Detection Report (BLOCKED DEC-M3-01)" },
  { name: "RPT501", member: "M5", desc: "Portfolio MIS Report" },
  { name: "RPT502", member: "M5", desc: "Audit Certificate" },
];
export function Reports() {
  const { data, isError } = useQuery({ queryKey: ["reports"], queryFn: fetchReports, retry: 0 });
  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">Reports</h1>
        <p className="text-xs text-gray-500 mt-1">Source: RPTGEN (M5). Mainframe-generated reports served via batch snapshot. Reports are display-only — calculations are mainframe-authoritative.</p>
      </div>
      {isError && <div className="text-xs text-amber-400 bg-amber-900/20 rounded p-3">Report index unavailable — batch snapshot not loaded.</div>}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
        {REPORT_REGISTRY.map(r => {
          const loaded = data?.find(d => d.name === r.name);
          return (
            <div key={r.name} className={`bg-gray-800 rounded-xl border p-5 ${r.name.startsWith("RPT30") ? "border-red-800/50" : "border-gray-700"}`}>
              <div className="flex items-center gap-2 mb-2">
                <span className="text-blue-400 font-mono font-bold">{r.name}</span>
                <span className="text-xs text-gray-500 bg-gray-700 px-2 py-0.5 rounded">{r.member}</span>
              </div>
              <p className="text-xs text-gray-400 mb-3">{r.desc}</p>
              {loaded ? (
                <div className="text-xs text-gray-500">Generated: {new Date(loaded.generatedAt).toLocaleString("en-IN")}</div>
              ) : (
                <div className="text-xs text-gray-600">Not yet loaded from batch snapshot</div>
              )}
            </div>
          );
        })}
      </div>
    </div>
  );
}
