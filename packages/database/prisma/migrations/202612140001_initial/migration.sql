-- Migración inicial PostgreSQL 16+; ejecutar como migrator, no como runtime.
BEGIN;
CREATE TYPE complaint_status AS ENUM ('NUEVO', 'EN_REVISION', 'DERIVADO', 'EN_GESTION', 'PENDIENTE_INFORMACION', 'RESPONDIDO', 'CERRADO', 'RECHAZADO');
CREATE TYPE priority AS ENUM ('BAJA', 'MEDIA', 'ALTA', 'CRITICA');
CREATE TYPE sensitivity AS ENUM ('NORMAL', 'SENSIBLE', 'CRITICA');
CREATE TYPE relationship AS ENUM ('PACIENTE', 'FAMILIAR', 'REPRESENTANTE', 'OTRO');
CREATE TYPE risk_flag AS ENUM ('RIESGO_ACTUAL', 'SEGURIDAD_PACIENTE', 'LEGAL', 'MALA_PRAXIS', 'EVENTO_ADVERSO', 'DISCRIMINACION_ACOSO', 'PRIVACIDAD');
CREATE TYPE assignment_status AS ENUM ('PENDIENTE', 'ACEPTADA', 'RECHAZADA', 'FINALIZADA');
CREATE TYPE review_scope AS ENUM ('CALIDAD', 'CLINICA', 'LEGAL', 'PRIVACIDAD', 'RRHH');
CREATE TYPE decision AS ENUM ('APROBADA', 'RECHAZADA');
CREATE TYPE approval_target AS ENUM ('RESPUESTA', 'CIERRE');
CREATE TYPE close_type AS ENUM ('RESUELTO', 'NO_CORRESPONDE', 'DUPLICADO', 'SIN_RESPUESTA', 'DERIVADO_LEGAL');
CREATE TYPE scan_status AS ENUM ('CUARENTENA', 'LIMPIO', 'RECHAZADO', 'ERROR');
CREATE TYPE visibility AS ENUM ('INTERNA', 'EXTERNA', 'RESTRINGIDA');
CREATE TYPE sla_kind AS ENUM ('PRIMERA_RESPUESTA', 'RESOLUCION', 'SEGUIMIENTO');
CREATE TYPE time_unit AS ENUM ('MINUTOS_CORRIDOS', 'MINUTOS_HABILES', 'DIAS_HABILES');
CREATE TYPE job_status AS ENUM ('PENDIENTE', 'EJECUTANDO', 'COMPLETADO', 'FALLIDO');
CREATE TYPE delivery_status AS ENUM ('ACEPTADO', 'ENTREGADO', 'REBOTADO', 'ERROR');
CREATE TYPE actor_kind AS ENUM ('INTERNO', 'EXTERNO', 'SISTEMA');
CREATE TYPE session_kind AS ENUM ('INTERNA', 'REGISTRO', 'SEGUIMIENTO');
CREATE TYPE representation_status AS ENUM ('PENDIENTE', 'VALIDADA', 'RECHAZADA', 'REVOCADA');
CREATE TYPE message_kind AS ENUM ('SOLICITUD', 'RESPUESTA_USUARIO', 'AVISO_HUMANO');
CREATE TYPE request_status AS ENUM ('ABIERTA', 'RESPONDIDA', 'CANCELADA');
CREATE TYPE attachment_kind AS ENUM ('GENERAL', 'ADMINISTRATIVO', 'CLINICO', 'LEGAL', 'REPRESENTACION');

CREATE TABLE sites (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL,
  name text NOT NULL,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT sites_uq_1 UNIQUE (code)
);

CREATE TABLE services (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  site_id uuid NOT NULL,
  code text NOT NULL,
  name text NOT NULL,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT services_uq_1 UNIQUE (site_id, code),
  CONSTRAINT services_uq_2 UNIQUE (site_id, id)
);

CREATE TABLE areas (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  site_id uuid NOT NULL,
  code text NOT NULL,
  name text NOT NULL,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT areas_uq_1 UNIQUE (site_id, code),
  CONSTRAINT areas_uq_2 UNIQUE (site_id, id)
);

CREATE TABLE categories (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL,
  name text NOT NULL,
  base_priority priority NOT NULL,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT categories_uq_1 UNIQUE (code)
);

CREATE TABLE users (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  issuer text NOT NULL,
  subject text NOT NULL,
  display_name text NOT NULL,
  email text NOT NULL,
  active boolean NOT NULL DEFAULT true,
  authz_version integer NOT NULL DEFAULT 1,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT users_uq_1 UNIQUE (issuer, subject),
  CONSTRAINT users_authz_positive CHECK (authz_version > 0)
);

CREATE TABLE roles (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL,
  name text NOT NULL,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT roles_uq_1 UNIQUE (code)
);

CREATE TABLE permissions (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL,
  description text NOT NULL,
  CONSTRAINT permissions_uq_1 UNIQUE (code)
);

CREATE TABLE role_permissions (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  role_id uuid NOT NULL,
  permission_id uuid NOT NULL,
  CONSTRAINT role_permissions_uq_1 UNIQUE (role_id, permission_id)
);
CREATE INDEX role_permissions_ix_1 ON role_permissions (permission_id);

CREATE TABLE user_roles (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  role_id uuid NOT NULL,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT user_roles_uq_1 UNIQUE (user_id, role_id)
);
CREATE INDEX user_roles_ix_1 ON user_roles (role_id);

CREATE TABLE user_area_memberships (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  area_id uuid NOT NULL,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT user_area_memberships_uq_1 UNIQUE (user_id, area_id)
);
CREATE INDEX user_area_memberships_ix_1 ON user_area_memberships (area_id);

CREATE TABLE user_site_scopes (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  site_id uuid NOT NULL,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT user_site_scopes_uq_1 UNIQUE (user_id, site_id)
);
CREATE INDEX user_site_scopes_ix_1 ON user_site_scopes (site_id);

CREATE TABLE reviewer_grants (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  site_id uuid NOT NULL,
  scope review_scope NOT NULL,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT reviewer_grants_uq_1 UNIQUE (user_id, site_id, scope)
);
CREATE INDEX reviewer_grants_ix_1 ON reviewer_grants (site_id);

