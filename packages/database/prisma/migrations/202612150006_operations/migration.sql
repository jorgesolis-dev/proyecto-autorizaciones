BEGIN;
-- Historical migrations untouched. New decisions are recorded as immutable snapshots.
CREATE TABLE representation_decisions (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 representation_id uuid NOT NULL REFERENCES representation_grants(id) ON DELETE RESTRICT ON UPDATE RESTRICT,
 status representation_status NOT NULL,
 scopes jsonb NOT NULL,
 reviewer_id uuid NOT NULL REFERENCES users(id) ON DELETE RESTRICT ON UPDATE RESTRICT,
 expires_at timestamptz(6),
 reason text NOT NULL CHECK(length(btrim(reason))>0),
 created_at timestamptz(6) NOT NULL DEFAULT now()
);
CREATE INDEX representation_decisions_ix ON representation_decisions(representation_id,created_at);
CREATE INDEX representation_decisions_reviewer_ix ON representation_decisions(reviewer_id);
CREATE TRIGGER representation_decisions_immutable BEFORE UPDATE OR DELETE ON representation_decisions FOR EACH ROW EXECUTE FUNCTION deny_history_mutation();
CREATE FUNCTION record_representation_decision() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
BEGIN
 IF NOT ((OLD.status='PENDIENTE' AND NEW.status IN ('VALIDADA','RECHAZADA')) OR (OLD.status='VALIDADA' AND NEW.status='REVOCADA')) OR NEW.reviewed_at IS NULL OR NEW.reviewed_by_id IS NULL OR NEW.reason IS NULL OR btrim(NEW.reason)='' OR NEW.complaint_id IS DISTINCT FROM OLD.complaint_id OR NEW.id IS DISTINCT FROM OLD.id OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN RAISE EXCEPTION 'Invalid representation decision'; END IF;
 IF NOT EXISTS (SELECT 1 FROM public.complaints c JOIN public.sites si ON si.id=c.site_id AND si.active JOIN public.users u ON u.id=NEW.reviewed_by_id AND u.active JOIN public.user_site_scopes us ON us.user_id=u.id AND us.site_id=c.site_id AND us.active JOIN public.user_roles ur ON ur.user_id=u.id AND ur.active JOIN public.roles r ON r.id=ur.role_id AND r.code='SUPERVISOR_CALIDAD' AND r.active JOIN public.role_permissions rp ON rp.role_id=r.id JOIN public.permissions p ON p.id=rp.permission_id AND p.code='representation.decide' WHERE c.id=NEW.complaint_id AND (SELECT count(DISTINCT g.scope) FROM public.reviewer_grants g WHERE g.user_id=u.id AND g.site_id=c.site_id AND g.active AND g.scope IN ('CALIDAD','LEGAL','PRIVACIDAD'))=3) THEN RAISE EXCEPTION 'Representation reviewer not authorized'; END IF;
 IF jsonb_typeof(NEW.scopes)<>'array' THEN RAISE EXCEPTION 'Invalid representation scopes'; END IF;
 IF NEW.status='VALIDADA' THEN
   IF NOT EXISTS (SELECT 1 FROM public.claimants cl JOIN public.affected_patients pa ON pa.complaint_id=cl.complaint_id WHERE cl.complaint_id=NEW.complaint_id AND cl.relationship<>'PACIENTE') THEN RAISE EXCEPTION 'No represented patient'; END IF;
   IF NOT EXISTS (SELECT 1 FROM public.attachments a JOIN public.attachment_grants ag ON ag.attachment_id=a.id AND ag.complaint_id=a.complaint_id WHERE a.complaint_id=NEW.complaint_id AND a.representation_grant_id=NEW.id AND a.kind='REPRESENTACION' AND a.visibility='RESTRINGIDA' AND a.scan_status='LIMPIO' AND a.storage_key LIKE 'case/'||NEW.complaint_id::text||'/%' AND ag.user_id=NEW.reviewed_by_id AND ag.revoked_at IS NULL AND ag.expires_at>NEW.reviewed_at) THEN RAISE EXCEPTION 'Clean authorized representation evidence required'; END IF;
   IF NEW.expires_at IS NULL OR NEW.expires_at<=NEW.reviewed_at OR jsonb_array_length(NEW.scopes) NOT BETWEEN 1 AND 3 OR EXISTS (SELECT 1 FROM jsonb_array_elements_text(NEW.scopes) AS v(value) WHERE value NOT IN ('DATOS_PACIENTE','RESPUESTA_CLINICA','ADJUNTOS_CLINICOS')) OR (SELECT count(DISTINCT value) FROM jsonb_array_elements_text(NEW.scopes) AS v(value))<>jsonb_array_length(NEW.scopes) THEN RAISE EXCEPTION 'Invalid representation scopes'; END IF;
 ELSE IF NEW.expires_at IS NOT NULL OR NEW.scopes<>'[]'::jsonb THEN RAISE EXCEPTION 'Revoked or rejected scope must be empty'; END IF; END IF;
 INSERT INTO public.representation_decisions(representation_id,status,scopes,reviewer_id,expires_at,reason,created_at) VALUES(NEW.id,NEW.status,NEW.scopes,NEW.reviewed_by_id,NEW.expires_at,NEW.reason,NEW.reviewed_at);
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION record_representation_decision() FROM PUBLIC;
CREATE TRIGGER representation_decision_history BEFORE UPDATE ON representation_grants FOR EACH ROW EXECUTE FUNCTION record_representation_decision();
ALTER TABLE attachment_grants ADD COLUMN revoked_by_id uuid REFERENCES users(id) ON DELETE RESTRICT ON UPDATE RESTRICT, ADD COLUMN revocation_reason text;
CREATE INDEX attachment_grants_revoker_ix ON attachment_grants(revoked_by_id);
CREATE FUNCTION guard_attachment_grant() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Attachment grant history immutable'; END IF;
 IF TG_OP='INSERT' THEN IF NEW.expires_at IS NULL OR NEW.expires_at<=NEW.created_at OR NEW.revoked_at IS NOT NULL OR NEW.revoked_by_id IS NOT NULL OR NEW.revocation_reason IS NOT NULL THEN RAISE EXCEPTION 'Invalid attachment grant'; END IF; RETURN NEW; END IF;
 IF OLD.revoked_at IS NOT NULL OR NEW.revoked_at IS NULL OR NEW.revoked_by_id IS NULL OR NEW.revocation_reason IS NULL OR btrim(NEW.revocation_reason)='' OR (to_jsonb(NEW)-ARRAY['revoked_at','revoked_by_id','revocation_reason']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['revoked_at','revoked_by_id','revocation_reason']) THEN RAISE EXCEPTION 'Invalid attachment grant revocation'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER attachment_grant_history BEFORE INSERT OR UPDATE OR DELETE ON attachment_grants FOR EACH ROW EXECUTE FUNCTION guard_attachment_grant();
