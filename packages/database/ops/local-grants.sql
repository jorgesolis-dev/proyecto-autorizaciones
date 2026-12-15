REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, nexo_api,nexo_worker,nexo_audit;
GRANT SELECT ON sites,services,categories,areas,users,roles,permissions,role_permissions,user_roles,user_area_memberships,user_site_scopes,reviewer_grants TO nexo_api;
GRANT SELECT,INSERT ON sessions TO nexo_api;
GRANT UPDATE (idle_expires_at,revoked_at) ON sessions TO nexo_api;
GRANT SELECT,INSERT,DELETE ON oidc_transactions TO nexo_api;
GRANT INSERT ON audit_events,outbox_events TO nexo_api;
-- Prisma create returns rows; audit/outbox use raw INSERT or createMany, not SELECT.
GRANT SELECT ON outbox_events TO nexo_worker;
GRANT UPDATE (dispatched_at) ON outbox_events TO nexo_worker;
GRANT SELECT,INSERT ON jobs TO nexo_worker;
GRANT UPDATE (status,available_at,lease_until,lease_token,attempts,last_error_code,secret_cipher,secret_expires_at) ON jobs TO nexo_worker;
GRANT SELECT,INSERT ON notification_attempts TO nexo_worker;
GRANT SELECT ON audit_events TO nexo_audit;
REVOKE CREATE ON SCHEMA public FROM nexo_api,nexo_worker,nexo_audit;
