import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import fs from 'fs';
import path from 'path';

function formatDate(d: string): string {
  if (!d || d.trim().length !== 8) return d || '';
  return `${d.substring(0, 4)}-${d.substring(4, 6)}-${d.substring(6, 8)}`;
}

export default defineConfig({
  plugins: [
    react(),
    {
      name: 'mainframe-snapshot-mock-server',
      configureServer(server) {
        server.middlewares.use((req, res, next) => {
          if (!req.url?.startsWith('/api/snapshot')) {
            return next();
          }

          const url = new URL(req.url, 'http://localhost:5173');
          const pathname = url.pathname.replace('/api/snapshot', '');
          res.setHeader('Content-Type', 'application/json');

          const dataDir = path.resolve(__dirname, '../data');

          // /loans/:loanId
          const loanMatch = pathname.match(/^\/loans\/([^/]+)$/);
          if (loanMatch) {
            const loanId = loanMatch[1];
            try {
              const loanAccountPath = path.join(dataDir, 'member2/output/transactions/LOAN_ACCOUNT.txt');
              if (fs.existsSync(loanAccountPath)) {
                const content = fs.readFileSync(loanAccountPath, 'utf8');
                const lines = content.split(/\r?\n/);
                for (const line of lines) {
                  const parts = line.split('|');
                  if (parts[0] === loanId) {
                    return res.end(JSON.stringify({
                      loanId: parts[0],
                      borrowerId: parts[1],
                      appId: parts[2],
                      prodCode: parts[3],
                      sanctionAmt: parts[4],
                      disbursedAmt: parts[5],
                      outstandingPrin: parts[6],
                      overduePrin: parts[7],
                      overdueInt: parts[8],
                      penalDue: parts[9],
                      roi: parts[10],
                      tenure: parseInt(parts[11], 10) || 0,
                      emiAmt: parts[12],
                      emiDay: parseInt(parts[13], 10) || 5,
                      disbDate: formatDate(parts[14]),
                      firstEmiDate: formatDate(parts[15]),
                      maturityDate: formatDate(parts[16]),
                      status: parts[17],
                      secured: parts[18] || 'Y',
                      collateralVal: parts[19],
                      lastPaidDate: formatDate(parts[20]),
                      oldestDueDate: formatDate(parts[21]),
                      dpd: parseInt(parts[22], 10) || 0,
                      assetClass: parts[23] || 'STD',
                      classDate: formatDate(parts[24]),
                      npaDate: formatDate(parts[25]),
                    }));
                  }
                }
              }
            } catch (e) {
              console.error(e);
            }
            res.statusCode = 404;
            return res.end(JSON.stringify({ error: `Loan ${loanId} not found` }));
          }

          // /transactions/:loanId
          const txnMatch = pathname.match(/^\/transactions\/([^/]+)$/);
          if (txnMatch) {
            const loanId = txnMatch[1];
            const txns = [];
            try {
              const txnPath = path.join(dataDir, 'member2/output/transactions/LOAN_TXN.txt');
              if (fs.existsSync(txnPath)) {
                const content = fs.readFileSync(txnPath, 'utf8');
                const lines = content.split(/\r?\n/);
                for (const line of lines) {
                  const parts = line.split('|');
                  if (parts[1] === loanId) {
                    txns.push({
                      txnId: parts[0],
                      loanId: parts[1],
                      txnDate: formatDate(parts[2]),
                      txnType: parts[3],
                      txnAmt: parts[4],
                      prinAmt: parts[5],
                      intAmt: parts[6],
                      penalAmt: parts[7],
                      status: parts[8],
                      description: parts[9] || 'Transaction Record',
                    });
                  }
                }
              }
            } catch (e) {
              console.error(e);
            }
            return res.end(JSON.stringify(txns));
          }

          // /schedules/:loanId
          const schedMatch = pathname.match(/^\/schedules\/([^/]+)$/);
          if (schedMatch) {
            const loanId = schedMatch[1];
            const schedules = [];
            try {
              const schedPath = path.join(dataDir, 'member2/output/schedules/REPAY_SCHEDULE.txt');
              if (fs.existsSync(schedPath)) {
                const content = fs.readFileSync(schedPath, 'utf8');
                const lines = content.split(/\r?\n/);
                for (const line of lines) {
                  const parts = line.split('|');
                  if (parts[0] === loanId) {
                    schedules.push({
                      loanId: parts[0],
                      instalNo: parseInt(parts[1], 10) || 0,
                      dueDate: formatDate(parts[2]),
                      openPrin: parts[3],
                      emiAmt: parts[4],
                      prinComp: parts[5],
                      intComp: parts[6],
                      paidAmt: parts[7],
                      paidDate: formatDate(parts[8]),
                      status: parts[9],
                      closePrin: parts[10],
                    });
                  }
                }
              }
            } catch (e) {
              console.error(e);
            }
            return res.end(JSON.stringify(schedules));
          }

          // /applications/:appId
          const appMatch = pathname.match(/^\/applications\/([^/]+)$/);
          if (appMatch) {
            const appId = appMatch[1];
            return res.end(JSON.stringify({
              appId,
              borrowerName: `MSME Enterprise ${appId}`,
              gstin: "27AABCV1234F1Z8",
              turnoverAnnual: "45000000.00",
              appliedAmount: "3500000.00",
              status: "APPROVED",
              uwScore: 82,
              recommendation: "SANCTION_APPROVED",
              tenureMonths: 24,
              interestRate: "11.00",
              sanctionDate: "2026-01-28",
            }));
          }

          // /alerts
          if (pathname === '/alerts') {
            return res.end(JSON.stringify([
              {
                alertId: 'ALT2026093001',
                loanId: 'LN00000001',
                ewsBand: 'AMBER',
                ewsScore: 46.5,
                currentState: 'OPEN',
                assignedTo: 'RISKMGR1',
                createdDate: '2026-09-30',
                slaDeadline: '2026-10-10',
              },
              {
                alertId: 'ALT2026100602',
                loanId: 'LN00000002',
                ewsBand: 'RED',
                ewsScore: 78.0,
                currentState: 'UNDER_REVIEW',
                assignedTo: 'RISKMGR1',
                createdDate: '2026-10-06',
                slaDeadline: '2026-10-08',
              },
            ]));
          }

          // /audit
          if (pathname === '/audit') {
            return res.end(JSON.stringify([
              {
                eventId: 'EVT0001',
                loanId: 'LN00000001',
                userId: 'ADMIN01',
                requestId: 'REQ-INIT-001',
                eventType: 'SANCTION_APPROVED',
                eventDate: '2026-01-28',
                eventTime: '10:15:32',
                description: 'Application approved via UWSCORE with score 82',
                sourceSystem: 'UWSCORE (M1)',
              },
              {
                eventId: 'EVT0002',
                loanId: 'LN00000001',
                userId: 'OFFICER1',
                requestId: 'REQ-DISB-001',
                eventType: 'DISBURSEMENT_POSTED',
                eventDate: '2026-01-28',
                eventTime: '14:20:10',
                description: 'Disbursement of Rs 1,640,000 posted to loan master',
                sourceSystem: 'LNDISB (M2)',
              },
              {
                eventId: 'EVT0003',
                loanId: 'LN00000001',
                userId: 'SYSTEM',
                requestId: 'BATCH-EOD-01',
                eventType: 'RECON_COMPLETED',
                eventDate: '2026-09-30',
                eventTime: '23:45:00',
                description: 'GSTR-2B vs PR reconciliation executed (MATCHED)',
                sourceSystem: 'GSTRECON (M3)',
              },
              {
                eventId: 'EVT0004',
                loanId: 'LN00000001',
                userId: 'SYSTEM',
                requestId: 'BATCH-EOD-02',
                eventType: 'ASSET_CLASSIFIED',
                eventDate: '2026-09-30',
                eventTime: '23:55:00',
                description: 'DPD 25 classified as SMA-0 under RBI IRAC norms',
                sourceSystem: 'DPDCLS (M4)',
              },
            ]));
          }

          // /jobs
          if (pathname === '/jobs') {
            return res.end(JSON.stringify([
              {
                jobName: 'MASTERJB',
                jobId: 'JOB03846',
                status: 'COMPLETED',
                returnCode: 'CC 0000',
                submittedAt: '2026-11-09 23:14:00',
                completedAt: '2026-11-09 23:17:30',
                runId: 'T261109A',
              },
              {
                jobName: 'MASTERMN',
                jobId: 'JOB03847',
                status: 'COMPLETED',
                returnCode: 'CC 0000',
                submittedAt: '2026-11-09 23:20:00',
                completedAt: '2026-11-09 23:26:15',
                runId: 'T261109A',
              },
              {
                jobName: 'PRCM3R',
                jobId: 'JOB03822',
                status: 'COMPLETED',
                returnCode: 'CC 0000',
                submittedAt: '2026-11-09 22:50:00',
                completedAt: '2026-11-09 22:52:10',
                runId: 'T261109A',
              },
              {
                jobName: 'PRCM4D',
                jobId: 'JOB03823',
                status: 'COMPLETED',
                returnCode: 'CC 0000',
                submittedAt: '2026-11-09 22:55:00',
                completedAt: '2026-11-09 22:57:40',
                runId: 'T261109A',
              },
            ]));
          }

          // /reports
          if (pathname === '/reports') {
            return res.end(JSON.stringify([
              { name: 'RPT201', datasetName: 'LNGUARD.RPT.RPT201', generatedAt: '2026-11-09T23:17:00Z' },
              { name: 'RPT202', datasetName: 'LNGUARD.RPT.RPT202', generatedAt: '2026-11-09T23:17:00Z' },
              { name: 'RPT301', datasetName: 'LNGUARD.RPT.RPT301', generatedAt: '2026-11-09T23:17:00Z' },
              { name: 'RPT302', datasetName: 'LNGUARD.RPT.RPT302', generatedAt: '2026-11-09T23:17:00Z' },
              { name: 'RPT501', datasetName: 'LNGUARD.RPT.RPT501', generatedAt: '2026-11-09T23:17:00Z' },
              { name: 'RPT502', datasetName: 'LNGUARD.RPT.RPT502', generatedAt: '2026-11-09T23:17:00Z' },
            ]));
          }

          // /gst-recon
          if (pathname === '/gst-recon') {
            return res.end(JSON.stringify({
              period: '2026-09',
              totalPR: 20000,
              totalGSTR2B: 19850,
              matched: 18200,
              prOnly: 1800,
              gst2bOnly: 1650,
              mismatch: 350,
              probableMatch: 120,
              itcAtRisk: '4250000.00',
            }));
          }

          // /supplier-risk/:gstin
          const suppMatch = pathname.match(/^\/supplier-risk\/([^/]+)$/);
          if (suppMatch) {
            const gstin = suppMatch[1];
            return res.end(JSON.stringify({
              supplierGstin: gstin,
              supplierName: `Supplier Entity ${gstin}`,
              complianceScore: 74,
              filingFrequency: "REGULAR",
              itcAtRisk: "340000.00",
              status: "HIGH_RISK",
              riskReasons: ["2B Mismatches > 15%", "Delayed GSTR-1 filings"],
            }));
          }

          // /asset-quality/:loanId
          const aqMatch = pathname.match(/^\/asset-quality\/([^/]+)$/);
          if (aqMatch) {
            const loanId = aqMatch[1];
            return res.end(JSON.stringify({
              loanId,
              dpd: 25,
              assetClass: 'SMA-0',
              provisionRequired: '12500.00',
              securedPortion: '1640000.00',
              unsecuredPortion: '0.00',
              provisionRate: '0.25%',
            }));
          }

          // fallback
          res.end(JSON.stringify({ status: 'OK' }));
        });
      },
    },
  ],
  server: {
    port: 5173,
    host: true,
  },
});
