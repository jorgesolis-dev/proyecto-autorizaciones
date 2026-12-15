import {choice,object,text} from './intake-core.js';
import {uuid} from './operations-core.js';
// Exceptional closure requires a separately approved institutional policy (P1/P2).
export const ordinaryCloseTypes=['RESUELTO','NO_CORRESPONDE'] as const;
export function closureInput(raw:unknown){const b=object(raw,['closeType','cause','resolution','responseVersionId'],['actionTaken']);return {closeType:choice(b.closeType,ordinaryCloseTypes),cause:text(b.cause,1,2000),resolution:text(b.resolution,1,10000),responseVersionId:uuid(b.responseVersionId),actionTaken:b.actionTaken===undefined?null:text(b.actionTaken,1,4000)};}
export function closeInput(raw:unknown){return {closureProposalId:uuid(object(raw,['closureProposalId']).closureProposalId)};}
export function rejectInput(raw:unknown){const b=object(raw,['reason'],['duplicateOfId']);return {reason:text(b.reason,1,2000),duplicateOfId:b.duplicateOfId===undefined?null:uuid(b.duplicateOfId)};}
export function currentClosure(status:string,revision:number,proposal:{reviewRevision:number;responseVersionId:string|null;closeType:string},authorizedResponseId:string|null){return status==='RESPONDIDO'&&revision===proposal.reviewRevision&&!!authorizedResponseId&&proposal.responseVersionId===authorizedResponseId&&(ordinaryCloseTypes as readonly string[]).includes(proposal.closeType);}
export function rejectable(status:string,priority:string|null,sensitivity:string|null,flags:readonly string[]){return status==='EN_REVISION'&&!!priority&&priority!=='CRITICA'&&sensitivity==='NORMAL'&&flags.length===0;}
export function duplicateAllowed(source:{id:string;siteId:string},target:{id:string;siteId:string;status:string;duplicateOfId:string|null}){return source.id!==target.id&&source.siteId===target.siteId&&target.status!=='RECHAZADO'&&!target.duplicateOfId;}
export function terminalSla(status:'CERRADO'|'RECHAZADO',kind:string,metAt:Date|null){return metAt?'PRESERVE':status==='CERRADO'&&kind==='RESOLUCION'?'COMPLETE':'CANCEL';}