-- Internal evidence may begin in quarantine while associated with its case; immutable storage identity.
CREATE FUNCTION guard_internal_evidence() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF NEW.complaint_id IS NOT NULL AND NEW.upload_session_id IS NULL AND (NEW.uploaded_by_id IS NULL OR NEW.storage_key NOT LIKE 'case/'||NEW.complaint_id::text||'/%' OR NEW.visibility='EXTERNA' OR NEW.scan_status<>'CUARENTENA') THEN RAISE EXCEPTION 'Internal evidence must start private in quarantine'; END IF;
 IF NEW.kind='REPRESENTACION' AND NEW.visibility<>'RESTRINGIDA' THEN RAISE EXCEPTION 'Representation evidence restricted'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER internal_evidence_insert BEFORE INSERT ON attachments FOR EACH ROW EXECUTE FUNCTION guard_internal_evidence();
CREATE INDEX sla_breach_pending_ix ON sla_objectives(due_at,id) WHERE breached_at IS NULL AND met_at IS NULL AND superseded_at IS NULL AND cancelled_at IS NULL;
CREATE INDEX alerts_ack_due_ix ON alerts(ack_due_at,id) WHERE acknowledged_at IS NULL;
-- Execute-only worker entrypoint: aggregate lock first, no network, at most 50 cases per tick.
-- Ack does not satisfy any SLA. Critical follow-up emits a reminder per elapsed 24h bucket, without claiming fulfillment.
CREATE FUNCTION nexo_sla_tick() RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE c record; o record; a record; n integer:=0; stamp timestamptz:=clock_timestamp(); bucket bigint;
BEGIN
 FOR c IN SELECT co.id FROM public.complaints co WHERE co.status NOT IN ('CERRADO','RECHAZADO') AND (
 EXISTS(SELECT 1 FROM public.sla_objectives so WHERE so.complaint_id=co.id AND so.met_at IS NULL AND so.superseded_at IS NULL AND so.cancelled_at IS NULL AND so.due_at<=stamp AND (so.breached_at IS NULL OR (so.kind='SEGUIMIENTO' AND NOT EXISTS(SELECT 1 FROM public.alerts al WHERE al.dedupe_key='followup:'||so.id::text||':'||floor(extract(epoch FROM stamp-so.due_at)/86400)::bigint::text)))) OR
 EXISTS(SELECT 1 FROM public.alerts al WHERE al.complaint_id=co.id AND al.acknowledged_at IS NULL AND al.ack_due_at<=stamp AND al.kind<>'ESCALAMIENTO' AND NOT EXISTS(SELECT 1 FROM public.alerts escal WHERE escal.dedupe_key='escalate:'||al.id::text)) OR
 EXISTS(SELECT 1 FROM public.alerts al WHERE al.complaint_id=co.id AND NOT EXISTS(SELECT 1 FROM public.outbox_events oe WHERE oe.dedupe_key='alert:'||al.id::text)))
 ORDER BY co.received_at,co.id LIMIT 50 FOR UPDATE OF co SKIP LOCKED LOOP
  FOR o IN SELECT * FROM public.sla_objectives WHERE complaint_id=c.id AND met_at IS NULL AND superseded_at IS NULL AND cancelled_at IS NULL AND due_at<=stamp LOOP
   IF o.breached_at IS NULL THEN
    UPDATE public.sla_objectives SET breached_at=stamp WHERE id=o.id;
    INSERT INTO public.sla_events(objective_id,event_type,reason) VALUES(o.id,'VENCIDO','Vencimiento detectado por worker');
    INSERT INTO public.alerts(complaint_id,objective_id,kind,dedupe_key,ack_due_at) VALUES(c.id,o.id,'SLA_VENCIDO','breach:'||o.id::text,stamp+interval '1 hour') ON CONFLICT(dedupe_key) DO NOTHING;
    n:=n+1;
   END IF;
   IF o.kind='SEGUIMIENTO' THEN
    bucket:=floor(extract(epoch FROM stamp-o.due_at)/86400)::bigint;
    INSERT INTO public.alerts(complaint_id,objective_id,kind,dedupe_key,ack_due_at) VALUES(c.id,o.id,'SEGUIMIENTO_CRITICO','followup:'||o.id::text||':'||bucket::text,stamp+interval '1 hour') ON CONFLICT(dedupe_key) DO NOTHING;
   END IF;
  END LOOP;
  FOR a IN SELECT * FROM public.alerts WHERE complaint_id=c.id AND acknowledged_at IS NULL AND ack_due_at<=stamp AND kind<>'ESCALAMIENTO' LOOP
   INSERT INTO public.alerts(complaint_id,objective_id,kind,dedupe_key) VALUES(c.id,a.objective_id,'ESCALAMIENTO','escalate:'||a.id::text) ON CONFLICT(dedupe_key) DO NOTHING;
  END LOOP;
  -- Durable routing event: contains only alert ID. Delivery by worker to synthetic supervisor recipients.
  INSERT INTO public.outbox_events(complaint_id,event_type,dedupe_key,payload)
    SELECT c.id,'sla.alert.created','alert:'||al.id::text,jsonb_build_object('alertId',al.id) FROM public.alerts al WHERE al.complaint_id=c.id
    ON CONFLICT(dedupe_key) DO NOTHING;
 END LOOP;
 RETURN n;