CREATE TABLE complaints (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  number text NOT NULL,
  site_id uuid NOT NULL,
  status complaint_status NOT NULL DEFAULT 'NUEVO',
  version integer NOT NULL DEFAULT 1,
  review_revision integer NOT NULL DEFAULT 1,
  received_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  closed_at timestamptz(6),
  rejected_at timestamptz(6),
  rejection_reason text,
  duplicate_of_id uuid,
  resume_status complaint_status,
  CONSTRAINT complaints_uq_1 UNIQUE (number),
  CONSTRAINT complaints_uq_2 UNIQUE (id, site_id),
  CONSTRAINT complaints_number_format CHECK (number ~ '^[A-Z2-7]{16}$'),
  CONSTRAINT complaints_positive_versions CHECK (version > 0 AND review_revision > 0),
  CONSTRAINT complaints_terminal_dates CHECK ((status = 'CERRADO') = (closed_at IS NOT NULL) AND (status = 'RECHAZADO') = (rejected_at IS NOT NULL)),
  CONSTRAINT complaints_reject_reason CHECK (status <> 'RECHAZADO' OR (rejection_reason IS NOT NULL AND btrim(rejection_reason) <> '')),
  CONSTRAINT complaints_not_self_duplicate CHECK (duplicate_of_id IS NULL OR duplicate_of_id <> id),
  CONSTRAINT complaints_resume_state CHECK ((status = 'PENDIENTE_INFORMACION' AND resume_status IS NOT NULL AND resume_status IN ('EN_REVISION','EN_GESTION')) OR (status <> 'PENDIENTE_INFORMACION' AND resume_status IS NULL))
);
CREATE INDEX complaints_ix_1 ON complaints (site_id, status, received_at, id);
CREATE INDEX complaints_ix_2 ON complaints (status, received_at, id);
CREATE INDEX complaints_ix_3 ON complaints (duplicate_of_id);

CREATE TABLE claimants (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  full_name text NOT NULL,
  document_cipher bytea NOT NULL,
  email_cipher bytea NOT NULL,
  email_lookup bytea NOT NULL,
  phone_cipher bytea NOT NULL,
  relationship relationship NOT NULL,
  email_verified_at timestamptz(6),
  privacy_notice_version text NOT NULL,
  privacy_ack_at timestamptz(6) NOT NULL,
  CONSTRAINT claimants_uq_1 UNIQUE (complaint_id)
);

CREATE TABLE affected_patients (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  full_name_cipher bytea NOT NULL,
  document_cipher bytea,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT affected_patients_uq_1 UNIQUE (complaint_id)
);

CREATE TABLE complaint_events (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  site_id uuid NOT NULL,
  service_id uuid NOT NULL,
  suggested_category_id uuid NOT NULL,
  event_date date NOT NULL,
  approximate boolean NOT NULL DEFAULT false,
  professional_cipher bytea,
  description text NOT NULL,
  expected_outcome text,
  current_risk boolean NOT NULL,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT complaint_events_uq_1 UNIQUE (complaint_id),
  CONSTRAINT complaint_events_description_nonempty CHECK (length(btrim(description)) > 0)
);
CREATE INDEX complaint_events_ix_1 ON complaint_events (complaint_id, site_id);
CREATE INDEX complaint_events_ix_2 ON complaint_events (site_id, service_id);
CREATE INDEX complaint_events_ix_3 ON complaint_events (suggested_category_id);

CREATE TABLE representation_grants (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  status representation_status NOT NULL DEFAULT 'PENDIENTE',
  scopes jsonb NOT NULL,
  reviewed_by_id uuid,
  reviewed_at timestamptz(6),
  expires_at timestamptz(6),
  reason text,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT representation_grants_uq_1 UNIQUE (complaint_id, id),
  CONSTRAINT representation_grants_validated_reviewer CHECK (status <> 'VALIDADA' OR (reviewed_by_id IS NOT NULL AND reviewed_at IS NOT NULL))
);
CREATE INDEX representation_grants_ix_1 ON representation_grants (complaint_id, status);
CREATE INDEX representation_grants_ix_2 ON representation_grants (reviewed_by_id);

CREATE TABLE classifications (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  category_id uuid NOT NULL,
  priority priority NOT NULL,
  sensitivity sensitivity NOT NULL,
  revision integer NOT NULL,
  classified_by_id uuid,
  reason text NOT NULL,
  ended_at timestamptz(6),
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT classifications_uq_1 UNIQUE (complaint_id, revision),
  CONSTRAINT classifications_revision_positive CHECK (revision > 0),
  CONSTRAINT classifications_classification_period CHECK (ended_at IS NULL OR ended_at >= created_at)
);
CREATE INDEX classifications_ix_1 ON classifications (priority, ended_at);
CREATE INDEX classifications_ix_2 ON classifications (category_id, ended_at);
CREATE INDEX classifications_ix_3 ON classifications (classified_by_id);

CREATE TABLE complaint_risks (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  flag risk_flag NOT NULL,
  marked_by_id uuid,
  reason text NOT NULL,
  cleared_at timestamptz(6),
  cleared_by_id uuid,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT complaint_risks_clear_actor CHECK ((cleared_at IS NULL) = (cleared_by_id IS NULL))
);
CREATE INDEX complaint_risks_ix_1 ON complaint_risks (complaint_id, flag);
CREATE INDEX complaint_risks_ix_2 ON complaint_risks (marked_by_id);
CREATE INDEX complaint_risks_ix_3 ON complaint_risks (cleared_by_id);

CREATE TABLE assignments (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  site_id uuid NOT NULL,
  from_area_id uuid,
  area_id uuid NOT NULL,
  assignee_id uuid,
  assigned_by_id uuid NOT NULL,
  reason text NOT NULL,
  status assignment_status NOT NULL DEFAULT 'PENDIENTE',
  due_at timestamptz(6) NOT NULL,
  accepted_at timestamptz(6),
  ended_at timestamptz(6),
  end_reason text,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT assignments_uq_1 UNIQUE (complaint_id, id),
  CONSTRAINT assignments_assignment_end CHECK ((status IN ('RECHAZADA','FINALIZADA')) = (ended_at IS NOT NULL)),
  CONSTRAINT assignments_accepted_date CHECK (status <> 'ACEPTADA' OR accepted_at IS NOT NULL),
  CONSTRAINT assignments_end_reason CHECK (ended_at IS NULL OR (end_reason IS NOT NULL AND btrim(end_reason) <> ''))
);
CREATE INDEX assignments_ix_1 ON assignments (area_id, ended_at, due_at);
CREATE INDEX assignments_ix_2 ON assignments (assignee_id, ended_at);
CREATE INDEX assignments_ix_3 ON assignments (complaint_id, site_id);
CREATE INDEX assignments_ix_4 ON assignments (site_id, from_area_id);
CREATE INDEX assignments_ix_5 ON assignments (site_id, area_id);
CREATE INDEX assignments_ix_6 ON assignments (assigned_by_id);

