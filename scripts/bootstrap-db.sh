#!/usr/bin/env bash
set -euo pipefail
[[ "${NEXO_ENV:-}" == local || "${NEXO_ENV:-}" == test ]] || { echo 'Local/test only'; exit 1; }
: "${ADMIN_DATABASE_URL:?}" "${MIGRATION_DATABASE_URL:?}" "${MIGRATOR_PASSWORD:?}" "${API_DB_PASSWORD:?}" "${WORKER_DB_PASSWORD:?}" "${AUDIT_DB_PASSWORD:?}"
# psql reads passwords from environment using \getenv; role passwords are not passed as psql -v arguments. The local DSN contains the demo password; never use this script for production.
psql "$ADMIN_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/ops/local-roles.sql
pnpm db:migrate
psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/ops/catalogs.sql
psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/seed/local.sql
psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/seed/identity-local.sql
psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/seed/receipt-local.sql
node packages/database/seed/receipt-local.mjs
psql "$ADMIN_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/ops/local-grants.sql
