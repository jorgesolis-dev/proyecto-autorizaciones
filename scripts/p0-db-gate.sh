#!/usr/bin/env bash
set -euo pipefail
# CI only: isolated Compose project, empty synthetic database. Never run on a shared DB.
[[ "${CI:-}" == true && "${NEXO_P0_EPHEMERAL:-}" == yes ]] || { echo 'Requires isolated CI database'; exit 1; }
set -a; source .env; set +a
export NEXO_ENV=test
export ADMIN_DATABASE_URL="postgresql://postgres:${POSTGRES_PASSWORD}@127.0.0.1:${POSTGRES_PORT:-5432}/nexo"
export MIGRATION_DATABASE_URL="postgresql://nexo_migrator:${MIGRATOR_PASSWORD}@127.0.0.1:${POSTGRES_PORT:-5432}/nexo"
pnpm --filter @nexo/config build
pnpm --filter @nexo/database generate
pnpm --filter @nexo/database build
if [[ "${1:-clean}" == upgrade ]]; then
  prior=03c419fde4d45d88eef8a1311006ad3da6c7b87d
  tmp=$(mktemp -d "$PWD/packages/database/.p0-upgrade.XXXXXX")
  trap 'rm -rf "$tmp"' EXIT
  git archive "$prior" packages/database/prisma packages/database/prisma.config.ts | tar -x -C "$tmp" --strip-components=2
  psql "$ADMIN_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/ops/local-roles.sql
  pnpm --filter @nexo/database exec prisma migrate deploy --config "$tmp/prisma.config.ts"
  for f in ops/catalogs.sql seed/local.sql seed/identity-local.sql seed/receipt-local.sql; do
    git show "$prior:packages/database/$f" | psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1
  done
  before=$(psql "$MIGRATION_DATABASE_URL" -XAt -v ON_ERROR_STOP=1 -c "SELECT id FROM complaints WHERE number='DEMOAAAA234567AB'")
  [[ -n "$before" ]]
elif [[ "${1:-clean}" != clean ]]; then exit 2; fi
bash scripts/bootstrap-db.sh
if [[ "${1:-clean}" == upgrade ]]; then
  after=$(psql "$MIGRATION_DATABASE_URL" -XAt -v ON_ERROR_STOP=1 -c "SELECT id FROM complaints WHERE number='DEMOAAAA234567AB'")
  [[ "$before" == "$after" ]]
fi
for f in smoke foundations registration-consumption security intake operations communications closure; do
  psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "packages/database/tests/$f.sql"
done
psql "$ADMIN_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/tests/intake-api-role.sql
node --test packages/database/tests/idempotency.test.mjs
pnpm db:migrate
[[ "$(psql "$MIGRATION_DATABASE_URL" -XAt -v ON_ERROR_STOP=1 -c 'SELECT count(*) FROM _prisma_migrations WHERE finished_at IS NOT NULL AND rolled_back_at IS NULL')" == 8 ]]
bash scripts/p0-restore.sh
