BEGIN;
-- Preserve legacy proposals with restrictive defaults; new snapshots are captured by trigger.
ALTER TABLE closure_proposals ADD COLUMN visibility_sensitivity sensitivity NOT NULL DEFAULT 'CRITICA', ADD COLUMN review_scopes review_scope[] NOT NULL DEFAULT ARRAY['CALIDAD','CLINICA','LEGAL','PRIVACIDAD','RRHH']::review_scope[];
CREATE FUNCTION nexo_s7_proposal() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE c complaints%ROWTYPE;
BEGIN
 SELECT * INTO c FROM complaints WHERE id=NEW.complaint_id FOR UPDATE;
 IF c.status IS DISTINCT FROM 'RESPONDIDO'::complaint_status OR NEW.review_revision<>c.review_revision OR NEW.close_type NOT IN ('RESUELTO','NO_CORRESPONDE') OR NEW.exception_reason IS NOT NULL OR NOT EXISTS(SELECT 1 FROM response_versions r WHERE r.id=NEW.response_version_id AND r.complaint_id=c.id AND r.published_at IS NOT NULL AND r.public_authorized_at=r.published_at) THEN RAISE EXCEPTION 'Invalid closure proposal'; END IF;
 PERFORM 1 FROM users WHERE id=NEW.author_id AND active FOR SHARE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Inactive closure author'; END IF;
 SELECT sensitivity INTO NEW.visibility_sensitivity FROM classifications WHERE complaint_id=c.id AND ended_at IS NULL;
 NEW.review_scopes:=ARRAY(SELECT required_review_scopes(c.id,false));
 IF NOT nexo_s6_site_permission(NEW.author_id,c.site_id,'closures.propose') OR NOT nexo_s6_has_scopes(NEW.author_id,c.site_id,NEW.review_scopes) OR length(btrim(NEW.cause)) NOT BETWEEN 1 AND 2000 OR length(btrim(NEW.resolution)) NOT BETWEEN 1 AND 10000 OR (NEW.action_taken IS NOT NULL AND length(btrim(NEW.action_taken)) NOT BETWEEN 1 AND 4000) THEN RAISE EXCEPTION 'Unauthorized closure proposal'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER closure_s7_proposal BEFORE INSERT ON closure_proposals FOR EACH ROW EXECUTE FUNCTION nexo_s7_proposal();
CREATE FUNCTION nexo_s7_approval() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE c complaints%ROWTYPE; p closure_proposals%ROWTYPE; epoch integer; scopes review_scope[]; previous timestamptz;
BEGIN
 IF NEW.target<>'CIERRE' THEN RETURN NEW; END IF;
 SELECT * INTO c FROM complaints WHERE id=NEW.complaint_id FOR UPDATE;
 SELECT * INTO p FROM closure_proposals WHERE id=NEW.closure_proposal_id AND complaint_id=c.id;
 SELECT authz_version INTO epoch FROM users WHERE id=NEW.reviewer_id AND active FOR SHARE;
 scopes:=ARRAY(SELECT required_review_scopes(c.id,false));
 IF c.status<>'RESPONDIDO' OR p.id IS NULL OR p.review_revision<>c.review_revision OR NEW.review_revision<>c.review_revision OR p.author_id=NEW.reviewer_id OR epoch IS NULL OR NOT NEW.scope=ANY(scopes) OR NOT nexo_s6_site_permission(NEW.reviewer_id,c.site_id,'approvals.decide',true) OR NOT nexo_s6_has_scopes(NEW.reviewer_id,c.site_id,scopes) OR NOT nexo_s6_has_scopes(NEW.reviewer_id,c.site_id,p.review_scopes) THEN RAISE EXCEPTION 'Unauthorized or stale closure approval'; END IF;
 NEW.reviewer_authz_version:=epoch;
 SELECT max(created_at) INTO previous FROM approvals WHERE closure_proposal_id=p.id AND scope=NEW.scope;
 NEW.created_at:=greatest(clock_timestamp(),COALESCE(previous+interval '1 microsecond','-infinity'::timestamptz));
 RETURN NEW;
