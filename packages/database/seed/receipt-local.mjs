import {createDatabase} from '../dist/index.js';
import {createHmac,createCipheriv,randomBytes} from 'node:crypto';
const k=process.env.RECEIPT_KEY;if(!k||! /^[a-f0-9]{64}$/i.test(k))throw Error('Missing local receipt key');const key=Buffer.from(k,'hex');
const db=createDatabase(process.env.MIGRATION_DATABASE_URL);
try{for(const [number,email] of [['DEMOAAAA234567AB','persona@example.invalid'],['DEMOBBBB234567AB','sensible@example.invalid'],['DEMOCCCC234567AB','otra@example.invalid']]){
 const c=await db.complaint.findUnique({where:{number},select:{id:true}});if(!c)throw Error('Missing fixture');const cl=await db.claimant.findUnique({where:{complaintId:c.id},select:{id:true}});if(!cl)throw Error('Missing claimant');
 const seal=(purpose,text)=>{const iv=randomBytes(12),cipher=createCipheriv('aes-256-gcm',createHmac('sha256',key).update(JSON.stringify(['aes-key-v1'])).digest(),iv);cipher.setAAD(Buffer.from(JSON.stringify([purpose,cl.id])));const ct=Buffer.concat([cipher.update(text),cipher.final()]);return Buffer.concat([iv,cipher.getAuthTag(),ct]);};
 await db.claimant.update({where:{id:cl.id},data:{emailLookup:createHmac('sha256',key).update(JSON.stringify(['email',email])).digest(),emailCipher:seal('email',email),documentCipher:seal('document','TEST-ONLY'),phoneCipher:seal('phone','TEST-ONLY')}});
}}finally{await db.$disconnect();}
