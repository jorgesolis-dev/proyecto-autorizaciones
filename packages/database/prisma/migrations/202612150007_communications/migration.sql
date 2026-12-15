BEGIN;
-- Historical migrations remain unchanged; no historical approval is retroactively trusted.
ALTER TABLE response_versions ADD COLUMN public_authorized_at timestamptz(6), ADD COLUMN visibility_sensitivity sensitivity NOT NULL DEFAULT 'CRITICA', ADD COLUMN review_scopes review_scope[] NOT NULL DEFAULT ARRAY['CALIDAD','CLINICA','LEGAL','PRIVACIDAD','RRHH']::review_scope[];
ALTER TABLE response_versions ADD CONSTRAINT response_external_authorization CHECK (public_authorized_at IS NULL OR public_authorized_at=published_at AND published_at IS NOT NULL);
ALTER TABLE internal_notes ADD COLUMN review_scopes review_scope[] NOT NULL DEFAULT ARRAY['CALIDAD','CLINICA','LEGAL','PRIVACIDAD','RRHH']::review_scope[];
ALTER TABLE approvals ADD COLUMN reviewer_authz_version integer CHECK (reviewer_authz_version>0);
CREATE UNIQUE INDEX response_one_published ON response_versions(complaint_id) WHERE published_at IS NOT NULL;
CREATE UNIQUE INDEX response_one_public_notice ON public_messages(complaint_id) WHERE kind='AVISO_HUMANO' AND substantive;
-- Role and site checks are independent of specialty grants.
CREATE FUNCTION nexo_s6_site_permission(who uuid, site uuid, capability text, supervisor_only boolean DEFAULT false) RETURNS boolean LANGUAGE sql STABLE AS $$
 SELECT EXISTS(SELECT 1 FROM users u JOIN user_site_scopes us ON us.user_id=u.id AND us.active JOIN sites si ON si.id=us.site_id AND si.active JOIN user_roles ur ON ur.user_id=u.id AND ur.active JOIN roles r ON r.id=ur.role_id AND r.active JOIN role_permissions rp ON rp.role_id=r.id JOIN permissions p ON p.id=rp.permission_id WHERE u.id=who AND u.active AND si.id=site AND p.code=capability AND (r.code='SUPERVISOR_CALIDAD' OR (NOT supervisor_only AND r.code='OPERADOR')))
$$;
CREATE FUNCTION nexo_s6_has_scopes(who uuid, site uuid, required review_scope[]) RETURNS boolean LANGUAGE sql STABLE AS $$
 SELECT NOT EXISTS(SELECT 1 FROM unnest(required) s(scope) WHERE NOT EXISTS(SELECT 1 FROM reviewer_grants g WHERE g.user_id=who AND g.site_id=site AND g.scope=s.scope AND g.active))
$$;
CREATE FUNCTION nexo_s6_recipient(case_id uuid, stamp timestamptz) RETURNS boolean LANGUAGE sql STABLE AS $$
 SELECT EXISTS(SELECT 1 FROM claimants cl WHERE cl.complaint_id=case_id AND cl.email_verified_at IS NOT NULL AND (cl.relationship='PACIENTE' OR EXISTS(SELECT 1 FROM representation_grants rg WHERE rg.complaint_id=case_id AND rg.status='VALIDADA' AND rg.expires_at>stamp AND rg.scopes ? 'RESPUESTA_CLINICA')))
