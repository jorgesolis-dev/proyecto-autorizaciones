export function readPort(raw: string | undefined, fallback: number): number {
  const value = raw === undefined ? fallback : Number(raw);
  if (!Number.isInteger(value) || value < 1 || value > 65535) throw new Error('Invalid TCP port');
  return value;
}
export function requireDatabaseUrl(raw: string | undefined): string {
  if (!raw || !/^postgres(?:ql)?:\/\//.test(raw)) throw new Error('DATABASE_URL must be configured');
  return raw;
}
export function assertDevelopmentOnly(environment: string | undefined): void {
  if (!['local','test'].includes(environment ?? '')) throw new Error('Sprint 1 is restricted to NEXO_ENV=local or test');
}
