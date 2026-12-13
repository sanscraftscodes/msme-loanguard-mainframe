import { DemoDataBanner } from "../components/DemoDataBanner";
export function Underwriting() {
  const decisions = [
    { label: "Approved", count: 169, color: "text-green-400", bar: "bg-green-700", pct: 33.8 },
    { label: "Conditional", count: 294, color: "text-yellow-400", bar: "bg-yellow-700", pct: 58.8 },
    { label: "Referred", count: 37, color: "text-orange-400", bar: "bg-orange-700", pct: 7.4 },
    { label: "Declined", count: 0, color: "text-red-400", bar: "bg-red-700", pct: 0 },
  ];
  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">Underwriting Decisions</h1>
        <p className="text-xs text-gray-500 mt-1">Source: UWSCORE (M1) batch output. 500 applications processed in baseline run.</p>
      </div>
      <div className="bg-gray-800 rounded-xl border border-gray-700 p-6">
        <h2 className="font-semibold text-sm mb-4 text-gray-200">Decision Distribution — Baseline Run</h2>
        <div className="space-y-4">
          {decisions.map(d => (
            <div key={d.label}>
              <div className="flex justify-between text-sm mb-1">
                <span className={d.color}>{d.label}</span>
                <span className="font-mono text-white">{d.count} ({d.pct}%)</span>
              </div>
              <div className="w-full bg-gray-700 rounded-full h-3">
                <div className={`${d.bar} h-3 rounded-full`} style={{ width: `${d.pct}%` }} />
              </div>
            </div>
          ))}
        </div>
      </div>
      <div className="bg-gray-800 rounded-xl border border-gray-700 p-5 text-xs text-gray-400 leading-relaxed">
        <strong className="text-gray-200">Score breakdown and reason codes</strong> — available when LNONAPP (CICS) is provisioned and DEC-ARC-01 is approved.
        In batch mode: UW decisions are from the last UWSCORE run. The browser does not calculate scores.
      </div>
    </div>
  );
}
