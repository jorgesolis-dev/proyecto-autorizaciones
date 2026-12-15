BEGIN;
DO $$
DECLARE u uuid; r uuid; v integer; after_v integer; a uuid; audit_id uuid; before_n bigint;
BEGIN
 SELECT id,authz_version INTO u,v FROM users WHERE subject='00000000-0000-4000-8000-000000000001' AND issuer='http://keycloak.localhost:8080/realms/nexo';
 IF u IS NULL THEN RAISE EXCEPTION 'missing local provisioned identity'; END IF;
 SELECT role_id INTO r FROM user_roles WHERE user_id=u AND active;
 UPDATE user_roles SET active=false WHERE user_id=u AND role_id=r;
 SELECT authz_version INTO after_v FROM users WHERE id=u;
 IF after_v<=v THEN RAISE EXCEPTION 'role revocation did not increment version'; END IF;
 SELECT count(*) INTO before_n FROM audit_events;
 BEGIN
  INSERT INTO audit_events(actor_kind,action,entity_type,correlation_id,metadata,outcome) VALUES('SISTEMA','test.rollback','session',gen_random_uuid(),'{}','OK');
  RAISE EXCEPTION 'simulated failed business command';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'simulated failed business command' THEN RAISE; END IF;
 END;
 IF (SELECT count(*) FROM audit_events)<>before_n THEN RAISE EXCEPTION 'audit rollback failed'; END IF;
 INSERT INTO audit_events(actor_kind,action,entity_type,correlation_id,metadata,outcome) VALUES('SISTEMA','test.immutable','session',gen_random_uuid(),'{}','OK') RETURNING id INTO audit_id;
 BEGIN UPDATE audit_events SET outcome='DENIED' WHERE id=audit_id; RAISE EXCEPTION 'audit editable'; EXCEPTION WHEN check_violation THEN NULL; END;
 IF has_table_privilege('nexo_api','audit_events','UPDATE') OR has_table_privilege('nexo_worker','audit_events','DELETE') OR has_column_privilege('nexo_api','users','authz_version','UPDATE') THEN RAISE EXCEPTION 'least privilege failed'; END IF;
 INSERT INTO oidc_transactions(state_hash,browser_hash,expires_at) VALUES(decode('01','hex'),decode('02','hex'),now()+interval '5 minutes');
 DELETE FROM oidc_transactions WHERE state_hash=decode('01','hex') AND browser_hash=decode('03','hex'); IF FOUND THEN RAISE EXCEPTION 'wrong browser consumed state'; END IF;
 DELETE FROM oidc_transactions WHERE state_hash=decode('01','hex') AND browser_hash=decode('02','hex'); IF NOT FOUND THEN RAISE EXCEPTION 'state missing'; END IF;
 DELETE FROM oidc_transactions WHERE state_hash=decode('01','hex') AND browser_hash=decode('02','hex'); IF FOUND THEN RAISE EXCEPTION 'state replay'; END IF;
END $$;
ROLLBACK;
