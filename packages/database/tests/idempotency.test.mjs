import test from 'node:test';
import assert from 'node:assert/strict';
import {randomBytes,randomUUID} from 'node:crypto';
import {createDatabase,runIdempotent,IdempotencyConflict} from '../dist/index.js';
const db=createDatabase(process.env.MIGRATION_DATABASE_URL);
test('idempotency serializes concurrent work, rejects mismatch, rolls back on failure',async()=>{
 const key={scopeHash:randomBytes(32),operation:'test.foundation',keyHash:randomBytes(32),requestHash:randomBytes(32),expiresAt:new Date(Date.now()+60000)};
 const result={type:'test',id:randomUUID(),version:1,code:201,complaintId:null};
 let executed=0, reauthorized=0;
 const auth=async(_tx,replay)=>{if(replay)reauthorized++;};
 const work=async()=>{executed++;return result;};
 try{
  const both=await Promise.all([runIdempotent(db,key,auth,work),runIdempotent(db,key,auth,work)]);
  assert.equal(executed,1);assert.equal(reauthorized,1);assert.deepEqual(both.map(x=>x.replay).sort(),[false,true]);assert.deepEqual(both[1].result,result);
  await assert.rejects(runIdempotent(db,{...key,requestHash:randomBytes(32)},auth,work),IdempotencyConflict);
  const retry={...key,keyHash:randomBytes(32)};
  await assert.rejects(runIdempotent(db,retry,auth,async()=>{throw new Error('rollback');}),/rollback/);
  assert.equal((await runIdempotent(db,retry,auth,work)).replay,false);
 }finally{await db.idempotencyKey.deleteMany({where:{scopeHash:key.scopeHash}});await db.$disconnect();}
});
