import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {evaluateAudit} from './check-audit.mjs';
// Isolated same-major Prisma CLI remediation, no automatic promotion.
export function evaluateToolingCandidate(report,status,baseline){
 const summary=evaluateAudit(report,status);
 const targets=new Set(['hono','valibot','mysql2']);
 if(!Array.isArray(baseline?.advisories)||baseline.advisories.length!==29)throw Error('Invalid reviewed baseline');
 const known=new Map(baseline.advisories.map(x=>[String(x.id),x.package]));
 if(known.size!==29||baseline.advisories.filter(x=>targets.has(x.package)).length!==19)throw Error('Unexpected baseline coverage');
 const introduced=Object.entries(report.advisories).filter(([id,x])=>known.get(id)!==x.module_name).map(([id])=>id);
 const remaining=Object.entries(report.advisories).filter(([,x])=>targets.has(x.module_name)).map(([id])=>id);
 return {...summary,introducedAdvisories:introduced,remainingTargetAdvisories:remaining,passed:summary.passed&&!introduced.length&&!remaining.length};
}
if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href){
 try{const [,,file,status,baseline]=process.argv;if(!file||!baseline||! /^[01]$/.test(status??''))throw Error('Expected report, exit status and baseline');const result=evaluateToolingCandidate(JSON.parse(readFileSync(file,'utf8')),Number(status),JSON.parse(readFileSync(baseline,'utf8')));console.log(JSON.stringify(result));if(!result.passed)process.exitCode=1;}
 catch(e){console.error('Tooling candidate gate invalid:',e.message);process.exitCode=1;}
}
