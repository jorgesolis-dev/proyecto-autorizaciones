import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {evaluateAudit} from './check-audit.mjs';

// Candidate promotion requires more than passing the generic severity gate.
// Reject any residual storage advisory and any new advisory ID relative to the authentic v0.8.6 baseline.
export function evaluateStorageCandidate(report,status,baseline){
 const summary=evaluateAudit(report,status);
 const storage=new Set(['stream-json','fast-xml-parser']);
 if(!Array.isArray(baseline?.remaining_advisories))throw Error('Invalid baseline');
 const known=new Set(baseline.remaining_advisories.map(item=>String(item.id)));
 const targets=baseline.remaining_advisories.filter(item=>storage.has(item.package));
 if(targets.length!==5||known.size!==34)throw Error('Unexpected reviewed baseline');
 const remaining=Object.entries(report.advisories).filter(([,item])=>storage.has(item.module_name)).map(([id])=>id);
 const introduced=Object.keys(report.advisories).filter(id=>!known.has(id));
 return {...summary,remainingStorageAdvisories:remaining,introducedAdvisories:introduced,passed:summary.passed&&!remaining.length&&!introduced.length};
}
if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href){
 try{
  const [, ,file,status,baseline]=process.argv;
  if(!file||!baseline||! /^[01]$/.test(status??''))throw Error('Expected audit report, exit status and reviewed baseline');
  const result=evaluateStorageCandidate(JSON.parse(readFileSync(file,'utf8')),Number(status),JSON.parse(readFileSync(baseline,'utf8')));
  console.log(JSON.stringify(result));if(!result.passed)process.exitCode=1;
 }catch(e){console.error('Storage candidate gate invalid:',e.message);process.exitCode=1;}
}
