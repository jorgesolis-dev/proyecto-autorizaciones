BEGIN;
DO $$ BEGIN
 IF (SELECT count(*) FROM categories WHERE active) <> 14 THEN RAISE EXCEPTION 'Expected 14 synthetic categories'; END IF;
 IF (SELECT count(*) FROM sites WHERE code='DEMO') <> 1 THEN RAISE EXCEPTION 'Expected one demo site'; END IF;
 IF EXISTS (SELECT 1 FROM users WHERE issuer='https://idp.example.invalid' AND active) THEN RAISE EXCEPTION 'Demo identities must remain disabled'; END IF;
 IF EXISTS (SELECT 1 FROM role_permissions rp JOIN roles r ON r.id=rp.role_id JOIN permissions p ON p.id=rp.permission_id WHERE r.code='ADMIN' AND p.code='complaints.read') THEN RAISE EXCEPTION 'Admin has implicit access'; END IF;
 IF has_table_privilege('nexo_api','claimants','SELECT') OR has_table_privilege('nexo_api','audit_events','UPDATE') OR has_schema_privilege('nexo_api','public','CREATE') THEN RAISE EXCEPTION 'API least privilege failed'; END IF;
 IF NOT has_column_privilege('nexo_worker','jobs','status','UPDATE') OR has_column_privilege('nexo_worker','jobs','payload','UPDATE') THEN RAISE EXCEPTION 'Worker column privileges failed'; END IF;
 IF NOT has_table_privilege('nexo_audit','audit_events','SELECT') OR has_table_privilege('nexo_audit','audit_events','UPDATE') THEN RAISE EXCEPTION 'Audit read-only failed'; END IF;
END $$;
ROLLBACK;
