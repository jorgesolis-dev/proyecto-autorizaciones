// S3 adapter validated in CI 49613563729; MinIO remains the private storage server.
import {S3Client,PutObjectCommand,GetObjectCommand,DeleteObjectCommand} from '@aws-sdk/client-s3';
import {createHash} from 'node:crypto';
import {Readable} from 'node:stream';
import {MAX_UPLOAD} from './receipt-core.js';
type Bucket='nexo-quarantine'|'nexo-clean';
export class ReceiptStorage {
 private client:S3Client;
 constructor(){
  const accessKeyId=process.env.MINIO_ACCESS_KEY,secretAccessKey=process.env.MINIO_SECRET_KEY;
  if(!accessKeyId||!secretAccessKey)throw Error('Missing storage configuration');
  this.client=new S3Client({endpoint:'http://minio:9000',region:'us-east-1',forcePathStyle:true,credentials:{accessKeyId,secretAccessKey},followRegionRedirects:false,maxAttempts:1});
 }
 async put(bucket:Bucket,key:string,data:Buffer){
  if(data.length>MAX_UPLOAD)throw Error('Storage limit');
  await this.client.send(new PutObjectCommand({Bucket:bucket,Key:key,Body:data,ContentLength:data.length,ContentType:'application/octet-stream',ChecksumSHA256:createHash('sha256').update(data).digest('base64')}));
 }
 async get(bucket:Bucket,key:string){
  const result=await this.client.send(new GetObjectCommand({Bucket:bucket,Key:key}));
  const stream=result.Body;
  if(!(stream instanceof Readable))throw Error('Storage stream missing');
  const chunks:Buffer[]=[];let size=0;
  try{
   const length=result.ContentLength;
   if(length===undefined||!Number.isSafeInteger(length)||length<0||length>MAX_UPLOAD)throw Error('Storage limit');
   for await(const chunk of stream){const data=Buffer.from(chunk);size+=data.length;if(size>MAX_UPLOAD||size>length)throw Error('Storage limit');chunks.push(data);}
   if(size!==length)throw Error('Storage size mismatch');
   return Buffer.concat(chunks);
  }finally{stream.destroy();}
 }
 async remove(bucket:Bucket,key:string){await this.client.send(new DeleteObjectCommand({Bucket:bucket,Key:key}));}
}
