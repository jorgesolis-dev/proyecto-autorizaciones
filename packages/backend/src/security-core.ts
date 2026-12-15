import { createHash, createHmac, randomBytes, timingSafeEqual } from 'node:crypto';
export const token=()=>randomBytes(32).toString('base64url');
export const hash=(s:string)=>createHash('sha256').update(s).digest();
export function derived(key:string, purpose:string, state:string, browser:string){return createHmac('sha256',key).update(JSON.stringify([purpose,state,browser])).digest('base64url');}
export function equal(a:string,b:string){const x=Buffer.from(a),y=Buffer.from(b);return x.length===y.length&&timingSafeEqual(x,y);}
export function cookieValue(header:string|undefined,name:string){const matches=(header??'').split(';').map(x=>x.trim()).filter(x=>x.startsWith(name+'='));const v=matches.length===1?matches[0]?.slice(name.length+1):undefined;return v&&/^[A-Za-z0-9_-]{43}$/.test(v)?v:undefined;}
export function validToken(s:unknown):s is string{return typeof s==='string'&&/^[A-Za-z0-9_-]{43}$/.test(s);}
export function mfaClaims(p:Record<string,unknown>,nonce:string,client:string,now:number){
 return typeof p.sub==='string'&&p.sub.length>0&&p.sub.length<=255&&p.nonce===nonce&&p.acr==='2'&&
   typeof p.auth_time==='number'&&Number.isFinite(p.auth_time)&&p.auth_time<=now+10&&p.auth_time>=now-300&&
   (p.azp===undefined||p.azp===client)&&(!Array.isArray(p.aud)||p.aud.length<=1||p.azp===client);
}
export function sessionValid(s:{active:boolean;authzVersion:number;currentVersion:number;revokedAt:Date|null;expiresAt:Date;idleExpiresAt:Date;mfaAt:Date|null},now:Date){return s.active&&s.authzVersion===s.currentVersion&&!s.revokedAt&&!!s.mfaAt&&s.mfaAt<=now&&s.expiresAt>now&&s.idleExpiresAt>now;}
export function backoffSeconds(attempt:number){return Math.min(900,5*2**Math.max(0,Math.min(10,attempt-1)));}
export type RoleGrant={role:string;permissions:string[]};
export type Actor={id:string;active:boolean;roles:RoleGrant[];siteIds:string[];areas:{id:string;siteId:string}[];reviewerGrants:{siteId:string;scope:string}[]};
export type ComplaintContext={siteId:string;areaId:string|null;sensitivity:'NORMAL'|'SENSIBLE'|'CRITICA'|null;requiredScopes:string[];authorId?:string};
// Positive rules only. Scope is never inferred from an unrelated role's capability.
const readOnly=new Set(['complaints.read','audit.read','reporting.read','exports.read','exports.create','exports.download']);
export function canAccess(actor:Actor,permission:string,c:ComplaintContext){
 if(!actor.active||!c.sensitivity)return false;
 if(!actor.siteIds.includes(c.siteId)&&!actor.areas.some(a=>a.siteId===c.siteId))return false;
 const inArea=actor.areas.some(a=>a.siteId===c.siteId&&a.id===c.areaId);
 const site=actor.siteIds.includes(c.siteId);
 const roleAllowed=actor.roles.some(r=>r.permissions.includes(permission)&&(
   (r.role==='OPERADOR'&&site)||(r.role==='AREA'&&inArea)||(r.role==='SUPERVISOR_CALIDAD'&&site)||(r.role==='AUDITOR'&&site&&readOnly.has(permission))));
 if(!roleAllowed)return false;
 const scopes=new Set(c.requiredScopes);if(c.sensitivity!=='NORMAL')scopes.add('CALIDAD');
 if(permission==='approvals.decide'&&(!c.authorId||c.authorId===actor.id||scopes.size===0))return false;
 return [...scopes].every(scope=>actor.reviewerGrants.some(g=>g.siteId===c.siteId&&g.scope===scope));
}
export function hasCapability(actor:Actor,permission:string){return actor.active&&actor.roles.some(r=>r.permissions.includes(permission));}
