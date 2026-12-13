import { useAppStore } from '../store/appStore';

export function DataFreshnessBar() {
  const { dataMode, businessDate, snapshotInfo } = useAppStore();
  const isLive = dataMode === 'LIVE_CICS';
  return (
    <div className={`text-xs px-4 py-1 flex flex-wrap gap-4 font-mono items-center ${isLive ? 'bg-green-900 text-green-100' : 'bg-amber-900 text-amber-100'}`}>
      <span className="font-bold">{isLive ? '🟢 LIVE CICS' : '🟡 BATCH SNAPSHOT'}</span>
      {businessDate && <span>Business Date: <span className="font-bold">{businessDate}</span></span>}
      {snapshotInfo && <span>Run: <span className="font-bold">{snapshotInfo.runId}</span></span>}
      {snapshotInfo && (
        <span>Snapshot: {new Date(snapshotInfo.snapshotGeneratedAt).toLocaleString('en-IN', { timeZone: 'Asia/Kolkata' })} IST</span>
      )}
      {!isLive && (
        <span className="ml-auto font-bold text-amber-300">
          ⚠ NOT REAL-TIME — Data as of last batch run
        </span>
      )}
    </div>
  );
}