END $$;
CREATE TRIGGER closure_s7_approval BEFORE INSERT ON approvals FOR EACH ROW EXECUTE FUNCTION nexo_s7_approval();
CREATE FUNCTION nexo_s7_resolution() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE c complaints%ROWTYPE; p closure_proposals%ROWTYPE; d approvals%ROWTYPE; scopes review_scope[]; s review_scope; epoch integer;
BEGIN
 SELECT * INTO c FROM complaints WHERE id=NEW.complaint_id FOR UPDATE;
 SELECT * INTO p FROM closure_proposals WHERE id=NEW.closure_proposal_id AND complaint_id=c.id;
 PERFORM 1 FROM users WHERE id=NEW.closed_by_id AND active FOR SHARE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Inactive closer'; END IF;
 scopes:=ARRAY(SELECT required_review_scopes(c.id,false));
 IF c.status<>'RESPONDIDO' OR p.id IS NULL OR p.review_revision<>c.review_revision OR p.close_type NOT IN ('RESUELTO','NO_CORRESPONDE') OR p.exception_reason IS NOT NULL OR NOT EXISTS(SELECT 1 FROM response_versions WHERE id=p.response_version_id AND complaint_id=c.id AND published_at IS NOT NULL AND public_authorized_at=published_at) OR NOT nexo_s6_site_permission(NEW.closed_by_id,c.site_id,'closures.execute') OR NOT nexo_s6_has_scopes(NEW.closed_by_id,c.site_id,scopes) OR NOT nexo_s6_has_scopes(NEW.closed_by_id,c.site_id,p.review_scopes) THEN RAISE EXCEPTION 'Invalid or unauthorized resolution'; END IF;
 FOREACH s IN ARRAY scopes LOOP
  SELECT * INTO d FROM approvals WHERE complaint_id=c.id AND target='CIERRE' AND closure_proposal_id=p.id AND review_revision=c.review_revision AND scope=s ORDER BY created_at DESC,id DESC LIMIT 1;
  IF NOT FOUND OR d.decision<>'APROBADA' OR d.reviewer_id=p.author_id OR d.reviewer_authz_version IS NULL THEN RAISE EXCEPTION 'Missing closure approval'; END IF;
  SELECT authz_version INTO epoch FROM users WHERE id=d.reviewer_id AND active FOR SHARE;
  IF epoch IS NULL OR epoch<>d.reviewer_authz_version OR NOT nexo_s6_site_permission(d.reviewer_id,c.site_id,'approvals.decide',true) OR NOT nexo_s6_has_scopes(d.reviewer_id,c.site_id,scopes) THEN RAISE EXCEPTION 'Stale reviewer authorization'; END IF;
 END LOOP;
 RETURN NEW;
END $$;
CREATE TRIGGER closure_s7_resolution BEFORE INSERT ON resolutions FOR EACH ROW EXECUTE FUNCTION nexo_s7_resolution();
-- The aggregate remains locked while pending obligations are completed or cancelled.
CREATE FUNCTION nexo_s7_finish_sla(case_id uuid,who uuid,stamp timestamptz,terminal complaint_status) RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE c complaints%ROWTYPE; o sla_objectives%ROWTYPE; n integer:=0;
BEGIN
 SELECT * INTO c FROM complaints WHERE id=case_id FOR UPDATE;
 PERFORM 1 FROM users WHERE id=who AND active FOR SHARE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Inactive terminal actor'; END IF;
 IF c.id IS NULL OR terminal NOT IN ('CERRADO','RECHAZADO') OR (terminal='CERRADO' AND (c.status<>'RESPONDIDO' OR NOT EXISTS(SELECT 1 FROM resolutions WHERE complaint_id=c.id AND closed_by_id=who AND closed_at=stamp))) OR (terminal='RECHAZADO' AND (c.status<>'EN_REVISION' OR NOT nexo_s6_site_permission(who,c.site_id,'complaints.reject'))) THEN RAISE EXCEPTION 'Invalid terminal SLA operation'; END IF;
 IF terminal='CERRADO' AND NOT EXISTS(SELECT 1 FROM sla_objectives WHERE complaint_id=c.id AND kind='PRIMERA_RESPUESTA' AND met_at IS NOT NULL AND superseded_at IS NULL AND cancelled_at IS NULL) THEN RAISE EXCEPTION 'Missing first response SLA'; END IF;
 IF terminal='CERRADO' AND NOT EXISTS(SELECT 1 FROM sla_objectives WHERE complaint_id=c.id AND kind IN ('RESOLUCION','SEGUIMIENTO') AND superseded_at IS NULL AND cancelled_at IS NULL) THEN RAISE EXCEPTION 'Missing resolution or follow-up SLA'; END IF;
 FOR o IN SELECT * FROM sla_objectives WHERE complaint_id=c.id AND met_at IS NULL AND cancelled_at IS NULL AND superseded_at IS NULL FOR UPDATE LOOP
  IF stamp>o.due_at AND o.breached_at IS NULL THEN
   UPDATE sla_objectives SET breached_at=stamp WHERE id=o.id;
   INSERT INTO sla_events(objective_id,event_type,actor_id,reason,created_at) VALUES(o.id,'VENCIDO',who,'Vencido antes del estado terminal',stamp);
   INSERT INTO alerts(complaint_id,objective_id,kind,dedupe_key,ack_due_at) VALUES(c.id,o.id,'SLA_VENCIDO','breach:'||o.id::text,stamp+interval '1 hour') ON CONFLICT(dedupe_key) DO NOTHING;
  END IF;
  IF terminal='CERRADO' AND o.kind='RESOLUCION' THEN
   UPDATE sla_objectives SET met_at=stamp WHERE id=o.id;
   INSERT INTO sla_events(objective_id,event_type,actor_id,reason,created_at) VALUES(o.id,'CUMPLIDO',who,'Cierre efectivo',stamp);
  ELSE
   UPDATE sla_objectives SET cancelled_at=stamp WHERE id=o.id;
   INSERT INTO sla_events(objective_id,event_type,actor_id,reason,created_at) VALUES(o.id,'CANCELADO',who,'Fin de obligación por estado terminal',stamp);
  END IF;
  n:=n+1;
 END LOOP;
 RETURN n;
