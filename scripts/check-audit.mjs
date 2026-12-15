import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';

// Evaluate the existing high/critical gate from a complete, unmuted pnpm audit.
// pnpm's JSON mode can exit 1 even for findings below --audit-level high.
const levels = ['info', 'low', 'moderate', 'high', 'critical'];
const isRecord = value => value !== null && typeof value === 'object' && !Array.isArray(value);
export function evaluateAudit(report, status) {
  if (![0, 1].includes(status)) throw new Error('Unexpected audit command exit code');
  if (!isRecord(report) || report.error || !isRecord(report.advisories) || !isRecord(report.metadata) || !isRecord(report.metadata.vulnerabilities) || !Array.isArray(report.muted) || report.muted.length !== 0) throw new Error('Incomplete or muted audit report');
  if (!Number.isSafeInteger(report.metadata.totalDependencies) || report.metadata.totalDependencies <= 0) throw new Error('Audit did not cover a dependency graph');
  const counts = Object.fromEntries(levels.map(level => [level, 0]));
  for (const item of Object.values(report.advisories)) {
    if (!isRecord(item) || !levels.includes(item.severity) || typeof item.module_name !== 'string' || !item.module_name.trim()) throw new Error('Invalid advisory');
    counts[item.severity]++;
  }
  const summary = report.metadata.vulnerabilities;
  if (Object.keys(summary).length !== levels.length || levels.some(level => !Number.isSafeInteger(summary[level]) || summary[level] !== counts[level])) throw new Error('Advisory counts do not match audit metadata');
  const total = Object.values(counts).reduce((sum, count) => sum + count, 0);
  if (status === 1 && total === 0) throw new Error('Audit failed without reporting findings');
  return {counts, total, passed: counts.high === 0 && counts.critical === 0};
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  try {
    const [, , file, status] = process.argv;
    if (!file || !/^[01]$/.test(status ?? '')) throw new Error('Expected report path and audit exit code');
    const result = evaluateAudit(JSON.parse(readFileSync(file, 'utf8')), Number(status));
    console.log(JSON.stringify(result));
    if (!result.passed) process.exitCode = 1;
  } catch (error) {
    console.error('Audit gate invalid:', error.message);
    process.exitCode = 1;
  }
}
