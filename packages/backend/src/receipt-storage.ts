import {Client} from 'minio';
import {MAX_UPLOAD} from './receipt-core.js';
export class ReceiptStorage {
 private client:Client;
 constructor(){const accessKey=process.env.MINIO_ACCESS_KEY,secretKey=process.env.MINIO_SECRET_KEY;if(!accessKey||!secretKey)throw Error('Missing storage configuration');this.client=new Client({endPoint:'minio',port:9000,useSSL:false,accessKey,secretKey,region:'us-east-1'});}
 async put(bucket:'nexo-quarantine'|'nexo-clean',key:string,data:Buffer){await this.client.putObject(bucket,key,data,data.length,{'Content-Type':'application/octet-stream'});}
 async get(bucket:'nexo-quarantine'|'nexo-clean',key:string){const stream=await this.client.getObject(bucket,key);const chunks:Buffer[]=[];let size=0;try{for await(const c of stream){const b=Buffer.from(c);size+=b.length;if(size>MAX_UPLOAD)throw Error('Storage limit');chunks.push(b);}return Buffer.concat(chunks);}finally{stream.destroy();}}
 async remove(bucket:'nexo-quarantine'|'nexo-clean',key:string){await this.client.removeObject(bucket,key);}
}
