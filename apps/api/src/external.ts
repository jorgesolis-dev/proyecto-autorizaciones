import {BadRequestException,ConflictException,Controller,ForbiddenException,Get,HttpCode,Injectable,NotFoundException,Param,Post,Req,Res,UnauthorizedException,UseInterceptors,UploadedFile,UnsupportedMediaTypeException,ServiceUnavailableException} from '@nestjs/common';
import {FileInterceptor} from '@nestjs/platform-express';
import {memoryStorage} from 'multer';
import {randomUUID} from 'node:crypto';
import type {Request,Response} from 'express';
import type {Prisma} from '@nexo/database';
import {DatabaseService,audit,token,hash,cookieValue,derived,equal,receiptKey,mac,safeEqual,newOtp,normalizeEmail,seal,otpUsable,OTP,UUID,NUMBER,MAX_UPLOAD,actualMedia,validFilename,sha,ReceiptStorage} from '@nexo/backend';
export type Purpose='REGISTRO'|'SEGUIMIENTO';
const opts={httpOnly:true,secure:true,sameSite:'lax' as const,path:'/'};
const cookie=(p:Purpose)=>p==='REGISTRO'?'__Host-registration':'__Host-tracking';
const cid=(res:Response)=>String(res.getHeader('X-Correlation-Id'));
const purposes=['GENERAL','ADMINISTRATIVO','CLINICO','LEGAL','REPRESENTACION'] as const;
export function objectBody(body:unknown,keys:string[]){if(!body||typeof body!=='object'||Array.isArray(body)||Object.keys(body).length!==keys.length||!keys.every(k=>Object.hasOwn(body,k)))throw new BadRequestException();return body as Record<string,unknown>;}
export function idem(req:Request){const k=req.headers['idempotency-key'];if(typeof k!=='string'||!/^[A-Za-z0-9._~-]{16,128}$/.test(k))throw new BadRequestException();return k;}
function local(req:Request){if(!['localhost:5173','127.0.0.1:5173'].includes(req.headers.host??''))throw new ForbiddenException();}
function csrf(raw:string,id:string){return derived(receiptKey().toString('hex'),'external-csrf',raw,id);}
@Injectable()
export class ExternalService{
 constructor(private readonly db:DatabaseService){}
 async challenge(p:Purpose,req:Request,res:Response){local(req);const b=objectBody(req.body,p==='REGISTRO'?['email']:['email','number']);const email=normalizeEmail(b.email);if(!email||p==='SEGUIMIENTO'&&(typeof b.number!=='string'||!NUMBER.test(b.number)))throw new BadRequestException();const key=receiptKey(),lookup=mac(key,'email',email),id=randomUUID(),code=newOtp();
  await this.db.client.$transaction(async tx=>{
   // Serialize all requests for a destination, even non-existing tracking numbers.
   const scope=mac(key,'otp-throttle',email);await tx.$queryRaw`SELECT pg_advisory_xact_lock(hashtextextended(${scope.toString('hex')},0))::text`;
   const count=await tx.$queryRaw<{minute:bigint;day:bigint}[]>`SELECT count(*) FILTER (WHERE created_at>now()-interval '60 seconds') AS minute,count(*) AS day FROM otp_requests WHERE scope_hash=${scope} AND created_at>now()-interval '24 hours'`;
   if(count[0]&&(count[0].minute>0n||count[0].day>=10n))return;
   await tx.otpRequest.create({data:{scopeHash:scope}});
   const target=p==='SEGUIMIENTO'?(await tx.$queryRaw<{id:string}[]>`SELECT c.id FROM complaints c JOIN claimants cl ON cl.complaint_id=c.id WHERE c.number=${String(b.number)} AND cl.email_lookup=${lookup} AND cl.email_verified_at IS NOT NULL`)[0]?.id:null;
   if(p==='SEGUIMIENTO'&&!target)return;
   await tx.verificationChallenge.updateMany({where:{purpose:p,destinationLookup:lookup,complaintId:target??null,consumedAt:null,invalidatedAt:null},data:{invalidatedAt:new Date(),deliveryCipher:null}});
   await tx.verificationChallenge.create({data:{id,purpose:p,complaintId:target??null,destinationLookup:lookup,codeHmac:mac(key,'otp',id,code),expiresAt:new Date(Date.now()+600_000),deliveryCipher:seal(key,'otp-delivery',id,JSON.stringify({email,code}))}});
   await tx.outboxEvent.createMany({data:{eventType:'external.otp',dedupeKey:'otp:'+id,payload:{challengeId:id}}});
   await audit(tx,{action:'external.challenge',entityType:'session',correlationId:cid(res),outcome:'OK'});
  });return {challengeId:id,expiresInSeconds:600,message:'Si corresponde, recibirás un código.'};
 }
 async verify(p:Purpose,req:Request,res:Response){local(req);const b=objectBody(req.body,['challengeId','code']);if(typeof b.challengeId!=='string'||!UUID.test(b.challengeId)||typeof b.code!=='string'||!OTP.test(b.code))throw new BadRequestException();const id=b.challengeId,code=b.code,raw=token(),key=receiptKey();
  const result=await this.db.client.$transaction(async tx=>{
   await tx.$queryRaw`SELECT id FROM verification_challenges WHERE id=${id}::uuid FOR UPDATE`;
   const row=await tx.verificationChallenge.findUnique({where:{id}});
   if(!row||row.purpose!==p||!otpUsable(row,new Date())){await audit(tx,{action:'external.verify',entityType:'session',correlationId:cid(res),outcome:'DENIED',reason:'AUTH'});return null;}
   if(!safeEqual(row.codeHmac,mac(key,'otp',id,code))){const attempts=row.attempts+1;await tx.verificationChallenge.update({where:{id},data:{attempts,...(attempts>=row.maxAttempts?{invalidatedAt:new Date(),deliveryCipher:null}:{})}});await audit(tx,{action:'external.verify',entityType:'session',correlationId:cid(res),outcome:'DENIED',reason:'AUTH'});return null;}
   const number=p==='SEGUIMIENTO'&&row.complaintId?(await tx.$queryRaw<{number:string}[]>`SELECT c.number FROM complaints c JOIN claimants cl ON cl.complaint_id=c.id WHERE c.id=${row.complaintId}::uuid AND cl.email_lookup=${row.destinationLookup} AND cl.email_verified_at IS NOT NULL`)[0]?.number:undefined;
   if(p==='SEGUIMIENTO'&&!number)return null;
   await tx.verificationChallenge.update({where:{id},data:{consumedAt:new Date(),deliveryCipher:null}});
   const old=cookieValue(req.headers.cookie,cookie(p));if(old)await tx.session.updateMany({where:{kind:p,tokenHash:hash(old),revokedAt:null},data:{revokedAt:new Date()}});
   const expiresAt=new Date(Date.now()+1800_000),s=await tx.session.create({data:{kind:p,tokenHash:hash(raw),complaintId:row.complaintId,destinationLookup:row.destinationLookup,expiresAt,idleExpiresAt:expiresAt},select:{id:true}});
   await audit(tx,{action:'external.verify',entityType:'session',entityId:s.id,correlationId:cid(res),outcome:'OK'});return {kind:p,expiresAt:expiresAt.toISOString(),csrfToken:csrf(raw,s.id),...(number?{number}:{})};
  });if(!result)throw new UnauthorizedException();res.cookie(cookie(p),raw,{...opts,maxAge:1800_000});return result;
 }
 async withSession<T>(p:Purpose,req:Request,action:(tx:Prisma.TransactionClient,s:{id:string;complaintId:string|null;expiresAt:Date},raw:string)=>Promise<T>,command=false){local(req);const raw=cookieValue(req.headers.cookie,cookie(p));if(!raw)throw new UnauthorizedException();return this.db.client.$transaction(async tx=>{
  const rows=await tx.$queryRaw<{id:string;complaintId:string|null;expiresAt:Date}[]>`SELECT id,complaint_id AS "complaintId",expires_at AS "expiresAt" FROM sessions WHERE kind=${p}::session_kind AND token_hash=${hash(raw)} AND revoked_at IS NULL AND expires_at>now() AND idle_expires_at>now() FOR UPDATE`;const s=rows[0];if(!s)throw new UnauthorizedException();
  if(command&&(!['http://localhost:5173','http://127.0.0.1:5173'].includes(req.headers.origin??'')||typeof req.headers['x-csrf-token']!=='string'||!equal(req.headers['x-csrf-token'],csrf(raw,s.id))))throw new ForbiddenException();
  if(p==='SEGUIMIENTO'&&!(await tx.$queryRaw<{id:string}[]>`SELECT s.id FROM sessions s JOIN claimants c ON c.complaint_id=s.complaint_id AND c.email_lookup=s.destination_lookup WHERE s.id=${s.id}::uuid AND c.email_verified_at IS NOT NULL`)[0])throw new UnauthorizedException();return action(tx,s,raw);
 },{timeout:30_000});}
 async session(p:Purpose,req:Request){return this.withSession(p,req,async(tx,s,raw)=>{const number=p==='SEGUIMIENTO'&&s.complaintId?(await tx.complaint.findUnique({where:{id:s.complaintId},select:{number:true}}))?.number:undefined;return {kind:p,expiresAt:s.expiresAt.toISOString(),csrfToken:csrf(raw,s.id),...(number?{number}:{})};});}
 async logout(p:Purpose,req:Request,res:Response){await this.withSession(p,req,async(tx,s)=>{await tx.session.update({where:{id:s.id},data:{revokedAt:new Date()}});await audit(tx,{action:'external.logout',entityType:'session',entityId:s.id,correlationId:cid(res),outcome:'OK'});},true);res.clearCookie(cookie(p),opts);}
 async upload(req:Request,res:Response,file:Express.Multer.File|undefined){const key=idem(req);const b=objectBody(req.body,['kind']);const kind=purposes.find(x=>x===b.kind);if(!file||!kind||!validFilename(file.originalname))throw new BadRequestException();const media=actualMedia(file.buffer);if(!media||media!==file.mimetype)throw new UnsupportedMediaTypeException();const digest=sha(file.buffer),secret=receiptKey();let storage:ReceiptStorage;try{storage=new ReceiptStorage();}catch{throw new ServiceUnavailableException();}
  return this.withSession('REGISTRO',req,async(tx,s)=>{
   const session=await tx.session.findUnique({where:{id:s.id},select:{consumedAt:true}});if(session?.consumedAt)throw new ConflictException();
   const scopeHash=mac(secret,'idem-scope',s.id),keyHash=mac(secret,'idem-key',key),requestHash=mac(secret,'upload',kind,file.originalname,media,digest.toString('hex'));
   const prior=await tx.idempotencyKey.findFirst({where:{scopeHash,keyHash,operation:'createRegistrationUpload'}});
   if(prior){if(!safeEqual(prior.requestHash,requestHash)||prior.expiresAt<=new Date()||!prior.resultId)throw new ConflictException();const a=await tx.attachment.findFirst({where:{id:prior.resultId,uploadSessionId:s.id,complaintId:null}});if(!a)throw new ConflictException();return {id:a.id,scanStatus:'CUARENTENA',sizeBytes:Number(a.sizeBytes),createdAt:a.createdAt.toISOString()};}
   if(await tx.attachment.count({where:{uploadSessionId:s.id,complaintId:null}})>=5)throw new ConflictException();const id=randomUUID();
   // Private random key; if DB rollback occurs, lifecycle expiry cleans unreferenced quarantine data.
   try{await storage.put('nexo-quarantine','preflight/'+id,file.buffer);}catch{throw new ServiceUnavailableException();}
   const a=await tx.attachment.create({data:{id,uploadSessionId:s.id,storageKey:'preflight/'+id,originalNameCipher:seal(secret,'filename',id,file.originalname),mediaType:media,sizeBytes:BigInt(file.size),sha256:digest,kind,visibility:'RESTRINGIDA'},select:{id:true,sizeBytes:true,createdAt:true}});
   await tx.idempotencyKey.create({data:{scopeHash,keyHash,requestHash,operation:'createRegistrationUpload',expiresAt:new Date(Date.now()+86400_000),resultId:id,resultType:'attachment',responseCode:202}});
   await tx.outboxEvent.createMany({data:{eventType:'attachment.scan',dedupeKey:'scan:'+id,payload:{attachmentId:id}}});await audit(tx,{action:'attachment.upload',entityType:'attachment',entityId:id,correlationId:cid(res),outcome:'OK'});
   return {id:a.id,scanStatus:'CUARENTENA',sizeBytes:Number(a.sizeBytes),createdAt:a.createdAt.toISOString()};
  },true);
 }
 async uploadStatus(req:Request,id:string){if(!UUID.test(id))throw new BadRequestException();return this.withSession('REGISTRO',req,async(tx,s)=>{const a=await tx.attachment.findFirst({where:{id,uploadSessionId:s.id,complaintId:null},select:{id:true,scanStatus:true}});if(!a)throw new NotFoundException();return a;});}
}
@Controller('api/v1/public')
export class ExternalController{
 constructor(private readonly service:ExternalService){}
 @Post('registration-challenges') @HttpCode(202) reg(@Req() q:Request,@Res({passthrough:true}) r:Response){return this.service.challenge('REGISTRO',q,r);}
 @Post('tracking-challenges') @HttpCode(202) track(@Req() q:Request,@Res({passthrough:true}) r:Response){return this.service.challenge('SEGUIMIENTO',q,r);}
 @Post('registration-challenges/verify') @HttpCode(200) regVerify(@Req() q:Request,@Res({passthrough:true}) r:Response){return this.service.verify('REGISTRO',q,r);}
 @Post('tracking-challenges/verify') @HttpCode(200) trackVerify(@Req() q:Request,@Res({passthrough:true}) r:Response){return this.service.verify('SEGUIMIENTO',q,r);}
 @Get('registration-session') regSession(@Req() q:Request){return this.service.session('REGISTRO',q);}
 @Get('tracking-session') trackSession(@Req() q:Request){return this.service.session('SEGUIMIENTO',q);}
 @Post('registration-session/logout') @HttpCode(204) regLogout(@Req() q:Request,@Res({passthrough:true}) r:Response){return this.service.logout('REGISTRO',q,r);}
 @Post('tracking-session/logout') @HttpCode(204) trackLogout(@Req() q:Request,@Res({passthrough:true}) r:Response){return this.service.logout('SEGUIMIENTO',q,r);}
 @Post('uploads') @HttpCode(202) @UseInterceptors(FileInterceptor('file',{storage:memoryStorage(),limits:{fileSize:MAX_UPLOAD,files:1,fields:1,parts:3,fieldSize:64}})) upload(@Req() q:Request,@Res({passthrough:true}) r:Response,@UploadedFile() f:Express.Multer.File|undefined){return this.service.upload(q,r,f);}
 @Get('uploads/:attachmentId') status(@Req() q:Request,@Param('attachmentId') id:string){return this.service.uploadStatus(q,id);}
}
