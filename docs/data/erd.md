# Diagramas ER físicos

Cada vínculo corresponde a una FK del SQL. Los grupos incluyen entidades externas referenciadas. `o|` indica máximo uno, `o{` cero o muchos; relaciones opcionales admiten ausencia de padre. La obligatoriedad del lado hijo no impone existencia de al menos un hijo.

## Organizacion

```mermaid
erDiagram
  sites {
    uuid id PK
    text code
  }
  services {
    uuid id PK
    uuid site_id FK
    text code
  }
  areas {
    uuid id PK
    uuid site_id FK
    text code
  }
  categories {
    uuid id PK
    text code
  }
  users {
    uuid id PK
  }
  roles {
    uuid id PK
    text code
  }
  permissions {
    uuid id PK
    text code
  }
  role_permissions {
    uuid id PK
    uuid role_id FK
    uuid permission_id FK
  }
  user_roles {
    uuid id PK
    uuid user_id FK
    uuid role_id FK
  }
  user_area_memberships {
    uuid id PK
    uuid user_id FK
    uuid area_id FK
  }
  user_site_scopes {
    uuid id PK
    uuid user_id FK
    uuid site_id FK
  }
  reviewer_grants {
    uuid id PK
    uuid user_id FK
    uuid site_id FK
  }
  sites ||--o{ services : site_id
  sites ||--o{ areas : site_id
  roles ||--o{ role_permissions : role_id
  permissions ||--o{ role_permissions : permission_id
  users ||--o{ user_roles : user_id
  roles ||--o{ user_roles : role_id
  users ||--o{ user_area_memberships : user_id
  areas ||--o{ user_area_memberships : area_id
  users ||--o{ user_site_scopes : user_id
  sites ||--o{ user_site_scopes : site_id
  users ||--o{ reviewer_grants : user_id
  sites ||--o{ reviewer_grants : site_id
```

## Reclamos

```mermaid
erDiagram
  complaints {
    uuid id PK
    text number
    uuid site_id FK
    complaint_status status
    integer version
    integer review_revision
    uuid duplicate_of_id FK
  }
  claimants {
    uuid id PK
    uuid complaint_id FK
  }
  affected_patients {
    uuid id PK
    uuid complaint_id FK
  }
  complaint_events {
    uuid id PK
    uuid complaint_id FK
    uuid site_id FK
    uuid service_id FK
    uuid suggested_category_id FK
  }
  representation_grants {
    uuid id PK
    uuid complaint_id FK
    representation_status status
    uuid reviewed_by_id FK
  }
  classifications {
    uuid id PK
    uuid complaint_id FK
    uuid category_id FK
    priority priority
    integer revision
    uuid classified_by_id FK
  }
  complaint_risks {
    uuid id PK
    uuid complaint_id FK
    uuid marked_by_id FK
    uuid cleared_by_id FK
  }
  assignments {
    uuid id PK
    uuid complaint_id FK
    uuid site_id FK
    uuid from_area_id FK
    uuid area_id FK
    uuid assignee_id FK
    uuid assigned_by_id FK
    assignment_status status
    timestamptz due_at
  }
  area_reports {
    uuid id PK
    uuid complaint_id FK
    uuid assignment_id FK
    uuid author_id FK
  }
  internal_notes {
    uuid id PK
    uuid complaint_id FK
    uuid author_id FK
  }
  sites ||--o{ complaints : site_id
  complaints o|--o{ complaints : duplicate_of_id
  complaints ||--o| claimants : complaint_id
  complaints ||--o| affected_patients : complaint_id
  complaints ||--o{ complaint_events : complaint_id_site_id
  services ||--o{ complaint_events : site_id_service_id
  categories ||--o{ complaint_events : suggested_category_id
  complaints ||--o{ representation_grants : complaint_id
  users o|--o{ representation_grants : reviewed_by_id
  complaints ||--o{ classifications : complaint_id
  categories ||--o{ classifications : category_id
  users o|--o{ classifications : classified_by_id
  complaints ||--o{ complaint_risks : complaint_id
  users o|--o{ complaint_risks : marked_by_id
  users o|--o{ complaint_risks : cleared_by_id
  complaints ||--o{ assignments : complaint_id_site_id
  areas o|--o{ assignments : site_id_from_area_id
  areas ||--o{ assignments : site_id_area_id
  users o|--o{ assignments : assignee_id
  users ||--o{ assignments : assigned_by_id
  assignments ||--o{ area_reports : complaint_id_assignment_id
  users ||--o{ area_reports : author_id
  complaints ||--o{ internal_notes : complaint_id
  users ||--o{ internal_notes : author_id
```

## Comunicaciones

