import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {evaluateToolingCandidate} from './check-tooling-candidate.mjs';
const baseline=JSON.parse(readFileSync(new URL('../docs/evidence/v0.8.10/ci-review.json',import.meta.url),'utf8'));
const targets=new Set(['hono','valibot','mysql2']);
function audit(items){const vulnerabilities={info:0,low:0,moderate:0,high:0,critical:0};for(const item of items)vulnerabilities[item.severity]++;return {advisories:Object.fromEntries(items.map(x=>[x.id,{module_name:x.package,severity:x.severity}])),muted:[],metadata:{vulnerabilities,totalDependencies:600}};}
const retained=baseline.advisories.filter(x=>!targets.has(x.package));
test('all targeted CLI advisories removed and no new IDs',()=>{const result=evaluateToolingCandidate(audit(retained),1,baseline);assert.equal(result.passed,true);assert.equal(result.total,10);});
test('residual target or new finding blocks even below high severity',()=>{assert.equal(evaluateToolingCandidate(audit(baseline.advisories),1,baseline).passed,false);assert.equal(evaluateToolingCandidate(audit([...retained,{id:'new',package:'other',severity:'low'}]),1,baseline).passed,false);});
test('high severity and incomplete baseline block',()=>{const items=retained.map((x,i)=>i===0?{...x,severity:'high'}:x);assert.equal(evaluateToolingCandidate(audit(items),1,baseline).passed,false);assert.throws(()=>evaluateToolingCandidate(audit(retained),1,{advisories:[]}));});
