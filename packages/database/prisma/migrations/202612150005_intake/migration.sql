BEGIN;
ALTER TABLE complaint_risks ADD COLUMN clear_reason text;
-- Historical clears may have no reason; require for new transitions in the trigger.
CREATE FUNCTION guard_risk_history() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Risk history immutable'; END IF;
 IF OLD.flag='RIESGO_ACTUAL' OR OLD.cleared_at IS NOT NULL OR NEW.cleared_at IS NULL OR NEW.clear_reason IS NULL OR length(btrim(NEW.clear_reason))=0 OR
   (to_jsonb(NEW)-ARRAY['cleared_at','cleared_by_id','clear_reason']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['cleared_at','cleared_by_id','clear_reason']) THEN
   RAISE EXCEPTION 'Risk may only be cleared with a reason'; END IF;
 RETURN NEW;
END; $$;
CREATE TRIGGER risk_history_guard BEFORE UPDATE OR DELETE ON complaint_risks FOR EACH ROW EXECUTE FUNCTION guard_risk_history();
CREATE TABLE complaint_status_history (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 complaint_id uuid NOT NULL REFERENCES complaints(id) ON DELETE RESTRICT ON UPDATE RESTRICT,
 version integer NOT NULL CHECK(version>0),
 status complaint_status NOT NULL,
 occurred_at timestamptz(6) NOT NULL,
 CONSTRAINT complaint_status_history_uq UNIQUE(complaint_id,version)
);
INSERT INTO complaint_status_history(complaint_id,version,status,occurred_at) SELECT id,1,'NUEVO',received_at FROM complaints;
-- Existing transitions cannot be reconstructed exactly; current status snapshot at last update only.
INSERT INTO complaint_status_history(complaint_id,version,status,occurred_at) SELECT id,version,status,updated_at FROM complaints WHERE status<>'NUEVO' AND version>1;
CREATE FUNCTION record_complaint_status() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP='INSERT' THEN INSERT INTO complaint_status_history(complaint_id,version,status,occurred_at) VALUES(NEW.id,NEW.version,NEW.status,NEW.received_at);
 ELSIF NEW.status IS DISTINCT FROM OLD.status THEN INSERT INTO complaint_status_history(complaint_id,version,status,occurred_at) VALUES(NEW.id,NEW.version,NEW.status,NEW.updated_at); END IF;
 RETURN NEW;
END; $$;
CREATE TRIGGER record_complaint_status AFTER INSERT OR UPDATE ON complaints FOR EACH ROW EXECUTE FUNCTION record_complaint_status();
CREATE TRIGGER status_history_immutable BEFORE UPDATE OR DELETE ON complaint_status_history FOR EACH ROW EXECUTE FUNCTION deny_history_mutation();
CREATE FUNCTION guard_attached_evidence() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP='UPDATE' AND OLD.complaint_id IS NOT NULL AND (NEW.complaint_id IS DISTINCT FROM OLD.complaint_id OR NEW.storage_key IS DISTINCT FROM OLD.storage_key OR NEW.sha256 IS DISTINCT FROM OLD.sha256 OR NEW.upload_session_id IS DISTINCT FROM OLD.upload_session_id) THEN RAISE EXCEPTION 'Attached evidence identity immutable'; END IF;
 IF TG_OP='UPDATE' AND OLD.complaint_id IS NULL AND NEW.complaint_id IS NOT NULL AND (NEW.scan_status<>'LIMPIO' OR NEW.storage_key NOT LIKE 'case/'||NEW.complaint_id::text||'/%') THEN RAISE EXCEPTION 'Permanent clean evidence required'; END IF;
 RETURN NEW;
END; $$;
CREATE TRIGGER attached_evidence_guard BEFORE INSERT OR UPDATE ON attachments FOR EACH ROW EXECUTE FUNCTION guard_attached_evidence();
COMMIT;
