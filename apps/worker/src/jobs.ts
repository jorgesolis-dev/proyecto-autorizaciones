import { Injectable, OnModuleInit, OnModuleDestroy } from '@nestjs/common';
import { DatabaseService, backoffSeconds } from '@nexo/backend';
import nodemailer from 'nodemailer';
type Job={id:string;kind:string;payload:unknown;lease_token:string;attempts:number;max_attempts:number};
const smtp=nodemailer.createTransport({host:'mailpit',port:1025,secure:false,ignoreTLS:true,connectionTimeout:4000,greetingTimeout:4000,socketTimeout:8000});
const UUID=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const demoRecipient=/^[a-z0-9._-]{1,64}@example\.invalid$/i;
// Only registered handlers; unknown jobs fail visibly. No OTP/plain clinical data supported yet.
export async function deliver(job:Job):Promise<'DONE'|'MAIL'|'INVALID'>{
 const p=job.payload;if(!p||typeof p!=='object'||Array.isArray(p)||Object.keys(p).length!==1)return 'INVALID';
 if(job.kind==='identity.session.created'&&'sessionId' in p&&typeof p.sessionId==='string'&&UUID.test(p.sessionId))return 'DONE';
 if(job.kind==='notification.generic'&&'recipient' in p&&typeof p.recipient==='string'&&demoRecipient.test(p.recipient)){
  const result=await smtp.sendMail({from:'notificaciones@example.invalid',to:p.recipient,subject:'Aviso institucional de prueba',text:'Hay una actualización disponible. Ingresá al portal institucional por tu cuenta. Mensaje sintético de prueba.',messageId:`<nexo-${job.id}@example.invalid>`});
  if(result.accepted.length!==1)throw new Error('SMTP_NOT_ACCEPTED');return 'MAIL';
 }
 return 'INVALID';
}
@Injectable()
export class JobProcessor implements OnModuleInit, OnModuleDestroy{
 private stopping=false;private current:Promise<void>|undefined;private timer:ReturnType<typeof setTimeout>|undefined;
 private lastSuccess=0;
 constructor(private readonly db:DatabaseService){}
 onModuleInit(){this.schedule(0);}
 async onModuleDestroy(){this.stopping=true;if(this.timer)clearTimeout(this.timer);await this.current; smtp.close();}
 ready(){return this.lastSuccess>0&&Date.now()-this.lastSuccess<120_000;}
 private schedule(ms:number){if(!this.stopping)this.timer=setTimeout(()=>{this.current=this.tick().catch(()=>{console.error(JSON.stringify({event:'worker_tick_failed'}));}).finally(()=>this.schedule(1000));},ms);}
 async dispatch(){await this.db.client.$transaction(async tx=>{
  // CTE locks and copies rows into durable queue atomically. No external IO in transaction.
  await tx.$executeRaw`WITH picked AS (SELECT id,event_type,dedupe_key,payload FROM outbox_events WHERE dispatched_at IS NULL ORDER BY created_at,id LIMIT 50 FOR UPDATE SKIP LOCKED), created AS (INSERT INTO jobs(outbox_event_id,kind,dedupe_key,payload) SELECT id,event_type,'outbox:'||dedupe_key,payload FROM picked ON CONFLICT(dedupe_key) DO NOTHING RETURNING outbox_event_id) UPDATE outbox_events o SET dispatched_at=now() FROM picked WHERE o.id=picked.id AND (EXISTS(SELECT 1 FROM created c WHERE c.outbox_event_id=o.id) OR EXISTS(SELECT 1 FROM jobs j WHERE j.outbox_event_id=o.id AND j.dedupe_key='outbox:'||picked.dedupe_key))`;
 });}
 async recover(){await this.db.client.$transaction(async tx=>{
  const rows=await tx.$queryRaw<{id:string;kind:string;attempts:number;max_attempts:number}[]>`SELECT id,kind,attempts,max_attempts FROM jobs WHERE status='EJECUTANDO' AND lease_until<=now() ORDER BY lease_until,id LIMIT 50 FOR UPDATE SKIP LOCKED`;
  for(const row of rows){
   if(row.kind==='notification.generic')await tx.$executeRaw`INSERT INTO notification_attempts(job_id,attempt,status,error_code) VALUES (${row.id}::uuid,${row.attempts},'ERROR','LEASE_EXPIRED') ON CONFLICT(job_id,attempt) DO NOTHING`;
   await tx.$executeRaw`UPDATE jobs SET status=(CASE WHEN attempts>=max_attempts THEN 'FALLIDO' ELSE 'PENDIENTE' END)::job_status,available_at=now()+(${backoffSeconds(row.attempts)}*interval '1 second'),lease_until=NULL,lease_token=NULL,last_error_code='LEASE_EXPIRED',secret_cipher=CASE WHEN attempts>=max_attempts THEN NULL ELSE secret_cipher END,secret_expires_at=CASE WHEN attempts>=max_attempts THEN NULL ELSE secret_expires_at END WHERE id=${row.id}::uuid`;
  }
 });}
 async claim(){return (await this.db.client.$queryRaw<Job[]>`WITH picked AS (SELECT id FROM jobs WHERE status='PENDIENTE' AND available_at<=now() AND attempts<max_attempts ORDER BY available_at,id LIMIT 1 FOR UPDATE SKIP LOCKED) UPDATE jobs j SET status='EJECUTANDO',attempts=j.attempts+1,lease_until=now()+interval '2 minutes',lease_token=gen_random_uuid() FROM picked WHERE j.id=picked.id RETURNING j.id,j.kind,j.payload,j.lease_token,j.attempts,j.max_attempts`)[0];}
 async finish(job:Job,success:boolean,mail:boolean,error:string|null,permanent=false){await this.db.client.$transaction(async tx=>{
  const count=await tx.$executeRaw`UPDATE jobs SET status=(CASE WHEN ${success} THEN 'COMPLETADO' WHEN ${permanent} OR attempts>=max_attempts THEN 'FALLIDO' ELSE 'PENDIENTE' END)::job_status,available_at=now()+(${backoffSeconds(job.attempts)}*interval '1 second'),lease_until=NULL,lease_token=NULL,last_error_code=${error},secret_cipher=CASE WHEN ${success} OR ${permanent} OR attempts>=max_attempts THEN NULL ELSE secret_cipher END,secret_expires_at=CASE WHEN ${success} OR ${permanent} OR attempts>=max_attempts THEN NULL ELSE secret_expires_at END WHERE id=${job.id}::uuid AND lease_token=${job.lease_token}::uuid AND status='EJECUTANDO' AND lease_until>now()`;
  if(count===1&&mail)await tx.$executeRaw`INSERT INTO notification_attempts(job_id,attempt,status,error_code) VALUES (${job.id}::uuid,${job.attempts},${success?'ACEPTADO':'ERROR'}::delivery_status,${error})`;
 });}
 async tick(){await this.dispatch();await this.recover();const job=await this.claim();if(job){let result:'DONE'|'MAIL'|'INVALID';try{result=await deliver(job);}catch{await this.finish(job,false,job.kind==='notification.generic','DELIVERY_FAILED');this.lastSuccess=Date.now();return;}
   await this.finish(job,result!=='INVALID',job.kind==='notification.generic',result==='INVALID'?'INVALID_HANDLER_OR_PAYLOAD':null,result==='INVALID');
  }this.lastSuccess=Date.now();}
}
