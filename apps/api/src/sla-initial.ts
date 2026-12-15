import {ServiceUnavailableException} from '@nestjs/common';
import type {Prisma} from '@nexo/database';
import {slaDue,type Priority} from '@nexo/backend';
export async function initialSla(tx:Prisma.TransactionClient,complaintId:string,priority:Priority,receivedAt:Date){
 const policies=await tx.slaPolicy.findMany({where:{priority,effectiveAt:{lte:receivedAt},OR:[{retiredAt:null},{retiredAt:{gt:receivedAt}}]}});
 const kinds=priority==='CRITICA'?['PRIMERA_RESPUESTA','SEGUIMIENTO']:['PRIMERA_RESPUESTA','RESOLUCION'];
 if(policies.length!==2||!kinds.every(k=>policies.some(p=>p.kind===k)))throw new ServiceUnavailableException('Missing SLA policy');
 for(const p of policies){const cal=p.calendarId?await tx.businessCalendar.findUnique({where:{id:p.calendarId}}):null;const windows=cal?await tx.calendarWindow.findMany({where:{calendarId:cal.id}}):[];const holidays=cal?await tx.calendarHoliday.findMany({where:{calendarId:cal.id}}):[];let dueAt:Date;try{dueAt=slaDue(receivedAt,p.amount,p.unit,cal?{timezone:cal.timezone,windows,holidays:holidays.map(h=>h.holidayDate.toISOString().slice(0,10))}:undefined);}catch{throw new ServiceUnavailableException('Invalid SLA policy');}const o=await tx.slaObjective.create({data:{complaintId,policyId:p.id,kind:p.kind,revision:1,cycle:1,startedAt:receivedAt,dueAt},select:{id:true}});await tx.slaEvent.createMany({data:{objectiveId:o.id,eventType:'CREADO',reason:'Recepción inicial'}});}
}
// G06 will own recalculation/supersession; critical escalation cannot wait for that sprint.
export async function ensureCriticalAlert(tx:Prisma.TransactionClient,id:string,now:Date){await tx.alert.createMany({data:{complaintId:id,kind:'RIESGO_CRITICO',dedupeKey:'critical:'+id,ackDueAt:now},skipDuplicates:true});}
export async function escalateCriticalSla(tx:Prisma.TransactionClient,complaintId:string,receivedAt:Date,now:Date){
 const policies=await tx.slaPolicy.findMany({where:{priority:'CRITICA',kind:{in:['PRIMERA_RESPUESTA','SEGUIMIENTO']},effectiveAt:{lte:now},OR:[{retiredAt:null},{retiredAt:{gt:now}}]}});
 if(policies.length!==2||policies.some(p=>p.unit!=='MINUTOS_CORRIDOS'))throw new ServiceUnavailableException('Missing critical SLA policy');
 for(const p of policies){const previous=await tx.slaObjective.findFirst({where:{complaintId,kind:p.kind,cycle:1,supersededAt:null,cancelledAt:null}});if(previous?.metAt||previous?.policyId===p.id)continue;const computed=slaDue(receivedAt,p.amount,p.unit),dueAt=previous&&previous.dueAt<computed?previous.dueAt:computed;const last=await tx.slaObjective.findFirst({where:{complaintId,kind:p.kind,cycle:1},orderBy:{revision:'desc'},select:{revision:true}});if(previous){await tx.slaObjective.update({where:{id:previous.id},data:{supersededAt:now},select:{id:true}});await tx.slaEvent.createMany({data:{objectiveId:previous.id,eventType:'SUPERSEDIDO',reason:'Escalamiento crítico'}});}const o=await tx.slaObjective.create({data:{complaintId,policyId:p.id,kind:p.kind,revision:(last?.revision??0)+1,cycle:1,startedAt:receivedAt,dueAt},select:{id:true}});await tx.slaEvent.createMany({data:{objectiveId:o.id,eventType:'CREADO',reason:'Escalamiento crítico'}});}
}
