# Diccionario de datos físico

44 tablas · 22 enums. Los campos `id` son UUID generados por PostgreSQL. `created_at` es fecha técnica de creación. `*_cipher` guarda ciphertext autenticado con versión de clave (no texto claro); `*_lookup` / `*_hash` guardan bytes de HMAC o hash según propósito. Campos `text` clínicos protegidos por permisos y cifrado de almacenamiento.

## `sites` — Site
Sedes institucionales

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `code` | `text` | No | — | — |
| `name` | `text` | No | — | — |
| `active` | `boolean` | No | `true` | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (code).

## `services` — Service
Servicios de una sede

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `site_id` | `uuid` | No | — | sites.id |
| `code` | `text` | No | — | — |
| `name` | `text` | No | — | — |
| `active` | `boolean` | No | `true` | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (site_id, code); (site_id, id).

## `areas` — Area
Áreas responsables, restringidas por sede

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `site_id` | `uuid` | No | — | sites.id |
| `code` | `text` | No | — | — |
| `name` | `text` | No | — | — |
| `active` | `boolean` | No | `true` | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (site_id, code); (site_id, id).

## `categories` — Category
Catálogo de categorías y prioridad inicial

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `code` | `text` | No | — | — |
| `name` | `text` | No | — | — |
| `base_priority` | `priority` | No | — | — |
| `active` | `boolean` | No | `true` | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (code).

## `users` — User
Identidades internas aprovisionadas

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `issuer` | `text` | No | — | — |
| `subject` | `text` | No | — | — |
| `display_name` | `text` | No | — | — |
| `email` | `text` | No | — | — |
| `active` | `boolean` | No | `true` | — |
| `authz_version` | `integer` | No | `1` | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (issuer, subject).

Restricciones: `authz_positive`.

## `roles` — Role
Roles internos estables

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `code` | `text` | No | — | — |
| `name` | `text` | No | — | — |
| `active` | `boolean` | No | `true` | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (code).

## `permissions` — Permission
Capacidades de aplicación

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `code` | `text` | No | — | — |
| `description` | `text` | No | — | — |

Unicidad: (code).

## `role_permissions` — RolePermission
Capacidad asignada al rol

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `role_id` | `uuid` | No | — | roles.id |
| `permission_id` | `uuid` | No | — | permissions.id |

Unicidad: (role_id, permission_id).

Índices B-tree: (permission_id).

## `user_roles` — UserRole
Rol de usuario, con ámbito evaluado aparte

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `user_id` | `uuid` | No | — | users.id |
| `role_id` | `uuid` | No | — | roles.id |
| `active` | `boolean` | No | `true` | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (user_id, role_id).

Índices B-tree: (role_id).

## `user_area_memberships` — UserAreaMembership
Áreas autorizadas de usuario

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `user_id` | `uuid` | No | — | users.id |
| `area_id` | `uuid` | No | — | areas.id |
| `active` | `boolean` | No | `true` | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (user_id, area_id).

Índices B-tree: (area_id).

## `user_site_scopes` — UserSiteScope
Ámbito explícito para supervisor y auditor

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `user_id` | `uuid` | No | — | users.id |
| `site_id` | `uuid` | No | — | sites.id |
| `active` | `boolean` | No | `true` | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (user_id, site_id).

Índices B-tree: (site_id).

## `reviewer_grants` — ReviewerGrant
Capacidad especializada por sede

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `user_id` | `uuid` | No | — | users.id |
| `site_id` | `uuid` | No | — | sites.id |
| `scope` | `review_scope` | No | — | — |
| `active` | `boolean` | No | `true` | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (user_id, site_id, scope).

Índices B-tree: (site_id).

## `complaints` — Complaint
Agregado raíz y estado vigente

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `number` | `text` | No | — | — |
| `site_id` | `uuid` | No | — | sites.id |
| `status` | `complaint_status` | No | `NUEVO` | — |
| `version` | `integer` | No | `1` | — |
| `review_revision` | `integer` | No | `1` | — |
| `received_at` | `timestamptz(6)` | No | `now` | — |
| `updated_at` | `timestamptz(6)` | No | `now` | — |
| `closed_at` | `timestamptz(6)` | Sí | — | — |
| `rejected_at` | `timestamptz(6)` | Sí | — | — |
| `rejection_reason` | `text` | Sí | — | — |
| `duplicate_of_id` | `uuid` | Sí | — | complaints.id |
| `resume_status` | `complaint_status` | Sí | — | — |

