BEGIN;
DO $$
DECLARE sid uuid; svc uuid; cat uuid; cid uuid; other_site uuid; other_svc uuid;
BEGIN
 SELECT id INTO sid FROM sites WHERE code='DEMO'; SELECT id INTO svc FROM services WHERE site_id=sid ORDER BY code LIMIT 1; SELECT id INTO cat FROM categories WHERE active ORDER BY code LIMIT 1;
 IF NOT EXISTS(SELECT 1 FROM complaints WHERE number='DEMOAAAA234567AB') THEN
  INSERT INTO complaints(number,site_id) VALUES('DEMOAAAA234567AB',sid) RETURNING id INTO cid;
  INSERT INTO claimants(complaint_id,full_name,document_cipher,email_cipher,email_lookup,phone_cipher,relationship,email_verified_at,privacy_notice_version,privacy_ack_at) VALUES(cid,'Persona ficticia de prueba',decode('00','hex'),decode('00','hex'),decode('00','hex'),decode('00','hex'),'PACIENTE',now(),'DEMO-NO-REAL-DATA',now());
  INSERT INTO complaint_events(complaint_id,site_id,service_id,suggested_category_id,event_date,description,current_risk) VALUES(cid,sid,svc,cat,current_date,'Demora administrativa ficticia.',false);
  INSERT INTO classifications(complaint_id,category_id,priority,sensitivity,revision,reason) VALUES(cid,cat,'MEDIA','NORMAL',1,'Fixture sintético');
 END IF;
 IF NOT EXISTS(SELECT 1 FROM complaints WHERE number='DEMOBBBB234567AB') THEN
  INSERT INTO complaints(number,site_id) VALUES('DEMOBBBB234567AB',sid) RETURNING id INTO cid;
  INSERT INTO claimants(complaint_id,full_name,document_cipher,email_cipher,email_lookup,phone_cipher,relationship,email_verified_at,privacy_notice_version,privacy_ack_at) VALUES(cid,'Persona sensible ficticia',decode('00','hex'),decode('00','hex'),decode('01','hex'),decode('00','hex'),'PACIENTE',now(),'DEMO-NO-REAL-DATA',now());
  INSERT INTO complaint_events(complaint_id,site_id,service_id,suggested_category_id,event_date,description,current_risk) VALUES(cid,sid,svc,cat,current_date,'Caso sensible ficticio.',false);
  INSERT INTO classifications(complaint_id,category_id,priority,sensitivity,revision,reason) VALUES(cid,cat,'ALTA','SENSIBLE',1,'Fixture sintético');
 END IF;
 INSERT INTO sites(code,name,active) VALUES('DEMO-OTRA','Sede fuera de ámbito (fixture)',true) ON CONFLICT(code) DO NOTHING;
 SELECT id INTO other_site FROM sites WHERE code='DEMO-OTRA';
 INSERT INTO services(site_id,code,name) VALUES(other_site,'TEST','Servicio ficticio') ON CONFLICT(site_id,code) DO NOTHING;
 SELECT id INTO other_svc FROM services WHERE site_id=other_site AND code='TEST';
 IF NOT EXISTS(SELECT 1 FROM complaints WHERE number='DEMOCCCC234567AB') THEN
  INSERT INTO complaints(number,site_id) VALUES('DEMOCCCC234567AB',other_site) RETURNING id INTO cid;
  INSERT INTO claimants(complaint_id,full_name,document_cipher,email_cipher,email_lookup,phone_cipher,relationship,email_verified_at,privacy_notice_version,privacy_ack_at) VALUES(cid,'Persona fuera de ámbito',decode('00','hex'),decode('00','hex'),decode('02','hex'),decode('00','hex'),'PACIENTE',now(),'DEMO-NO-REAL-DATA',now());
  INSERT INTO complaint_events(complaint_id,site_id,service_id,suggested_category_id,event_date,description,current_risk) VALUES(cid,other_site,other_svc,cat,current_date,'Caso de otra sede ficticio.',false);
  INSERT INTO classifications(complaint_id,category_id,priority,sensitivity,revision,reason) VALUES(cid,cat,'BAJA','NORMAL',1,'Fixture sintético');
 END IF;
 INSERT INTO sla_objectives(complaint_id,policy_id,kind,revision,started_at,due_at)
 SELECT c.id,p.id,p.kind,1,c.received_at,c.received_at+CASE WHEN c.number='DEMOAAAA234567AB' THEN interval '2 days' ELSE interval '1 day' END
 FROM complaints c JOIN classifications cl ON cl.complaint_id=c.id AND cl.ended_at IS NULL JOIN sla_policies p ON p.priority=cl.priority AND p.retired_at IS NULL AND p.effective_at<=now()
 WHERE c.number IN ('DEMOAAAA234567AB','DEMOBBBB234567AB','DEMOCCCC234567AB') AND p.kind IN ('PRIMERA_RESPUESTA','RESOLUCION')
 ON CONFLICT(complaint_id,kind,cycle,revision) DO NOTHING;
END $$;
COMMIT;
