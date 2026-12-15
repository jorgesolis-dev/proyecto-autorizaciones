import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient } from './generated/prisma/client.js';
import { requireDatabaseUrl } from '@nexo/config';
export { PrismaClient, Prisma } from './generated/prisma/client.js';
export function createDatabase(url = process.env.DATABASE_URL): PrismaClient {
  return new PrismaClient({ adapter: new PrismaPg({connectionString: requireDatabaseUrl(url), max: 5, connectionTimeoutMillis: 5000}) });
}
export * from './idempotency.js';
export * from './transaction-retry.js';
