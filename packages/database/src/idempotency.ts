import type { Prisma, PrismaClient } from './generated/prisma/client.js';
import { timingSafeEqual } from 'node:crypto';
export type ResultRef = { type: string; id: string; version: number | null; code: number; complaintId: string | null };
export class IdempotencyConflict extends Error {}
export class RegistrationConsumed extends Error {}
type Key = { scopeHash: Uint8Array; operation: string; keyHash: Uint8Array; requestHash: Uint8Array; expiresAt: Date };
/** Call only with server-computed HMACs, a verified actor and canonical request hash.
 * The authorization callback must revalidate scope and permissions inside the transaction, even on replay.
 * Work must use this tx for every domain mutation/audit/outbox; no external I/O. */
export async function runIdempotent(db: PrismaClient, key: Key,
  authorize: (tx: Prisma.TransactionClient, replay: ResultRef | null) => Promise<void>,
  work: (tx: Prisma.TransactionClient) => Promise<ResultRef>): Promise<{ replay: boolean; result: ResultRef }> {
  return db.$transaction(async tx => {
    await authorize(tx, null);
    await tx.$executeRaw`INSERT INTO idempotency_keys(scope_hash,operation,key_hash,request_hash,expires_at) VALUES (${key.scopeHash},${key.operation},${key.keyHash},${key.requestHash},${key.expiresAt}) ON CONFLICT(scope_hash,operation,key_hash) DO NOTHING`;
    const rows = await tx.$queryRaw<Array<{id:string;request_hash:Uint8Array;result_type:string|null;result_id:string|null;result_version:number|null;response_code:number|null;complaint_id:string|null;expired:boolean}>>`SELECT id,request_hash,result_type,result_id,result_version,response_code,complaint_id,expires_at <= now() AS expired FROM idempotency_keys WHERE scope_hash=${key.scopeHash} AND operation=${key.operation} AND key_hash=${key.keyHash} FOR UPDATE`;
    const row=rows[0];
    if (!row || row.expired || row.request_hash.byteLength!==key.requestHash.byteLength || !timingSafeEqual(row.request_hash,key.requestHash)) throw new IdempotencyConflict('Key unavailable or payload differs');
    if (row.result_id && row.result_type && row.response_code!==null) {
      const result={type:row.result_type,id:row.result_id,version:row.result_version,code:row.response_code,complaintId:row.complaint_id};
      await authorize(tx,result);
      return {replay:true,result};
    }
    const result=await work(tx);
    await tx.idempotencyKey.update({where:{id:row.id},data:{resultType:result.type,resultId:result.id,resultVersion:result.version,responseCode:result.code,complaintId:result.complaintId}});
    return {replay:false,result};
  });
}
/** Lock before creating a complaint. The callback must create the complaint in the same transaction. */
export async function consumeRegistration(tx: Prisma.TransactionClient, sessionId:string, create:()=>Promise<string>):Promise<string> {
  const rows=await tx.$queryRaw<Array<{consumed_complaint_id:string|null}>>`SELECT consumed_complaint_id FROM sessions WHERE id=${sessionId}::uuid AND kind='REGISTRO' AND revoked_at IS NULL AND expires_at>now() AND idle_expires_at>now() FOR UPDATE`;
  if(!rows[0] || rows[0].consumed_complaint_id) throw new RegistrationConsumed('Registration unavailable');
  const id=await create();
  await tx.session.update({where:{id:sessionId},data:{consumedComplaintId:id,consumedAt:new Date()}});
  return id;
}
