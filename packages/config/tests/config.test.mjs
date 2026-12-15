import test from 'node:test';
import assert from 'node:assert/strict';
import {readPort,requireDatabaseUrl,assertDevelopmentOnly} from '../dist/index.js';
test('port defaults and valid bounds',()=>{assert.equal(readPort(undefined,3000),3000);assert.equal(readPort('65535',3000),65535);assert.equal(readPort('1',3000),1);});
test('invalid ports fail closed',()=>{for(const v of ['','NaN','0','65536','1.1','-3'])assert.throws(()=>readPort(v,3000));});
test('database URL protocol',()=>{assert.equal(requireDatabaseUrl('postgresql://localhost/db'),'postgresql://localhost/db');assert.throws(()=>requireDatabaseUrl(undefined));assert.throws(()=>requireDatabaseUrl('http://localhost/db'));});
test('only local and test are allowed',()=>{assert.doesNotThrow(()=>assertDevelopmentOnly('local'));assert.doesNotThrow(()=>assertDevelopmentOnly('test'));for(const v of [undefined,'production','staging','prod'])assert.throws(()=>assertDevelopmentOnly(v));});
