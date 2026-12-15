-- Ejecutar con psql -v ON_ERROR_STOP=1 sobre BD efímera ya migrada.
-- Todos los datos sintéticos se revierten.
BEGIN;
DO $$
DECLARE sid uuid; srv uuid; cat uuid; cid uuid; classid uuid;
BEGIN
  INSERT INTO sites(code,name) VALUES ('TEST_SMOKE','Sede sintética') RETURNING id INTO sid;
  INSERT INTO services(site_id,code,name) VALUES(sid,'TEST','Servicio') RETURNING id INTO srv;
  INSERT INTO categories(code,name,base_priority) VALUES('TEST_SMOKE','Categoría sintética','BAJA') RETURNING id INTO cat;
  INSERT INTO complaints(number,site_id) VALUES('ABCDEFGHIJKLMNOP',sid) RETURNING id INTO cid;
  INSERT INTO claimants(complaint_id,full_name,document_cipher,email_cipher,email_lookup,phone_cipher,relationship,privacy_notice_version,privacy_ack_at)
  VALUES(cid,'Persona sintética',decode('00','hex'),decode('00','hex'),decode('00','hex'),decode('00','hex'),'PACIENTE','TEST',now());
  INSERT INTO complaint_events(complaint_id,site_id,service_id,suggested_category_id,event_date,description,current_risk)
  VALUES(cid,sid,srv,cat,current_date,'Descripción de prueba sin datos reales',false);
  INSERT INTO classifications(complaint_id,category_id,priority,sensitivity,revision,reason) VALUES(cid,cat,'BAJA','NORMAL',1,'Alta sintética') RETURNING id INTO classid;
  BEGIN
    INSERT INTO classifications(complaint_id,category_id,priority,sensitivity,revision,reason) VALUES(cid,cat,'BAJA','NORMAL',2,'Duplicado activo');
    RAISE EXCEPTION 'FAIL: two current classifications';
  EXCEPTION WHEN unique_violation THEN NULL; END;
  BEGIN
    UPDATE complaint_events SET description='Cambio indebido' WHERE complaint_id=cid;
    RAISE EXCEPTION 'FAIL: original editable';
  EXCEPTION WHEN check_violation THEN NULL; END;
  UPDATE complaints SET status='EN_REVISION',version=version+1,updated_at=now() WHERE id=cid;
  BEGIN
    UPDATE complaints SET status='DERIVADO',version=version+1 WHERE id=cid;
    RAISE EXCEPTION 'FAIL: derivation without assignment';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'Classification and assignment required' THEN RAISE; END IF;
  END;
END; $$;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
