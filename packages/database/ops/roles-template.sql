-- Plantilla: ejecutar por DBA en BD exclusiva, revisar según entorno. No crear LOGIN ni contraseñas aquí.
-- Se asume que el migrator es propietario de los objetos y no pertenece a runtime.
CREATE ROLE reclamos_api NOLOGIN;
CREATE ROLE reclamos_worker NOLOGIN;
CREATE ROLE reclamos_audit_reader NOLOGIN;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO reclamos_api,reclamos_worker,reclamos_audit_reader;
-- No usar GRANT ALL ni otorgar ownership, TRUNCATE o acceso directo desde el navegador.
GRANT SELECT ON sites,services,areas,categories,users,roles,permissions,role_permissions,user_roles,user_area_memberships,user_site_scopes,reviewer_grants,complaints,claimants,affected_patients,complaint_events,representation_grants,classifications,complaint_risks,assignments,area_reports,internal_notes,public_messages,information_requests,response_versions,closure_proposals,approvals,resolutions,attachments,attachment_grants,business_calendars,calendar_windows,calendar_holidays,sla_policies,sla_objectives,sla_events,sessions,verification_challenges,alerts,idempotency_keys,complaint_queue TO reclamos_api;
GRANT INSERT ON complaints,claimants,affected_patients,complaint_events,representation_grants,classifications,complaint_risks,assignments,area_reports,internal_notes,public_messages,information_requests,response_versions,closure_proposals,approvals,resolutions,attachments,attachment_grants,sla_objectives,sla_events,sessions,verification_challenges,audit_events,outbox_events,jobs,alerts,idempotency_keys TO reclamos_api;
GRANT UPDATE ON complaints,claimants,representation_grants,classifications,complaint_risks,assignments,information_requests,response_versions,attachments,attachment_grants,sla_objectives,sessions,verification_challenges,alerts,idempotency_keys TO reclamos_api;
-- Separar identidad/catálogos en proceso administrativo autorizado; grants no crean política ABAC.
GRANT SELECT ON complaints,classifications,assignments,sla_policies,sla_objectives,sessions,verification_challenges,claimants,attachments,alerts,outbox_events,jobs,notification_attempts TO reclamos_worker;
GRANT INSERT ON jobs,notification_attempts,sla_events,alerts,audit_events,outbox_events TO reclamos_worker;
GRANT UPDATE ON jobs,outbox_events,sla_objectives,alerts,attachments TO reclamos_worker;
GRANT SELECT ON audit_events TO reclamos_audit_reader;
-- La lectura de auditoría por API requiere un pool/rol dedicado y autorización contextual.
-- Configurar por separado las cuentas de mantenimiento y purga. Revalidar privilegios en cada migración.
