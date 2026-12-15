# Inventario de endpoints

Prefijo común `/api/v1`. P1 condicionado a habilitación. Los códigos de permiso son propuestas de catálogo.

## Identidad

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P0 | GET | `/internal/auth/login` | `public.anonymous` | `—` | `—` | 302 |
| P0 | GET | `/internal/auth/callback` | `public.anonymous` | `—` | `—` | 302 |
| P0 | GET | `/internal/auth/session` | `identity.session` | `—` | `InternalSession` | 200 |
| P0 | POST | `/internal/auth/logout` | `identity.session` | `—` | `—` | 204 |

## Portal

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P0 | GET | `/public/catalogs` | `public.anonymous` | `—` | `PublicCatalog` | 200 |
| P0 | POST | `/public/registration-challenges` | `public.anonymous` | `RegistrationChallengeRequest` | `ChallengeAccepted` | 202 |
| P0 | POST | `/public/registration-challenges/verify` | `public.anonymous` | `VerifyCodeRequest` | `ExternalSession` | 200 |
| P0 | GET | `/public/registration-session` | `public.session` | `—` | `ExternalSession` | 200 |
| P0 | POST | `/public/registration-session/logout` | `public.session` | `—` | `—` | 204 |
| P0 | POST | `/public/tracking-challenges` | `public.anonymous` | `TrackingChallengeRequest` | `ChallengeAccepted` | 202 |
| P0 | POST | `/public/tracking-challenges/verify` | `public.anonymous` | `VerifyCodeRequest` | `ExternalSession` | 200 |
| P0 | GET | `/public/tracking-session` | `public.session` | `—` | `ExternalSession` | 200 |
| P0 | POST | `/public/tracking-session/logout` | `public.session` | `—` | `—` | 204 |
| P0 | POST | `/public/complaints` | `public.session` | `CreateComplaintRequest` | `ComplaintReceipt` | 201 |
| P0 | GET | `/public/complaints/{number}` | `public.session` | `—` | `PublicComplaint` | 200 |
| P1 | POST | `/public/complaints/{number}/information-responses` | `public.session` | `InformationResponseRequest` | `PublicCommandResult` | 201 |

## Adjuntos

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P0 | POST | `/public/uploads` | `public.session` | `multipart` | `UploadReceipt` | 202 |
| P0 | GET | `/public/uploads/{attachmentId}` | `public.session` | `—` | `PublicUploadStatus` | 200 |
| P0 | GET | `/public/attachments/{attachmentId}/download` | `public.session` | `—` | `binary` | 200 |
| P1 | POST | `/public/complaints/{number}/uploads` | `public.session` | `multipart` | `UploadReceipt` | 202 |
| P1 | GET | `/public/complaints/{number}/uploads/{attachmentId}` | `public.session` | `—` | `PublicUploadStatus` | 200 |
| P0 | GET | `/internal/complaints/{complaintId}/attachments` | `attachments.read` | `—` | `InternalAttachmentPage` | 200 |
| P0 | POST | `/internal/complaints/{complaintId}/attachments` | `attachments.write` | `multipart` | `CommandResult` | 202 |
| P0 | GET | `/internal/attachments/{attachmentId}/download` | `attachments.download` | `—` | `binary` | 200 |
| P0 | GET | `/internal/attachments/{attachmentId}/grants` | `attachments.grant` | `—` | `AttachmentGrantPage` | 200 |
| P0 | POST | `/internal/attachments/{attachmentId}/grants` | `attachments.grant` | `AttachmentGrantRequest` | `CommandResult` | 201 |
| P0 | POST | `/internal/attachment-grants/{grantId}/revoke` | `attachments.grant` | `ReasonRequest` | `CommandResult` | 200 |

## Reclamos

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P0 | GET | `/internal/complaints` | `complaints.read` | `—` | `ComplaintSummaryPage` | 200 |
| P0 | GET | `/internal/complaints/{complaintId}` | `complaints.read` | `—` | `ComplaintDetail` | 200 |
| P0 | POST | `/internal/complaints/{complaintId}/review` | `complaints.review` | `—` | `CommandResult` | 200 |

## Clasificación

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P0 | GET | `/internal/complaints/{complaintId}/classifications` | `classification.read` | `—` | `ClassificationPage` | 200 |
| P0 | POST | `/internal/complaints/{complaintId}/classifications` | `classification.write` | `ClassificationRequest` | `CommandResult` | 201 |
| P0 | GET | `/internal/complaints/{complaintId}/risks` | `risk.read` | `—` | `RiskItemPage` | 200 |
| P0 | POST | `/internal/complaints/{complaintId}/risks` | `risk.write` | `RiskRequest` | `CommandResult` | 201 |
| P0 | POST | `/internal/risks/{riskId}/clear` | `risk.clear` | `ReasonRequest` | `CommandResult` | 200 |

