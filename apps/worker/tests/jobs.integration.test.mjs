import test from 'node:test';import assert from 'node:assert/strict';import {randomUUID} from 'node:crypto';
import {createDatabase} from '@nexo/database';import {audit,enqueue} from '@nexo/backend';import {JobProcessor,deliver} from '../dist/jobs.js';
const db=createDatabase(),api=createDatabase(process.env.TEST_API_DATABASE_URL);const proc=new JobProcessor({client:db});
test('atomic outbox, concurrent dispatch/claim, retry, fencing and SMTP sandbox',async()=>{
 const key='integration:'+randomUUID();const sessionId=randomUUID();
 try{
  await assert.rejects(api.$transaction(async tx=>{await audit(tx,{action:'identity.login',entityType:'session',correlationId:sessionId,outcome:'OK'});await enqueue(tx,{kind:'identity.session.created',dedupeKey:key,payload:{sessionId}});throw new Error('rollback');}),/rollback/);
  assert.equal(await db.outboxEvent.count({where:{dedupeKey:key}}),0);
  await api.$transaction(tx=>enqueue(tx,{kind:'identity.session.created',dedupeKey:key,payload:{sessionId}}));
  await Promise.all([proc.dispatch(),proc.dispatch()]);const row=await db.job.findUniqueOrThrow({where:{dedupeKey:'outbox:'+key}});assert.equal(await db.job.count({where:{dedupeKey:'outbox:'+key}}),1);
  const claims=(await Promise.all([proc.claim(),proc.claim()])).filter(Boolean);assert.equal(claims.length,1);const job=claims[0];assert.equal(job.id,row.id);assert.equal(await deliver(job),'DONE');
  await proc.finish({...job,lease_token:randomUUID()},true,false,null);assert.equal((await db.job.findUniqueOrThrow({where:{id:row.id}})).status,'EJECUTANDO');
  await proc.finish(job,false,false,'SIMULATED_FAILURE');assert.equal((await db.job.findUniqueOrThrow({where:{id:row.id}})).status,'PENDIENTE');assert.equal(await proc.claim(),undefined);
  await db.$executeRaw`UPDATE jobs SET available_at=now() WHERE id=${row.id}::uuid`;const retry=await proc.claim();assert.equal(retry.attempts,2);
  await db.$executeRaw`UPDATE jobs SET lease_until=now()-interval '1 second' WHERE id=${row.id}::uuid`;await proc.recover();assert.equal((await db.job.findUniqueOrThrow({where:{id:row.id}})).lastErrorCode,'LEASE_EXPIRED');
  await db.$executeRaw`UPDATE jobs SET available_at=now() WHERE id=${row.id}::uuid`;const recovered=await proc.claim();await proc.finish(retry,true,false,null);assert.equal((await db.job.findUniqueOrThrow({where:{id:row.id}})).status,'EJECUTANDO');await proc.finish(recovered,true,false,null);assert.equal((await db.job.findUniqueOrThrow({where:{id:row.id}})).status,'COMPLETADO');
  const exhausted=key+':exhausted';await api.$transaction(tx=>enqueue(tx,{kind:'identity.session.created',dedupeKey:exhausted,payload:{sessionId}}));await proc.dispatch();let attempt;
  for(let i=1;i<=5;i++){attempt=await proc.claim();assert.equal(attempt.attempts,i);await proc.finish(attempt,false,false,'SIMULATED_FAILURE');if(i<5)await db.$executeRaw`UPDATE jobs SET available_at=now() WHERE id=${attempt.id}::uuid`;}
  assert.equal((await db.job.findUniqueOrThrow({where:{id:attempt.id}})).status,'FALLIDO');
  const mail=key+':mail';await api.$transaction(tx=>enqueue(tx,{kind:'notification.generic',dedupeKey:mail,payload:{recipient:'integration@example.invalid'}}));await proc.dispatch();const message=await proc.claim();assert.equal(await deliver(message),'MAIL');await proc.finish(message,true,true,null);assert.equal(await db.notificationAttempt.count({where:{jobId:message.id,status:'ACEPTADO'}}),1);
  const bad=key+':bad';await api.$transaction(tx=>enqueue(tx,{kind:'notification.generic',dedupeKey:bad,payload:{recipient:'real@invalid.test'}}));await proc.dispatch();const invalid=await proc.claim();assert.equal(await deliver(invalid),'INVALID');await proc.finish(invalid,false,true,'INVALID_HANDLER_OR_PAYLOAD',true);assert.equal((await db.job.findUniqueOrThrow({where:{id:invalid.id}})).status,'FALLIDO');
 }finally{await proc.onModuleDestroy();await db.$disconnect();await api.$disconnect();}
});
