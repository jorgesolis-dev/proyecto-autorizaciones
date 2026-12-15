import test from 'node:test';
import assert from 'node:assert/strict';
import {mkdtempSync,mkdirSync,writeFileSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join,dirname} from 'node:path';
import {createHash} from 'node:crypto';
import {spawnSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
const verifier=fileURLToPath(new URL('../infra/minio/verify-restored-links.sh',import.meta.url));
const coordinator=fileURLToPath(new URL('./p0-coordinated-restore.sh',import.meta.url));
const key='case/00000000-0000-4000-8000-000000000001/00000000-0000-4000-8000-000000000002';
const bytes=Buffer.from('synthetic restore fixture');
const hash=createHash('sha256').update(bytes).digest('hex');
const row=`${key}|${bytes.length}|${hash}\n`;
function fixture(fn){const root=mkdtempSync(join(tmpdir(),'nexo-restore-test-'));try{const path=join(root,'restored',key),manifest=join(root,'manifest');mkdirSync(dirname(path),{recursive:true});writeFileSync(path,bytes);const check=(data=row,ephemeral='yes')=>{writeFileSync(manifest,data);return spawnSync('sh',[verifier,join(root,'restored'),manifest],{encoding:'utf8',env:{...process.env,NEXO_P0_EPHEMERAL:ephemeral}});};fn(check,path);}finally{rmSync(root,{recursive:true,force:true});}}
test('restored linked bytes match the restored DB manifest',()=>fixture(check=>{const r=check();assert.equal(r.status,0,r.stderr);assert.match(r.stdout,/1 linked clean attachments/);}));
test('missing object and same-length corruption fail closed',()=>fixture((check,path)=>{writeFileSync(path,Buffer.alloc(bytes.length));assert.notEqual(check().status,0);rmSync(path);assert.notEqual(check().status,0);}));
test('invalid path, hash, size, empty or truncated manifest fail closed',()=>fixture(check=>{for(const data of ['',row.replace(key,'../outside'),row.replace(hash,''),row.replace(`|${bytes.length}|`,'|0|'),row.trimEnd(),row+'broken\n'])assert.notEqual(check(data).status,0);}));
test('verifier and coordinator reject non-ephemeral execution',()=>fixture(check=>{assert.notEqual(check(row,'no').status,0);const r=spawnSync('bash',[coordinator],{encoding:'utf8',env:{...process.env,CI:'false',NEXO_P0_EPHEMERAL:'yes'}});assert.equal(r.status,1);assert.match(r.stdout,/Requires isolated CI stack/);}));
