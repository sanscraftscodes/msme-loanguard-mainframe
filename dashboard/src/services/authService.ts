import axios from 'axios';
import type { AuthRequest, AuthResponse, CurrentUser, UserRole } from '../types/mainframe';
import { getMode } from './mainframeClient';

const ROLE_PERMISSIONS: Record<UserRole, string[]> = {
  ADMIN: [
    'APPLY', 'UNDERWRITE', 'DISBURSE', 'REPAY', 'ALERTS',
    'REPORTS', 'AUDIT', 'JOBS', 'ADMIN', 'CONFIG'
  ],
  OFFICER: [
    'APPLY', 'UNDERWRITE', 'DISBURSE', 'LOAN_INQUIRY', 'REPORTS'
  ],
  COLLECTIONS: [
    'REPAY', 'SCHEDULES', 'LOAN_INQUIRY', 'REPORTS'
  ],
  RISK_MGR: [
    'ALERTS', 'EWS_MONITOR', 'ASSET_QUALITY', 'GST_RECON', 'SUPPLIER_RISK', 'REPORTS'
  ],
  AUDITOR: [
    'AUDIT', 'REPORTS', 'LOAN_INQUIRY', 'PORTFOLIO_MIS'
  ],
};

const RACF_PROFILES: Record<string, { role: UserRole; group: string; name: string }> = {
  ADMIN01:   { role: 'ADMIN',       group: 'LNGADMIN', name: 'Demo System Administrator' },
  OFFICER1: { role: 'OFFICER',     group: 'LNGOFFCR', name: 'R. Sharma (Credit Underwriting)' },
  COLLECT1: { role: 'COLLECTIONS', group: 'LNGCLTR',  name: 'P. Patel (Collections Servicing)' },
  RISKMGR1: { role: 'RISK_MGR',    group: 'LNGRISK',  name: 'V. Iyer (Risk Management)' },
  AUDITOR1: { role: 'AUDITOR',     group: 'LNGAUDIT', name: 'S. Banerjee (Internal Audit)' },
};

export async function loginToMainframe(req: AuthRequest): Promise<CurrentUser> {
  const mode = getMode();
  const userIdUpper = req.userId.trim().toUpperCase();

  if (mode === 'LIVE_CICS') {
    try {
      const resp = await axios.post<AuthResponse>('/lnguard/v1/auth/login', {
        userId: userIdUpper,
        password: req.password,
        lpar: req.lpar || 'ZOS24',
      });
      if (resp.data.returnCode === '00') {
        return {
          userId: resp.data.userId,
          displayName: resp.data.displayName || resp.data.userId,
          role: resp.data.role,
          racfGroup: resp.data.racfGroup,
          lpar: resp.data.lpar || 'ZOS24',
          token: resp.data.token,
          lastLogin: new Date().toISOString(),
          permissions: resp.data.permissions || ROLE_PERMISSIONS[resp.data.role],
        };
      }
      throw new Error(resp.data.statusMessage || `Authentication failed: RC ${resp.data.returnCode}`);
    } catch (err: unknown) {
      if (axios.isAxiosError(err) && err.response?.data?.errorMessage) {
        throw new Error(err.response.data.errorMessage);
      }
      throw err;
    }
  }

  // Mode B: Mainframe SAF / RACF Verification
  await new Promise((resolve) => setTimeout(resolve, 600)); // simulate mainframe round-trip

  if (!req.password || req.password.trim() === '') {
    throw new Error('RACF Password cannot be empty.');
  }

  if (req.password === 'INVALID') {
    throw new Error('ICH408I USER(' + userIdUpper + ') - PASSWORD INVALID FOR RACF AUTHENTICATION');
  }

  const profile = RACF_PROFILES[userIdUpper] || {
    role: 'OFFICER' as UserRole,
    group: 'LNGOFFCR',
    name: `${userIdUpper} (Standard User)`,
  };

  return {
    userId: userIdUpper,
    displayName: profile.name,
    role: profile.role,
    racfGroup: profile.group,
    lpar: 'ZOS24',
    token: `ZOS-${userIdUpper}-TKN-${Date.now()}`,
    lastLogin: new Date().toISOString(),
    permissions: ROLE_PERMISSIONS[profile.role],
  };
}

export function hasPermission(user: CurrentUser | null, permission: string): boolean {
  if (!user) return false;
  if (user.role === 'ADMIN') return true;
  return user.permissions.includes(permission);
}
