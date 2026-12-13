import { useState } from 'react';
import { postRepayment } from '../services/mainframeClient';
import { useAppStore } from '../store/appStore';
import { ConfirmationModal } from '../components/ConfirmationModal';
import { DemoDataBanner } from '../components/DemoDataBanner';

export function Collections() {
  const { dataMode } = useAppStore();
  const isLive = dataMode === 'LIVE_CICS';
  const [loanId, setLoanId] = useState('');
  const [amount, setAmount] = useState('');
  const [date, setDate] = useState(new Date().toISOString().slice(0, 10));
  const [payerRef, setPayerRef] = useState('');
  const [showConfirm, setShowConfirm] = useState(false);
  const [result, setResult] = useState<object | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [posting, setPosting] = useState(false);

  const handlePost = async () => {
    setShowConfirm(false);
    setPosting(true);
    setResult(null);
    setError(null);
    try {
      const r = await postRepayment({
        loanId: loanId.trim(),
        paymentAmount: amount.trim(),
        paymentDate: date,
        payerReference: payerRef.trim(),
        idempotencyKey: crypto.randomUUID(),
      });
      setResult(r);
    } catch (e: unknown) {
      setError(e instanceof Error ? e.message : String(e));
    } finally {
      setPosting(false);
    }
  };

  return (
    <div className="space-y-6">
      <DemoDataBanner />
      <div>
        <h1 className="text-2xl font-bold text-white">Collections — Repayment Entry</h1>
        <p className="text-xs text-gray-500 mt-1">Source: LNONRPY (CICS) → LOAN_TXN VSAM. Waterfall: PENAL → INT → PRIN (COBOL-computed)</p>
      </div>

      {!isLive && (
        <div className="bg-amber-900/40 border border-amber-700 rounded-xl p-4 text-sm">
          <p className="text-amber-200 font-bold mb-2">⚠ BATCH SNAPSHOT MODE — Repayment posting is disabled</p>
          <p className="text-amber-300/80 text-xs">
            LIVE_CICS mode is required for financial writes. Online runtime is <strong>BLOCKED</strong> pending
            DEC-ARC-01 approval. See <code>docs/ONLINE_CAPABILITY_ASSESSMENT.md</code>.
            In batch mode, this page is read-only.
          </p>
        </div>
      )}

      <div className="bg-gray-800 rounded-xl border border-gray-700 p-6 max-w-lg">
        <div className="text-xs text-blue-400 bg-blue-900/30 rounded p-3 mb-5 leading-relaxed">
          <strong>Note:</strong> Enter the <em>total payment amount only</em>.
          The mainframe COBOL program (LNONRPY) calculates the allocation waterfall
          (PENAL → INT → PRIN). The browser does not compute or display component amounts
          until the mainframe returns the posted transaction.
        </div>

        <div className="space-y-4">
          {[
            { label: 'Loan ID', value: loanId, setter: setLoanId, placeholder: 'e.g. LN000000001', mono: true },
            { label: 'Total Payment Amount (₹)', value: amount, setter: setAmount, placeholder: 'e.g. 25000.00', mono: true },
            { label: 'Payment Date', value: date, setter: setDate, placeholder: 'YYYY-MM-DD', mono: true },
            { label: 'Payer Reference (NEFT/UPI/Cheque)', value: payerRef, setter: setPayerRef, placeholder: 'e.g. NEFT123456', mono: true },
          ].map(({ label, value, setter, placeholder, mono }) => (
            <div key={label}>
              <label className="block text-xs text-gray-400 mb-1">{label}</label>
              <input
                value={value}
                onChange={e => setter(e.target.value)}
                placeholder={placeholder}
                disabled={!isLive}
                className={`w-full bg-gray-900 border border-gray-700 rounded-lg px-3 py-2 text-white text-sm focus:outline-none focus:border-blue-500 disabled:opacity-40 disabled:cursor-not-allowed ${mono ? 'font-mono' : ''}`}
              />
            </div>
          ))}
        </div>

        <button
          onClick={() => setShowConfirm(true)}
          disabled={!isLive || posting || !loanId || !amount || !payerRef}
          className="mt-5 w-full bg-green-700 hover:bg-green-600 disabled:bg-gray-700 disabled:text-gray-500 disabled:cursor-not-allowed text-white font-bold py-2.5 rounded-lg transition-colors">
          {posting ? 'Posting…' : 'Post Repayment'}
        </button>
      </div>

      {showConfirm && (
        <ConfirmationModal
          title="Confirm Repayment Posting"
          message={`Post payment of ₹${amount} against loan ${loanId} with reference ${payerRef}? This writes to the mainframe VSAM dataset and cannot be undone without a journal reversal.`}
          onConfirm={handlePost}
          onCancel={() => setShowConfirm(false)}
          confirmLabel="Post Payment"
          dangerous
        />
      )}

      {result && (
        <div className="bg-gray-800 rounded-xl border border-green-700 p-4">
          <p className="text-green-400 text-xs font-semibold mb-2">✅ Posted — mainframe response:</p>
          <pre className="text-xs text-green-300 font-mono overflow-x-auto">{JSON.stringify(result, null, 2)}</pre>
        </div>
      )}
      {error && (
        <div className="bg-red-900/30 border border-red-700 rounded-xl p-4 text-red-300 text-sm">
          <strong>Error:</strong> {error}
          {error.includes('timeout') && (
            <p className="text-xs mt-2 text-red-400">
              After a timeout: query the transaction by payer reference to check if it was posted.
              Do NOT resubmit — use a new idempotencyKey only if confirmed not posted.
            </p>
          )}
        </div>
      )}
    </div>
  );
}