Unicidad: (number); (id, site_id).

Índices B-tree: (site_id, status, received_at, id); (status, received_at, id); (duplicate_of_id).

Restricciones: `number_format`; `positive_versions`; `terminal_dates`; `reject_reason`; `not_self_duplicate`; `resume_state`.

## `claimants` — Claimant
Identidad y contacto por reclamo, no maestro

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id |
| `full_name` | `text` | No | — | — |
| `document_cipher` | `bytea` | No | — | — |
| `email_cipher` | `bytea` | No | — | — |
| `email_lookup` | `bytea` | No | — | — |
| `phone_cipher` | `bytea` | No | — | — |
| `relationship` | `relationship` | No | — | — |
| `email_verified_at` | `timestamptz(6)` | Sí | — | — |
| `privacy_notice_version` | `text` | No | — | — |
| `privacy_ack_at` | `timestamptz(6)` | No | — | — |

Unicidad: (complaint_id).

## `affected_patients` — AffectedPatient
Paciente distinto del reclamante, mínimo necesario

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id |
| `full_name_cipher` | `bytea` | No | — | — |
| `document_cipher` | `bytea` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (complaint_id).

## `complaint_events` — ComplaintEvent
Hecho y texto original inmutable

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id |
| `site_id` | `uuid` | No | — | complaints.site_id, services.site_id |
| `service_id` | `uuid` | No | — | services.id |
| `suggested_category_id` | `uuid` | No | — | categories.id |
| `event_date` | `date` | No | — | — |
| `approximate` | `boolean` | No | `false` | — |
| `professional_cipher` | `bytea` | Sí | — | — |
| `description` | `text` | No | — | — |
| `expected_outcome` | `text` | Sí | — | — |
| `current_risk` | `boolean` | No | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (complaint_id).

Índices B-tree: (complaint_id, site_id); (site_id, service_id); (suggested_category_id).

Restricciones: `description_nonempty`.

## `representation_grants` — RepresentationGrant
Validación institucional del acceso a terceros

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id |
| `status` | `representation_status` | No | `PENDIENTE` | — |
| `scopes` | `jsonb` | No | — | — |
| `reviewed_by_id` | `uuid` | Sí | — | users.id |
| `reviewed_at` | `timestamptz(6)` | Sí | — | — |
| `expires_at` | `timestamptz(6)` | Sí | — | — |
| `reason` | `text` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (complaint_id, id).

Índices B-tree: (complaint_id, status); (reviewed_by_id).

Restricciones: `validated_reviewer`.

## `classifications` — Classification
Versiones de categoría, prioridad y sensibilidad

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id |
| `category_id` | `uuid` | No | — | categories.id |
| `priority` | `priority` | No | — | — |
| `sensitivity` | `sensitivity` | No | — | — |
| `revision` | `integer` | No | — | — |
| `classified_by_id` | `uuid` | Sí | — | users.id |
| `reason` | `text` | No | — | — |
| `ended_at` | `timestamptz(6)` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (complaint_id, revision).

Índices B-tree: (priority, ended_at); (category_id, ended_at); (classified_by_id).

Restricciones: `revision_positive`; `classification_period`.

## `complaint_risks` — ComplaintRisk
Marcadores independientes de categoría

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id |
| `flag` | `risk_flag` | No | — | — |
| `marked_by_id` | `uuid` | Sí | — | users.id |
| `reason` | `text` | No | — | — |
| `cleared_at` | `timestamptz(6)` | Sí | — | — |
| `cleared_by_id` | `uuid` | Sí | — | users.id |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Índices B-tree: (complaint_id, flag); (marked_by_id); (cleared_by_id).

Restricciones: `clear_actor`.

## `assignments` — Assignment
Derivación y responsable operativo vigente

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id |
| `site_id` | `uuid` | No | — | complaints.site_id, areas.site_id, areas.site_id |
| `from_area_id` | `uuid` | Sí | — | areas.id |
| `area_id` | `uuid` | No | — | areas.id |
| `assignee_id` | `uuid` | Sí | — | users.id |
| `assigned_by_id` | `uuid` | No | — | users.id |
| `reason` | `text` | No | — | — |
| `status` | `assignment_status` | No | `PENDIENTE` | — |
| `due_at` | `timestamptz(6)` | No | — | — |
| `accepted_at` | `timestamptz(6)` | Sí | — | — |
| `ended_at` | `timestamptz(6)` | Sí | — | — |
| `end_reason` | `text` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (complaint_id, id).