$$;
CREATE FUNCTION nexo_s6_snapshot_text() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE c complaints%ROWTYPE; classification classifications%ROWTYPE;
BEGIN
 SELECT * INTO c FROM complaints WHERE id=NEW.complaint_id FOR UPDATE;
 SELECT * INTO classification FROM classifications WHERE complaint_id=c.id AND ended_at IS NULL;
 IF NOT FOUND OR c.status NOT IN ('NUEVO','EN_REVISION','DERIVADO','EN_GESTION','PENDIENTE_INFORMACION') OR length(btrim(NEW.body)) NOT BETWEEN 1 AND 10000 THEN RAISE EXCEPTION 'Invalid communication state'; END IF;
 NEW.review_scopes:=ARRAY(SELECT required_review_scopes(c.id,false));
 IF TG_TABLE_NAME='response_versions' THEN
   IF NEW.review_revision<>c.review_revision OR NEW.revision<>COALESCE((SELECT max(revision) FROM response_versions WHERE complaint_id=c.id),0)+1 OR NEW.public_authorized_at IS NOT NULL OR NEW.content_hash<>sha256(convert_to(NEW.body,'UTF8')) THEN RAISE EXCEPTION 'Invalid draft snapshot'; END IF;
   NEW.visibility_sensitivity:=classification.sensitivity;
 ELSE
   IF NEW.sensitivity<classification.sensitivity THEN RAISE EXCEPTION 'Note sensitivity cannot downgrade case'; END IF;
   IF NEW.sensitivity<>'NORMAL' AND NOT 'CALIDAD'::review_scope=ANY(NEW.review_scopes) THEN NEW.review_scopes:=array_append(NEW.review_scopes,'CALIDAD'::review_scope); END IF;
 END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER response_s6_snapshot BEFORE INSERT ON response_versions FOR EACH ROW EXECUTE FUNCTION nexo_s6_snapshot_text();
CREATE TRIGGER note_s6_snapshot BEFORE INSERT ON internal_notes FOR EACH ROW EXECUTE FUNCTION nexo_s6_snapshot_text();
-- Existing baseline approval trigger verifies exact target, revision and non-self-review.
-- This extra guard locks reviewer authorization epoch and orders decisions deterministically.
CREATE FUNCTION nexo_s6_approval() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE c complaints%ROWTYPE; d response_versions%ROWTYPE; epoch integer; required review_scope[]; previous timestamptz;
BEGIN
 IF NEW.target<>'RESPUESTA' THEN RETURN NEW; END IF;
 SELECT * INTO c FROM complaints WHERE id=NEW.complaint_id FOR UPDATE;
 SELECT * INTO d FROM response_versions WHERE id=NEW.response_version_id AND complaint_id=c.id;
 SELECT authz_version INTO epoch FROM users WHERE id=NEW.reviewer_id AND active FOR SHARE;
 required:=ARRAY(SELECT required_review_scopes(c.id,false));
 IF epoch IS NULL OR d.id IS NULL OR c.status<>'EN_GESTION' OR d.published_at IS NOT NULL OR d.review_revision<>c.review_revision OR NEW.review_revision<>c.review_revision OR d.revision<>(SELECT max(revision) FROM response_versions WHERE complaint_id=c.id) OR d.author_id=NEW.reviewer_id OR NOT NEW.scope=ANY(required) OR NOT nexo_s6_site_permission(NEW.reviewer_id,c.site_id,'approvals.decide',true) OR NOT nexo_s6_has_scopes(NEW.reviewer_id,c.site_id,required) THEN RAISE EXCEPTION 'Unauthorized or stale response approval'; END IF;
 NEW.reviewer_authz_version:=epoch;
 SELECT max(created_at) INTO previous FROM approvals WHERE response_version_id=d.id AND scope=NEW.scope;
 NEW.created_at:=greatest(clock_timestamp(),COALESCE(previous+interval '1 microsecond','-infinity'::timestamptz));
 RETURN NEW;
