import type { Prisma } from '@nexo/database';
export type AuditAction='identity.login'|'identity.login_denied'|'identity.session'|'identity.logout'|'authorization.denied'|'complaint.read'|'complaint.change'|'attachment.download'|'external.challenge'|'external.verify'|'external.logout'|'attachment.upload'|'assignment.create'|'assignment.accept'|'assignment.reject'|'assignment.return'|'assignment.report'|'representation.decision'|'attachment.grant'|'attachment.revoke'|'alert.ack'|'note.create'|'message.notice'|'response.create'|'response.approve'|'response.publish'|'closure.propose'|'closure.approve'|'closure.execute'|'complaint.reject';
// Metadata allowlist: no arbitrary payload, token, email, IP or clinical text.
export async function audit(tx:Prisma.TransactionClient,e:{actorId?:string;externalActorRef?:string;action:AuditAction;entityType:'session'|'complaint'|'attachment'|'assignment'|'area_report'|'representation'|'attachment_grant'|'alert'|'internal_note'|'public_message'|'response_version'|'approval'|'closure_proposal'|'resolution';entityId?:string;complaintId?:string;correlationId:string;outcome:'OK'|'DENIED';reason?:'AUTH'|'SCOPE'|'CSRF'|'MFA'}){
 await tx.auditEvent.createMany({data:{actorKind:e.actorId?'INTERNO':e.externalActorRef?'EXTERNO':'SISTEMA',actorId:e.actorId,externalActorRef:e.externalActorRef,action:e.action,entityType:e.entityType,entityId:e.entityId,complaintId:e.complaintId,correlationId:e.correlationId,outcome:e.outcome,metadata:e.reason?{reason:e.reason}:{}}});
}
export async function enqueue(tx:Prisma.TransactionClient,event:{dedupeKey:string;kind:'identity.session.created'|'notification.generic';complaintId?:string;payload:{sessionId:string}|{recipient:string}}){
 // No arbitrary content. Generic notification allowed only with a minimal recipient reference; next sprint adds encrypted OTP jobs.
 const payload=event.kind==='identity.session.created'&&'sessionId' in event.payload?{sessionId:event.payload.sessionId}:event.kind==='notification.generic'&&'recipient' in event.payload?{recipient:event.payload.recipient}:null;
 if(!payload)throw new Error('Invalid event');
 await tx.outboxEvent.createMany({data:{complaintId:event.complaintId,eventType:event.kind,dedupeKey:event.dedupeKey,payload}});
}