## Derivaciones

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P0 | GET | `/internal/complaints/{complaintId}/assignments` | `assignments.read` | `—` | `AssignmentPage` | 200 |
| P0 | POST | `/internal/complaints/{complaintId}/assignments` | `assignments.write` | `AssignmentRequest` | `CommandResult` | 201 |
| P0 | POST | `/internal/assignments/{assignmentId}/accept` | `assignments.accept` | `—` | `CommandResult` | 200 |
| P0 | POST | `/internal/assignments/{assignmentId}/reject` | `assignments.reject` | `ReasonRequest` | `CommandResult` | 200 |
| P0 | GET | `/internal/complaints/{complaintId}/reports` | `reports.read` | `—` | `ReportPage` | 200 |
| P0 | POST | `/internal/assignments/{assignmentId}/reports` | `reports.write` | `BodyRequest` | `CommandResult` | 201 |
| P0 | POST | `/internal/assignments/{assignmentId}/return` | `assignments.return` | `ReasonRequest` | `CommandResult` | 200 |

## Comunicaciones

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P0 | GET | `/internal/complaints/{complaintId}/notes` | `notes.read` | `—` | `InternalNotePage` | 200 |
| P0 | POST | `/internal/complaints/{complaintId}/notes` | `notes.write` | `InternalNoteRequest` | `CommandResult` | 201 |
| P0 | GET | `/internal/complaints/{complaintId}/messages` | `messages.read` | `—` | `PublicMessagePage` | 200 |
| P0 | POST | `/internal/complaints/{complaintId}/notices` | `messages.notice` | `PublicNoticeRequest` | `CommandResult` | 201 |
| P1 | GET | `/internal/complaints/{complaintId}/information-requests` | `information.read` | `—` | `InformationRequestPage` | 200 |
| P1 | POST | `/internal/complaints/{complaintId}/information-requests` | `information.write` | `InformationRequestInput` | `CommandResult` | 201 |
| P1 | POST | `/internal/information-requests/{requestId}/cancel` | `information.write` | `ReasonRequest` | `CommandResult` | 200 |

## Respuestas

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P0 | GET | `/internal/complaints/{complaintId}/response-versions` | `responses.read` | `—` | `ResponseVersionPage` | 200 |
| P0 | POST | `/internal/complaints/{complaintId}/response-versions` | `responses.write` | `BodyRequest` | `CommandResult` | 201 |
| P0 | POST | `/internal/response-versions/{responseId}/publish` | `responses.publish` | `—` | `CommandResult` | 200 |

## Aprobaciones

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P0 | GET | `/internal/response-versions/{responseId}/approvals` | `approvals.read` | `—` | `ApprovalPage` | 200 |
| P0 | POST | `/internal/response-versions/{responseId}/approvals` | `approvals.decide` | `ApprovalRequest` | `CommandResult` | 201 |
| P0 | GET | `/internal/closure-proposals/{proposalId}/approvals` | `approvals.read` | `—` | `ApprovalPage` | 200 |
| P0 | POST | `/internal/closure-proposals/{proposalId}/approvals` | `approvals.decide` | `ApprovalRequest` | `CommandResult` | 201 |

## Cierre

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P0 | GET | `/internal/complaints/{complaintId}/closure-proposals` | `closures.read` | `—` | `ClosureProposalPage` | 200 |
| P0 | POST | `/internal/complaints/{complaintId}/closure-proposals` | `closures.propose` | `ClosureProposalRequest` | `CommandResult` | 201 |
| P0 | POST | `/internal/complaints/{complaintId}/close` | `closures.execute` | `CloseRequest` | `CommandResult` | 200 |
| P0 | POST | `/internal/complaints/{complaintId}/reject` | `complaints.reject` | `RejectRequest` | `CommandResult` | 200 |

## Representación

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P0 | GET | `/internal/complaints/{complaintId}/representations` | `representation.read` | `—` | `RepresentationPage` | 200 |
| P0 | POST | `/internal/representations/{representationId}/decisions` | `representation.decide` | `RepresentationRequest` | `CommandResult` | 200 |

## SLA

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P0 | GET | `/internal/complaints/{complaintId}/sla-objectives` | `sla.read` | `—` | `SlaObjectivePage` | 200 |
| P0 | GET | `/internal/alerts` | `alerts.read` | `—` | `AlertPage` | 200 |
| P0 | POST | `/internal/alerts/{alertId}/acknowledge` | `alerts.ack` | `—` | `CommandResult` | 200 |

