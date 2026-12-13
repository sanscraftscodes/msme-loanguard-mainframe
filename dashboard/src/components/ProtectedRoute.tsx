import { Navigate } from 'react-router-dom';
import { useAppStore } from '../store/appStore';
import type { UserRole } from '../types/mainframe';

interface Props {
  children: JSX.Element;
  requiredRole?: UserRole | UserRole[];
  requiredPermission?: string;
}

export function ProtectedRoute({ children, requiredRole, requiredPermission }: Props) {
  const { currentUser } = useAppStore();

  if (!currentUser) {
    return <Navigate to="/login" replace />;
  }

  // Check role requirement
  if (requiredRole) {
    const roles = Array.isArray(requiredRole) ? requiredRole : [requiredRole];
    if (currentUser.role !== 'ADMIN' && !roles.includes(currentUser.role)) {
      return (
        <div className="bg-red-950/40 border border-red-800 rounded-xl p-8 max-w-lg mx-auto text-center space-y-4 my-12">
          <div className="text-4xl">🛑</div>
          <h2 className="text-xl font-bold text-white">RACF Authorization Denied</h2>
          <p className="text-xs text-gray-400 font-mono leading-relaxed">
            User <span className="text-white font-bold">{currentUser.userId}</span> in RACF group{' '}
            <span className="text-white font-bold">{currentUser.racfGroup}</span> lacks required role ({roles.join(', ')}).
          </p>
          <div className="text-[11px] text-gray-500 bg-gray-900 rounded p-3 font-mono">
            SECURITY EVENT RECORDED: ICH408I INSUFFICIENT ACCESS AUTHORITY
          </div>
        </div>
      );
    }
  }

  // Check permission requirement
  if (requiredPermission) {
    if (currentUser.role !== 'ADMIN' && !currentUser.permissions.includes(requiredPermission)) {
      return (
        <div className="bg-red-950/40 border border-red-800 rounded-xl p-8 max-w-lg mx-auto text-center space-y-4 my-12">
          <div className="text-4xl">🔒</div>
          <h2 className="text-xl font-bold text-white">Insufficient RACF Authority</h2>
          <p className="text-xs text-gray-400 font-mono">
            Missing required permission: <code className="text-red-300">{requiredPermission}</code>
          </p>
        </div>
      );
    }
  }

  return children;
}
