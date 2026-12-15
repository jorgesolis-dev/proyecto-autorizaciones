from pathlib import Path
import csv, json, re, hashlib, yaml, zipfile
root=Path(__file__).resolve().parents[1]
api=yaml.safe_load((root/'docs/api/openapi.yaml').read_text())
ops=[(m,p,v['operationId'],v['x-permission']) for p,entry in api['paths'].items() for m,v in entry.items() if m in {'get','post','put','patch','delete'}]
assert len(ops)==len({o[2] for o in ops})==100
permissions=json.loads((root/'docs/api/operation-permissions.json').read_text())
assert {(m.upper(),'/api/v1'+p,i,c) for m,p,i,c in ops}=={(o['method'],o['path'],o['operationId'],o['permission']) for o in permissions}
def refs(x):
 if isinstance(x,dict):
  if '$ref' in x:
   ref=x['$ref'];assert ref.startswith('#/'),ref
   node=api
   for part in ref[2:].split('/'):node=node[part.replace('~1','/').replace('~0','~')]
   yield ref
  for v in x.values():yield from refs(v)
 elif isinstance(x,list):
  for v in x:yield from refs(v)
count=len(list(refs(api)))
base=root/'packages/database/prisma/migrations/202612140001_initial/migration.sql'
assert hashlib.sha256(base.read_bytes()).hexdigest()==(root/'docs/data/baseline.sha256').read_text().strip()
schema=(root/'packages/database/prisma/schema.prisma').read_text()
assert len(re.findall(r'^model ',schema,re.M))==48
assert len(re.findall(r'^enum ',schema,re.M))==22
assert len(re.findall(r'^CREATE TABLE ',base.read_text(),re.M))==44
for col in ['consumed_complaint_id','consumed_at','result_type','result_id','result_version']:
 assert col in schema and col in (root/'packages/database/prisma/migrations/202612140002_foundations/migration.sql').read_text()
rows=list(csv.DictReader((root/'docs/backlog/backlog.csv').open(encoding='utf-8-sig')))
assert {x['id'] for x in rows if x['sprint']=='S01' and x['type']!='Sub-task'}=={f'F0{i}' for i in range(1,8)}
pkgs={json.loads(p.read_text())['name']:p for p in list((root/'apps').glob('*/package.json'))+list((root/'packages').glob('*/package.json'))}
assert len(pkgs)==10
for p in pkgs.values():
 obj=json.loads(p.read_text());assert 'build' in obj['scripts']
 for name,version in obj['dependencies'].items():
  if version=='workspace:*':assert name in pkgs
assert {x['id'] for x in rows if x['sprint']=='S02' and x['type']!='Sub-task'}=={f'A0{i}' for i in range(1,5)}
assert 'CREATE TABLE oidc_transactions' in (root/'packages/database/prisma/migrations/202612140003_identity_jobs/migration.sql').read_text()
for rel, digest in {'packages/database/prisma/migrations/202612140002_foundations/migration.sql': '1a88b5f7b6478fcbf5078f7f17276f6d374a11680d04d64790df566d63453163', 'docs/api/openapi.yaml': '289282dfa89762d722b070be933d819e5c676ef378c5cffcd5234a1f422eb9e4', 'docs/api/operation-permissions.json': '36a4cbd4b71297d05e156e24cbc088c396b0d21dd130e09acf5beb1d85361951'}.items():
 assert hashlib.sha256((root/rel).read_bytes()).hexdigest()==digest,rel
print(f'PASS: {len(ops)} operaciones, {count} refs, 44 tablas baseline, 48 modelos, 22 enums, baseline SHA-256, F01–F07, {len(pkgs)} workspaces')
assert {x['id'] for x in rows if x['sprint']=='S03' and x['type']!='Sub-task'}=={'P01','P02','A05','P03'}
assert 'CREATE TABLE otp_requests' in (root/'packages/database/prisma/migrations/202612140004_receipt/migration.sql').read_text()

assert {x['id'] for x in rows if x['sprint']=='S04' and x['type']!='Sub-task'}=={'P04','P05','G01'}
assert 'CREATE TABLE complaint_status_history' in (root/'packages/database/prisma/migrations/202612150005_intake/migration.sql').read_text()

assert hashlib.sha256((root/'packages/database/prisma/migrations/202612140001_initial/migration.sql').read_bytes()).hexdigest()=='383795b2c77da49de1359200d01836ff57c5080944da2c734fb3133d8050aa00'

assert hashlib.sha256((root/'packages/database/prisma/migrations/202612140002_foundations/migration.sql').read_bytes()).hexdigest()=='1a88b5f7b6478fcbf5078f7f17276f6d374a11680d04d64790df566d63453163'

assert hashlib.sha256((root/'packages/database/prisma/migrations/202612140003_identity_jobs/migration.sql').read_bytes()).hexdigest()=='d2828b86ad527964eb27779a61bc7ab67bf077f68299a166f9c3c21ba5771172'

assert hashlib.sha256((root/'packages/database/prisma/migrations/202612140004_receipt/migration.sql').read_bytes()).hexdigest()=='9286bb7127b273c97141201af1e4c013185ce060d58f9b4d67e40999892e5c84'

assert {x['id'] for x in rows if x['sprint']=='S05' and x['type']!='Sub-task'}=={f'G0{i}' for i in range(2,7)}
assert hashlib.sha256((root/'packages/database/prisma/migrations/202612150005_intake/migration.sql').read_bytes()).hexdigest()=='8edc36245794466d6a1d30115a15d93f9931702eedd349111a1125b8da9410d5'
assert 'CREATE TABLE representation_decisions' in (root/'packages/database/prisma/migrations/202612150006_operations/migration.sql').read_text()

assert {x['id'] for x in rows if x['sprint']=='S06' and x['type']!='Sub-task'}=={'R01','R02','R03'}
assert all(x['status']=='In Progress' for x in rows if x['sprint']=='S06')
assert api['components']['schemas']['PublicNoticeRequest']['properties']['substantive']['const'] is False
assert 'notices' in api['components']['schemas']['PublicComplaint']['properties']
assert 'notices' not in api['components']['schemas']['PublicComplaint']['required']
assert hashlib.sha256((root/'packages/database/prisma/migrations/202612150006_operations/migration.sql').read_bytes()).hexdigest()=='fc7ec27fe8c5dc949bb5aff8374b90de42a37266f8a55616bea69f69ee3ed0ff'
assert 'CREATE FUNCTION nexo_complete_first_response' in (root/'packages/database/prisma/migrations/202612150007_communications/migration.sql').read_text()

assert {x["id"] for x in rows if x["sprint"]=="S07" and x["type"]!="Sub-task"}=={"R04","R05"}
assert all(x["status"]=="In Progress" for x in rows if x["sprint"]=="S07")
assert "CREATE FUNCTION nexo_s7_finish_sla" in (root/"packages/database/prisma/migrations/202612150008_closure/migration.sql").read_text()

assert "admissionRejection" in api["components"]["schemas"]["ComplaintDetail"]["properties"]
