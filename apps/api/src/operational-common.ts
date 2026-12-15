import {BadRequestException,ConflictException,ForbiddenException,NotFoundException} from '@nestjs/common';
import type {Request,Response} from 'express';
import type {Prisma} from '@nexo/database';
import {audit,canAccess,complaintReadWhere,requiredScopes,receiptKey,mac,safeEqual,cursorRead,cursorSign,uuid,editable} from '@nexo/backend';
import type {Authenticated} from './identity.js';
import {idem} from './external.js';
export const cid=(res:Response)=>String(res.getHeader('X-Correlation-Id'));
export function parse<T>(fn:()=>T){try{return fn();}catch{throw new BadRequestException();}}
const select={id:true,siteId:true,status:true,version:true,reviewRevision:true,receivedAt:true,relatedClassification1:{where:{endedAt:null},select:{priority:true,sensitivity:true}},relatedAssignment1:{where:{endedAt:null}},relatedComplaintRisk1:{where:{clearedAt:null},select:{flag:true}}} satisfies Prisma.ComplaintSelect;
export type OperationalCase=Prisma.ComplaintGetPayload<{select:typeof select}>;
export function context(c:OperationalCase){return {siteId:c.siteId,areaId:c.relatedAssignment1[0]?.areaId??null,sensitivity:c.relatedClassification1[0]?.sensitivity??null,requiredScopes:requiredScopes(c.relatedComplaintRisk1.map(x=>x.flag))};}
export async function loadCase(tx:Prisma.TransactionClient,a:Authenticated,id:string,permission:string,lock=false){parse(()=>uuid(id));const where={AND:[{id},complaintReadWhere(a.actor)]};let c=await tx.complaint.findFirst({where,select});if(!c)throw new NotFoundException();if(lock){await tx.$queryRaw`SELECT id FROM complaints WHERE id=${id}::uuid FOR UPDATE`;c=await tx.complaint.findFirst({where,select});if(!c)throw new NotFoundException();}if(!canAccess(a.actor,permission,context(c)))throw new ForbiddenException();return c;}
export const assertEditable=(c:OperationalCase)=>{if(!editable.includes(c.status))throw new ConflictException('INVALID_TRANSITION');};
export async function bump(tx:Prisma.TransactionClient,c:{id:string;version:number},now:Date,status?:OperationalCase['status'],material=true){return tx.complaint.update({where:{id:c.id,version:c.version},data:{version:{increment:1},...(material?{reviewRevision:{increment:1}}:{}),updatedAt:now,...(status?{status}:{})},select:{id:true,version:true,reviewRevision:true,status:true}});}
export type MutationResult=Awaited<ReturnType<typeof bump>>;
// Every command starts from an already authorized locked case. Never replay into another case or bypass current authorization.
export async function command(tx:Prisma.TransactionClient,a:Authenticated,c:OperationalCase,req:Request,res:Response,operation:string,target:string,body:object,code:number,work:(now:Date)=>Promise<{resourceId:string;next:MutationResult}>){
 const key=idem(req),raw=req.headers['x-expected-version'],version=typeof raw==='string'&&/^[1-9]\d*$/.test(raw)?Number(raw):NaN;if(!Number.isSafeInteger(version)||version>=2147483646)throw new BadRequestException();
 const k=receiptKey(),scopeHash=mac(k,'idem-scope',a.actor.id),keyHash=mac(k,'idem-key',key),requestHash=mac(k,operation,c.id,target,String(version),JSON.stringify(body));
 await tx.$executeRaw`INSERT INTO idempotency_keys(scope_hash,operation,key_hash,request_hash,expires_at) VALUES (${scopeHash},${operation},${keyHash},${requestHash},now()+interval '24 hours') ON CONFLICT(scope_hash,operation,key_hash) DO NOTHING`;
 const row=(await tx.$queryRaw<{id:string;request_hash:Uint8Array;result_id:string|null;result_version:number|null;complaint_id:string|null;expired:boolean}[]>`SELECT id,request_hash,result_id,result_version,complaint_id,expires_at<=now() AS expired FROM idempotency_keys WHERE scope_hash=${scopeHash} AND operation=${operation} AND key_hash=${keyHash} FOR UPDATE`)[0];
 if(!row||row.expired||!safeEqual(row.request_hash,requestHash))throw new ConflictException('IDEMPOTENCY_CONFLICT');
 if(row.result_id){if(row.complaint_id!==c.id||row.result_version!==c.version)throw new ConflictException('VERSION_CONFLICT');return {complaintId:c.id,status:c.status,version:c.version,reviewRevision:c.reviewRevision,resourceId:row.result_id};}
 if(c.version!==version)throw new ConflictException('VERSION_CONFLICT');const {resourceId,next}=await work(new Date());
 await tx.idempotencyKey.update({where:{id:row.id},data:{complaintId:c.id,resultId:resourceId,resultType:operation,resultVersion:next.version,responseCode:code}});
 const event=({assignComplaint:['assignment.create','assignment'],acceptAssignment:['assignment.accept','assignment'],rejectAssignment:['assignment.reject','assignment'],returnAssignment:['assignment.return','assignment'],createAreaReport:['assignment.report','area_report'],decideRepresentation:['representation.decision','representation'],createInternalAttachment:['attachment.upload','attachment'],grantAttachment:['attachment.grant','attachment_grant'],revokeAttachmentGrant:['attachment.revoke','attachment_grant'],ackAlert:['alert.ack','alert']} as const)[operation as 'assignComplaint'|'acceptAssignment'|'rejectAssignment'|'returnAssignment'|'createAreaReport'|'decideRepresentation'|'createInternalAttachment'|'grantAttachment'|'revokeAttachmentGrant'|'ackAlert'];
 if(!event)throw Error('Missing audit event');await audit(tx,{actorId:a.actor.id,action:event[0],entityType:event[1],entityId:resourceId,complaintId:c.id,correlationId:cid(res),outcome:'OK'});
 return {complaintId:c.id,status:next.status,version:next.version,reviewRevision:next.reviewRevision,resourceId};
}
export function pageInput(req:Request,a:Authenticated,resource:string,extra:string[]=[],filterScope=''){
 if(Object.keys(req.query).some(k=>!['limit','cursor',...extra].includes(k)))throw new BadRequestException();const raw=req.query.limit,limit=raw===undefined?25:typeof raw==='string'&&/^\d+$/.test(raw)?Number(raw):NaN;if(!Number.isInteger(limit)||limit<1||limit>100)throw new BadRequestException();
 const scope=JSON.stringify([resource,a.actor,limit,filterScope]),key=receiptKey();const rawCursor=req.query.cursor;let cursor:{time:string;id:string}|null=null;if(rawCursor!==undefined){if(typeof rawCursor!=='string')throw new BadRequestException();cursor=cursorRead(key,scope,rawCursor);if(!cursor)throw new BadRequestException();}
 return {take:limit+1,where:{},anchor:cursor?{cursor:{id:cursor.id},skip:1}:{},orderBy:[{createdAt:'desc' as const},{id:'desc' as const}],finish<T extends {id:string;createdAt:Date},R>(rows:T[],map:(r:T)=>R){const items=rows.slice(0,limit),last=items.at(-1);return {items:items.map(map),nextCursor:rows.length>limit&&last?cursorSign(key,scope,{id:last.id,time:last.createdAt.toISOString()}):null};}};
}
export async function readAudit(tx:Prisma.TransactionClient,a:Authenticated,c:OperationalCase,res:Response){await audit(tx,{actorId:a.actor.id,action:'complaint.read',entityType:'complaint',entityId:c.id,complaintId:c.id,correlationId:cid(res),outcome:'OK'});}