END $$;
CREATE TRIGGER approval_s6_guard BEFORE INSERT ON approvals FOR EACH ROW EXECUTE FUNCTION nexo_s6_approval();
-- Runs after baseline response_immutable and response_publish_approval triggers.
CREATE FUNCTION nexo_s6_publish() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE c complaints%ROWTYPE; d approvals%ROWTYPE; required review_scope[]; s review_scope; epoch integer;
BEGIN
 SELECT * INTO c FROM complaints WHERE id=NEW.complaint_id FOR UPDATE;
 PERFORM 1 FROM users WHERE id=NEW.published_by_id AND active FOR SHARE;
 required:=ARRAY(SELECT required_review_scopes(c.id,false));
 IF NOT FOUND OR NEW.published_at IS NULL OR c.status<>'EN_GESTION' OR NEW.revision<>(SELECT max(revision) FROM response_versions WHERE complaint_id=c.id) OR NEW.review_revision<>c.review_revision OR NEW.content_hash<>sha256(convert_to(NEW.body,'UTF8')) OR NOT nexo_s6_site_permission(NEW.published_by_id,c.site_id,'responses.publish') OR NOT nexo_s6_has_scopes(NEW.published_by_id,c.site_id,required) OR NOT nexo_s6_recipient(c.id,clock_timestamp()) THEN RAISE EXCEPTION 'Unauthorized response publication'; END IF;
 FOREACH s IN ARRAY required LOOP
   SELECT * INTO d FROM approvals WHERE complaint_id=c.id AND target='RESPUESTA' AND response_version_id=NEW.id AND review_revision=c.review_revision AND scope=s ORDER BY created_at DESC,id DESC LIMIT 1;
   IF NOT FOUND OR d.decision<>'APROBADA' OR d.reviewer_id=NEW.author_id OR d.reviewer_authz_version IS NULL THEN RAISE EXCEPTION 'Missing current approval'; END IF;
   SELECT authz_version INTO epoch FROM users WHERE id=d.reviewer_id AND active FOR SHARE;
   IF epoch IS NULL OR epoch<>d.reviewer_authz_version OR NOT nexo_s6_site_permission(d.reviewer_id,c.site_id,'approvals.decide',true) OR NOT nexo_s6_has_scopes(d.reviewer_id,c.site_id,required) THEN RAISE EXCEPTION 'Review authorization changed'; END IF;
 END LOOP;
 NEW.public_authorized_at:=NEW.published_at;
 RETURN NEW;
END $$;
CREATE TRIGGER response_s6_publish BEFORE UPDATE ON response_versions FOR EACH ROW WHEN (NEW.published_at IS NOT NULL) EXECUTE FUNCTION nexo_s6_publish();
CREATE FUNCTION nexo_s6_notice_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF NEW.kind='AVISO_HUMANO' THEN
  IF NEW.actor_kind<>'INTERNO' OR (NOT NEW.substantive AND NEW.body NOT IN ('Tu reclamo está siendo revisado por el equipo institucional.','La gestión de tu reclamo continúa. Te informaremos cuando haya novedades.')) OR (NEW.substantive AND (NEW.body<>'Hay una respuesta institucional disponible en el portal.' OR NOT EXISTS(SELECT 1 FROM response_versions r WHERE r.complaint_id=NEW.complaint_id AND r.public_authorized_at IS NOT NULL AND r.published_by_id=NEW.author_id))) THEN RAISE EXCEPTION 'Invalid public notice'; END IF;
 END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER public_notice_s6 BEFORE INSERT ON public_messages FOR EACH ROW EXECUTE FUNCTION nexo_s6_notice_guard();
-- Update SLA only for an actual authorized publication, never for acknowledgments or generic notices.
CREATE FUNCTION nexo_complete_first_response(response_id uuid) RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE d response_versions%ROWTYPE; o sla_objectives%ROWTYPE;
BEGIN
 SELECT * INTO d FROM response_versions WHERE id=response_id AND public_authorized_at IS NOT NULL;
 IF NOT FOUND THEN RAISE EXCEPTION 'Authorized publication required'; END IF;
 PERFORM 1 FROM complaints WHERE id=d.complaint_id AND status IN ('EN_GESTION','RESPONDIDO') FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Invalid response state'; END IF;
 SELECT * INTO o FROM sla_objectives WHERE complaint_id=d.complaint_id AND kind='PRIMERA_RESPUESTA' AND cycle=1 AND superseded_at IS NULL AND cancelled_at IS NULL FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Missing active first response objective'; END IF;
 IF o.met_at IS NOT NULL THEN RETURN 0; END IF;
 IF o.breached_at IS NULL AND d.published_at>o.due_at THEN
  UPDATE sla_objectives SET breached_at=d.published_at WHERE id=o.id;
  INSERT INTO sla_events(objective_id,event_type,actor_id,reason,created_at) VALUES(o.id,'VENCIDO',d.published_by_id,'Vencido antes de publicar respuesta',d.published_at);
  INSERT INTO alerts(complaint_id,objective_id,kind,dedupe_key,ack_due_at) VALUES(d.complaint_id,o.id,'SLA_VENCIDO','breach:'||o.id::text,d.published_at+interval '1 hour') ON CONFLICT(dedupe_key) DO NOTHING;
 END IF;
 UPDATE sla_objectives SET met_at=d.published_at WHERE id=o.id;
 INSERT INTO sla_events(objective_id,event_type,actor_id,reason,created_at) VALUES(o.id,'CUMPLIDO',d.published_by_id,'Respuesta institucional publicada',d.published_at);
 RETURN 1;
