import {ServiceUnavailableException} from '@nestjs/common';
import type {Prisma} from '@nexo/database';
import {slaDue,conservativeDue,type Priority} from '@nexo/backend';
export async function initialSla(tx:Prisma.TransactionClient,complaintId:string,priority:Priority,receivedAt:Date){
 const policies=await tx.slaPolicy.findMany({where:{priority,effectiveAt:{lte:receivedAt},OR:[{retiredAt:null},{retiredAt:{gt:receivedAt}}]}});
 const kinds=priority==='CRITICA'?['PRIMERA_RESPUESTA','SEGUIMIENTO']:['PRIMERA_RESPUESTA','RESOLUCION'];
 if(policies.length!==2||!kinds.every(k=>policies.some(p=>p.kind===k)))throw new ServiceUnavailableException('Missing SLA policy');
 for(const p of policies){const cal=p.calendarId?await tx.businessCalendar.findUnique({where:{id:p.calendarId}}):null;const windows=cal?await tx.calendarWindow.findMany({where:{calendarId:cal.id}}):[];const holidays=cal?await tx.calendarHoliday.findMany({where:{calendarId:cal.id}}):[];let dueAt:Date;try{dueAt=slaDue(receivedAt,p.amount,p.unit,cal?{timezone:cal.timezone,windows,holidays:holidays.map(h=>h.holidayDate.toISOString().slice(0,10))}:undefined);}catch{throw new ServiceUnavailableException('Invalid SLA policy');}const o=await tx.slaObjective.create({data:{complaintId,policyId:p.id,kind:p.kind,revision:1,cycle:1,startedAt:receivedAt,dueAt},select:{id:true}});await tx.slaEvent.createMany({data:{objectiveId:o.id,eventType:'CREADO',reason:'Recepción inicial'}});}
}
// Critical risk persists even if SMTP is unavailable; only a human can acknowledge.
export async function ensureCriticalAlert(tx:Prisma.TransactionClient,id:string,now:Date){await tx.alert.createMany({data:{complaintId:id,kind:'RIESGO_CRITICO',dedupeKey:'critical:'+id,ackDueAt:now},skipDuplicates:true});}
// Reconcile versioned policies on priority change, preserving met objectives and the tighter deadline.
// Keep previous resolution/follow-up objectives when switching modes; never silently waive an obligation.
export async function reconcileSla(tx:Prisma.TransactionClient,complaintId:string,priority:Priority,receivedAt:Date,now:Date,reason:string){
 const kinds=priority==='CRITICA'?['PRIMERA_RESPUESTA','SEGUIMIENTO'] as const:['PRIMERA_RESPUESTA','RESOLUCION'] as const;
 const policies=await tx.slaPolicy.findMany({where:{priority,kind:{in:[...kinds]},effectiveAt:{lte:now},OR:[{retiredAt:null},{retiredAt:{gt:now}}]}});
 if(policies.length!==2||!kinds.every(k=>policies.some(p=>p.kind===k)))throw new ServiceUnavailableException('Missing SLA policy');
 for(const p of policies){const previous=await tx.slaObjective.findFirst({where:{complaintId,kind:p.kind,cycle:1,supersededAt:null,cancelledAt:null}});if(previous?.metAt||previous?.policyId===p.id)continue;
 const cal=p.calendarId?await tx.businessCalendar.findUnique({where:{id:p.calendarId}}):null;const windows=cal?await tx.calendarWindow.findMany({where:{calendarId:cal.id}}):[];const holidays=cal?await tx.calendarHoliday.findMany({where:{calendarId:cal.id}}):[];let computed:Date;try{computed=slaDue(receivedAt,p.amount,p.unit,cal?{timezone:cal.timezone,windows,holidays:holidays.map(h=>h.holidayDate.toISOString().slice(0,10))}:undefined);}catch{throw new ServiceUnavailableException('Invalid SLA policy');}
 const dueAt=conservativeDue(previous?.dueAt??null,computed),last=await tx.slaObjective.findFirst({where:{complaintId,kind:p.kind,cycle:1},orderBy:{revision:'desc'},select:{revision:true}});
 if(previous){await tx.slaObjective.update({where:{id:previous.id},data:{supersededAt:now},select:{id:true}});await tx.slaEvent.createMany({data:{objectiveId:previous.id,eventType:'SUPERSEDIDO',reason}});}
 const o=await tx.slaObjective.create({data:{complaintId,policyId:p.id,kind:p.kind,revision:(last?.revision??0)+1,cycle:1,startedAt:receivedAt,dueAt},select:{id:true}});await tx.slaEvent.createMany({data:{objectiveId:o.id,eventType:'CREADO',reason}});
 }
}
export async function escalateCriticalSla(tx:Prisma.TransactionClient,id:string,receivedAt:Date,now:Date){await reconcileSla(tx,id,'CRITICA',receivedAt,now,'Escalamiento crítico');}
