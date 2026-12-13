import { DemoDataBanner } from "../components/DemoDataBanner";
export function SupplierRisk() {
  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">Supplier Risk</h1>
        <p className="text-xs text-gray-500 mt-1">Source: ITCRISK + CIRCCHK (M3). Blocked pending DEC-M3-01.</p>
      </div>
      <div className="bg-red-950/40 border border-red-800 rounded-xl p-5 text-sm text-red-300">
        🔴 BLOCKED — M3 scope conflict (DEC-M3-01) must be resolved before ITCRISK and CIRCCHK outputs are displayed.
      </div>
      <div className="bg-gray-800 rounded-xl border border-gray-700 p-6 text-xs text-gray-400 space-y-1">
        <p>When unblocked, this page will display: supplier risk scores, ITC-at-risk amounts, circular trading flags (10% tolerance), RPT301 and RPT302 summaries.</p>
      </div>
    </div>
  );
}
