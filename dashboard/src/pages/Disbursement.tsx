import { DemoDataBanner } from "../components/DemoDataBanner";
import { useAppStore } from "../store/appStore";
export function Disbursement() {
  const { dataMode } = useAppStore();
  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">Disbursement</h1>
        <p className="text-xs text-gray-500 mt-1">Source: LNDISB (M2). 169 disbursed, 331 exceptions in baseline. Write operations require LIVE_CICS + maker-checker.</p>
      </div>
      {dataMode !== "LIVE_CICS" && (
        <div className="bg-amber-900/30 border border-amber-700 rounded-xl p-4 text-sm text-amber-200">
          <strong>BATCH SNAPSHOT MODE</strong> — Disbursement authorization is disabled. LIVE_CICS mode + DEC-ARC-01 approval required.
        </div>
      )}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
        {[["Disbursed Loans","169","From LNDISB M2"],["Disbursement Exceptions","331","DISB_EXCEPTIONS.txt"],["Exception Rate","66.2%","Verify exact exception interpretation"]].map(([l,v,s]) => (
          <div key={l} className="bg-gray-800 rounded-xl border border-gray-700 p-5">
            <div className="text-xs text-gray-400 mb-1">{l}</div>
            <div className="text-2xl font-bold font-mono text-white">{v}</div>
            <div className="text-xs text-gray-500 mt-1">{s}</div>
          </div>
        ))}
      </div>
      <div className="bg-gray-800 rounded-xl border border-gray-700 p-5 text-xs text-gray-400">
        Disbursement requests, maker-checker authorization and status view — LIVE_CICS mode + DEC-ARC-01 required.
        DISB_EXCEPTIONS.txt interpretation must be verified against LNDISB copybook before display.
      </div>
    </div>
  );
}
