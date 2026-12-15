import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {evaluateStorageCandidate} from './check-storage-candidate.mjs';
const baseline=JSON.parse(readFileSync(new URL('../docs/evidence/v0.8.6/runtime-candidate-review.json',import.meta.url),'utf8'));
const other=baseline.remaining_advisories.filter(a=>!['stream-json','fast-xml-parser'].includes(a.package));
function report(entries){
 const counts={info:0,low:0,moderate:0,high:0,critical:0};
 const advisories=Object.fromEntries(entries.map(a=>{counts[a.severity]++;return [a.id,{module_name:a.package,severity:a.severity}];}));
 return {advisories,muted:[],metadata:{totalDependencies:700,vulnerabilities:counts}};
}
test('all five storage findings removed and no new findings passes candidate audit',()=>assert.equal(evaluateStorageCandidate(report(other),1,baseline).passed,true));
test('existing storage findings block candidate even below high severity',()=>assert.equal(evaluateStorageCandidate(report(baseline.remaining_advisories),1,baseline).passed,false));
test('new advisories or malformed baseline block candidate',()=>{assert.equal(evaluateStorageCandidate(report([...other,{id:'synthetic-new',package:'synthetic',severity:'low'}]),1,baseline).passed,false);assert.throws(()=>evaluateStorageCandidate(report(other),1,{}));});
