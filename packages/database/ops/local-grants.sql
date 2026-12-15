-- F02/F03: grant only what the implemented read-only foundation requires.
-- Prior model's broader roles-template.sql is reference, NOT applied yet.
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, nexo_api,nexo_worker,nexo_audit;
GRANT SELECT ON sites,services,categories TO nexo_api;
GRANT SELECT ON audit_events TO nexo_audit;
-- Worker can connect for SELECT 1; no job claim access until Sprint 2.
REVOKE CREATE ON SCHEMA public FROM nexo_api,nexo_worker,nexo_audit;
