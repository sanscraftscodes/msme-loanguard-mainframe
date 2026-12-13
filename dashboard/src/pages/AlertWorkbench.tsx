import { DemoDataBanner } from "../components/DemoDataBanner";
import { useAppStore } from "../store/appStore";
export function AlertWorkbench() {
  const { dataMode } = useAppStore();
  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">Alert Workbench</h1>
        <p className="text-xs text-gray-500 mt-1">Source: ALRTMGR (M4). Assign/transition alerts per server-side policy. BLOCKED on DEC-M4-04, DEC-M4-05, DEC-ARC-02.</p>
      </div>
      {dataMode !== "LIVE_CICS" && (
        <div className="bg-amber-900/30 border border-amber-700 rounded-xl p-4 text-sm text-amber-200">
          <strong>BATCH SNAPSHOT MODE</strong> — Alert transitions are disabled. LIVE_CICS mode + DEC-ARC-02 approval required.
          The browser does not approve or close alerts without mainframe ALRTMGR validation.
        </div>
      )}
      <div className="bg-red-950/30 border border-red-800 rounded-xl p-5 text-xs space-y-2 text-gray-300">
        <p className="font-bold text-red-300">Policy Blockers (from DEC-M4-04 / DEC-M4-05):</p>
        <ul className="list-disc list-inside space-y-1 text-gray-400">
          <li>Alert SLA thresholds not approved (DEC-M4-04)</li>
          <li>Persistent alert state/history and cross-run idempotency not demonstrated (DEC-M4-05)</li>
          <li>CICS runtime (DEC-ARC-02) not provisioned</li>
        </ul>
        <p className="text-gray-500 mt-2">When unblocked: assign, review, and transition alerts per ALRTMGR server-side policy. Transitions are atomic with SYNCPOINT.</p>
      </div>
    </div>
  );
}