END $$;
-- Publication must commit with state, SLA and notification event. Legacy rows are not marked authorized.
CREATE FUNCTION nexo_s6_publication_complete() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM complaints WHERE id=NEW.complaint_id AND status IN ('RESPONDIDO','CERRADO')) OR NOT EXISTS(SELECT 1 FROM sla_objectives WHERE complaint_id=NEW.complaint_id AND kind='PRIMERA_RESPUESTA' AND cycle=1 AND superseded_at IS NULL AND cancelled_at IS NULL AND met_at IS NOT NULL) OR NOT EXISTS(SELECT 1 FROM public_messages WHERE complaint_id=NEW.complaint_id AND kind='AVISO_HUMANO' AND substantive AND author_id=NEW.published_by_id) OR NOT EXISTS(SELECT 1 FROM outbox_events WHERE complaint_id=NEW.complaint_id AND event_type='response.published' AND dedupe_key='response.published:'||NEW.id::text AND payload=jsonb_build_object('responseId',NEW.id)) THEN RAISE EXCEPTION 'Incomplete publication transaction'; END IF;
 RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER response_publication_complete AFTER UPDATE ON response_versions DEFERRABLE INITIALLY DEFERRED FOR EACH ROW WHEN (NEW.public_authorized_at IS NOT NULL) EXECUTE FUNCTION nexo_s6_publication_complete();
-- Worker obtains only encrypted contact for its own leased notification, no complaint content.
CREATE FUNCTION nexo_s6_notification_contact(job_id uuid,fencing uuid) RETURNS TABLE(complaint_id uuid,email_cipher bytea) LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE j jobs%ROWTYPE; case_id uuid;
BEGIN
 SELECT * INTO j FROM jobs WHERE id=job_id AND lease_token=fencing AND status='EJECUTANDO' AND lease_until>clock_timestamp() FOR UPDATE;
 IF NOT FOUND OR j.kind NOT IN ('response.published','notice.published') OR NOT EXISTS(SELECT 1 FROM outbox_events e WHERE e.id=j.outbox_event_id AND e.event_type=j.kind AND e.payload=j.payload AND j.dedupe_key='outbox:'||e.dedupe_key) THEN RAISE EXCEPTION 'Invalid notification lease'; END IF;
 IF j.kind='response.published' THEN
  SELECT r.complaint_id INTO case_id FROM response_versions r WHERE r.id::text=j.payload->>'responseId' AND r.public_authorized_at IS NOT NULL;
  IF case_id IS NULL OR NOT nexo_s6_recipient(case_id,clock_timestamp()) THEN RETURN; END IF;
 ELSE
  SELECT m.complaint_id INTO case_id FROM public_messages m WHERE m.id::text=j.payload->>'messageId' AND m.kind='AVISO_HUMANO' AND NOT m.substantive AND m.body IN ('Tu reclamo está siendo revisado por el equipo institucional.','La gestión de tu reclamo continúa. Te informaremos cuando haya novedades.');
 END IF;
 RETURN QUERY SELECT cl.complaint_id,cl.email_cipher FROM claimants cl JOIN outbox_events e ON e.id=j.outbox_event_id AND e.complaint_id=cl.complaint_id WHERE cl.complaint_id=case_id AND cl.email_verified_at IS NOT NULL;
END $$;
REVOKE ALL ON FUNCTION nexo_s6_site_permission(uuid,uuid,text,boolean),nexo_s6_has_scopes(uuid,uuid,review_scope[]),nexo_s6_recipient(uuid,timestamptz),nexo_s6_approval(),nexo_s6_publish(),nexo_complete_first_response(uuid),nexo_s6_notification_contact(uuid,uuid) FROM PUBLIC;
-- Deferred trigger needs to read Outbox although API has INSERT only; run with migration owner privilege.
ALTER FUNCTION nexo_s6_publication_complete() SECURITY DEFINER;
ALTER FUNCTION nexo_s6_publication_complete() SET search_path=pg_catalog,public,pg_temp;
REVOKE ALL ON FUNCTION nexo_s6_publication_complete() FROM PUBLIC;
COMMIT;
