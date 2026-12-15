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
# Compare every public table, including empty tables, without exporting rows.
query="SELECT format('%I.%I',n.nspname,c.relname) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind IN ('r','p') ORDER BY 1"
psql -U postgres -XAt -v ON_ERROR_STOP=1 -d nexo -c "$query" > "$work/source.tables"
psql -U postgres -XAt -v ON_ERROR_STOP=1 -d "$db" -c "$query" > "$work/restored.tables"
[ -s "$work/source.tables" ] && cmp -s "$work/source.tables" "$work/restored.tables" || { echo 'Restore table inventory mismatch'; exit 1; }
[ "$(psql -U postgres -XAt -v ON_ERROR_STOP=1 -d nexo -c 'SELECT count(*) FROM public.complaints')" -gt 0 ] || { echo 'Missing synthetic complaints'; exit 1; }
while IFS= read -r table; do
  q="SELECT count(*)::text || ':' || encode(sha256(convert_to(coalesce(string_agg(h,'' ORDER BY h),''),'UTF8')),'hex') FROM (SELECT encode(sha256(convert_to(row_to_json(t)::text,'UTF8')),'hex') AS h FROM $table t) fingerprints"
  a=$(psql -U postgres -XAt -v ON_ERROR_STOP=1 -d nexo -c "$q")
  b=$(psql -U postgres -XAt -v ON_ERROR_STOP=1 -d "$db" -c "$q")
  [ "$a" = "$b" ] || { echo "Restore mismatch: $table"; exit 1; }
done < "$work/source.tables"
# Effective table and column privileges, not only two audit denials.
acl_query="WITH roles(role_name) AS (VALUES ('nexo_api'),('nexo_worker'),('nexo_audit'),('nexo_migrator')), rels AS (SELECT c.oid,c.relname FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind IN ('r','p')) SELECT r.role_name,t.relname,p.privilege,has_table_privilege(r.role_name::name,t.oid,p.privilege) FROM roles r CROSS JOIN rels t CROSS JOIN unnest(ARRAY['SELECT','INSERT','UPDATE','DELETE','TRUNCATE','REFERENCES','TRIGGER']) p(privilege) ORDER BY 1,2,3"
column_query="WITH roles(role_name) AS (VALUES ('nexo_api'),('nexo_worker'),('nexo_audit'),('nexo_migrator')), rels AS (SELECT c.oid,c.relname FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind IN ('r','p')) SELECT r.role_name,t.relname,a.attname,p.privilege,has_column_privilege(r.role_name::name,t.oid,a.attnum,p.privilege) FROM roles r CROSS JOIN rels t JOIN pg_attribute a ON a.attrelid=t.oid AND a.attnum>0 AND NOT a.attisdropped CROSS JOIN unnest(ARRAY['SELECT','INSERT','UPDATE','REFERENCES']) p(privilege) ORDER BY 1,2,3,4"
for q in "$acl_query" "$column_query"; do
  psql -U postgres -XAt -v ON_ERROR_STOP=1 -d nexo -c "$q" > "$work/source.acl"
  psql -U postgres -XAt -v ON_ERROR_STOP=1 -d "$db" -c "$q" > "$work/restored.acl"
  [ -s "$work/source.acl" ] && cmp -s "$work/source.acl" "$work/restored.acl" || { echo 'Restore effective ACL mismatch'; exit 1; }
done
seq_query="SELECT schemaname,sequencename,start_value,min_value,max_value,increment_by,cycle,cache_size,last_value FROM pg_sequences WHERE schemaname='public' ORDER BY 1,2"
psql -U postgres -XAt -v ON_ERROR_STOP=1 -d nexo -c "$seq_query" > "$work/source.sequences"
psql -U postgres -XAt -v ON_ERROR_STOP=1 -d "$db" -c "$seq_query" > "$work/restored.sequences"
cmp -s "$work/source.sequences" "$work/restored.sequences" || { echo 'Restore sequence mismatch'; exit 1; }
echo "Compared $(wc -l < "$work/source.tables") public tables, effective table/column privileges and sequence state"
[ "$(psql -U postgres -XAt -d "$db" -c "SELECT NOT has_table_privilege('nexo_api','audit_events','UPDATE') AND NOT has_table_privilege('nexo_worker','audit_events','DELETE')")" = t ]
echo "Synthetic database backup/restore and ACL verification passed in $(($(date +%s)-start)) seconds"
SH
