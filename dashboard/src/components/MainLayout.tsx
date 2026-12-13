import { Outlet } from 'react-router-dom';
import { Navbar } from './Navbar';
import { DataFreshnessBar } from './DataFreshnessBar';

export function MainLayout() {
  return (
    <div className="min-h-screen bg-gray-950 text-gray-100 flex flex-col">
      <DataFreshnessBar />
      <Navbar />
      <main className="flex-1 p-4 md:p-6 max-w-screen-2xl mx-auto w-full">
        <Outlet />
      </main>
      <footer className="text-center text-xs text-gray-700 py-2 border-t border-gray-900">
        MSME LoanGuard CreditLens · Presentation Layer Only · Business logic runs on mainframe COBOL
      </footer>
    </div>
  );
}