## Reportes

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P1 | GET | `/internal/dashboard` | `reporting.read` | `—` | `Dashboard` | 200 |
| P1 | POST | `/internal/exports` | `exports.create` | `ExportRequest` | `ExportJob` | 202 |
| P1 | GET | `/internal/exports/{exportId}` | `exports.read` | `—` | `ExportJob` | 200 |
| P1 | GET | `/internal/exports/{exportId}/download` | `exports.download` | `—` | `binary` | 200 |

## Auditoría

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P1 | GET | `/internal/audit-events` | `audit.read` | `—` | `AuditEventPage` | 200 |

## Administración

| Prioridad | Método | Ruta | Permiso | Request | Response | HTTP |
|---|---|---|---|---|---|---|
| P1 | GET | `/internal/admin/sites` | `admin.sites.read` | `—` | `SiteRecordPage` | 200 |
| P1 | POST | `/internal/admin/sites` | `admin.sites.write` | `CatalogWrite` | `SiteRecord` | 201 |
| P1 | GET | `/internal/admin/sites/{id}` | `admin.sites.read` | `—` | `SiteRecord` | 200 |
| P1 | PATCH | `/internal/admin/sites/{id}` | `admin.sites.write` | `SitePatch` | `SiteRecord` | 200 |
| P1 | GET | `/internal/admin/services` | `admin.services.read` | `—` | `SiteChildRecordPage` | 200 |
| P1 | POST | `/internal/admin/services` | `admin.services.write` | `SiteChildWrite` | `SiteChildRecord` | 201 |
| P1 | GET | `/internal/admin/services/{id}` | `admin.services.read` | `—` | `SiteChildRecord` | 200 |
| P1 | PATCH | `/internal/admin/services/{id}` | `admin.services.write` | `SitePatch` | `SiteChildRecord` | 200 |
| P1 | GET | `/internal/admin/areas` | `admin.areas.read` | `—` | `SiteChildRecordPage` | 200 |
| P1 | POST | `/internal/admin/areas` | `admin.areas.write` | `SiteChildWrite` | `SiteChildRecord` | 201 |
| P1 | GET | `/internal/admin/areas/{id}` | `admin.areas.read` | `—` | `SiteChildRecord` | 200 |
| P1 | PATCH | `/internal/admin/areas/{id}` | `admin.areas.write` | `SitePatch` | `SiteChildRecord` | 200 |
| P1 | GET | `/internal/admin/categories` | `admin.categories.read` | `—` | `CategoryRecordPage` | 200 |
| P1 | POST | `/internal/admin/categories` | `admin.categories.write` | `CategoryWrite` | `CategoryRecord` | 201 |
| P1 | GET | `/internal/admin/categories/{id}` | `admin.categories.read` | `—` | `CategoryRecord` | 200 |
| P1 | PATCH | `/internal/admin/categories/{id}` | `admin.categories.write` | `CategoryPatch` | `CategoryRecord` | 200 |
| P1 | GET | `/internal/admin/users` | `admin.users.read` | `—` | `UserRecordPage` | 200 |
| P1 | POST | `/internal/admin/users` | `admin.users.write` | `UserCreate` | `UserRecord` | 201 |
| P1 | GET | `/internal/admin/users/{id}` | `admin.users.read` | `—` | `UserRecord` | 200 |
| P1 | PATCH | `/internal/admin/users/{id}` | `admin.users.write` | `UserPatch` | `UserRecord` | 200 |
| P1 | GET | `/internal/admin/roles` | `admin.access.read` | `—` | `RoleRecordPage` | 200 |
| P1 | GET | `/internal/admin/permissions` | `admin.access.read` | `—` | `PermissionRecordPage` | 200 |
| P1 | GET | `/internal/admin/users/{id}/access` | `admin.access.read` | `—` | `UserAccess` | 200 |
| P1 | PUT | `/internal/admin/users/{id}/access` | `admin.access.write` | `UserAccess` | `UserAccess` | 200 |
| P1 | GET | `/internal/admin/roles/{id}/permissions` | `admin.access.read` | `—` | `RoleAccess` | 200 |
| P1 | PUT | `/internal/admin/roles/{id}/permissions` | `admin.access.write` | `RoleAccess` | `RoleAccess` | 200 |
| P1 | GET | `/internal/admin/business-calendars` | `admin.sla.read` | `—` | `CalendarRecordPage` | 200 |
| P1 | POST | `/internal/admin/business-calendars` | `admin.sla.write` | `CalendarCreate` | `CalendarRecord` | 201 |
| P1 | GET | `/internal/admin/sla-policies` | `admin.sla.read` | `—` | `SlaPolicyRecordPage` | 200 |
| P1 | POST | `/internal/admin/sla-policies` | `admin.sla.write` | `SlaPolicyCreate` | `SlaPolicyRecord` | 201 |
