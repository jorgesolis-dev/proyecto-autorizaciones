import { Injectable, Controller, Get, Post, Req, Res, UnauthorizedException, ForbiddenException, ServiceUnavailableException, HttpCode } from '@nestjs/common';
import type { Request, Response } from 'express';
import { createRemoteJWKSet, jwtVerify } from 'jose';
import { DatabaseService, token, hash, derived, equal, cookieValue, validToken, mfaClaims, sessionValid, hasCapability, audit, enqueue } from '@nexo/backend';
import type { Actor } from '@nexo/backend';
import { isTransactionRollback, retryTransaction } from '@nexo/database';
import type { Prisma, PrismaClient } from '@nexo/database';
import type { components } from '@nexo/contracts';
const SESSION='__Host-internal', FLOW='__Host-oidc';
const opts={httpOnly:true,secure:true,sameSite:'lax' as const,path:'/'};
const maxSession=8*3600_000, idle=15*60_000;
const issuer='http://keycloak.localhost:8080/realms/nexo', client='nexo-bff', redirect='http://localhost:5174/api/v1/internal/auth/callback';
const backchannel='http://keycloak:8080/realms/nexo/protocol/openid-connect';
const frontend=issuer+'/protocol/openid-connect';
const jwks=createRemoteJWKSet(new URL(backchannel+'/certs'),{timeoutDuration:5000});
const correlation=(res:Response)=>String(res.getHeader('X-Correlation-Id'));
function localHost(req:Request){if(req.headers.host!=='localhost:5174')throw new ForbiddenException();}
function secret(){const s=process.env.OIDC_SESSION_KEY;if(!s||s.length<32)throw new ServiceUnavailableException();return s;}
function getClientSecret(){const s=process.env.OIDC_CLIENT_SECRET;if(!s)throw new ServiceUnavailableException();return s;}
export type UserRow={id:string;display_name:string;active:boolean;authz_version:number};
type SessionRow={id:string;user_id:string;authz_version:number;mfa_at:Date;expires_at:Date;idle_expires_at:Date;revoked_at:Date|null};
export type Authenticated={sessionId:string;actor:Actor;dto:components['schemas']['InternalSession']};
// Restart the entire transaction with a new snapshot, never continue an aborted tx.
async function snapshot<T>(db:PrismaClient,work:(tx:Prisma.TransactionClient)=>Promise<T>,canRetry:()=>boolean=()=>true):Promise<T>{
 try{return await retryTransaction(()=>db.$transaction(work,{isolationLevel:'RepeatableRead'}),canRetry);}
 catch(error){if(isTransactionRollback(error))throw new ServiceUnavailableException();throw error;}
}
export async function loadActor(tx:Prisma.TransactionClient,u:UserRow):Promise<Actor>{
 const roles=await tx.$queryRaw<{role:string;permissions:string[]}[]>`SELECT r.code AS role,COALESCE(array_agg(p.code ORDER BY p.code) FILTER (WHERE p.id IS NOT NULL),'{}') AS permissions FROM user_roles ur JOIN roles r ON r.id=ur.role_id AND r.active LEFT JOIN role_permissions rp ON rp.role_id=r.id LEFT JOIN permissions p ON p.id=rp.permission_id WHERE ur.user_id=${u.id}::uuid AND ur.active GROUP BY r.code ORDER BY r.code`;
 const sites=await tx.$queryRaw<{id:string}[]>`SELECT s.id FROM user_site_scopes us JOIN sites s ON s.id=us.site_id AND s.active WHERE us.user_id=${u.id}::uuid AND us.active`;
 const areas=await tx.$queryRaw<{id:string;siteId:string}[]>`SELECT a.id,a.site_id AS "siteId" FROM user_area_memberships ua JOIN areas a ON a.id=ua.area_id AND a.active JOIN sites s ON s.id=a.site_id AND s.active WHERE ua.user_id=${u.id}::uuid AND ua.active`;
 const grants=await tx.$queryRaw<{siteId:string;scope:string}[]>`SELECT g.site_id AS "siteId",g.scope::text AS scope FROM reviewer_grants g JOIN sites s ON s.id=g.site_id AND s.active WHERE g.user_id=${u.id}::uuid AND g.active`;
 return {id:u.id,active:u.active,roles,siteIds:sites.map(x=>x.id),areas,reviewerGrants:grants};
}
@Injectable()
export class IdentityService {
 constructor(private readonly db:DatabaseService){}
 async begin(req:Request,res:Response){
  localHost(req);const browser=token(),state=token(),key=secret(); getClientSecret();
  await this.db.client.$transaction(async tx=>{await tx.$executeRaw`DELETE FROM oidc_transactions WHERE expires_at <= now()`;await tx.$executeRaw`INSERT INTO oidc_transactions(state_hash,browser_hash,expires_at) VALUES (${hash(state)},${hash(browser)},now()+interval '5 minutes')`;});
  const verifier=derived(key,'pkce',state,browser),nonce=derived(key,'nonce',state,browser);
  const url=new URL(frontend+'/auth');url.search=new URLSearchParams({client_id:client,response_type:'code',scope:'openid',redirect_uri:redirect,state,nonce,code_challenge:hash(verifier).toString('base64url'),code_challenge_method:'S256',acr_values:'2',claims:JSON.stringify({id_token:{acr:{essential:true,values:['2']}}}),prompt:'login',max_age:'0'}).toString();
  res.cookie(FLOW,browser,{...opts,maxAge:300_000});res.redirect(302,url.toString());
 }
 async complete(req:Request,res:Response){
  localHost(req);const browser=cookieValue(req.headers.cookie,FLOW),state=req.query.state,code=req.query.code;
  res.clearCookie(FLOW,opts); const cid=correlation(res);
  const deny=async(stage:'FLOW'|'STATE'|'TOKEN_HTTP'|'TOKEN_SHAPE'|'JWT'|'JWT_CLAIM'|'MFA_CLAIMS'|'ACTOR')=>{console.warn(JSON.stringify({event:'identity.login_denied',stage,correlationId:cid}));await this.db.client.$transaction(tx=>audit(tx,{action:'identity.login_denied',entityType:'session',correlationId:cid,outcome:'DENIED',reason:'AUTH'}));throw new UnauthorizedException();};
  if(!browser||!validToken(state)||typeof code!=='string'||code.length<1||code.length>4096||req.query.error)return deny('FLOW');
  const consumed=await this.db.client.$executeRaw`DELETE FROM oidc_transactions WHERE state_hash=${hash(state)} AND browser_hash=${hash(browser)} AND expires_at>now()`;
  if(consumed!==1)return deny('STATE');
  let sub:string,authTime:number;
  try{
   const resp=await fetch(backchannel+'/token',{method:'POST',redirect:'error',signal:AbortSignal.timeout(8000),headers:{'content-type':'application/x-www-form-urlencoded'},body:new URLSearchParams({grant_type:'authorization_code',client_id:client,client_secret:getClientSecret(),redirect_uri:redirect,code,code_verifier:derived(secret(),'pkce',state,browser)})});
   if(!resp.ok)return await deny('TOKEN_HTTP');
   const data=await resp.json() as {id_token?:unknown};if(typeof data.id_token!=='string'||data.id_token.length>32768)return await deny('TOKEN_SHAPE');
   const {payload}=await jwtVerify(data.id_token,jwks,{issuer,audience:client,algorithms:['RS256'],requiredClaims:['exp','iat','sub','nonce','auth_time','acr'],maxTokenAge:'5m',clockTolerance:10});
   if(!mfaClaims(payload,derived(secret(),'nonce',state,browser),client,Date.now()/1000))return await deny('MFA_CLAIMS');
   sub=payload.sub as string;authTime=payload.auth_time as number;
  }catch(e){if(e instanceof UnauthorizedException)throw e;const code=(e as {code?:unknown})?.code;return deny(code==='ERR_JWT_CLAIM_VALIDATION_FAILED'?'JWT_CLAIM':'JWT');}
  const raw=token(),old=cookieValue(req.headers.cookie,SESSION),now=new Date();
  const session=await snapshot(this.db.client,async tx=>{
   const u=(await tx.$queryRaw<UserRow[]>`SELECT id,display_name,active,authz_version FROM users WHERE issuer=${issuer} AND subject=${sub}`)[0];
   if(!u?.active||!hasCapability(await loadActor(tx,u),'identity.session'))return null;
   if(old){const revoked=await tx.$queryRaw<{id:string}[]>`UPDATE sessions SET revoked_at=now() WHERE kind='INTERNA' AND token_hash=${hash(old)} AND revoked_at IS NULL RETURNING id`;if(revoked[0])await audit(tx,{action:'identity.logout',entityType:'session',entityId:revoked[0].id,correlationId:cid,outcome:'OK'});}
   const created=await tx.session.create({data:{kind:'INTERNA',tokenHash:hash(raw),userId:u.id,authzVersion:u.authz_version,mfaAt:new Date(authTime*1000),expiresAt:new Date(now.getTime()+maxSession),idleExpiresAt:new Date(now.getTime()+idle)},select:{id:true}});
   await audit(tx,{actorId:u.id,action:'identity.login',entityType:'session',entityId:created.id,correlationId:cid,outcome:'OK'});
   await enqueue(tx,{kind:'identity.session.created',dedupeKey:'session:'+created.id,payload:{sessionId:created.id}});return created;
  });
  if(!session)return deny('ACTOR');res.cookie(SESSION,raw,{...opts,maxAge:maxSession});res.redirect(302,'/');
 }
 // Revalidate database scope and version every request; no token claims used as role grants.
 async withSession<T>(req:Request,res:Response,action:(tx:Prisma.TransactionClient,a:Authenticated)=>Promise<T>,csrf=false,replaySafe=true):Promise<T>{
  localHost(req);const raw=cookieValue(req.headers.cookie,SESSION);if(!raw)throw new UnauthorizedException();
  let actionStarted=false;
  const result=await snapshot(this.db.client,async tx=>{
   const s=(await tx.$queryRaw<SessionRow[]>`SELECT id,user_id,authz_version,mfa_at,expires_at,idle_expires_at,revoked_at FROM sessions WHERE kind='INTERNA' AND token_hash=${hash(raw)} FOR UPDATE`)[0];if(!s)return {kind:'unauth' as const};
   const u=(await tx.$queryRaw<UserRow[]>`SELECT id,display_name,active,authz_version FROM users WHERE id=${s.user_id}::uuid`)[0];const now=new Date();
   if(!u||!sessionValid({active:u.active,authzVersion:s.authz_version,currentVersion:u.authz_version,revokedAt:s.revoked_at,expiresAt:s.expires_at,idleExpiresAt:s.idle_expires_at,mfaAt:s.mfa_at},now))return {kind:'unauth' as const};
   const actor=await loadActor(tx,u),csrfToken=derived(secret(),'csrf',raw,s.id);
   if(!hasCapability(actor,'identity.session')||(csrf&&(req.headers.origin!=='http://localhost:5174'||typeof req.headers['x-csrf-token']!=='string'||!equal(req.headers['x-csrf-token'],csrfToken)))){
    await audit(tx,{actorId:u.id,action:'authorization.denied',entityType:'session',entityId:s.id,correlationId:correlation(res),outcome:'DENIED',reason:csrf?'CSRF':'SCOPE'});return {kind:'forbidden' as const};
   }
   await tx.$executeRaw`UPDATE sessions SET idle_expires_at=LEAST(expires_at,now()+interval '15 minutes') WHERE id=${s.id}::uuid`;
   const dto:components['schemas']['InternalSession']={userId:u.id,displayName:u.display_name,roles:actor.roles.map(r=>r.role),permissions:[...new Set(actor.roles.flatMap(r=>r.permissions))].sort(),siteIds:[...new Set([...actor.siteIds,...actor.areas.map(a=>a.siteId)])],areaIds:actor.areas.map(a=>a.id),expiresAt:s.expires_at.toISOString(),csrfToken};
   actionStarted=true;
   return {kind:'ok' as const,data:await action(tx,{sessionId:s.id,actor,dto})};
  },()=>replaySafe||!actionStarted);
  if(result.kind==='unauth')throw new UnauthorizedException();if(result.kind==='forbidden')throw new ForbiddenException();return result.data;
 }
}
@Controller('api/v1/internal/auth')
export class IdentityController{
 constructor(private readonly identity:IdentityService){}
 @Get('login') login(@Req() req:Request,@Res() res:Response){return this.identity.begin(req,res);}
 @Get('callback') callback(@Req() req:Request,@Res() res:Response){return this.identity.complete(req,res);}
 @Get('session') session(@Req() req:Request,@Res({passthrough:true}) res:Response){return this.identity.withSession(req,res,async(tx,a)=>{await audit(tx,{actorId:a.actor.id,action:'identity.session',entityType:'session',entityId:a.sessionId,correlationId:correlation(res),outcome:'OK'});return a.dto;});}
 @Post('logout') @HttpCode(204) async logout(@Req() req:Request,@Res({passthrough:true}) res:Response){await this.identity.withSession(req,res,async(tx,a)=>{await tx.$executeRaw`UPDATE sessions SET revoked_at=now() WHERE id=${a.sessionId}::uuid`;await audit(tx,{actorId:a.actor.id,action:'identity.logout',entityType:'session',entityId:a.sessionId,correlationId:correlation(res),outcome:'OK'});},true);res.clearCookie(SESSION,opts);}
}
