\getenv migrator_password MIGRATOR_PASSWORD
\getenv api_password API_DB_PASSWORD
\getenv worker_password WORKER_DB_PASSWORD
\getenv audit_password AUDIT_DB_PASSWORD
SELECT 'CREATE ROLE nexo_migrator LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT' WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='nexo_migrator') \gexec
SELECT 'CREATE ROLE nexo_api LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT' WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='nexo_api') \gexec
SELECT 'CREATE ROLE nexo_worker LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT' WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='nexo_worker') \gexec
SELECT 'CREATE ROLE nexo_audit LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT' WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='nexo_audit') \gexec
ALTER ROLE nexo_migrator PASSWORD :'migrator_password';
ALTER ROLE nexo_api PASSWORD :'api_password';
ALTER ROLE nexo_worker PASSWORD :'worker_password';
ALTER ROLE nexo_audit PASSWORD :'audit_password';
REVOKE ALL ON DATABASE nexo FROM PUBLIC;
GRANT CONNECT ON DATABASE nexo TO nexo_migrator,nexo_api,nexo_worker,nexo_audit;
ALTER SCHEMA public OWNER TO nexo_migrator;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO nexo_api,nexo_worker,nexo_audit;
