#!/usr/bin/env bash
set -euo pipefail
[[ "${CI:-}" == true && "${NEXO_P0_EPHEMERAL:-}" == yes ]] || { echo 'Requires isolated CI database'; exit 1; }
# No active writers: DB-only job, synthetic fixture. No dumps leave the container.
docker compose exec -T postgres sh -eu <<'SH'
umask 077
work=$(mktemp -d)
db="nexo_gate_restore_$(basename "$work" | tr -cd 'a-zA-Z0-9' | tr 'A-Z' 'a-z')"
created=0
cleanup(){ if [ "$created" = 1 ]; then dropdb -U postgres --if-exists "$db" >/dev/null; fi; rm -rf "$work"; }
trap cleanup EXIT
start=$(date +%s)
pg_dump -U postgres -Fc -f "$work/db.dump" nexo
createdb -U postgres -T template0 "$db"
created=1
psql -U postgres -X -v ON_ERROR_STOP=1 -d "$db" -c "REVOKE CONNECT ON DATABASE $db FROM PUBLIC; GRANT CONNECT ON DATABASE $db TO nexo_migrator,nexo_api,nexo_worker,nexo_audit;"
pg_restore -U postgres -d "$db" --single-transaction --exit-on-error "$work/db.dump"
# Compare hashes of rows, not raw clinical or personal content. No output of hashes or data.
for table in complaints claimants complaint_events classifications assignments response_versions resolutions audit_events sla_objectives _prisma_migrations; do
  q="SELECT md5(coalesce(string_agg(md5(row_to_json(t)::text),'' ORDER BY md5(row_to_json(t)::text)),'')) FROM $table t"
  a=$(psql -U postgres -XAt -v ON_ERROR_STOP=1 -d nexo -c "$q")
  b=$(psql -U postgres -XAt -v ON_ERROR_STOP=1 -d "$db" -c "$q")
  [ "$a" = "$b" ] || { echo "Restore mismatch: $table"; exit 1; }
done
[ "$(psql -U postgres -XAt -d "$db" -c "SELECT NOT has_table_privilege('nexo_api','audit_events','UPDATE') AND NOT has_table_privilege('nexo_worker','audit_events','DELETE')")" = t ]
echo "Synthetic database backup/restore and ACL verification passed in $(($(date +%s)-start)) seconds"
SH
