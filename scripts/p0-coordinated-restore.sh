#!/usr/bin/env bash
set -euo pipefail
[[ "${CI:-}" == true && "${NEXO_P0_EPHEMERAL:-}" == yes ]] || { echo 'Requires isolated CI stack'; exit 1; }
umask 077
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# Executed after attempted E2E on a healthy isolated stack. Missing linked fixtures fail closed. Stop all application writers before both backups.
# Stack stays stopped until CI cleanup; no live/production recovery is authorized.
docker compose stop portal backoffice api worker
for service in portal backoffice api worker; do
  [[ -z "$(docker compose ps --status running -q "$service")" ]] || { echo 'Writer still running'; exit 1; }
done
start=$(date +%s)
bash scripts/p0-restore.sh clean-manifest > "$work/links"
[[ -s "$work/links" ]] || { echo 'Missing linked synthetic attachments'; exit 1; }
docker compose run -T --rm --no-deps --pull never -e NEXO_P0_EPHEMERAL=yes --entrypoint /bin/sh storage-init /policies/restore-drill.sh linked < "$work/links"
echo "Coordinated synthetic DB/clean object restore verified in $(($(date +%s)-start)) seconds"
