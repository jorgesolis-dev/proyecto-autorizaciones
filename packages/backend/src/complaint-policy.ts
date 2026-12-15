import type { Prisma } from '@nexo/database';
import type { Actor } from './security-core.js';
// P0 policy to compose with the next sprint's filters BEFORE order, cursor or take.
// Conservative: all active risk flags require CALIDAD and each specialist scope; unknown sensitivity denied.
const riskScopes={CALIDAD:['RIESGO_ACTUAL','SEGURIDAD_PACIENTE','LEGAL','MALA_PRAXIS','EVENTO_ADVERSO','DISCRIMINACION_ACOSO','PRIVACIDAD'],CLINICA:['RIESGO_ACTUAL','SEGURIDAD_PACIENTE','MALA_PRAXIS','EVENTO_ADVERSO'],LEGAL:['LEGAL','MALA_PRAXIS'],PRIVACIDAD:['PRIVACIDAD'],RRHH:['DISCRIMINACION_ACOSO']} as const;
export function requiredScopes(flags:readonly string[]):string[]{return Object.entries(riskScopes).filter(([,rs])=>flags.some(f=>(rs as readonly string[]).includes(f))).map(([scope])=>scope);}
export function complaintReadWhere(actor:Actor):Prisma.ComplaintWhereInput{
 if(!actor.active)return {OR:[]};
 const sites=[...new Set([...actor.siteIds,...actor.areas.map(a=>a.siteId)])];
 const branches:Prisma.ComplaintWhereInput[]=[];
 for(const siteId of sites){
  const anySite=actor.siteIds.includes(siteId)&&actor.roles.some(r=>['OPERADOR','SUPERVISOR_CALIDAD','AUDITOR'].includes(r.role)&&r.permissions.includes('complaints.read'));
  const areas=actor.roles.some(r=>r.role==='AREA'&&r.permissions.includes('complaints.read'))?actor.areas.filter(a=>a.siteId===siteId).map(a=>a.id):[];
  if(!anySite&&!areas.length)continue;
  const grants=new Set(actor.reviewerGrants.filter(g=>g.siteId===siteId).map(g=>g.scope));
  const AND:Prisma.ComplaintWhereInput[]=[{siteId},{relSite1:{active:true}},{relatedClassification1:{some:{endedAt:null,sensitivity:{in:grants.has('CALIDAD')?['NORMAL','SENSIBLE','CRITICA']:['NORMAL']}}}}];
  if(!anySite)AND.push({relatedAssignment1:{some:{endedAt:null,areaId:{in:areas},status:{in:['PENDIENTE','ACEPTADA']}}}});
  for(const [scope,flags] of Object.entries(riskScopes))if(!grants.has(scope))AND.push({relatedComplaintRisk1:{none:{clearedAt:null,flag:{in:[...flags]}}}});
  branches.push({AND});
 }
 return {OR:branches};
}
