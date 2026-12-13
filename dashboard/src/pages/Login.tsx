import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAppStore } from '../store/appStore';
import { loginToMainframe } from '../services/authService';

const SAMPLE_USERS = [
  { id: 'ADMIN01',   role: 'Demo System Admin', group: 'LNGADMIN', desc: 'Development profile only' },
  { id: 'OFFICER1', role: 'Credit Officer', group: 'LNGOFFCR', desc: 'Underwriting & Loan Origination' },
  { id: 'COLLECT1', role: 'Collections', group: 'LNGCLTR', desc: 'Repayments & Schedules' },
  { id: 'RISKMGR1', role: 'Risk Manager', group: 'LNGRISK', desc: 'EWS Surveillance & Alerts' },
  { id: 'AUDITOR1', role: 'Internal Audit', group: 'LNGAUDIT', desc: 'Read-only Audit & MIS' },
];

export function Login() {
  const navigate = useNavigate();
  const { setCurrentUser, dataMode } = useAppStore();
  const [userId, setUserId] = useState('ADMIN01');
  const [password, setPassword] = useState('••••••••');
  const [lpar, setLpar] = useState('ZOS24');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setLoading(true);
    try {
      const user = await loginToMainframe({
        userId,
        password,
        lpar,
      });
      setCurrentUser(user);
      navigate('/');
    } catch (err: unknown) {
      setError(err instanceof Error ? err.message : String(err));
    } finally {
      setLoading(false);
    }
  };

  const handleQuickSelect = (uid: string) => {
    setUserId(uid);
    setPassword('');
    setError(null);
  };

  return (
    <div className="min-h-screen bg-gray-950 text-gray-100 flex flex-col justify-center items-center p-4">
      <div className="max-w-md w-full space-y-6">
        {/* Header */}
        <div className="text-center space-y-2">
          <div className="inline-flex items-center gap-2 bg-blue-900/40 border border-blue-700/60 rounded-full px-4 py-1 text-xs text-blue-300 font-mono">
            <span>🔒</span>
            <span>IBM z/OS SAF / RACF Gateway</span>
          </div>
          <h1 className="text-3xl font-extrabold text-white tracking-tight">
            ⚡ CreditLens
          </h1>
          <p className="text-xs text-gray-400">
            MSME LoanGuard · Mainframe Enterprise Portal
          </p>
        </div>

        {/* Login Form Box */}
        <div className="bg-gray-900 border border-gray-800 rounded-2xl shadow-2xl p-6 sm:p-8 space-y-6">
          <div className="flex items-center justify-between pb-4 border-b border-gray-800">
            <div>
              <div className="text-sm font-semibold text-white">Mainframe Sign In</div>
              <div className="text-xs text-gray-500 font-mono">Target LPAR: {lpar}</div>
            </div>
            <span className={`text-xs px-2 py-0.5 rounded font-mono font-bold ${dataMode === 'LIVE_CICS' ? 'bg-green-900 text-green-300' : 'bg-amber-900 text-amber-300'}`}>
              {dataMode === 'LIVE_CICS' ? 'LIVE CICS' : 'SNAPSHOT BRIDGE'}
            </span>
          </div>

          {error && (
            <div className="bg-red-950/60 border border-red-800 rounded-xl p-3 text-xs text-red-300 font-mono leading-relaxed">
              <strong>SAF Authentication Error:</strong> {error}
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-4">
            <div>
              <label className="block text-xs font-semibold text-gray-400 mb-1">
                RACF USER ID
              </label>
              <input
                type="text"
                value={userId}
                onChange={(e) => setUserId(e.target.value.toUpperCase())}
                placeholder="e.g. ADMIN01"
                maxLength={8}
                required
                className="w-full bg-gray-950 border border-gray-700 rounded-xl px-3 py-2 text-white text-sm font-mono tracking-wider focus:outline-none focus:border-blue-500 uppercase"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-gray-400 mb-1">
                RACF PASSWORD / PASSPHRASE
              </label>
              <input
                type="password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="Enter password"
                required
                className="w-full bg-gray-950 border border-gray-700 rounded-xl px-3 py-2 text-white text-sm font-mono focus:outline-none focus:border-blue-500"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-gray-400 mb-1">
                SYSTEM / LPAR IDENTITY
              </label>
              <select
                value={lpar}
                onChange={(e) => setLpar(e.target.value)}
                className="w-full bg-gray-950 border border-gray-700 rounded-xl px-3 py-2 text-white text-xs font-mono focus:outline-none focus:border-blue-500">
                <option value="ZOS24">ZOS24 - Configured Mainframe LPAR</option>
                <option value="TEST01">TEST01 - CICS Sandbox Region</option>
                <option value="DRSITE">DRSITE - Disaster Recovery Site</option>
              </select>
            </div>

            <button
              type="submit"
              disabled={loading || !userId || !password}
              className="w-full bg-blue-700 hover:bg-blue-600 disabled:bg-gray-800 disabled:text-gray-600 text-white font-bold py-2.5 rounded-xl transition-colors text-sm shadow-lg shadow-blue-900/30">
              {loading ? 'Authenticating with RACF…' : 'Authenticate & Enter'}
            </button>
          </form>

          {/* Quick Profile Selectors for Testing */}
          <div className="pt-2 border-t border-gray-800">
            <div className="text-xs text-gray-500 mb-2 font-mono">
              ⚡ Quick Authenticate (Mainframe Profiles):
            </div>
            <div className="grid grid-cols-2 gap-2 text-xs">
              {SAMPLE_USERS.map((u) => (
                <button
                  key={u.id}
                  type="button"
                  onClick={() => handleQuickSelect(u.id)}
                  className={`text-left p-2 rounded-lg border transition-colors ${
                    userId === u.id
                      ? 'bg-blue-900/40 border-blue-600 text-blue-200'
                      : 'bg-gray-950 border-gray-800 hover:border-gray-700 text-gray-400 hover:text-white'
                  }`}>
                  <div className="font-mono font-bold text-white">{u.id}</div>
                  <div className="text-[10px] text-gray-500 truncate">{u.role} ({u.group})</div>
                </button>
              ))}
            </div>
          </div>
        </div>

        {/* Security Disclaimers */}
        <div className="text-center text-[11px] text-gray-600 space-y-1">
          <p>Local demo authentication does not provide production RACF protection.</p>
          <p>Live audit logging requires an approved mainframe service.</p>
        </div>
      </div>
    </div>
  );
}
