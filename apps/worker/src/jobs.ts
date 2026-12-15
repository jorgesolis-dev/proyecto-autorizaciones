import { Injectable, OnModuleInit, OnModuleDestroy } from '@nestjs/common';
import { DatabaseService, backoffSeconds,receiptKey,unseal,normalizeEmail,OTP,ReceiptStorage,scan,sha,safeEqual,actualMedia } from '@nexo/backend';
import nodemailer from 'nodemailer';
type Job={id:string;kind:string;payload:unknown;lease_token:string;attempts:number;max_attempts:number};
const smtp=nodemailer.createTransport({host:'mailpit',port:1025,secure:false,ignoreTLS:true,connectionTimeout:4000,greetingTimeout:4000,socketTimeout:8000});
const UUID=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const mailKinds=['notification.generic','external.otp','response.published','notice.published','complaint.closed','complaint.rejected'];
const demoRecipient=/^[a-z0-9._-]{1,64}@example\.invalid$/i;
// Only registered handlers; unknown jobs fail visibly. No OTP/plain clinical data supported yet.
export async function deliver(job:Job):Promise<'DONE'|'MAIL'|'INVALID'>{
 const p=job.payload;if(!p||typeof p!=='object'||Array.isArray(p)||Object.keys(p).length!==1)return 'INVALID';
 if(job.kind==='complaint.received'&&'complaintId' in p&&typeof p.complaintId==='string'&&UUID.test(p.complaintId))return 'DONE';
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
 private lastSla=0;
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
   if(mailKinds.includes(row.kind))await tx.$executeRaw`INSERT INTO notification_attempts(job_id,attempt,status,error_code) VALUES (${row.id}::uuid,${row.attempts},'ERROR','LEASE_EXPIRED') ON CONFLICT(job_id,attempt) DO NOTHING`;
   await tx.$executeRaw`UPDATE jobs SET status=(CASE WHEN attempts>=max_attempts THEN 'FALLIDO' ELSE 'PENDIENTE' END)::job_status,available_at=now()+(${backoffSeconds(row.attempts)}*interval '1 second'),lease_until=NULL,lease_token=NULL,last_error_code='LEASE_EXPIRED',secret_cipher=CASE WHEN attempts>=max_attempts THEN NULL ELSE secret_cipher END,secret_expires_at=CASE WHEN attempts>=max_attempts THEN NULL ELSE secret_expires_at END WHERE id=${row.id}::uuid`;
   if(row.kind==='attachment.scan'&&row.attempts>=row.max_attempts)await tx.$executeRaw`UPDATE attachments SET scan_status='ERROR',scanned_at=now() WHERE scan_status='CUARENTENA' AND id::text=(SELECT payload->>'attachmentId' FROM jobs WHERE id=${row.id}::uuid)`;
  }
 });}
 async claim(){return (await this.db.client.$queryRaw<Job[]>`WITH picked AS (SELECT id FROM jobs WHERE status='PENDIENTE' AND available_at<=now() AND attempts<max_attempts ORDER BY available_at,id LIMIT 1 FOR UPDATE SKIP LOCKED) UPDATE jobs j SET status='EJECUTANDO',attempts=j.attempts+1,lease_until=now()+interval '2 minutes',lease_token=gen_random_uuid() FROM picked WHERE j.id=picked.id RETURNING j.id,j.kind,j.payload,j.lease_token,j.attempts,j.max_attempts`)[0];}
 async finish(job:Job,success:boolean,mail:boolean,error:string|null,permanent=false){await this.db.client.$transaction(async tx=>{
  const count=await tx.$executeRaw`UPDATE jobs SET status=(CASE WHEN ${success} THEN 'COMPLETADO' WHEN ${permanent} OR attempts>=max_attempts THEN 'FALLIDO' ELSE 'PENDIENTE' END)::job_status,available_at=now()+(${backoffSeconds(job.attempts)}*interval '1 second'),lease_until=NULL,lease_token=NULL,last_error_code=${error},secret_cipher=CASE WHEN ${success} OR ${permanent} OR attempts>=max_attempts THEN NULL ELSE secret_cipher END,secret_expires_at=CASE WHEN ${success} OR ${permanent} OR attempts>=max_attempts THEN NULL ELSE secret_expires_at END WHERE id=${job.id}::uuid AND lease_token=${job.lease_token}::uuid AND status='EJECUTANDO' AND lease_until>now()`;
  if(count===1&&job.kind==='attachment.scan'&&!success&&(permanent||job.attempts>=job.max_attempts)){const p=job.payload as {attachmentId?:string};if(p?.attachmentId&&UUID.test(p.attachmentId))await tx.$executeRaw`UPDATE attachments SET scan_status='ERROR',scanned_at=now() WHERE id=${p.attachmentId}::uuid AND scan_status='CUARENTENA'`;}
  if(count===1&&mail)await tx.$executeRaw`INSERT INTO notification_attempts(job_id,attempt,status,error_code) VALUES (${job.id}::uuid,${job.attempts},${success?'ACEPTADO':'ERROR'}::delivery_status,${error})`;
 });}
 async receipt(job:Job):Promise<'DONE'|'MAIL'|'INVALID'> {
  const p=job.payload;if(!p||typeof p!=='object'||Array.isArray(p)||Object.keys(p).length!==1)return 'INVALID';
  if(['response.published','notice.published','complaint.closed','complaint.rejected'].includes(job.kind)&&Object.keys(p).length===1){
   const contact=(job.kind==='complaint.closed'||job.kind==='complaint.rejected'?await this.db.client.$queryRaw<{complaint_id:string;email_cipher:Uint8Array}[]>`SELECT * FROM nexo_s7_notification_contact(${job.id}::uuid,${job.lease_token}::uuid)`:await this.db.client.$queryRaw<{complaint_id:string;email_cipher:Uint8Array}[]>`SELECT * FROM nexo_s6_notification_contact(${job.id}::uuid,${job.lease_token}::uuid)`)[0];if(!contact)return 'DONE';
   const recipient=normalizeEmail(unseal(receiptKey(),'claimant-email',contact.complaint_id,contact.email_cipher));if(!recipient)return 'INVALID';
   const result=await smtp.sendMail({from:'notificaciones@example.invalid',to:recipient,subject:'Aviso institucional de prueba',text:'Hay una actualización disponible. Ingresá al portal institucional por tu cuenta. Mensaje sintético de prueba.',messageId:`<nexo-${job.id}@example.invalid>`});if(result.accepted.length!==1)throw Error('SMTP_NOT_ACCEPTED');return 'MAIL';
  }
  if(job.kind==='external.otp'&&'challengeId' in p&&typeof p.challengeId==='string'&&UUID.test(p.challengeId)){
   const id=p.challengeId;const c=(await this.db.client.$queryRaw<{delivery_cipher:Uint8Array}[]>`SELECT delivery_cipher FROM verification_challenges WHERE id=${id}::uuid AND delivery_cipher IS NOT NULL AND consumed_at IS NULL AND invalidated_at IS NULL AND expires_at>now()`)[0];if(!c)return 'DONE';
   const envelope=JSON.parse(unseal(receiptKey(),'otp-delivery',id,c.delivery_cipher)) as {email:unknown;code:unknown};const email=normalizeEmail(envelope.email);if(!email||typeof envelope.code!=='string'||!OTP.test(envelope.code))return 'INVALID';
   const result=await smtp.sendMail({from:'notificaciones@example.invalid',to:email,subject:'Código de verificación Nexo Salud (demo)',text:'Código: '+envelope.code+'\nVálido durante 10 minutos desde la solicitud. No lo compartas.',messageId:`<nexo-${job.id}@example.invalid>`});if(result.accepted.length!==1)throw Error('SMTP_NOT_ACCEPTED');
   await this.db.client.$executeRaw`UPDATE verification_challenges SET delivery_cipher=NULL WHERE id=${id}::uuid AND EXISTS(SELECT 1 FROM jobs WHERE id=${job.id}::uuid AND lease_token=${job.lease_token}::uuid AND lease_until>now() AND status='EJECUTANDO')`;return 'MAIL';
  }
  if(job.kind==='attachment.scan'&&'attachmentId' in p&&typeof p.attachmentId==='string'&&UUID.test(p.attachmentId)){
   const id=p.attachmentId;const a=(await this.db.client.$queryRaw<{storage_key:string;size_bytes:bigint;sha256:Uint8Array;media_type:string;scan_status:string}[]>`SELECT storage_key,size_bytes,sha256,media_type,scan_status FROM attachments WHERE id=${id}::uuid`)[0];if(!a||a.scan_status!=='CUARENTENA')return 'DONE';
   const storage=new ReceiptStorage(),data=await storage.get('nexo-quarantine',a.storage_key);let verdict:'LIMPIO'|'RECHAZADO'='RECHAZADO';if(BigInt(data.length)===a.size_bytes&&a.sha256&&safeEqual(sha(data),a.sha256)&&actualMedia(data)===a.media_type)verdict=await scan(data);
   if(verdict==='LIMPIO')await storage.put('nexo-clean',a.storage_key,data);
   const changed=await this.db.client.$executeRaw`UPDATE attachments SET scan_status=${verdict}::scan_status,scanned_at=now() WHERE id=${id}::uuid AND scan_status='CUARENTENA' AND EXISTS(SELECT 1 FROM jobs WHERE id=${job.id}::uuid AND lease_token=${job.lease_token}::uuid AND status='EJECUTANDO' AND lease_until>now())`;
   if(changed===1)await storage.remove('nexo-quarantine',a.storage_key).catch(()=>{});return 'DONE';
  }return 'INVALID';
 }
 async routeAlert(job:Job):Promise<'DONE'|'INVALID'>{const p=job.payload;if(!p||typeof p!=='object'||Array.isArray(p)||Object.keys(p).length!==1||!('alertId' in p)||typeof p.alertId!=='string'||!UUID.test(p.alertId))return 'INVALID';const id=p.alertId;await this.db.client.$queryRaw`SELECT nexo_route_alert(${job.id}::uuid,${job.lease_token}::uuid,${id}::uuid)`;return 'DONE';}
 async tick(){if(Date.now()-this.lastSla>=60000){await this.db.client.$queryRaw`SELECT nexo_sla_tick()`;this.lastSla=Date.now();}await this.db.client.$executeRaw`UPDATE verification_challenges SET delivery_cipher=NULL WHERE delivery_cipher IS NOT NULL AND expires_at<=now()`;await this.db.client.$executeRaw`DELETE FROM otp_requests WHERE created_at<now()-interval '24 hours'`;await this.dispatch();await this.recover();const job=await this.claim();if(job){let result:'DONE'|'MAIL'|'INVALID';try{result=await (['external.otp','attachment.scan','response.published','notice.published','complaint.closed','complaint.rejected'].includes(job.kind)?this.receipt(job):job.kind==='sla.alert.created'?this.routeAlert(job):deliver(job));}catch{await this.finish(job,false,mailKinds.includes(job.kind),'DELIVERY_FAILED');this.lastSuccess=Date.now();return;}
   await this.finish(job,result!=='INVALID',result==='MAIL'||job.kind==='notification.generic',result==='INVALID'?'INVALID_HANDLER_OR_PAYLOAD':null,result==='INVALID');
  }this.lastSuccess=Date.now();}
}
