import {choice,object,text} from './intake-core.js';
import {canAccess,type Actor,type ComplaintContext} from './security-core.js';
export const reviewScopes=['CALIDAD','CLINICA','LEGAL','PRIVACIDAD','RRHH'] as const;
export const sensitivities=['NORMAL','SENSIBLE','CRITICA'] as const;
export type ReviewScope=typeof reviewScopes[number];
export const notices=['Tu reclamo está siendo revisado por el equipo institucional.','La gestión de tu reclamo continúa. Te informaremos cuando haya novedades.','Hay una respuesta institucional disponible en el portal.'] as const;
export const noticePublished=notices[2];
export function noteInput(raw:unknown){const b=object(raw,['body','sensitivity']);return {body:text(b.body,1,10000),sensitivity:choice(b.sensitivity,sensitivities)};}
export function noticeInput(raw:unknown){const b=object(raw,['body','substantive']);if(b.substantive!==false)throw Error('Substantive notices require an approved institutional response');return {body:choice(b.body,notices.slice(0,2)),substantive:false as const};}
export function draftInput(raw:unknown){return {body:text(object(raw,['body']).body,1,10000)};}
export function approvalInput(raw:unknown){const b=object(raw,['scope','decision'],['reason']);const decision=choice(b.decision,['APROBADA','RECHAZADA'] as const);const reason=b.reason===undefined?null:text(b.reason,1,2000);if(decision==='RECHAZADA'&&!reason)throw Error('Reason required');return {scope:choice(b.scope,reviewScopes),decision,reason};}
export function effectiveReviewScopes(c:ComplaintContext,priority:string|null):ReviewScope[]{return reviewScopes.filter(s=>c.requiredScopes.includes(s)||s==='CALIDAD'&&(c.sensitivity!=='NORMAL'||priority==='CRITICA'));}
export function noteScope(c:ComplaintContext,sensitivity:typeof sensitivities[number]):ComplaintContext {const rank=sensitivities.indexOf(c.sensitivity??'CRITICA');return {...c,sensitivity:sensitivities[Math.max(rank,sensitivities.indexOf(sensitivity))]!};}
export function reviewerAllowed(actor:Actor,c:ComplaintContext,required:readonly ReviewScope[],scope:ReviewScope,authorId:string){return required.includes(scope)&&actor.id!==authorId&&canAccess({...actor,roles:actor.roles.filter(r=>r.role==='SUPERVISOR_CALIDAD')},'approvals.decide',{...c,authorId,requiredScopes:[...required]})&&actor.reviewerGrants.some(g=>g.siteId===c.siteId&&g.scope===scope);}
export function currentDraft(status:string,currentReview:number,draft:{reviewRevision:number;revision:number;publishedAt:Date|null},latestRevision:number){return status==='EN_GESTION'&&currentReview===draft.reviewRevision&&draft.revision===latestRevision&&!draft.publishedAt;}
export type ReviewDecision={scope:ReviewScope;decision:'APROBADA'|'RECHAZADA';reviewerId:string;reviewRevision:number;reviewerAuthzVersion:number|null};
// Input ordered newest first by DB (createdAt DESC, id DESC). A rejection cannot be replaced by searching for an older approval.
export function latestReviewDecisions(required:readonly ReviewScope[],ordered:readonly ReviewDecision[],reviewRevision:number,authorId:string){const selected:ReviewDecision[]=[];for(const scope of required){const d=ordered.find(x=>x.scope===scope&&x.reviewRevision===reviewRevision);if(!d||d.decision!=='APROBADA'||d.reviewerId===authorId||d.reviewerAuthzVersion===null)return null;selected.push(d);}return selected;}
export function lateResponse(dueAt:Date,metAt:Date,breachedAt:Date|null){return breachedAt??(+metAt>+dueAt?metAt:null);}
