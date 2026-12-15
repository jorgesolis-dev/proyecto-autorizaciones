import {createHash,createHmac,createCipheriv,createDecipheriv,randomBytes,randomInt,timingSafeEqual} from 'node:crypto';
export const MAX_UPLOAD=10*1024*1024;
export const UUID=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
export const NUMBER=/^[A-Z2-7]{16}$/;
export const OTP=/^\d{6}$/;
export function receiptKey(){const k=process.env.RECEIPT_KEY;if(!k||! /^[0-9a-f]{64}$/i.test(k))throw Error('RECEIPT_KEY must be 32 random bytes in hex');return Buffer.from(k,'hex');}
export function mac(key:Uint8Array,purpose:string,...values:string[]){return createHmac('sha256',key).update(JSON.stringify([purpose,...values])).digest();}
export function safeEqual(a:Uint8Array,b:Uint8Array){return a.byteLength===b.byteLength&&timingSafeEqual(a,b);}
export const sha=(b:Uint8Array)=>createHash('sha256').update(b).digest();
export const newOtp=()=>String(randomInt(1_000_000)).padStart(6,'0');
// Demo domain only. Do not send real mail from this version.
export function normalizeEmail(input:unknown){if(typeof input!=='string')return null;const v=input.trim().toLowerCase();return /^[a-z0-9][a-z0-9._+-]{0,63}@example\.invalid$/.test(v)?v:null;}
export function seal(key:Uint8Array,purpose:string,id:string,text:string){const iv=randomBytes(12),c=createCipheriv('aes-256-gcm',mac(key,'aes-key-v1'),iv);c.setAAD(Buffer.from(JSON.stringify([purpose,id])));const body=Buffer.concat([c.update(text,'utf8'),c.final()]);return Buffer.concat([iv,c.getAuthTag(),body]);}
export function unseal(key:Uint8Array,purpose:string,id:string,raw:Uint8Array){const b=Buffer.from(raw);if(b.length<28)throw Error('Invalid ciphertext');const d=createDecipheriv('aes-256-gcm',mac(key,'aes-key-v1'),b.subarray(0,12));d.setAAD(Buffer.from(JSON.stringify([purpose,id])));d.setAuthTag(b.subarray(12,28));return Buffer.concat([d.update(b.subarray(28)),d.final()]).toString('utf8');}
export function otpUsable(row:{expiresAt:Date;attempts:number;maxAttempts:number;consumedAt:Date|null;invalidatedAt:Date|null},now:Date){return row.expiresAt>now&&row.attempts<row.maxAttempts&&!row.consumedAt&&!row.invalidatedAt;}
export function actualMedia(b:Buffer){if(b.length<8||b.length>MAX_UPLOAD)return null;if(b.subarray(0,5).toString()==='%PDF-'&&b.subarray(Math.max(0,b.length-1024)).includes(Buffer.from('%%EOF')))return 'application/pdf';if(b.subarray(0,8).equals(Buffer.from([137,80,78,71,13,10,26,10]))&&b.subarray(-12,-8).equals(Buffer.from([0,0,0,0]))&&b.subarray(-8,-4).toString()==='IEND')return 'image/png';if(b[0]===255&&b[1]===216&&b[2]===255&&b.at(-2)===255&&b.at(-1)===217)return 'image/jpeg';return null;}
export function validFilename(name:string){return name.length>0&&name.length<=255&&!/[\x00-\x1f\x7f/\\]/.test(name)&&name!=='.'&&name!=='..';}
export function cursorSign(key:Uint8Array,scope:string,data:{time:string;id:string}){const payload=Buffer.from(JSON.stringify(data)).toString('base64url');return payload+'.'+mac(key,'cursor',scope,payload).toString('base64url');}
export function cursorRead(key:Uint8Array,scope:string,value:string){try{const [p,s,...rest]=value.split('.');if(!p||!s||rest.length||value.length>2048||!safeEqual(mac(key,'cursor',scope,p),Buffer.from(s,'base64url')))return null;const d=JSON.parse(Buffer.from(p,'base64url').toString()) as {time:string;id:string};return UUID.test(d.id)&&Number.isFinite(Date.parse(d.time))?d:null;}catch{return null;}}