END $$;
REVOKE ALL ON FUNCTION nexo_sla_tick() FROM PUBLIC;
-- Assignment history cannot be rewritten. Only the operational status and acceptance/end metadata evolve.
CREATE FUNCTION guard_assignment_history() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Assignment history immutable'; END IF;
 IF OLD.ended_at IS NOT NULL OR (to_jsonb(NEW)-ARRAY['status','accepted_at','ended_at','end_reason','assignee_id']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['status','accepted_at','ended_at','end_reason','assignee_id']) OR NOT ((OLD.status='PENDIENTE' AND NEW.status IN ('ACEPTADA','RECHAZADA','FINALIZADA')) OR (OLD.status='ACEPTADA' AND NEW.status='FINALIZADA')) OR (NEW.assignee_id IS DISTINCT FROM OLD.assignee_id AND NOT (OLD.assignee_id IS NULL AND NEW.status='ACEPTADA' AND NEW.assignee_id IS NOT NULL)) OR (NEW.accepted_at IS DISTINCT FROM OLD.accepted_at AND NEW.status<>'ACEPTADA') THEN RAISE EXCEPTION 'Invalid assignment history mutation'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER assignment_history_guard BEFORE UPDATE OR DELETE ON assignments FOR EACH ROW EXECUTE FUNCTION guard_assignment_history();