CREATE TABLE area_reports (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  assignment_id uuid NOT NULL,
  author_id uuid NOT NULL,
  body text NOT NULL,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX area_reports_ix_1 ON area_reports (complaint_id, created_at);
CREATE INDEX area_reports_ix_2 ON area_reports (complaint_id, assignment_id);
CREATE INDEX area_reports_ix_3 ON area_reports (author_id);

CREATE TABLE internal_notes (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  author_id uuid NOT NULL,
  body text NOT NULL,
  sensitivity sensitivity NOT NULL,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX internal_notes_ix_1 ON internal_notes (complaint_id, created_at);
CREATE INDEX internal_notes_ix_2 ON internal_notes (author_id);

CREATE TABLE public_messages (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  kind message_kind NOT NULL,
  actor_kind actor_kind NOT NULL,
  author_id uuid,
  body text NOT NULL,
  substantive boolean NOT NULL DEFAULT false,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT public_messages_uq_1 UNIQUE (complaint_id, id),
  CONSTRAINT public_messages_message_actor CHECK ((actor_kind = 'INTERNO') = (author_id IS NOT NULL)),
  CONSTRAINT public_messages_substantive_actor CHECK (NOT substantive OR actor_kind = 'INTERNO')
);
CREATE INDEX public_messages_ix_1 ON public_messages (complaint_id, created_at);
CREATE INDEX public_messages_ix_2 ON public_messages (author_id);

CREATE TABLE information_requests (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  message_id uuid NOT NULL,
  response_message_id uuid,
  status request_status NOT NULL DEFAULT 'ABIERTA',
  due_at timestamptz(6) NOT NULL,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT information_requests_uq_1 UNIQUE (message_id),
  CONSTRAINT information_requests_request_response CHECK ((status = 'RESPONDIDA') = (response_message_id IS NOT NULL))
);
CREATE INDEX information_requests_ix_1 ON information_requests (complaint_id, status);
CREATE INDEX information_requests_ix_2 ON information_requests (complaint_id, message_id);
CREATE INDEX information_requests_ix_3 ON information_requests (complaint_id, response_message_id);

CREATE TABLE response_versions (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  revision integer NOT NULL,
  review_revision integer NOT NULL,
  author_id uuid NOT NULL,
  body text NOT NULL,
  content_hash bytea NOT NULL,
  published_at timestamptz(6),
  published_by_id uuid,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT response_versions_uq_1 UNIQUE (complaint_id, revision),
  CONSTRAINT response_versions_uq_2 UNIQUE (complaint_id, id),
  CONSTRAINT response_versions_response_revision CHECK (revision > 0 AND review_revision > 0),
  CONSTRAINT response_versions_published_pair CHECK ((published_at IS NULL) = (published_by_id IS NULL))
);
CREATE INDEX response_versions_ix_1 ON response_versions (complaint_id, published_at);
CREATE INDEX response_versions_ix_2 ON response_versions (author_id);
CREATE INDEX response_versions_ix_3 ON response_versions (published_by_id);

CREATE TABLE closure_proposals (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  review_revision integer NOT NULL,
  response_version_id uuid,
  author_id uuid NOT NULL,
  close_type close_type NOT NULL,
  cause text NOT NULL,
  resolution text NOT NULL,
  action_taken text,
  exception_reason text,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT closure_proposals_uq_1 UNIQUE (complaint_id, id),
  CONSTRAINT closure_proposals_close_content CHECK (btrim(cause) <> '' AND btrim(resolution) <> ''),
  CONSTRAINT closure_proposals_close_exception CHECK (response_version_id IS NOT NULL OR (exception_reason IS NOT NULL AND btrim(exception_reason) <> ''))
);
CREATE INDEX closure_proposals_ix_1 ON closure_proposals (complaint_id, response_version_id);
CREATE INDEX closure_proposals_ix_2 ON closure_proposals (author_id);

CREATE TABLE approvals (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  target approval_target NOT NULL,
  response_version_id uuid,
  closure_proposal_id uuid,
  review_revision integer NOT NULL,
  scope review_scope NOT NULL,
  reviewer_id uuid NOT NULL,
  decision decision NOT NULL,
  reason text,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT approvals_approval_target CHECK ((target = 'RESPUESTA' AND response_version_id IS NOT NULL AND closure_proposal_id IS NULL) OR (target = 'CIERRE' AND closure_proposal_id IS NOT NULL AND response_version_id IS NULL)),
  CONSTRAINT approvals_approval_reason CHECK (decision <> 'RECHAZADA' OR (reason IS NOT NULL AND btrim(reason) <> ''))
);
CREATE INDEX approvals_ix_1 ON approvals (complaint_id, review_revision, created_at);
CREATE INDEX approvals_ix_2 ON approvals (complaint_id, response_version_id);
CREATE INDEX approvals_ix_3 ON approvals (complaint_id, closure_proposal_id);
CREATE INDEX approvals_ix_4 ON approvals (reviewer_id);

CREATE TABLE resolutions (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  closure_proposal_id uuid NOT NULL,
  closed_by_id uuid NOT NULL,
  closed_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT resolutions_uq_1 UNIQUE (complaint_id)
);
CREATE INDEX resolutions_ix_1 ON resolutions (complaint_id, closure_proposal_id);
CREATE INDEX resolutions_ix_2 ON resolutions (closed_by_id);

CREATE TABLE attachments (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid,
  upload_session_id uuid,
  representation_grant_id uuid,
  storage_key text NOT NULL,
  original_name_cipher bytea NOT NULL,
  media_type text NOT NULL,
  size_bytes bigint NOT NULL,
  sha256 bytea,
  scan_status scan_status NOT NULL DEFAULT 'CUARENTENA',
  kind attachment_kind NOT NULL,
  visibility visibility NOT NULL DEFAULT 'RESTRINGIDA',
  uploaded_by_id uuid,
  scanned_at timestamptz(6),
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT attachments_uq_1 UNIQUE (storage_key),
  CONSTRAINT attachments_uq_2 UNIQUE (complaint_id, id),
  CONSTRAINT attachments_attachment_size CHECK (size_bytes > 0),
  CONSTRAINT attachments_representation_case CHECK (representation_grant_id IS NULL OR complaint_id IS NOT NULL),
  CONSTRAINT attachments_attachment_owner CHECK (complaint_id IS NOT NULL OR upload_session_id IS NOT NULL),
  CONSTRAINT attachments_clean_scan CHECK (scan_status <> 'LIMPIO' OR (scanned_at IS NOT NULL AND sha256 IS NOT NULL AND octet_length(sha256) = 32))
);
CREATE INDEX attachments_ix_1 ON attachments (complaint_id, scan_status);
CREATE INDEX attachments_ix_2 ON attachments (upload_session_id);
CREATE INDEX attachments_ix_3 ON attachments (complaint_id, representation_grant_id);
CREATE INDEX attachments_ix_4 ON attachments (uploaded_by_id);

CREATE TABLE attachment_grants (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  attachment_id uuid NOT NULL,
  user_id uuid NOT NULL,
  granted_by_id uuid NOT NULL,
  expires_at timestamptz(6),
  revoked_at timestamptz(6),
  reason text NOT NULL,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX attachment_grants_ix_1 ON attachment_grants (attachment_id, user_id, revoked_at);
CREATE INDEX attachment_grants_ix_2 ON attachment_grants (complaint_id, attachment_id);
CREATE INDEX attachment_grants_ix_3 ON attachment_grants (user_id);
CREATE INDEX attachment_grants_ix_4 ON attachment_grants (granted_by_id);

CREATE TABLE business_calendars (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL,
  revision integer NOT NULL,
  timezone text NOT NULL,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT business_calendars_uq_1 UNIQUE (code, revision),
  CONSTRAINT business_calendars_calendar_revision CHECK (revision > 0)
);

CREATE TABLE calendar_windows (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  calendar_id uuid NOT NULL,
  weekday integer NOT NULL,
  start_minute integer NOT NULL,
  end_minute integer NOT NULL,
  CONSTRAINT calendar_windows_uq_1 UNIQUE (calendar_id, weekday, start_minute),
  CONSTRAINT calendar_windows_window_bounds CHECK (weekday BETWEEN 1 AND 7 AND start_minute >= 0 AND end_minute <= 1440 AND start_minute < end_minute)
);

CREATE TABLE calendar_holidays (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  calendar_id uuid NOT NULL,
  holiday_date date NOT NULL,
  name text NOT NULL,
  CONSTRAINT calendar_holidays_uq_1 UNIQUE (calendar_id, holiday_date)
);

CREATE TABLE sla_policies (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  priority priority NOT NULL,
  kind sla_kind NOT NULL,
  revision integer NOT NULL,
  amount integer NOT NULL,
  unit time_unit NOT NULL,
  calendar_id uuid,
  effective_at timestamptz(6) NOT NULL,
  retired_at timestamptz(6),
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT sla_policies_uq_1 UNIQUE (priority, kind, revision),
  CONSTRAINT sla_policies_sla_positive CHECK (amount > 0 AND revision > 0),
  CONSTRAINT sla_policies_calendar_required CHECK (unit = 'MINUTOS_CORRIDOS' OR calendar_id IS NOT NULL),
  CONSTRAINT sla_policies_policy_period CHECK (retired_at IS NULL OR retired_at > effective_at)
);
CREATE INDEX sla_policies_ix_1 ON sla_policies (calendar_id);

CREATE TABLE sla_objectives (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  policy_id uuid NOT NULL,
  kind sla_kind NOT NULL,
  revision integer NOT NULL,
  cycle integer NOT NULL DEFAULT 1,
  started_at timestamptz(6) NOT NULL,
  due_at timestamptz(6) NOT NULL,
  met_at timestamptz(6),
  breached_at timestamptz(6),
  superseded_at timestamptz(6),
  cancelled_at timestamptz(6),
  reason text,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT sla_objectives_uq_1 UNIQUE (complaint_id, kind, cycle, revision),
  CONSTRAINT sla_objectives_uq_2 UNIQUE (complaint_id, id),
  CONSTRAINT sla_objectives_objective_dates CHECK (due_at >= started_at AND revision > 0 AND cycle > 0),
  CONSTRAINT sla_objectives_breach_date CHECK (breached_at IS NULL OR breached_at >= due_at),
  CONSTRAINT sla_objectives_objective_end CHECK (NOT (superseded_at IS NOT NULL AND cancelled_at IS NOT NULL))
);
CREATE INDEX sla_objectives_ix_1 ON sla_objectives (complaint_id, kind);
CREATE INDEX sla_objectives_ix_2 ON sla_objectives (policy_id);

CREATE TABLE sla_events (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  objective_id uuid NOT NULL,
  event_type text NOT NULL,
  reason text,
  actor_id uuid,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX sla_events_ix_1 ON sla_events (objective_id, created_at);
CREATE INDEX sla_events_ix_2 ON sla_events (actor_id);

CREATE TABLE verification_challenges (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid,
  purpose session_kind NOT NULL,
  destination_lookup bytea NOT NULL,
  code_hmac bytea NOT NULL,
  expires_at timestamptz(6) NOT NULL,
  attempts integer NOT NULL DEFAULT 0,
  max_attempts integer NOT NULL DEFAULT 5,
  consumed_at timestamptz(6),
  invalidated_at timestamptz(6),
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT verification_challenges_challenge_scope CHECK (purpose IN ('REGISTRO','SEGUIMIENTO') AND (purpose = 'SEGUIMIENTO') = (complaint_id IS NOT NULL)),
  CONSTRAINT verification_challenges_challenge_attempts CHECK (attempts >= 0 AND attempts <= max_attempts AND max_attempts > 0 AND expires_at > created_at)
);
CREATE INDEX verification_challenges_ix_1 ON verification_challenges (destination_lookup, created_at);
CREATE INDEX verification_challenges_ix_2 ON verification_challenges (expires_at);
CREATE INDEX verification_challenges_ix_3 ON verification_challenges (complaint_id);

CREATE TABLE sessions (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  kind session_kind NOT NULL,
  token_hash bytea NOT NULL,
  user_id uuid,
  complaint_id uuid,
  destination_lookup bytea,
  authz_version integer,
  mfa_at timestamptz(6),
  expires_at timestamptz(6) NOT NULL,
  idle_expires_at timestamptz(6) NOT NULL,
  revoked_at timestamptz(6),
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT sessions_uq_1 UNIQUE (token_hash),
  CONSTRAINT sessions_session_scope CHECK ((kind = 'INTERNA' AND user_id IS NOT NULL AND complaint_id IS NULL AND authz_version IS NOT NULL AND mfa_at IS NOT NULL) OR (kind = 'SEGUIMIENTO' AND user_id IS NULL AND complaint_id IS NOT NULL AND destination_lookup IS NOT NULL) OR (kind = 'REGISTRO' AND user_id IS NULL AND complaint_id IS NULL AND destination_lookup IS NOT NULL)),
  CONSTRAINT sessions_session_dates CHECK (idle_expires_at <= expires_at AND expires_at > created_at)
);
CREATE INDEX sessions_ix_1 ON sessions (user_id, revoked_at);
CREATE INDEX sessions_ix_2 ON sessions (expires_at);
CREATE INDEX sessions_ix_3 ON sessions (complaint_id);

CREATE TABLE audit_events (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid,
  actor_kind actor_kind NOT NULL,
  actor_id uuid,
  external_actor_ref text,
  action text NOT NULL,
  entity_type text NOT NULL,
  entity_id uuid,
  correlation_id uuid NOT NULL,
  metadata jsonb NOT NULL,
  outcome text NOT NULL,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT audit_events_audit_actor CHECK ((actor_kind = 'INTERNO') = (actor_id IS NOT NULL))
);
CREATE INDEX audit_events_ix_1 ON audit_events (complaint_id, created_at, id);
CREATE INDEX audit_events_ix_2 ON audit_events (actor_id, created_at);
CREATE INDEX audit_events_ix_3 ON audit_events (correlation_id);

CREATE TABLE outbox_events (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid,
  event_type text NOT NULL,
  dedupe_key text NOT NULL,
  payload jsonb NOT NULL,
  dispatched_at timestamptz(6),
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT outbox_events_uq_1 UNIQUE (dedupe_key)
);
CREATE INDEX outbox_events_ix_1 ON outbox_events (complaint_id);

CREATE TABLE jobs (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  outbox_event_id uuid,
  kind text NOT NULL,
  dedupe_key text NOT NULL,
  payload jsonb NOT NULL,
  secret_cipher bytea,
  secret_expires_at timestamptz(6),
  status job_status NOT NULL DEFAULT 'PENDIENTE',
  available_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  lease_until timestamptz(6),
  lease_token uuid,
  attempts integer NOT NULL DEFAULT 0,
  max_attempts integer NOT NULL DEFAULT 5,
  last_error_code text,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT jobs_uq_1 UNIQUE (dedupe_key),
  CONSTRAINT jobs_job_attempts CHECK (attempts >= 0 AND attempts <= max_attempts AND max_attempts > 0),
  CONSTRAINT jobs_job_lease CHECK ((status = 'EJECUTANDO' AND lease_until IS NOT NULL AND lease_token IS NOT NULL) OR (status <> 'EJECUTANDO' AND lease_until IS NULL AND lease_token IS NULL)),
  CONSTRAINT jobs_job_secret CHECK ((secret_cipher IS NULL) = (secret_expires_at IS NULL))
);
CREATE INDEX jobs_ix_1 ON jobs (outbox_event_id);

CREATE TABLE notification_attempts (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL,
  attempt integer NOT NULL,
  status delivery_status NOT NULL,
  provider_ref text,
  error_code text,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT notification_attempts_notification_attempt CHECK (attempt > 0)
);
CREATE INDEX notification_attempts_ix_1 ON notification_attempts (job_id, attempt);

CREATE TABLE alerts (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  complaint_id uuid NOT NULL,
  objective_id uuid,
  kind text NOT NULL,
  dedupe_key text NOT NULL,
  ack_due_at timestamptz(6),
  acknowledged_at timestamptz(6),
  acknowledged_by_id uuid,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT alerts_uq_1 UNIQUE (dedupe_key),
  CONSTRAINT alerts_alert_ack CHECK ((acknowledged_at IS NULL) = (acknowledged_by_id IS NULL))
);
CREATE INDEX alerts_ix_1 ON alerts (complaint_id, acknowledged_at);
CREATE INDEX alerts_ix_2 ON alerts (complaint_id, objective_id);
CREATE INDEX alerts_ix_3 ON alerts (acknowledged_by_id);

CREATE TABLE idempotency_keys (
  id uuid NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  scope_hash bytea NOT NULL,
  operation text NOT NULL,
  key_hash bytea NOT NULL,
  request_hash bytea NOT NULL,
  complaint_id uuid,
  response_code integer,
  expires_at timestamptz(6) NOT NULL,
  created_at timestamptz(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT idempotency_keys_uq_1 UNIQUE (scope_hash, operation, key_hash)
);
CREATE INDEX idempotency_keys_ix_1 ON idempotency_keys (expires_at);
CREATE INDEX idempotency_keys_ix_2 ON idempotency_keys (complaint_id);

-- Relaciones (incluye FKs compuestas de pertenencia al mismo caso/sede).
ALTER TABLE services ADD CONSTRAINT services_fk_1 FOREIGN KEY (site_id) REFERENCES sites (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE areas ADD CONSTRAINT areas_fk_1 FOREIGN KEY (site_id) REFERENCES sites (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE role_permissions ADD CONSTRAINT role_permissions_fk_1 FOREIGN KEY (role_id) REFERENCES roles (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE role_permissions ADD CONSTRAINT role_permissions_fk_2 FOREIGN KEY (permission_id) REFERENCES permissions (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE user_roles ADD CONSTRAINT user_roles_fk_1 FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE user_roles ADD CONSTRAINT user_roles_fk_2 FOREIGN KEY (role_id) REFERENCES roles (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE user_area_memberships ADD CONSTRAINT user_area_memberships_fk_1 FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE user_area_memberships ADD CONSTRAINT user_area_memberships_fk_2 FOREIGN KEY (area_id) REFERENCES areas (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE user_site_scopes ADD CONSTRAINT user_site_scopes_fk_1 FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE user_site_scopes ADD CONSTRAINT user_site_scopes_fk_2 FOREIGN KEY (site_id) REFERENCES sites (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE reviewer_grants ADD CONSTRAINT reviewer_grants_fk_1 FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE reviewer_grants ADD CONSTRAINT reviewer_grants_fk_2 FOREIGN KEY (site_id) REFERENCES sites (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE complaints ADD CONSTRAINT complaints_fk_1 FOREIGN KEY (site_id) REFERENCES sites (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE complaints ADD CONSTRAINT complaints_fk_2 FOREIGN KEY (duplicate_of_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE claimants ADD CONSTRAINT claimants_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE affected_patients ADD CONSTRAINT affected_patients_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE complaint_events ADD CONSTRAINT complaint_events_fk_1 FOREIGN KEY (complaint_id, site_id) REFERENCES complaints (id, site_id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE complaint_events ADD CONSTRAINT complaint_events_fk_2 FOREIGN KEY (site_id, service_id) REFERENCES services (site_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE complaint_events ADD CONSTRAINT complaint_events_fk_3 FOREIGN KEY (suggested_category_id) REFERENCES categories (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE representation_grants ADD CONSTRAINT representation_grants_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE representation_grants ADD CONSTRAINT representation_grants_fk_2 FOREIGN KEY (reviewed_by_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE classifications ADD CONSTRAINT classifications_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE classifications ADD CONSTRAINT classifications_fk_2 FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE classifications ADD CONSTRAINT classifications_fk_3 FOREIGN KEY (classified_by_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE complaint_risks ADD CONSTRAINT complaint_risks_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE complaint_risks ADD CONSTRAINT complaint_risks_fk_2 FOREIGN KEY (marked_by_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE complaint_risks ADD CONSTRAINT complaint_risks_fk_3 FOREIGN KEY (cleared_by_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE assignments ADD CONSTRAINT assignments_fk_1 FOREIGN KEY (complaint_id, site_id) REFERENCES complaints (id, site_id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE assignments ADD CONSTRAINT assignments_fk_2 FOREIGN KEY (site_id, from_area_id) REFERENCES areas (site_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE assignments ADD CONSTRAINT assignments_fk_3 FOREIGN KEY (site_id, area_id) REFERENCES areas (site_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE assignments ADD CONSTRAINT assignments_fk_4 FOREIGN KEY (assignee_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE assignments ADD CONSTRAINT assignments_fk_5 FOREIGN KEY (assigned_by_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE area_reports ADD CONSTRAINT area_reports_fk_1 FOREIGN KEY (complaint_id, assignment_id) REFERENCES assignments (complaint_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE area_reports ADD CONSTRAINT area_reports_fk_2 FOREIGN KEY (author_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE internal_notes ADD CONSTRAINT internal_notes_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE internal_notes ADD CONSTRAINT internal_notes_fk_2 FOREIGN KEY (author_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE public_messages ADD CONSTRAINT public_messages_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE public_messages ADD CONSTRAINT public_messages_fk_2 FOREIGN KEY (author_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE information_requests ADD CONSTRAINT information_requests_fk_1 FOREIGN KEY (complaint_id, message_id) REFERENCES public_messages (complaint_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE information_requests ADD CONSTRAINT information_requests_fk_2 FOREIGN KEY (complaint_id, response_message_id) REFERENCES public_messages (complaint_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE response_versions ADD CONSTRAINT response_versions_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE response_versions ADD CONSTRAINT response_versions_fk_2 FOREIGN KEY (author_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE response_versions ADD CONSTRAINT response_versions_fk_3 FOREIGN KEY (published_by_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE closure_proposals ADD CONSTRAINT closure_proposals_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE closure_proposals ADD CONSTRAINT closure_proposals_fk_2 FOREIGN KEY (complaint_id, response_version_id) REFERENCES response_versions (complaint_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE closure_proposals ADD CONSTRAINT closure_proposals_fk_3 FOREIGN KEY (author_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE approvals ADD CONSTRAINT approvals_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE approvals ADD CONSTRAINT approvals_fk_2 FOREIGN KEY (complaint_id, response_version_id) REFERENCES response_versions (complaint_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE approvals ADD CONSTRAINT approvals_fk_3 FOREIGN KEY (complaint_id, closure_proposal_id) REFERENCES closure_proposals (complaint_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE approvals ADD CONSTRAINT approvals_fk_4 FOREIGN KEY (reviewer_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE resolutions ADD CONSTRAINT resolutions_fk_1 FOREIGN KEY (complaint_id, closure_proposal_id) REFERENCES closure_proposals (complaint_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE resolutions ADD CONSTRAINT resolutions_fk_2 FOREIGN KEY (closed_by_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE attachments ADD CONSTRAINT attachments_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE attachments ADD CONSTRAINT attachments_fk_2 FOREIGN KEY (upload_session_id) REFERENCES sessions (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE attachments ADD CONSTRAINT attachments_fk_3 FOREIGN KEY (complaint_id, representation_grant_id) REFERENCES representation_grants (complaint_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE attachments ADD CONSTRAINT attachments_fk_4 FOREIGN KEY (uploaded_by_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE attachment_grants ADD CONSTRAINT attachment_grants_fk_1 FOREIGN KEY (complaint_id, attachment_id) REFERENCES attachments (complaint_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE attachment_grants ADD CONSTRAINT attachment_grants_fk_2 FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE attachment_grants ADD CONSTRAINT attachment_grants_fk_3 FOREIGN KEY (granted_by_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE calendar_windows ADD CONSTRAINT calendar_windows_fk_1 FOREIGN KEY (calendar_id) REFERENCES business_calendars (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE calendar_holidays ADD CONSTRAINT calendar_holidays_fk_1 FOREIGN KEY (calendar_id) REFERENCES business_calendars (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE sla_policies ADD CONSTRAINT sla_policies_fk_1 FOREIGN KEY (calendar_id) REFERENCES business_calendars (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE sla_objectives ADD CONSTRAINT sla_objectives_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE sla_objectives ADD CONSTRAINT sla_objectives_fk_2 FOREIGN KEY (policy_id) REFERENCES sla_policies (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE sla_events ADD CONSTRAINT sla_events_fk_1 FOREIGN KEY (objective_id) REFERENCES sla_objectives (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE sla_events ADD CONSTRAINT sla_events_fk_2 FOREIGN KEY (actor_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE verification_challenges ADD CONSTRAINT verification_challenges_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE sessions ADD CONSTRAINT sessions_fk_1 FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE sessions ADD CONSTRAINT sessions_fk_2 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE audit_events ADD CONSTRAINT audit_events_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE audit_events ADD CONSTRAINT audit_events_fk_2 FOREIGN KEY (actor_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE outbox_events ADD CONSTRAINT outbox_events_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE jobs ADD CONSTRAINT jobs_fk_1 FOREIGN KEY (outbox_event_id) REFERENCES outbox_events (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE notification_attempts ADD CONSTRAINT notification_attempts_fk_1 FOREIGN KEY (job_id) REFERENCES jobs (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE alerts ADD CONSTRAINT alerts_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE alerts ADD CONSTRAINT alerts_fk_2 FOREIGN KEY (complaint_id, objective_id) REFERENCES sla_objectives (complaint_id, id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE alerts ADD CONSTRAINT alerts_fk_3 FOREIGN KEY (acknowledged_by_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE idempotency_keys ADD CONSTRAINT idempotency_keys_fk_1 FOREIGN KEY (complaint_id) REFERENCES complaints (id) ON DELETE RESTRICT ON UPDATE RESTRICT;

-- Invariantes que exceden el subconjunto portátil de Prisma.
CREATE UNIQUE INDEX classifications_one_current ON classifications (complaint_id) WHERE ended_at IS NULL;
CREATE UNIQUE INDEX assignments_one_current ON assignments (complaint_id) WHERE ended_at IS NULL;
CREATE UNIQUE INDEX risks_one_current ON complaint_risks (complaint_id, flag) WHERE cleared_at IS NULL;
CREATE UNIQUE INDEX sla_policies_one_current ON sla_policies (priority, kind) WHERE retired_at IS NULL;
CREATE UNIQUE INDEX sla_objectives_one_current ON sla_objectives (complaint_id, kind, cycle) WHERE superseded_at IS NULL AND cancelled_at IS NULL;
CREATE INDEX sla_due_pending ON sla_objectives (due_at, id) WHERE met_at IS NULL AND superseded_at IS NULL AND cancelled_at IS NULL;
CREATE INDEX jobs_ready ON jobs (available_at, id) WHERE status = 'PENDIENTE';
CREATE INDEX jobs_expired_lease ON jobs (lease_until, id) WHERE status = 'EJECUTANDO';
CREATE INDEX outbox_pending ON outbox_events (created_at, id) WHERE dispatched_at IS NULL;
CREATE INDEX alerts_pending_ack ON alerts (ack_due_at, id) WHERE acknowledged_at IS NULL;
CREATE INDEX approvals_response_lookup ON approvals (response_version_id, scope, created_at DESC, id DESC) WHERE response_version_id IS NOT NULL;
CREATE INDEX approvals_closure_lookup ON approvals (closure_proposal_id, scope, created_at DESC, id DESC) WHERE closure_proposal_id IS NOT NULL;

CREATE FUNCTION deny_history_mutation() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'Historical record is immutable in ordinary operation' USING ERRCODE = '23514';
END; $$;
DO $$ DECLARE tab text; BEGIN
  FOREACH tab IN ARRAY ARRAY['complaint_events','area_reports','internal_notes','public_messages','approvals','closure_proposals','resolutions','sla_events','audit_events','notification_attempts'] LOOP
    EXECUTE format('CREATE TRIGGER immutable_history BEFORE UPDATE OR DELETE ON %I FOR EACH ROW EXECUTE FUNCTION deny_history_mutation()', tab);
  END LOOP;
END; $$;

-- Solo se permite finalizar una clasificación; nunca reescribir su contenido.
CREATE FUNCTION classification_history_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN RAISE EXCEPTION 'Classification history cannot be deleted'; END IF;
  IF OLD.ended_at IS NOT NULL OR NEW.ended_at IS NULL OR
    (to_jsonb(NEW) - 'ended_at') IS DISTINCT FROM (to_jsonb(OLD) - 'ended_at') THEN
    RAISE EXCEPTION 'Classification can only be superseded';
  END IF;
  RETURN NEW;
END; $$;
CREATE TRIGGER classification_immutable BEFORE UPDATE OR DELETE ON classifications FOR EACH ROW EXECUTE FUNCTION classification_history_guard();

-- Versiones de respuesta insert-only, salvo los dos campos de publicación inicial.
CREATE FUNCTION response_history_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN RAISE EXCEPTION 'Response version cannot be deleted'; END IF;
  IF TG_OP = 'INSERT' THEN
    IF NEW.published_at IS NOT NULL THEN RAISE EXCEPTION 'Insert response as draft'; END IF;
    RETURN NEW;
  END IF;
  IF OLD.published_at IS NOT NULL OR NEW.published_at IS NULL OR
    (to_jsonb(NEW) - ARRAY['published_at','published_by_id']) IS DISTINCT FROM
    (to_jsonb(OLD) - ARRAY['published_at','published_by_id']) THEN
    RAISE EXCEPTION 'Create a new immutable response version instead';
  END IF;
  RETURN NEW;
END; $$;
CREATE TRIGGER response_immutable BEFORE INSERT OR UPDATE OR DELETE ON response_versions FOR EACH ROW EXECUTE FUNCTION response_history_guard();

-- Transiciones mínimas; los comandos de dominio completan autorización, aprobación y auditoría.
CREATE FUNCTION complaint_transition_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.status <> 'NUEVO' OR NEW.version <> 1 OR NEW.review_revision <> 1 THEN RAISE EXCEPTION 'Invalid initial state'; END IF;
    RETURN NEW;
  END IF;
  IF NEW.number IS DISTINCT FROM OLD.number OR NEW.received_at IS DISTINCT FROM OLD.received_at OR NEW.site_id IS DISTINCT FROM OLD.site_id OR NEW.id IS DISTINCT FROM OLD.id THEN
    RAISE EXCEPTION 'Immutable complaint identity';
  END IF;
  IF NEW.version <> OLD.version + 1 OR NEW.review_revision NOT BETWEEN OLD.review_revision AND OLD.review_revision + 1 THEN
    RAISE EXCEPTION 'Invalid aggregate version';
  END IF;
  IF NEW.status = OLD.status THEN RETURN NEW; END IF;
  IF NOT (
    (OLD.status = 'NUEVO' AND NEW.status = 'EN_REVISION') OR
    (OLD.status = 'EN_REVISION' AND NEW.status IN ('DERIVADO','PENDIENTE_INFORMACION','RECHAZADO')) OR
    (OLD.status = 'DERIVADO' AND NEW.status IN ('EN_GESTION','EN_REVISION')) OR
    (OLD.status = 'EN_GESTION' AND NEW.status IN ('RESPONDIDO','PENDIENTE_INFORMACION','EN_REVISION')) OR
    (OLD.status = 'PENDIENTE_INFORMACION' AND (NEW.status = OLD.resume_status OR NEW.status = 'CERRADO')) OR
    (OLD.status = 'RESPONDIDO' AND NEW.status = 'CERRADO')
  ) THEN RAISE EXCEPTION 'Illegal complaint transition: % -> %', OLD.status, NEW.status; END IF;
  IF NEW.status = 'PENDIENTE_INFORMACION' AND NEW.resume_status IS DISTINCT FROM OLD.status THEN RAISE EXCEPTION 'Invalid resume state'; END IF;
  IF NEW.status = 'DERIVADO' AND (NOT EXISTS (SELECT 1 FROM classifications WHERE complaint_id=NEW.id AND ended_at IS NULL) OR NOT EXISTS (SELECT 1 FROM assignments WHERE complaint_id=NEW.id AND ended_at IS NULL)) THEN RAISE EXCEPTION 'Classification and assignment required'; END IF;
  IF NEW.status = 'EN_GESTION' AND NOT EXISTS (SELECT 1 FROM assignments WHERE complaint_id=NEW.id AND ended_at IS NULL AND status='ACEPTADA') THEN RAISE EXCEPTION 'Accepted assignment required'; END IF;
  IF NEW.status = 'RESPONDIDO' AND NOT EXISTS (SELECT 1 FROM response_versions WHERE complaint_id=NEW.id AND published_at IS NOT NULL AND review_revision=NEW.review_revision) THEN RAISE EXCEPTION 'Published response required'; END IF;
  IF NEW.status = 'CERRADO' AND NOT EXISTS (SELECT 1 FROM resolutions WHERE complaint_id=NEW.id AND closed_at=NEW.closed_at) THEN RAISE EXCEPTION 'Resolution required'; END IF;
  RETURN NEW;
END; $$;
CREATE TRIGGER complaint_transition BEFORE INSERT OR UPDATE ON complaints FOR EACH ROW EXECUTE FUNCTION complaint_transition_guard();

-- La resolución debe referirse a una propuesta vigente y, salvo excepción, a una respuesta publicada.
CREATE FUNCTION resolution_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE cp closure_proposals%ROWTYPE; current_revision integer;
BEGIN
  SELECT review_revision INTO current_revision FROM complaints WHERE id=NEW.complaint_id FOR UPDATE;
  SELECT * INTO cp FROM closure_proposals WHERE id=NEW.closure_proposal_id AND complaint_id=NEW.complaint_id;
  IF NOT FOUND OR cp.review_revision <> current_revision THEN RAISE EXCEPTION 'Stale closure proposal'; END IF;
  IF cp.response_version_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM response_versions WHERE id=cp.response_version_id AND complaint_id=NEW.complaint_id AND published_at IS NOT NULL) THEN RAISE EXCEPTION 'Referenced response not published'; END IF;
  RETURN NEW;
END; $$;
CREATE TRIGGER resolution_requires_proposal BEFORE INSERT ON resolutions FOR EACH ROW EXECUTE FUNCTION resolution_guard();

-- Comprobar al COMMIT que el alta atómica contiene datos mínimos.
CREATE FUNCTION complaint_required_children() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM claimants WHERE complaint_id=NEW.id) OR NOT EXISTS (SELECT 1 FROM complaint_events WHERE complaint_id=NEW.id) OR NOT EXISTS (SELECT 1 FROM classifications WHERE complaint_id=NEW.id AND ended_at IS NULL) THEN
    RAISE EXCEPTION 'Complaint requires claimant, original event and initial classification';
  END IF;
  IF EXISTS (SELECT 1 FROM claimants WHERE complaint_id=NEW.id AND relationship <> 'PACIENTE') AND NOT EXISTS (SELECT 1 FROM affected_patients WHERE complaint_id=NEW.id) THEN RAISE EXCEPTION 'Affected patient required'; END IF;
  RETURN NULL;
END; $$;
CREATE CONSTRAINT TRIGGER complaint_children AFTER INSERT ON complaints DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION complaint_required_children();

-- Vista operacional; sin PII. Filtrar permisos antes de agregar; no exponer directamente.
CREATE VIEW complaint_queue AS
SELECT c.id,c.number,c.site_id,c.status,c.received_at,c.version,
  cl.category_id,cl.priority,cl.sensitivity,a.area_id,a.assignee_id,
  EXISTS (SELECT 1 FROM sla_objectives s WHERE s.complaint_id=c.id AND s.met_at IS NULL AND s.superseded_at IS NULL AND s.cancelled_at IS NULL AND s.due_at < CURRENT_TIMESTAMP AND c.status NOT IN ('CERRADO','RECHAZADO')) AS overdue
FROM complaints c
LEFT JOIN classifications cl ON cl.complaint_id=c.id AND cl.ended_at IS NULL
LEFT JOIN assignments a ON a.complaint_id=c.id AND a.ended_at IS NULL;
-- Defensa adicional de aprobación; la autorización de objeto y política institucional
-- completas siguen siendo responsabilidad de los comandos del dominio.
CREATE FUNCTION required_review_scopes(case_id uuid, exception_close boolean DEFAULT false)
RETURNS SETOF review_scope LANGUAGE sql STABLE AS $$
  SELECT DISTINCT scope FROM (
    SELECT 'CALIDAD'::review_scope AS scope WHERE exception_close OR EXISTS (
      SELECT 1 FROM classifications WHERE complaint_id=case_id AND ended_at IS NULL
        AND (priority='CRITICA' OR sensitivity IN ('SENSIBLE','CRITICA')))
    UNION ALL SELECT 'CALIDAD'::review_scope FROM complaint_risks WHERE complaint_id=case_id AND cleared_at IS NULL
    UNION ALL SELECT 'LEGAL'::review_scope FROM complaint_risks WHERE complaint_id=case_id AND cleared_at IS NULL AND flag IN ('LEGAL','MALA_PRAXIS')
    UNION ALL SELECT 'CLINICA'::review_scope FROM complaint_risks WHERE complaint_id=case_id AND cleared_at IS NULL AND flag IN ('RIESGO_ACTUAL','SEGURIDAD_PACIENTE','MALA_PRAXIS','EVENTO_ADVERSO')
    UNION ALL SELECT 'PRIVACIDAD'::review_scope FROM complaint_risks WHERE complaint_id=case_id AND cleared_at IS NULL AND flag='PRIVACIDAD'
    UNION ALL SELECT 'RRHH'::review_scope FROM complaint_risks WHERE complaint_id=case_id AND cleared_at IS NULL AND flag='DISCRIMINACION_ACOSO'
  ) scopes;
$$;
CREATE FUNCTION check_review_decisions(case_id uuid, target_id uuid, target_kind approval_target, revision integer, author uuid, exception_close boolean DEFAULT false)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE required_scope review_scope; last_decision approvals%ROWTYPE; case_site uuid;
BEGIN
  SELECT site_id INTO case_site FROM complaints WHERE id=case_id;
  FOR required_scope IN SELECT required_review_scopes(case_id,exception_close) LOOP
    SELECT * INTO last_decision FROM approvals a WHERE a.complaint_id=case_id AND a.target=target_kind AND a.review_revision=revision AND a.scope=required_scope AND
      (CASE WHEN target_kind='RESPUESTA' THEN a.response_version_id ELSE a.closure_proposal_id END)=target_id ORDER BY a.created_at DESC,a.id DESC LIMIT 1;
    IF NOT FOUND OR last_decision.decision <> 'APROBADA' OR last_decision.reviewer_id=author OR NOT EXISTS (
      SELECT 1 FROM reviewer_grants g JOIN users u ON u.id=g.user_id WHERE g.user_id=last_decision.reviewer_id AND g.site_id=case_site AND g.scope=required_scope AND g.active AND u.active
    ) THEN RAISE EXCEPTION 'Missing valid approval for scope %',required_scope; END IF;
  END LOOP;
END; $$;
CREATE FUNCTION approval_insert_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE c complaints%ROWTYPE; source_revision integer; source_author uuid;
BEGIN
  SELECT * INTO c FROM complaints WHERE id=NEW.complaint_id FOR UPDATE;
  IF NEW.target='RESPUESTA' THEN
    SELECT review_revision,author_id INTO source_revision,source_author FROM response_versions WHERE id=NEW.response_version_id AND complaint_id=c.id AND published_at IS NULL;
  ELSE
    SELECT review_revision,author_id INTO source_revision,source_author FROM closure_proposals WHERE id=NEW.closure_proposal_id AND complaint_id=c.id;
  END IF;
  IF NOT FOUND OR source_revision <> c.review_revision OR NEW.review_revision <> c.review_revision OR source_author=NEW.reviewer_id THEN RAISE EXCEPTION 'Stale or self approval'; END IF;
  IF NOT EXISTS (SELECT 1 FROM reviewer_grants g JOIN users u ON u.id=g.user_id WHERE g.user_id=NEW.reviewer_id AND g.site_id=c.site_id AND g.scope=NEW.scope AND g.active AND u.active) THEN RAISE EXCEPTION 'Reviewer not authorized for scope'; END IF;
  RETURN NEW;
END; $$;
CREATE TRIGGER approval_authorized BEFORE INSERT ON approvals FOR EACH ROW EXECUTE FUNCTION approval_insert_guard();
CREATE FUNCTION response_publish_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE c complaints%ROWTYPE;
BEGIN
  SELECT * INTO c FROM complaints WHERE id=NEW.complaint_id FOR UPDATE;
  IF c.status <> 'EN_GESTION' OR NEW.review_revision <> c.review_revision THEN RAISE EXCEPTION 'Invalid publication state or stale review'; END IF;
  PERFORM check_review_decisions(c.id,NEW.id,'RESPUESTA',NEW.review_revision,NEW.author_id,false);
  RETURN NEW;
END; $$;
CREATE TRIGGER response_publish_approval BEFORE UPDATE ON response_versions FOR EACH ROW WHEN (NEW.published_at IS NOT NULL) EXECUTE FUNCTION response_publish_guard();
CREATE FUNCTION closure_approval_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE c complaints%ROWTYPE; cp closure_proposals%ROWTYPE;
BEGIN
  SELECT * INTO c FROM complaints WHERE id=NEW.complaint_id FOR UPDATE;
  SELECT * INTO cp FROM closure_proposals WHERE id=NEW.closure_proposal_id AND complaint_id=c.id;
  IF NOT FOUND OR c.status NOT IN ('RESPONDIDO','PENDIENTE_INFORMACION') OR cp.review_revision <> c.review_revision THEN RAISE EXCEPTION 'Invalid closure state or stale review'; END IF;
  IF c.status='PENDIENTE_INFORMACION' AND (cp.close_type <> 'SIN_RESPUESTA' OR cp.exception_reason IS NULL) THEN RAISE EXCEPTION 'Pending-information closure requires authorized exception'; END IF;
  PERFORM check_review_decisions(c.id,cp.id,'CIERRE',cp.review_revision,cp.author_id,cp.response_version_id IS NULL OR c.status='PENDIENTE_INFORMACION');
  RETURN NEW;
END; $$;
CREATE TRIGGER closure_approval BEFORE INSERT ON resolutions FOR EACH ROW EXECUTE FUNCTION closure_approval_guard();

COMMIT;
