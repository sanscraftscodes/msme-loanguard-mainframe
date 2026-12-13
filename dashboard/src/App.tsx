import { BrowserRouter, Routes, Route } from 'react-router-dom';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MainLayout } from './components/MainLayout';
import { ProtectedRoute } from './components/ProtectedRoute';
import { Login } from './pages/Login';
import { Overview } from './pages/Overview';
import { Applications } from './pages/Applications';
import { Underwriting } from './pages/Underwriting';
import { LoanBook } from './pages/LoanBook';
import { EMISchedules } from './pages/EMISchedules';
import { Collections } from './pages/Collections';
import { Disbursement } from './pages/Disbursement';
import { GSTReconciliation } from './pages/GSTReconciliation';
import { SupplierRisk } from './pages/SupplierRisk';
import { AssetQuality } from './pages/AssetQuality';
import { EarlyWarning } from './pages/EarlyWarning';
import { AlertWorkbench } from './pages/AlertWorkbench';
import { AuditTrail } from './pages/AuditTrail';
import { Reports } from './pages/Reports';
import { JobConsole } from './pages/JobConsole';

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      retry: 1,
      staleTime: 5 * 60 * 1000,
      refetchOnWindowFocus: false,
    },
  },
});

export function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <BrowserRouter>
        <Routes>
          {/* Mainframe Sign-In Page */}
          <Route path="/login" element={<Login />} />

          {/* Application Layout */}
          <Route element={<MainLayout />}>
            <Route index element={<Overview />} />
            <Route path="applications"  element={<Applications />} />
            <Route path="underwriting"  element={<Underwriting />} />
            <Route path="loan-book"     element={<LoanBook />} />
            <Route path="emi-schedules" element={<EMISchedules />} />

            {/* Role-gated Financial Operations */}
            <Route
              path="collections"
              element={
                <ProtectedRoute requiredRole={['COLLECTIONS', 'ADMIN']}>
                  <Collections />
                </ProtectedRoute>
              }
            />
            <Route
              path="disbursement"
              element={
                <ProtectedRoute requiredRole={['OFFICER', 'ADMIN']}>
                  <Disbursement />
                </ProtectedRoute>
              }
            />

            {/* Risk & Surveillance Operations */}
            <Route path="gst-recon"     element={<GSTReconciliation />} />
            <Route path="supplier-risk" element={<SupplierRisk />} />
            <Route path="asset-quality" element={<AssetQuality />} />
            <Route path="early-warning" element={<EarlyWarning />} />
            <Route
              path="alerts"
              element={
                <ProtectedRoute requiredRole={['RISK_MGR', 'ADMIN']}>
                  <AlertWorkbench />
                </ProtectedRoute>
              }
            />

            {/* Audit & Administrative Operations */}
            <Route
              path="audit-trail"
              element={
                <ProtectedRoute requiredRole={['AUDITOR', 'ADMIN']}>
                  <AuditTrail />
                </ProtectedRoute>
              }
            />
            <Route path="reports"       element={<Reports />} />
            <Route
              path="job-console"
              element={
                <ProtectedRoute requiredRole={['ADMIN']}>
                  <JobConsole />
                </ProtectedRoute>
              }
            />
          </Route>
        </Routes>
      </BrowserRouter>
    </QueryClientProvider>
  );
}
