-- A01: browser-bound, single-use OIDC transactions. No bearer tokens or PKCE verifier stored.
CREATE TABLE oidc_transactions (
 state_hash bytea PRIMARY KEY,
 browser_hash bytea NOT NULL,
 expires_at timestamptz(6) NOT NULL
);
CREATE INDEX oidc_transactions_expiry ON oidc_transactions(expires_at);
-- A02: invalidate active sessions on changes to authorization. Version check on each request.
CREATE FUNCTION nexo_bump_user_scope() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP <> 'INSERT' THEN UPDATE users SET authz_version=authz_version+1 WHERE id=OLD.user_id; END IF;
 IF TG_OP <> 'DELETE' THEN
   IF TG_OP='INSERT' THEN UPDATE users SET authz_version=authz_version+1 WHERE id=NEW.user_id;
   ELSIF NEW.user_id IS DISTINCT FROM OLD.user_id THEN UPDATE users SET authz_version=authz_version+1 WHERE id=NEW.user_id; END IF;
 END IF;
 RETURN NULL;
END $$;
CREATE TRIGGER user_roles_authz AFTER INSERT OR UPDATE OR DELETE ON user_roles FOR EACH ROW EXECUTE FUNCTION nexo_bump_user_scope();
CREATE TRIGGER user_sites_authz AFTER INSERT OR UPDATE OR DELETE ON user_site_scopes FOR EACH ROW EXECUTE FUNCTION nexo_bump_user_scope();
CREATE TRIGGER user_areas_authz AFTER INSERT OR UPDATE OR DELETE ON user_area_memberships FOR EACH ROW EXECUTE FUNCTION nexo_bump_user_scope();
CREATE TRIGGER reviewer_grants_authz AFTER INSERT OR UPDATE OR DELETE ON reviewer_grants FOR EACH ROW EXECUTE FUNCTION nexo_bump_user_scope();
CREATE FUNCTION nexo_bump_role_scope() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_TABLE_NAME='roles' THEN
   UPDATE users SET authz_version=authz_version+1 WHERE id IN (SELECT user_id FROM user_roles WHERE role_id=NEW.id);
 ELSE
   IF TG_OP <> 'INSERT' THEN UPDATE users SET authz_version=authz_version+1 WHERE id IN (SELECT user_id FROM user_roles WHERE role_id=OLD.role_id); END IF;
   IF TG_OP <> 'DELETE' THEN UPDATE users SET authz_version=authz_version+1 WHERE id IN (SELECT user_id FROM user_roles WHERE role_id=NEW.role_id); END IF;
 END IF;
 RETURN NULL;
END $$;
CREATE TRIGGER role_active_authz AFTER UPDATE OF active,code ON roles FOR EACH ROW WHEN (OLD.active IS DISTINCT FROM NEW.active OR OLD.code IS DISTINCT FROM NEW.code) EXECUTE FUNCTION nexo_bump_role_scope();
CREATE TRIGGER role_permissions_authz AFTER INSERT OR UPDATE OR DELETE ON role_permissions FOR EACH ROW EXECUTE FUNCTION nexo_bump_role_scope();
CREATE FUNCTION nexo_bump_user_identity() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN NEW.authz_version=GREATEST(NEW.authz_version,OLD.authz_version+1); RETURN NEW; END $$;
CREATE TRIGGER user_identity_authz BEFORE UPDATE OF active,issuer,subject ON users FOR EACH ROW WHEN (OLD.active IS DISTINCT FROM NEW.active OR OLD.issuer IS DISTINCT FROM NEW.issuer OR OLD.subject IS DISTINCT FROM NEW.subject) EXECUTE FUNCTION nexo_bump_user_identity();
CREATE FUNCTION nexo_bump_org_scope() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_TABLE_NAME='sites' THEN
   UPDATE users SET authz_version=authz_version+1 WHERE id IN (SELECT user_id FROM user_site_scopes WHERE site_id=NEW.id UNION SELECT user_id FROM user_area_memberships WHERE area_id IN (SELECT id FROM areas WHERE site_id=NEW.id) UNION SELECT user_id FROM reviewer_grants WHERE site_id=NEW.id);
 ELSE
   UPDATE users SET authz_version=authz_version+1 WHERE id IN (SELECT user_id FROM user_area_memberships WHERE area_id=NEW.id);
 END IF;
 RETURN NULL;
END $$;
CREATE TRIGGER site_active_authz AFTER UPDATE OF active ON sites FOR EACH ROW WHEN (OLD.active IS DISTINCT FROM NEW.active) EXECUTE FUNCTION nexo_bump_org_scope();
CREATE TRIGGER area_active_authz AFTER UPDATE OF active,site_id ON areas FOR EACH ROW WHEN (OLD.active IS DISTINCT FROM NEW.active OR OLD.site_id IS DISTINCT FROM NEW.site_id) EXECUTE FUNCTION nexo_bump_org_scope();
CREATE FUNCTION nexo_bump_permission() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN UPDATE users SET authz_version=authz_version+1 WHERE id IN (SELECT ur.user_id FROM user_roles ur JOIN role_permissions rp ON rp.role_id=ur.role_id WHERE rp.permission_id=NEW.id); RETURN NULL; END $$;
CREATE TRIGGER permission_code_authz AFTER UPDATE OF code ON permissions FOR EACH ROW WHEN (OLD.code IS DISTINCT FROM NEW.code) EXECUTE FUNCTION nexo_bump_permission();
-- A04: durable attempt record and lease recovery.
CREATE UNIQUE INDEX notification_attempts_once ON notification_attempts(job_id,attempt);
CREATE INDEX jobs_lease_recovery ON jobs(lease_until,id) WHERE status='EJECUTANDO';
