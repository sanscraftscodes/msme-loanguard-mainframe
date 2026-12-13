import { NavLink, Link } from 'react-router-dom';
import { useAppStore } from '../store/appStore';

const NAV = [
  { to: '/',               label: 'Overview',      icon: '📊' },
  { to: '/applications',   label: 'Applications',  icon: '📋' },
  { to: '/underwriting',   label: 'Underwriting',  icon: '🔍' },
  { to: '/loan-book',      label: 'Loan Book',     icon: '📖' },
  { to: '/emi-schedules',  label: 'EMI Schedules', icon: '📅' },
  { to: '/collections',    label: 'Collections',   icon: '💰' },
  { to: '/disbursement',   label: 'Disbursement',  icon: '🏦' },
  { to: '/gst-recon',      label: 'GST Recon',     icon: '🧾' },
  { to: '/supplier-risk',  label: 'Supplier Risk', icon: '⚠️' },
  { to: '/asset-quality',  label: 'Asset Quality', icon: '📉' },
  { to: '/early-warning',  label: 'Early Warning', icon: '🚨' },
  { to: '/alerts',         label: 'Alerts',        icon: '🔔' },
  { to: '/audit-trail',    label: 'Audit Trail',   icon: '🔎' },
  { to: '/reports',        label: 'Reports',       icon: '📄' },
  { to: '/job-console',    label: 'Job Console',   icon: '⚙️' },
];

export function Navbar() {
  const { currentUser, logout, dataMode } = useAppStore();

  return (
    <nav className="bg-gray-900 border-b border-gray-800 px-3 py-2 flex items-center gap-0.5 overflow-x-auto">
      <div className="flex items-center gap-2 mr-3 shrink-0">
        <span className="text-blue-400 font-bold text-sm">⚡ CreditLens</span>
        <span className="text-gray-600 text-xs">|</span>
        <span className="text-gray-500 text-xs">MSME LoanGuard</span>
      </div>

      <div className="flex items-center gap-0.5">
        {NAV.map((item) => (
          <NavLink
            key={item.to}
            to={item.to}
            end={item.to === '/'}
            className={({ isActive }) =>
              `flex items-center gap-1 text-xs px-2.5 py-1.5 rounded whitespace-nowrap transition-colors shrink-0 ${
                isActive
                  ? 'bg-blue-700 text-white font-semibold'
                  : 'text-gray-400 hover:text-white hover:bg-gray-800'
              }`
            }>
            <span>{item.icon}</span>
            <span>{item.label}</span>
          </NavLink>
        ))}
      </div>

      {/* User Session & Security Pill */}
      <div className="ml-auto flex items-center gap-2.5 text-xs text-gray-400 shrink-0 pl-3">
        {currentUser ? (
          <div className="flex items-center gap-2 bg-gray-950 border border-gray-800 rounded-lg px-2.5 py-1">
            <span className="font-mono font-bold text-blue-300">
              {currentUser.userId}
            </span>
            <span className="text-[10px] bg-blue-950 text-blue-300 border border-blue-800 rounded px-1.5 py-0.2 font-mono">
              {currentUser.racfGroup}
            </span>
            <span className="text-gray-600 text-[10px]">|</span>
            <span className="text-gray-300 text-[11px]">
              {currentUser.role}
            </span>
            <button
              onClick={logout}
              title="Terminate RACF Session"
              className="ml-1 text-gray-500 hover:text-red-400 transition-colors text-xs font-mono">
              [Sign Out]
            </button>
          </div>
        ) : (
          <Link
            to="/login"
            className="flex items-center gap-1 bg-blue-800 hover:bg-blue-700 text-white font-semibold px-3 py-1 rounded text-xs transition-colors">
            <span>🔒</span>
            <span>RACF Sign In</span>
          </Link>
        )}

        <span
          className={`font-mono text-[11px] font-bold px-2 py-0.5 rounded ${
            dataMode === 'LIVE_CICS' ? 'bg-green-950 text-green-400 border border-green-800' : 'bg-amber-950 text-amber-400 border border-amber-800'
          }`}>
          {dataMode === 'LIVE_CICS' ? '● LIVE CICS' : '● SNAPSHOT'}
        </span>
      </div>
    </nav>
  );
}
