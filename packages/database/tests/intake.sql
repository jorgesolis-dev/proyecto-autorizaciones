BEGIN;
DO $$
DECLARE cid uuid; uid uuid; rid uuid; v integer; n bigint;
BEGIN
 SELECT id,version INTO cid,v FROM complaints WHERE number='DEMOAAAA234567AB';
 SELECT id INTO uid FROM users WHERE subject='00000000-0000-4000-8000-000000000003' AND issuer='http://keycloak.localhost:8080/realms/nexo';
 IF NOT EXISTS(SELECT 1 FROM complaint_status_history WHERE complaint_id=cid AND version=1 AND status='NUEVO') THEN RAISE EXCEPTION 'missing initial history'; END IF;
 IF (SELECT status FROM complaints WHERE id=cid)='NUEVO' THEN
  UPDATE complaints SET status='EN_REVISION',version=v+1,updated_at=now() WHERE id=cid;
  IF NOT EXISTS(SELECT 1 FROM complaint_status_history WHERE complaint_id=cid AND version=v+1 AND status='EN_REVISION') THEN RAISE EXCEPTION 'missing transition history'; END IF;
 END IF;
 BEGIN UPDATE complaint_status_history SET status='CERRADO' WHERE complaint_id=cid; RAISE EXCEPTION 'mutable history'; EXCEPTION WHEN check_violation THEN NULL; END;
 INSERT INTO complaint_risks(complaint_id,flag,reason) VALUES(cid,'LEGAL','Fixture de prueba') RETURNING id INTO rid;
 BEGIN UPDATE complaint_risks SET cleared_at=now(),cleared_by_id=uid WHERE id=rid; RAISE EXCEPTION 'missing reason accepted'; EXCEPTION WHEN raise_exception THEN IF SQLERRM='missing reason accepted' THEN RAISE; END IF; END;
 UPDATE complaint_risks SET cleared_at=now(),cleared_by_id=uid,clear_reason='Motivo sintético' WHERE id=rid;
 BEGIN UPDATE complaint_risks SET reason='modified' WHERE id=rid; RAISE EXCEPTION 'risk rewritten'; EXCEPTION WHEN raise_exception THEN IF SQLERRM='risk rewritten' THEN RAISE; END IF; END;
 IF has_table_privilege('nexo_api','complaint_status_history','UPDATE') OR has_table_privilege('nexo_api','complaint_events','UPDATE') OR has_table_privilege('nexo_api','attachments','DELETE') OR has_column_privilege('nexo_api','attachments','scan_status','UPDATE') THEN RAISE EXCEPTION 'least privilege failed'; END IF;
END $$;
ROLLBACK;