-- Routing uses active membership + capabilities + all case scopes. No clinical content or identifiers in SMTP payload.
CREATE FUNCTION nexo_route_alert(job_id uuid, fencing uuid, alert_id uuid) RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE n integer;
BEGIN
 PERFORM 1 FROM public.jobs j WHERE j.id=job_id AND j.kind='sla.alert.created' AND j.payload->>'alertId'=alert_id::text AND j.status='EJECUTANDO' AND j.lease_token=fencing AND j.lease_until>clock_timestamp() FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Invalid alert lease'; END IF;
 INSERT INTO public.outbox_events(complaint_id,event_type,dedupe_key,payload)
 SELECT DISTINCT c.id,'notification.generic','alert-mail:'||al.id::text||':'||u.id::text,jsonb_build_object('recipient',u.email)
 FROM public.alerts al JOIN public.complaints c ON c.id=al.complaint_id JOIN public.sites si ON si.id=c.site_id AND si.active JOIN public.classifications cl ON cl.complaint_id=c.id AND cl.ended_at IS NULL JOIN public.user_site_scopes us ON us.site_id=c.site_id AND us.active JOIN public.users u ON u.id=us.user_id AND u.active JOIN public.user_roles ur ON ur.user_id=u.id AND ur.active JOIN public.roles r ON r.id=ur.role_id AND r.active AND r.code='SUPERVISOR_CALIDAD'
 WHERE al.id=alert_id AND al.acknowledged_at IS NULL AND c.status NOT IN ('CERRADO','RECHAZADO') AND u.email ~ '^[a-z0-9._-]{1,64}@example[.]invalid$'
 AND (SELECT count(DISTINCT p.code) FROM public.role_permissions rp JOIN public.permissions p ON p.id=rp.permission_id WHERE rp.role_id=r.id AND p.code IN ('alerts.read','complaints.read'))=2
 AND NOT EXISTS(SELECT 1 FROM (VALUES ('CALIDAD'::review_scope),('CLINICA'),('LEGAL'),('PRIVACIDAD'),('RRHH')) required(scope)
 WHERE (required.scope='CALIDAD' OR EXISTS(SELECT 1 FROM public.complaint_risks risk WHERE risk.complaint_id=c.id AND risk.cleared_at IS NULL AND ((required.scope='CLINICA' AND risk.flag IN ('RIESGO_ACTUAL','SEGURIDAD_PACIENTE','MALA_PRAXIS','EVENTO_ADVERSO')) OR (required.scope='LEGAL' AND risk.flag IN ('LEGAL','MALA_PRAXIS')) OR (required.scope='PRIVACIDAD' AND risk.flag='PRIVACIDAD') OR (required.scope='RRHH' AND risk.flag='DISCRIMINACION_ACOSO'))))
 AND NOT EXISTS(SELECT 1 FROM public.reviewer_grants g WHERE g.user_id=u.id AND g.site_id=c.site_id AND g.scope=required.scope AND g.active))
 ON CONFLICT(dedupe_key) DO NOTHING;
 GET DIAGNOSTICS n=ROW_COUNT;RETURN n;
END $$;
REVOKE ALL ON FUNCTION nexo_route_alert(uuid,uuid,uuid) FROM PUBLIC;
COMMIT;