Índices B-tree: (area_id, ended_at, due_at); (assignee_id, ended_at); (complaint_id, site_id); (site_id, from_area_id); (site_id, area_id); (assigned_by_id).

Restricciones: `assignment_end`; `accepted_date`; `end_reason`.

## `area_reports` — AreaReport
Informe interno de investigación

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | assignments.complaint_id |
| `assignment_id` | `uuid` | No | — | assignments.id |
| `author_id` | `uuid` | No | — | users.id |
| `body` | `text` | No | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Índices B-tree: (complaint_id, created_at); (complaint_id, assignment_id); (author_id).

## `internal_notes` — InternalNote
Notas internas nunca expuestas automáticamente

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id |
| `author_id` | `uuid` | No | — | users.id |
| `body` | `text` | No | — | — |
| `sensitivity` | `sensitivity` | No | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Índices B-tree: (complaint_id, created_at); (author_id).

## `public_messages` — PublicMessage
Comunicación pública aprobada o ingresada por usuario

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id |
| `kind` | `message_kind` | No | — | — |
| `actor_kind` | `actor_kind` | No | — | — |
| `author_id` | `uuid` | Sí | — | users.id |
| `body` | `text` | No | — | — |
| `substantive` | `boolean` | No | `false` | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (complaint_id, id).

Índices B-tree: (complaint_id, created_at); (author_id).

Restricciones: `message_actor`; `substantive_actor`.

## `information_requests` — InformationRequest
Solicitud de información P1

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | public_messages.complaint_id, public_messages.complaint_id |
| `message_id` | `uuid` | No | — | public_messages.id |
| `response_message_id` | `uuid` | Sí | — | public_messages.id |
| `status` | `request_status` | No | `ABIERTA` | — |
| `due_at` | `timestamptz(6)` | No | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (message_id).

Índices B-tree: (complaint_id, status); (complaint_id, message_id); (complaint_id, response_message_id).

Restricciones: `request_response`.

## `response_versions` — ResponseVersion
Texto de respuesta versionado; publicar sin editar contenido

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id |
| `revision` | `integer` | No | — | — |
| `review_revision` | `integer` | No | — | — |
| `author_id` | `uuid` | No | — | users.id |
| `body` | `text` | No | — | — |
| `content_hash` | `bytea` | No | — | — |
| `published_at` | `timestamptz(6)` | Sí | — | — |
| `published_by_id` | `uuid` | Sí | — | users.id |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (complaint_id, revision); (complaint_id, id).

Índices B-tree: (complaint_id, published_at); (author_id); (published_by_id).

Restricciones: `response_revision`; `published_pair`.

## `closure_proposals` — ClosureProposal
Propuesta inmutable de cierre y alcance de revisión

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id, response_versions.complaint_id |
| `review_revision` | `integer` | No | — | — |
| `response_version_id` | `uuid` | Sí | — | response_versions.id |
| `author_id` | `uuid` | No | — | users.id |
| `close_type` | `close_type` | No | — | — |
| `cause` | `text` | No | — | — |
| `resolution` | `text` | No | — | — |
| `action_taken` | `text` | Sí | — | — |
| `exception_reason` | `text` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (complaint_id, id).

Índices B-tree: (complaint_id, response_version_id); (author_id).

Restricciones: `close_content`; `close_exception`.

## `approvals` — Approval
Decisión especializada sobre versión o propuesta de cierre

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id, response_versions.complaint_id, closure_proposals.complaint_id |
| `target` | `approval_target` | No | — | — |
| `response_version_id` | `uuid` | Sí | — | response_versions.id |
| `closure_proposal_id` | `uuid` | Sí | — | closure_proposals.id |
| `review_revision` | `integer` | No | — | — |
| `scope` | `review_scope` | No | — | — |
| `reviewer_id` | `uuid` | No | — | users.id |
| `decision` | `decision` | No | — | — |
| `reason` | `text` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Índices B-tree: (complaint_id, review_revision, created_at); (complaint_id, response_version_id); (complaint_id, closure_proposal_id); (reviewer_id).

Restricciones: `approval_target`; `approval_reason`.

