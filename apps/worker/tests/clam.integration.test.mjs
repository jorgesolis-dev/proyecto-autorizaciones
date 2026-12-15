// Real ClamAV smoke. Opt in only in Docker with current signature DB; no live malware.
import test from 'node:test';import assert from 'node:assert/strict';import {scan} from '../../../packages/backend/dist/clam.js';
test('real clamd: safe fixture and standard EICAR anti-malware test string', {skip:process.env.CHECK_REAL_CLAMAV!=='1'},async()=>{assert.equal(await scan(Buffer.from('Synthetic harmless test')),'LIMPIO');const eicar=Buffer.from('X5O!P%@AP[4\\PZX54(P^)7CC)7}$EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*');assert.equal(await scan(eicar),'RECHAZADO');});