END $$;
CREATE FUNCTION nexo_s7_terminal_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE d complaints%ROWTYPE;
BEGIN
 IF OLD.status IN ('CERRADO','RECHAZADO') THEN
  -- Revocation of evidence/representation and acknowledgment may bump versions; terminal facts never change.
  IF (to_jsonb(NEW)-ARRAY['version','review_revision','updated_at']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['version','review_revision','updated_at']) THEN RAISE EXCEPTION 'Terminal complaint immutable'; END IF;
  RETURN NEW;
 END IF;
 IF NEW.status<>'RECHAZADO' AND (NEW.duplicate_of_id IS DISTINCT FROM OLD.duplicate_of_id OR NEW.rejection_reason IS DISTINCT FROM OLD.rejection_reason) THEN RAISE EXCEPTION 'Rejection facts require terminal admission decision'; END IF;
 IF NEW.status NOT IN ('CERRADO','RECHAZADO') THEN RETURN NEW; END IF;
 IF EXISTS(SELECT 1 FROM assignments WHERE complaint_id=NEW.id AND ended_at IS NULL) OR EXISTS(SELECT 1 FROM sla_objectives WHERE complaint_id=NEW.id AND met_at IS NULL AND superseded_at IS NULL AND cancelled_at IS NULL) THEN RAISE EXCEPTION 'Pending terminal obligations'; END IF;
 IF NEW.status='CERRADO' AND (OLD.status<>'RESPONDIDO' OR EXISTS(SELECT 1 FROM sla_objectives WHERE complaint_id=NEW.id AND kind='RESOLUCION' AND superseded_at IS NULL AND (met_at IS NULL OR cancelled_at IS NOT NULL))) THEN RAISE EXCEPTION 'Exceptional or incomplete closure disabled'; END IF;
 IF NEW.status='RECHAZADO' THEN
  IF OLD.status<>'EN_REVISION' OR NOT EXISTS(SELECT 1 FROM classifications WHERE complaint_id=NEW.id AND ended_at IS NULL AND priority<>'CRITICA' AND sensitivity='NORMAL') OR EXISTS(SELECT 1 FROM complaint_risks WHERE complaint_id=NEW.id AND cleared_at IS NULL) OR length(btrim(NEW.rejection_reason)) NOT BETWEEN 1 AND 2000 THEN RAISE EXCEPTION 'Unsafe rejection'; END IF;
  IF NEW.duplicate_of_id IS NOT NULL THEN
   SELECT * INTO d FROM complaints WHERE id=NEW.duplicate_of_id FOR UPDATE NOWAIT;
   IF d.id IS NULL OR d.id=NEW.id OR d.site_id<>NEW.site_id OR d.status='RECHAZADO' OR d.duplicate_of_id IS NOT NULL THEN RAISE EXCEPTION 'Invalid duplicate link'; END IF;
  END IF;
 END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER complaint_s7_terminal BEFORE UPDATE ON complaints FOR EACH ROW EXECUTE FUNCTION nexo_s7_terminal_guard();
