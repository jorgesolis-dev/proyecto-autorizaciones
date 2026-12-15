import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const read = path => readFileSync(new URL('../'+path,import.meta.url),'utf8');
test('synthetic realm explicitly configures the algorithm used by the enrollment test',()=>{
 const realm=JSON.parse(read('infra/keycloak/nexo-realm.json'));
 assert.equal(realm.otpPolicyType,'totp');
 assert.equal(realm.otpPolicyAlgorithm,'HmacSHA1');
 assert.equal(realm.otpPolicyDigits,6);
 assert.equal(realm.otpPolicyPeriod,30);
 assert.equal(realm.otpPolicyLookAheadWindow,1);
});
test('affected patient existence grant is column scoped and ciphertext is denied',()=>{
 const sql=read('packages/database/ops/local-grants.sql');
 assert.match(sql,/GRANT SELECT \(complaint_id\) ON affected_patients TO nexo_api;/);
 assert.match(sql,/REVOKE SELECT \(id,full_name_cipher,document_cipher,created_at\) ON affected_patients FROM nexo_api;/);
 assert.doesNotMatch(sql,/GRANT SELECT(?:,INSERT)? ON [^;]*affected_patients[^;]* TO nexo_api;/);
});
test('real role test is wired into clean, upgrade and integration gates',()=>{
 for(const path of ['scripts/p0-db-gate.sh','.github/workflows/ci.yml']) assert.match(read(path),/intake-api-role\.sql/);
 const sql=read('packages/database/tests/intake-api-role.sql');
 assert.match(sql,/SET LOCAL ROLE nexo_api/);
 assert.match(sql,/Affected patient required/);
 assert.match(sql,/ROLLBACK;/);
});