## `resolutions` — Resolution
Cierre efectivo e inmutable, P0/P1 sin reapertura

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | closure_proposals.complaint_id |
| `closure_proposal_id` | `uuid` | No | — | closure_proposals.id |
| `closed_by_id` | `uuid` | No | — | users.id |
| `closed_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (complaint_id).

Índices B-tree: (complaint_id, closure_proposal_id); (closed_by_id).

## `attachments` — Attachment
Metadatos del objeto privado y resultado de escaneo

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | Sí | — | complaints.id, representation_grants.complaint_id |
| `upload_session_id` | `uuid` | Sí | — | sessions.id |
| `representation_grant_id` | `uuid` | Sí | — | representation_grants.id |
| `storage_key` | `text` | No | — | — |
| `original_name_cipher` | `bytea` | No | — | — |
| `media_type` | `text` | No | — | — |
| `size_bytes` | `bigint` | No | — | — |
| `sha256` | `bytea` | Sí | — | — |
| `scan_status` | `scan_status` | No | `CUARENTENA` | — |
| `kind` | `attachment_kind` | No | — | — |
| `visibility` | `visibility` | No | `RESTRINGIDA` | — |
| `uploaded_by_id` | `uuid` | Sí | — | users.id |
| `scanned_at` | `timestamptz(6)` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (storage_key); (complaint_id, id).

Índices B-tree: (complaint_id, scan_status); (upload_session_id); (complaint_id, representation_grant_id); (uploaded_by_id).

Restricciones: `attachment_size`; `representation_case`; `attachment_owner`; `clean_scan`.

## `attachment_grants` — AttachmentGrant
Acceso explícito al adjunto restringido

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | attachments.complaint_id |
| `attachment_id` | `uuid` | No | — | attachments.id |
| `user_id` | `uuid` | No | — | users.id |
| `granted_by_id` | `uuid` | No | — | users.id |
| `expires_at` | `timestamptz(6)` | Sí | — | — |
| `revoked_at` | `timestamptz(6)` | Sí | — | — |
| `reason` | `text` | No | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Índices B-tree: (attachment_id, user_id, revoked_at); (complaint_id, attachment_id); (user_id); (granted_by_id).

## `business_calendars` — BusinessCalendar
Calendario versionado con zona horaria

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `code` | `text` | No | — | — |
| `revision` | `integer` | No | — | — |
| `timezone` | `text` | No | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (code, revision).

Restricciones: `calendar_revision`.

## `calendar_windows` — CalendarWindow
Tramos de trabajo local: minutos desde medianoche

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `calendar_id` | `uuid` | No | — | business_calendars.id |
| `weekday` | `integer` | No | — | — |
| `start_minute` | `integer` | No | — | — |
| `end_minute` | `integer` | No | — | — |

Unicidad: (calendar_id, weekday, start_minute).

Restricciones: `window_bounds`.

## `calendar_holidays` — CalendarHoliday
Feriados del calendario

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `calendar_id` | `uuid` | No | — | business_calendars.id |
| `holiday_date` | `date` | No | — | — |
| `name` | `text` | No | — | — |

Unicidad: (calendar_id, holiday_date).

## `sla_policies` — SlaPolicy
Política por prioridad y tipo de objetivo

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `priority` | `priority` | No | — | — |
| `kind` | `sla_kind` | No | — | — |
| `revision` | `integer` | No | — | — |
| `amount` | `integer` | No | — | — |
| `unit` | `time_unit` | No | — | — |
| `calendar_id` | `uuid` | Sí | — | business_calendars.id |
| `effective_at` | `timestamptz(6)` | No | — | — |
| `retired_at` | `timestamptz(6)` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (priority, kind, revision).

Índices B-tree: (calendar_id).

Restricciones: `sla_positive`; `calendar_required`; `policy_period`.

## `sla_objectives` — SlaObjective
Objetivo versionado; historial de cumplimiento e incumplimiento

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id |
| `policy_id` | `uuid` | No | — | sla_policies.id |
| `kind` | `sla_kind` | No | — | — |
| `revision` | `integer` | No | — | — |
| `cycle` | `integer` | No | `1` | — |
| `started_at` | `timestamptz(6)` | No | — | — |
| `due_at` | `timestamptz(6)` | No | — | — |
| `met_at` | `timestamptz(6)` | Sí | — | — |
| `breached_at` | `timestamptz(6)` | Sí | — | — |
| `superseded_at` | `timestamptz(6)` | Sí | — | — |
| `cancelled_at` | `timestamptz(6)` | Sí | — | — |
| `reason` | `text` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (complaint_id, kind, cycle, revision); (complaint_id, id).

Índices B-tree: (complaint_id, kind); (policy_id).

Restricciones: `objective_dates`; `breach_date`; `objective_end`.

## `sla_events` — SlaEvent
Historia de cálculo, incumplimiento y alertas

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `objective_id` | `uuid` | No | — | sla_objectives.id |
| `event_type` | `text` | No | — | — |
| `reason` | `text` | Sí | — | — |
| `actor_id` | `uuid` | Sí | — | users.id |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Índices B-tree: (objective_id, created_at); (actor_id).

## `verification_challenges` — VerificationChallenge
OTP HMAC temporal, nunca en claro

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | Sí | — | complaints.id |
| `purpose` | `session_kind` | No | — | — |
| `destination_lookup` | `bytea` | No | — | — |
| `code_hmac` | `bytea` | No | — | — |
| `expires_at` | `timestamptz(6)` | No | — | — |
| `attempts` | `integer` | No | `0` | — |
| `max_attempts` | `integer` | No | `5` | — |
| `consumed_at` | `timestamptz(6)` | Sí | — | — |
| `invalidated_at` | `timestamptz(6)` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Índices B-tree: (destination_lookup, created_at); (expires_at); (complaint_id).

Restricciones: `challenge_scope`; `challenge_attempts`.

## `sessions` — Session
Sesión opaca revocable de usuario o portal

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `kind` | `session_kind` | No | — | — |
| `token_hash` | `bytea` | No | — | — |
| `user_id` | `uuid` | Sí | — | users.id |
| `complaint_id` | `uuid` | Sí | — | complaints.id |
| `destination_lookup` | `bytea` | Sí | — | — |
| `authz_version` | `integer` | Sí | — | — |
| `mfa_at` | `timestamptz(6)` | Sí | — | — |
| `expires_at` | `timestamptz(6)` | No | — | — |
| `idle_expires_at` | `timestamptz(6)` | No | — | — |
| `revoked_at` | `timestamptz(6)` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (token_hash).

Índices B-tree: (user_id, revoked_at); (expires_at); (complaint_id).

Restricciones: `session_scope`; `session_dates`.

## `audit_events` — AuditEvent
Evento de auditoría append-only; sin contenido clínico

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | Sí | — | complaints.id |
| `actor_kind` | `actor_kind` | No | — | — |
| `actor_id` | `uuid` | Sí | — | users.id |
| `external_actor_ref` | `text` | Sí | — | — |
| `action` | `text` | No | — | — |
| `entity_type` | `text` | No | — | — |
| `entity_id` | `uuid` | Sí | — | — |
| `correlation_id` | `uuid` | No | — | — |
| `metadata` | `jsonb` | No | — | — |
| `outcome` | `text` | No | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Índices B-tree: (complaint_id, created_at, id); (actor_id, created_at); (correlation_id).

Restricciones: `audit_actor`.

## `outbox_events` — OutboxEvent
Evento de dominio persistido con el agregado

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | Sí | — | complaints.id |
| `event_type` | `text` | No | — | — |
| `dedupe_key` | `text` | No | — | — |
| `payload` | `jsonb` | No | — | — |
| `dispatched_at` | `timestamptz(6)` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (dedupe_key).

Índices B-tree: (complaint_id).

## `jobs` — Job
Trabajo durable con lease y reintentos

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `outbox_event_id` | `uuid` | Sí | — | outbox_events.id |
| `kind` | `text` | No | — | — |
| `dedupe_key` | `text` | No | — | — |
| `payload` | `jsonb` | No | — | — |
| `secret_cipher` | `bytea` | Sí | — | — |
| `secret_expires_at` | `timestamptz(6)` | Sí | — | — |
| `status` | `job_status` | No | `PENDIENTE` | — |
| `available_at` | `timestamptz(6)` | No | `now` | — |
| `lease_until` | `timestamptz(6)` | Sí | — | — |
| `lease_token` | `uuid` | Sí | — | — |
| `attempts` | `integer` | No | `0` | — |
| `max_attempts` | `integer` | No | `5` | — |
| `last_error_code` | `text` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (dedupe_key).

Índices B-tree: (outbox_event_id).

Restricciones: `job_attempts`; `job_lease`; `job_secret`.

## `notification_attempts` — NotificationAttempt
Intentos y resultados de entrega; sin cuerpo del email

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `job_id` | `uuid` | No | — | jobs.id |
| `attempt` | `integer` | No | — | — |
| `status` | `delivery_status` | No | — | — |
| `provider_ref` | `text` | Sí | — | — |
| `error_code` | `text` | Sí | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Índices B-tree: (job_id, attempt).

Restricciones: `notification_attempt`.

## `alerts` — Alert
Alerta durable y confirmación humana

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `complaint_id` | `uuid` | No | — | complaints.id, sla_objectives.complaint_id |
| `objective_id` | `uuid` | Sí | — | sla_objectives.id |
| `kind` | `text` | No | — | — |
| `dedupe_key` | `text` | No | — | — |
| `ack_due_at` | `timestamptz(6)` | Sí | — | — |
| `acknowledged_at` | `timestamptz(6)` | Sí | — | — |
| `acknowledged_by_id` | `uuid` | Sí | — | users.id |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (dedupe_key).

Índices B-tree: (complaint_id, acknowledged_at); (complaint_id, objective_id); (acknowledged_by_id).

Restricciones: `alert_ack`.

## `idempotency_keys` — IdempotencyKey
Reintento seguro por ámbito autenticado y operación

| Columna | PostgreSQL | Nulo | Default | Claves / referencias |
|---|---|---|---|---|
| `id` | `uuid` | No | `uuid` | PK |
| `scope_hash` | `bytea` | No | — | — |
| `operation` | `text` | No | — | — |
| `key_hash` | `bytea` | No | — | — |
| `request_hash` | `bytea` | No | — | — |
| `complaint_id` | `uuid` | Sí | — | complaints.id |
| `response_code` | `integer` | Sí | — | — |
| `expires_at` | `timestamptz(6)` | No | — | — |
| `created_at` | `timestamptz(6)` | No | `now` | — |

Unicidad: (scope_hash, operation, key_hash).

Índices B-tree: (expires_at); (complaint_id).

## Enums

- `complaint_status`: NUEVO, EN_REVISION, DERIVADO, EN_GESTION, PENDIENTE_INFORMACION, RESPONDIDO, CERRADO, RECHAZADO
- `priority`: BAJA, MEDIA, ALTA, CRITICA
- `sensitivity`: NORMAL, SENSIBLE, CRITICA
- `relationship`: PACIENTE, FAMILIAR, REPRESENTANTE, OTRO
- `risk_flag`: RIESGO_ACTUAL, SEGURIDAD_PACIENTE, LEGAL, MALA_PRAXIS, EVENTO_ADVERSO, DISCRIMINACION_ACOSO, PRIVACIDAD
- `assignment_status`: PENDIENTE, ACEPTADA, RECHAZADA, FINALIZADA
- `review_scope`: CALIDAD, CLINICA, LEGAL, PRIVACIDAD, RRHH
- `decision`: APROBADA, RECHAZADA
- `approval_target`: RESPUESTA, CIERRE
- `close_type`: RESUELTO, NO_CORRESPONDE, DUPLICADO, SIN_RESPUESTA, DERIVADO_LEGAL
- `scan_status`: CUARENTENA, LIMPIO, RECHAZADO, ERROR
- `visibility`: INTERNA, EXTERNA, RESTRINGIDA
- `sla_kind`: PRIMERA_RESPUESTA, RESOLUCION, SEGUIMIENTO
- `time_unit`: MINUTOS_CORRIDOS, MINUTOS_HABILES, DIAS_HABILES
- `job_status`: PENDIENTE, EJECUTANDO, COMPLETADO, FALLIDO
- `delivery_status`: ACEPTADO, ENTREGADO, REBOTADO, ERROR
- `actor_kind`: INTERNO, EXTERNO, SISTEMA
- `session_kind`: INTERNA, REGISTRO, SEGUIMIENTO
- `representation_status`: PENDIENTE, VALIDADA, RECHAZADA, REVOCADA
- `message_kind`: SOLICITUD, RESPUESTA_USUARIO, AVISO_HUMANO
- `request_status`: ABIERTA, RESPONDIDA, CANCELADA
- `attachment_kind`: GENERAL, ADMINISTRATIVO, CLINICO, LEGAL, REPRESENTACION