-- At COMMIT require matching terminal status and event; do not allow orphan resolutions.
CREATE FUNCTION nexo_s7_resolution_complete() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM complaints WHERE id=NEW.complaint_id AND status='CERRADO' AND closed_at=NEW.closed_at) THEN RAISE EXCEPTION 'Incomplete resolution transaction'; END IF;
 RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER resolution_s7_complete AFTER INSERT ON resolutions DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION nexo_s7_resolution_complete();
CREATE FUNCTION nexo_s7_terminal_complete() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE event text; action_code text;
BEGIN
 event:=CASE NEW.status WHEN 'CERRADO' THEN 'complaint.closed' ELSE 'complaint.rejected' END;
 action_code:=CASE NEW.status WHEN 'CERRADO' THEN 'closure.execute' ELSE 'complaint.reject' END;
 IF NOT EXISTS(SELECT 1 FROM outbox_events WHERE complaint_id=NEW.id AND event_type=event AND dedupe_key=event||':'||NEW.id::text AND payload=jsonb_build_object('complaintId',NEW.id)) OR NOT EXISTS(SELECT 1 FROM audit_events WHERE complaint_id=NEW.id AND action=action_code AND outcome='OK' AND actor_id IS NOT NULL) THEN RAISE EXCEPTION 'Incomplete terminal transaction'; END IF;
 RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER complaint_s7_complete AFTER UPDATE ON complaints DEFERRABLE INITIALLY DEFERRED FOR EACH ROW WHEN (OLD.status IS DISTINCT FROM NEW.status AND NEW.status IN ('CERRADO','RECHAZADO')) EXECUTE FUNCTION nexo_s7_terminal_complete();
-- A direct invocation of the SLA helper cannot commit without a terminal transition.
CREATE FUNCTION nexo_s7_sla_complete() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM sla_objectives o JOIN complaints c ON c.id=o.complaint_id WHERE o.id=NEW.objective_id AND c.status IN ('CERRADO','RECHAZADO')) THEN RAISE EXCEPTION 'Terminal SLA without terminal complaint'; END IF;
 RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER sla_s7_complete AFTER INSERT ON sla_events DEFERRABLE INITIALLY DEFERRED FOR EACH ROW WHEN (NEW.reason IN ('Cierre efectivo','Fin de obligación por estado terminal','Vencido antes del estado terminal')) EXECUTE FUNCTION nexo_s7_sla_complete();
REVOKE ALL ON FUNCTION nexo_s7_sla_complete() FROM PUBLIC;
REVOKE ALL ON FUNCTION nexo_s7_proposal(),nexo_s7_approval(),nexo_s7_resolution(),nexo_s7_finish_sla(uuid,uuid,timestamptz,complaint_status),nexo_s7_terminal_guard(),nexo_s7_resolution_complete(),nexo_s7_terminal_complete() FROM PUBLIC;
-- Only a live worker lease can resolve a verified contact; never return rejection reasons or resolutions.
CREATE FUNCTION nexo_s7_notification_contact(job_id uuid,fencing uuid) RETURNS TABLE(complaint_id uuid,email_cipher bytea) LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE j jobs%ROWTYPE; case_id uuid;
BEGIN
 SELECT * INTO j FROM jobs WHERE id=job_id AND lease_token=fencing AND status='EJECUTANDO' AND lease_until>clock_timestamp() FOR UPDATE;
 IF NOT FOUND OR j.kind NOT IN ('complaint.closed','complaint.rejected') OR NOT EXISTS(SELECT 1 FROM outbox_events e WHERE e.id=j.outbox_event_id AND e.event_type=j.kind AND e.payload=j.payload AND j.dedupe_key='outbox:'||e.dedupe_key AND e.payload=jsonb_build_object('complaintId',e.complaint_id)) THEN RAISE EXCEPTION 'Invalid terminal notification lease'; END IF;
 SELECT c.id INTO case_id FROM complaints c JOIN outbox_events e ON e.complaint_id=c.id WHERE e.id=j.outbox_event_id AND ((j.kind='complaint.closed' AND c.status='CERRADO') OR (j.kind='complaint.rejected' AND c.status='RECHAZADO'));
 RETURN QUERY SELECT cl.complaint_id,cl.email_cipher FROM claimants cl WHERE cl.complaint_id=case_id AND cl.email_verified_at IS NOT NULL;
END $$;
REVOKE ALL ON FUNCTION nexo_s7_notification_contact(uuid,uuid) FROM PUBLIC;
COMMIT;
