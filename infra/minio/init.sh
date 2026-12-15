#!/bin/sh
set -eu
for n in $(seq 1 60); do mc alias set local http://minio:9000 local-root "$MINIO_ROOT_PASSWORD" >/dev/null 2>&1 && break; sleep 2; done
mc ready local
mc mb --ignore-existing local/nexo-quarantine local/nexo-clean
mc anonymous set none local/nexo-quarantine
mc anonymous set none local/nexo-clean
mc admin policy create local nexo-api /policies/api.json
mc admin policy create local nexo-worker /policies/worker.json
mc admin user add local nexo-api "$MINIO_API_SECRET"
mc admin user add local nexo-worker "$MINIO_WORKER_SECRET"
mc admin policy attach local nexo-api --user nexo-api
mc admin policy attach local nexo-worker --user nexo-worker
# Quarantine only. Never automatically expire attached clean evidence.
mc ilm rule import local/nexo-quarantine < /policies/quarantine-lifecycle.json
mc ilm rule import local/nexo-clean < /policies/clean-lifecycle.json
