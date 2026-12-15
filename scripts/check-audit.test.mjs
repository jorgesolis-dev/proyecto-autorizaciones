import test from 'node:test';
import assert from 'node:assert/strict';
import {evaluateAudit} from './check-audit.mjs';
function report(severities = []) {
  const counts = {info:0,low:0,moderate:0,high:0,critical:0};
  const advisories = Object.fromEntries(severities.map((severity, i) => {counts[severity]++; return [String(i), {severity,module_name:'synthetic-package'}];}));
  return {advisories,muted:[],metadata:{totalDependencies:10,vulnerabilities:counts}};
}
test('complete reports without high or critical findings pass',()=>{assert.equal(evaluateAudit(report(),0).passed,true);assert.deepEqual(evaluateAudit(report(['low','moderate']),1),{counts:{info:0,low:1,moderate:1,high:0,critical:0},total:2,passed:true});});
test('high and critical findings block even if the audit exit code is zero',()=>{for(const severity of ['high','critical']) for(const code of [0,1]) assert.equal(evaluateAudit(report([severity]),code).passed,false);});
test('command errors and empty failed reports block',()=>{for(const status of [2,127,undefined])assert.throws(()=>evaluateAudit(report(),status));assert.throws(()=>evaluateAudit(report(),1));});
test('malformed, missing, inconsistent and muted reports block',()=>{const a=report(['low']);const b=report();b.metadata.vulnerabilities.high=1;const c=report();c.metadata.totalDependencies=0;const d=report();d.muted=['synthetic'];for(const bad of [null,{}, {error:'network'}, {advisories:{}}, {...a,advisories:{}}, b,c,d,{...a,metadata:{...a.metadata,vulnerabilities:{...a.metadata.vulnerabilities,low:'1'}}}])assert.throws(()=>evaluateAudit(bad,1));});
