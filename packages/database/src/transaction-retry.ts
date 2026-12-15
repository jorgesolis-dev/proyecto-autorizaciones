// Retry only definite database rollback conditions, not unknown commit/connection failures.
function record(value:unknown):Record<string,unknown>{return value!==null&&typeof value==='object'?value as Record<string,unknown>:{};}
function sqlRollback(code:unknown):boolean{return code==='40001'||code==='40P01';}
function adapterRollback(value:unknown):boolean{
 const cause=record(value);
 return cause.kind==='TransactionWriteConflict'||sqlRollback(cause.originalCode)||sqlRollback(cause.code);
}
export function isTransactionRollback(error:unknown):boolean{
 const e=record(error),meta=record(e.meta);
 if(e.code==='P2034'||sqlRollback(e.code))return true;
 if(e.code==='P2010'||e.code==='P2039')return sqlRollback(meta.code)||adapterRollback(record(meta.driverAdapterError).cause);
 return e.name==='DriverAdapterError'&&adapterRollback(e.cause);
}
export async function retryTransaction<T>(run:()=>Promise<T>,canRetry:()=>boolean=()=>true):Promise<T>{
 for(let attempt=0;;attempt++){
  try{return await run();}
  catch(error){if(attempt>=2||!isTransactionRollback(error)||!canRetry())throw error;await new Promise(resolve=>setTimeout(resolve,20*(attempt+1)));}
 }
}
