import { DemoDataBanner } from "../components/DemoDataBanner";
export function GSTReconciliation() {
  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">GST Reconciliation</h1>
        <p className="text-xs text-gray-500 mt-1">Source: GSTRECON (M3) batch output. Status: BLOCKED pending DEC-M3-01.</p>
      </div>
      <div className="bg-red-950/40 border border-red-800 rounded-xl p-5">
        <h2 className="font-semibold text-red-300 mb-3">🔴 SCOPE CONFLICT — DEC-M3-01 Unresolved</h2>
        <div className="text-xs text-gray-300 space-y-2 leading-relaxed">
          <p><strong className="text-white">PDF Scope:</strong> Invoice-level purchase register vs GSTR-2B reconciliation, ITC-at-risk analysis</p>
          <p><strong className="text-white">handoff_member3.md Scope:</strong> Member 2 loan master / ledger audit starting from LOAN_ACCOUNT</p>
          <p><strong className="text-yellow-300">Action required:</strong> Project owner must approve controlling M3 scope in docs/DECISIONS_REQUIRED.md (DEC-M3-01) before this page is activated.</p>
        </div>
      </div>
      <div className="bg-gray-800 rounded-xl border border-gray-700 p-6 text-sm text-gray-400 space-y-2">
        <p>When DEC-M3-01 is approved, this page will display:</p>
        <ul className="list-disc list-inside space-y-1 text-xs">
          <li>Reconciliation counts: MATCH / PR_ONLY / GST2B_ONLY / MISMATCH / PROBABLE_MATCH</li>
          <li>ITC at risk amount by supplier GSTIN</li>
          <li>Invoice search by GSTIN + invoice number</li>
          <li>M3SUM balance equation verification</li>
        </ul>
      </div>
    </div>
  );
}
