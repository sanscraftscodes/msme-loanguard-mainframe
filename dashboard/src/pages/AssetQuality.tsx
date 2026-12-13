import { DemoDataBanner } from "../components/DemoDataBanner";
import { StatusBadge } from "../components/StatusBadge";
export function AssetQuality() {
  const classes = [
    { cls: "STD",   dpd: "0–30",  desc: "Standard — performing",    provision: "0.25%",   count: "—" },
    { cls: "SMA-0", dpd: "31–60", desc: "Special Mention Account 0", provision: "—",       count: "—" },
    { cls: "SMA-1", dpd: "61–90", desc: "Special Mention Account 1", provision: "—",       count: "—" },
    { cls: "SMA-2", dpd: ">90",   desc: "Special Mention Account 2", provision: "—",       count: "—" },
    { cls: "NPA",   dpd: ">90+cure", desc: "Non-Performing Asset",   provision: "Varies",  count: "—" },
  ];
  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">Asset Quality</h1>
        <p className="text-xs text-gray-500 mt-1">Source: DPDCLS + PROVCALC (M4). Policy BLOCKED on DEC-M4-01 (DPD derivation) and DEC-M4-02 (provision matrix).</p>
      </div>
      <div className="bg-amber-900/30 border border-amber-700 rounded-xl p-4 text-xs text-amber-200">
        <strong>DEC-M4-01 and DEC-M4-02 unresolved.</strong> Current DPDCLS consumes a supplied DPD value from the loan master (field 23).
        It does not independently derive DPD from OLDEST_DUE_DATE + business date. This gap must be approved before production classification.
      </div>
      <div className="bg-gray-800 rounded-xl border border-gray-700 overflow-hidden">
        <div className="bg-gray-700 px-4 py-2 font-semibold text-sm">Asset Classification Framework (RBI-aligned)</div>
        <table className="w-full text-xs">
          <thead className="bg-gray-900">
            <tr>{["Class","DPD Range","Description","Provision Rate","Count"].map(h => <th key={h} className="text-left px-4 py-2 text-gray-400 font-normal">{h}</th>)}</tr>
          </thead>
          <tbody>
            {classes.map(r => (
              <tr key={r.cls} className="border-t border-gray-700">
                <td className="px-4 py-3"><StatusBadge status={r.cls} /></td>
                <td className="px-4 py-3 font-mono text-gray-300">{r.dpd}</td>
                <td className="px-4 py-3 text-gray-400">{r.desc}</td>
                <td className="px-4 py-3 font-mono text-blue-300">{r.provision}</td>
                <td className="px-4 py-3 font-mono text-gray-500">{r.count}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
