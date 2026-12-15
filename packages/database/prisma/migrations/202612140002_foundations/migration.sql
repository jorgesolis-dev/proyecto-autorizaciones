-- F07: additive, baseline unchanged. Generic result references do not contain response bodies or PII.
BEGIN;
ALTER TABLE sessions ADD COLUMN consumed_complaint_id uuid, ADD COLUMN consumed_at timestamptz(6);
ALTER TABLE sessions ADD CONSTRAINT sessions_consumed_complaint_uq UNIQUE (consumed_complaint_id),
  ADD CONSTRAINT sessions_consumed_complaint_fk FOREIGN KEY (consumed_complaint_id) REFERENCES complaints(id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  ADD CONSTRAINT sessions_consumption_check CHECK ((consumed_complaint_id IS NULL AND consumed_at IS NULL) OR (kind='REGISTRO' AND consumed_complaint_id IS NOT NULL AND consumed_at IS NOT NULL));
CREATE FUNCTION guard_registration_consumption() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF OLD.consumed_complaint_id IS NOT NULL AND (NEW.consumed_complaint_id IS DISTINCT FROM OLD.consumed_complaint_id OR NEW.consumed_at IS DISTINCT FROM OLD.consumed_at) THEN
    RAISE EXCEPTION 'Registration consumption is immutable' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END; $$;
CREATE TRIGGER registration_consumption_immutable BEFORE UPDATE ON sessions FOR EACH ROW EXECUTE FUNCTION guard_registration_consumption();
ALTER TABLE idempotency_keys ADD COLUMN result_type text, ADD COLUMN result_id uuid, ADD COLUMN result_version integer;
UPDATE idempotency_keys SET result_type='complaint',result_id=complaint_id WHERE complaint_id IS NOT NULL AND response_code IS NOT NULL;
ALTER TABLE idempotency_keys ADD CONSTRAINT idempotency_result_pair CHECK ((result_type IS NULL)=(result_id IS NULL)),
  ADD CONSTRAINT idempotency_result_version CHECK (result_version IS NULL OR (result_id IS NOT NULL AND result_version>0));
COMMIT;
