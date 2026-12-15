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

test('Keycloak client keeps basic claims and achieved ACR without bypassing MFA',()=>{
 const realm=JSON.parse(read('infra/keycloak/nexo-realm.json'));
 const client=realm.clients.find(c=>c.clientId==='nexo-bff');
 assert.deepEqual(client.defaultClientScopes,['basic','acr']);
 assert.equal(client.attributes['minimum.acr.value'],'2');
 assert.equal(client.attributes['pkce.code.challenge.method'],'S256');
 assert.equal(client.directAccessGrantsEnabled,false);
 const flow=realm.authenticationFlows.find(f=>f.alias==='nexo-loa2');
 assert.equal(flow.authenticationExecutions.find(e=>e.authenticator==='auth-otp-form').requirement,'REQUIRED');
 const api=read('apps/api/src/identity.ts');
 assert.match(api,/requiredClaims:\['exp','iat','sub','nonce','auth_time','acr'\]/);
 assert.match(api,/if\(!mfaClaims\(/);
 assert.match(api,/event:'identity.login_denied',stage,correlationId:cid/);
});
