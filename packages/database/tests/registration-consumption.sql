BEGIN;
DO $$
DECLARE sid uuid; srv uuid; cat uuid; cid uuid; ses uuid;
BEGIN
 INSERT INTO sites(code,name) VALUES('TEST_CONSUMPTION','Synthetic') RETURNING id INTO sid;
 INSERT INTO services(site_id,code,name) VALUES(sid,'TEST','Synthetic') RETURNING id INTO srv;
 SELECT id INTO cat FROM categories WHERE code='TURNOS';
 INSERT INTO complaints(number,site_id) VALUES('BCDEFGHJ234567AB',sid) RETURNING id INTO cid;
 INSERT INTO claimants(complaint_id,full_name,document_cipher,email_cipher,email_lookup,phone_cipher,relationship,privacy_notice_version,privacy_ack_at) VALUES(cid,'Synthetic',decode('00','hex'),decode('00','hex'),decode('00','hex'),decode('00','hex'),'PACIENTE','TEST',now());
 INSERT INTO complaint_events(complaint_id,site_id,service_id,suggested_category_id,event_date,description,current_risk) VALUES(cid,sid,srv,cat,current_date,'Synthetic registration test data',false);
 INSERT INTO classifications(complaint_id,category_id,priority,sensitivity,revision,reason) VALUES(cid,cat,'BAJA','NORMAL',1,'Synthetic test');
 INSERT INTO sessions(kind,token_hash,destination_lookup,expires_at,idle_expires_at) VALUES('REGISTRO',decode('0123','hex'),decode('1234','hex'),now()+interval '1 hour',now()+interval '30 minutes') RETURNING id INTO ses;
 UPDATE sessions SET consumed_complaint_id=cid,consumed_at=now() WHERE id=ses;
 BEGIN
  UPDATE sessions SET consumed_complaint_id=NULL,consumed_at=NULL WHERE id=ses;
  RAISE EXCEPTION 'FAIL: consumed registration was reset';
 EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
