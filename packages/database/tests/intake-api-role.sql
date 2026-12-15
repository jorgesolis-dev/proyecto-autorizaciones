-- Run against an isolated, seeded database as administrator; all changes roll back.
BEGIN;
SET LOCAL ROLE nexo_api;
DO $$
DECLARE sid uuid; srv uuid; cat uuid; cid uuid; rel relationship; num text;
BEGIN
 IF has_table_privilege(current_user,'affected_patients','SELECT')
    OR NOT has_column_privilege(current_user,'affected_patients','complaint_id','SELECT')
    OR has_column_privilege(current_user,'affected_patients','full_name_cipher','SELECT')
    OR has_column_privilege(current_user,'affected_patients','document_cipher','SELECT') THEN
  RAISE EXCEPTION 'Unexpected affected patient permissions';
 END IF;
 SELECT id INTO STRICT sid FROM sites WHERE code='DEMO';
 SELECT id INTO STRICT srv FROM services WHERE site_id=sid AND code='ADMISION';
 SELECT id INTO cat FROM categories WHERE active ORDER BY id LIMIT 1;
 IF cat IS NULL THEN RAISE EXCEPTION 'Missing synthetic category'; END IF;
 FOREACH rel IN ARRAY ARRAY['PACIENTE','FAMILIAR']::relationship[] LOOP
  SET CONSTRAINTS complaint_children DEFERRED;
  num := CASE WHEN rel='PACIENTE' THEN 'TESTAAAA234567AB' ELSE 'TESTBBBB234567AB' END;
  INSERT INTO complaints(number,site_id) VALUES(num,sid) RETURNING id INTO cid;
  INSERT INTO claimants(complaint_id,full_name,document_cipher,email_cipher,email_lookup,phone_cipher,relationship,privacy_notice_version,privacy_ack_at)
   VALUES(cid,'Persona sintetica',decode('00','hex'),decode('00','hex'),decode('00','hex'),decode('00','hex'),rel,'TEST',now());
  INSERT INTO complaint_events(complaint_id,site_id,service_id,suggested_category_id,event_date,description,current_risk)
   VALUES(cid,sid,srv,cat,current_date,'Evento sintetico de prueba',false);
  INSERT INTO classifications(complaint_id,category_id,priority,sensitivity,revision,reason)
   VALUES(cid,cat,'BAJA','NORMAL',1,'Alta sintetica');
  IF rel='FAMILIAR' THEN
   BEGIN
    SET CONSTRAINTS complaint_children IMMEDIATE;
    RAISE EXCEPTION 'FAIL: third party without patient accepted';
   EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'Affected patient required' THEN RAISE; END IF;
   END;
   INSERT INTO affected_patients(complaint_id,full_name_cipher) VALUES(cid,decode('00','hex'));
  END IF;
  SET CONSTRAINTS complaint_children IMMEDIATE;
 END LOOP;
 BEGIN
  PERFORM full_name_cipher FROM affected_patients WHERE complaint_id=cid;
  RAISE EXCEPTION 'FAIL: encrypted patient name readable';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN
  PERFORM document_cipher FROM affected_patients WHERE complaint_id=cid;
  RAISE EXCEPTION 'FAIL: encrypted patient document readable';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
ROLLBACK;