```mermaid
erDiagram
  complaints {
    uuid id PK
    text number
    uuid site_id FK
    complaint_status status
    integer version
    integer review_revision
    uuid duplicate_of_id FK
  }
  public_messages {
    uuid id PK
    uuid complaint_id FK
    message_kind kind
    uuid author_id FK
  }
  information_requests {
    uuid id PK
    uuid complaint_id FK
    uuid message_id FK
    uuid response_message_id FK
    request_status status
    timestamptz due_at
  }
  response_versions {
    uuid id PK
    uuid complaint_id FK
    integer revision
    integer review_revision
    uuid author_id FK
    uuid published_by_id FK
  }
  closure_proposals {
    uuid id PK
    uuid complaint_id FK
    integer review_revision
    uuid response_version_id FK
    uuid author_id FK
  }
  approvals {
    uuid id PK
    uuid complaint_id FK
    uuid response_version_id FK
    uuid closure_proposal_id FK
    integer review_revision
    uuid reviewer_id FK
  }
  resolutions {
    uuid id PK
    uuid complaint_id FK
    uuid closure_proposal_id FK
    uuid closed_by_id FK
  }
  attachments {
    uuid id PK
    uuid complaint_id FK
    uuid upload_session_id FK
    uuid representation_grant_id FK
    attachment_kind kind
    uuid uploaded_by_id FK
  }
  attachment_grants {
    uuid id PK
    uuid complaint_id FK
    uuid attachment_id FK
    uuid user_id FK
    uuid granted_by_id FK
  }
  sites ||--o{ complaints : site_id
  complaints o|--o{ complaints : duplicate_of_id
  complaints ||--o{ public_messages : complaint_id
  users o|--o{ public_messages : author_id
  public_messages ||--o{ information_requests : complaint_id_message_id
  public_messages o|--o{ information_requests : complaint_id_response_message_id
  complaints ||--o{ response_versions : complaint_id
  users ||--o{ response_versions : author_id
  users o|--o{ response_versions : published_by_id
  complaints ||--o{ closure_proposals : complaint_id
  response_versions o|--o{ closure_proposals : complaint_id_response_version_id
  users ||--o{ closure_proposals : author_id
  complaints ||--o{ approvals : complaint_id
  response_versions o|--o{ approvals : complaint_id_response_version_id
  closure_proposals o|--o{ approvals : complaint_id_closure_proposal_id
  users ||--o{ approvals : reviewer_id
  closure_proposals ||--o{ resolutions : complaint_id_closure_proposal_id
  users ||--o{ resolutions : closed_by_id
  complaints o|--o{ attachments : complaint_id
  sessions o|--o{ attachments : upload_session_id
  representation_grants o|--o{ attachments : complaint_id_representation_grant_id
  users o|--o{ attachments : uploaded_by_id
  attachments ||--o{ attachment_grants : complaint_id_attachment_id
  users ||--o{ attachment_grants : user_id
  users ||--o{ attachment_grants : granted_by_id
```

## Sla

```mermaid
erDiagram
  complaints {
    uuid id PK
    text number
    uuid site_id FK
    complaint_status status
    integer version
    integer review_revision
    uuid duplicate_of_id FK
  }
  business_calendars {
    uuid id PK
    text code
    integer revision
  }
  calendar_windows {
    uuid id PK
    uuid calendar_id FK
  }
  calendar_holidays {
    uuid id PK
    uuid calendar_id FK
  }
  sla_policies {
    uuid id PK
    priority priority
    sla_kind kind
    integer revision
    uuid calendar_id FK
  }
  sla_objectives {
    uuid id PK
    uuid complaint_id FK
    uuid policy_id FK
    sla_kind kind
    integer revision
    timestamptz due_at
  }
  sla_events {
    uuid id PK
    uuid objective_id FK
    uuid actor_id FK
  }
  alerts {
    uuid id PK
    uuid complaint_id FK
    uuid objective_id FK
    text kind
    uuid acknowledged_by_id FK
  }
  sites ||--o{ complaints : site_id
  complaints o|--o{ complaints : duplicate_of_id
  business_calendars ||--o{ calendar_windows : calendar_id
  business_calendars ||--o{ calendar_holidays : calendar_id
  business_calendars o|--o{ sla_policies : calendar_id
  complaints ||--o{ sla_objectives : complaint_id
  sla_policies ||--o{ sla_objectives : policy_id
  sla_objectives ||--o{ sla_events : objective_id
  users o|--o{ sla_events : actor_id
  complaints ||--o{ alerts : complaint_id
  sla_objectives o|--o{ alerts : complaint_id_objective_id
  users o|--o{ alerts : acknowledged_by_id
```

## Operacion

```mermaid
erDiagram
  complaints {
    uuid id PK
    text number
    uuid site_id FK
    complaint_status status
    integer version
    integer review_revision
    uuid duplicate_of_id FK
  }
  verification_challenges {
    uuid id PK
    uuid complaint_id FK
  }
  sessions {
    uuid id PK
    session_kind kind
    uuid user_id FK
    uuid complaint_id FK
  }
  audit_events {
    uuid id PK
    uuid complaint_id FK
    uuid actor_id FK
    uuid entity_id
    uuid correlation_id
  }
  outbox_events {
    uuid id PK
    uuid complaint_id FK
  }
  jobs {
    uuid id PK
    uuid outbox_event_id FK
    text kind
    job_status status
  }
  notification_attempts {
    uuid id PK
    uuid job_id FK
    delivery_status status
  }
  idempotency_keys {
    uuid id PK
    uuid complaint_id FK
  }
  sites ||--o{ complaints : site_id
  complaints o|--o{ complaints : duplicate_of_id
  complaints o|--o{ verification_challenges : complaint_id
  users o|--o{ sessions : user_id
  complaints o|--o{ sessions : complaint_id
  complaints o|--o{ audit_events : complaint_id
  users o|--o{ audit_events : actor_id
  complaints o|--o{ outbox_events : complaint_id
  outbox_events o|--o{ jobs : outbox_event_id
  jobs ||--o{ notification_attempts : job_id
  complaints o|--o{ idempotency_keys : complaint_id
```
