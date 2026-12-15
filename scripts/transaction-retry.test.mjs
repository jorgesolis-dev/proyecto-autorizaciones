import test from 'node:test';
import assert from 'node:assert/strict';
import {isTransactionRollback,retryTransaction} from '../packages/database/src/transaction-retry.ts';
const adapter=(cause,code='P2010')=>({code,meta:{driverAdapterError:{cause}}});
test('only definite rollback codes and structured adapter conflicts are accepted',()=>{
 for(const e of [{code:'P2034'},{code:'40001'},{code:'40P01'},{code:'P2010',meta:{code:'40001'}},adapter({kind:'TransactionWriteConflict'}),adapter({kind:'postgres',originalCode:'40P01'}),adapter({originalCode:'40001'},'P2039'),{name:'DriverAdapterError',cause:{kind:'TransactionWriteConflict'}}]) assert.ok(isTransactionRollback(e));
 for(const e of [null,undefined,new Error('40001'),{code:'P2002'},{code:'P2028'},adapter({originalCode:'42501'}),adapter({originalCode:'08006'}),{code:'P2002',meta:{driverAdapterError:{cause:{originalCode:'40001'}}}}]) assert.equal(isTransactionRollback(e),false);
});
test('retry restarts complete work and returns the successful result',async()=>{
 let attempts=0;const result=await retryTransaction(async()=>{if(++attempts===1)throw adapter({kind:'TransactionWriteConflict'});return 'committed';});assert.equal(result,'committed');assert.equal(attempts,2);
});
test('retry is bounded and preserves unknown errors',async()=>{
 const conflict=adapter({kind:'TransactionWriteConflict'});let attempts=0;await assert.rejects(retryTransaction(async()=>{attempts++;throw conflict;}),e=>e===conflict);assert.equal(attempts,3);
 const unknown=new Error('unknown');attempts=0;await assert.rejects(retryTransaction(async()=>{attempts++;throw unknown;}),e=>e===unknown);assert.equal(attempts,1);
});
test('external side effects can disable automatic replay',async()=>{
 const conflict=adapter({kind:'TransactionWriteConflict'});let started=false,attempts=0;await assert.rejects(retryTransaction(async()=>{attempts++;started=true;throw conflict;},()=>!started),e=>e===conflict);assert.equal(attempts,1);
});
