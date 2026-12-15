#!/bin/sh
set -eu
[ "${NEXO_P0_EPHEMERAL:-}" = yes ] || exit 1
umask 077
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
printf 'synthetic P0 storage fixture\n' > "$work/sample"
key="p0-gate-$(basename "$work")"
base=http://minio:9000
hash=$(sha256sum "$work/sample" | cut -d ' ' -f 1)
empty=$(sha256sum /dev/null | cut -d ' ' -f 1)
signed() {
  user=$1; secret=$2; shift 2
  curl --silent --show-error --connect-timeout 5 --max-time 30 --aws-sigv4 'aws:amz:us-east-1:s3' --user "$user:$secret" --write-out '%{http_code}' "$@"
}
api() { signed nexo-api "$MINIO_API_SECRET" "$@"; }
worker() { signed nexo-worker "$MINIO_WORKER_SECRET" "$@"; }
expect() { [ "$1" = "$2" ] || { echo "Unexpected HTTP status: expected $2, received $1"; exit 1; }; }
expect "$(api -H "x-amz-content-sha256: $hash" -T "$work/sample" -o "$work/out" "$base/nexo-quarantine/$key")" 200
expect "$(worker -H "x-amz-content-sha256: $empty" -o "$work/read" "$base/nexo-quarantine/$key")" 200
cmp "$work/sample" "$work/read"
expect "$(api -H "x-amz-content-sha256: $empty" -o "$work/out" "$base/nexo-quarantine/$key")" 403
expect "$(worker -H "x-amz-content-sha256: $hash" -T "$work/sample" -o "$work/out" "$base/nexo-clean/preflight/$key")" 200
expect "$(api -H "x-amz-content-sha256: $empty" -o "$work/clean" "$base/nexo-clean/preflight/$key")" 200
cmp "$work/sample" "$work/clean"
expect "$(worker -H "x-amz-content-sha256: $empty" -o "$work/out" "$base/nexo-clean/preflight/$key")" 403
expect "$(api -H "x-amz-content-sha256: $hash" -T "$work/sample" -o "$work/out" "$base/nexo-clean/case/$key")" 200
expect "$(api -H "x-amz-content-sha256: $empty" -o "$work/case" "$base/nexo-clean/case/$key")" 200
cmp "$work/sample" "$work/case"
expect "$(curl --silent --show-error --connect-timeout 5 --max-time 30 -o "$work/out" --write-out '%{http_code}' "$base/nexo-clean/case/$key")" 403
expect "$(worker -H "x-amz-content-sha256: $empty" -X DELETE -o "$work/out" "$base/nexo-quarantine/$key")" 204
# Keep synthetic clean fixtures for the next restore-drill step. Entire CI volume is discarded.
echo 'Synthetic storage ACL and byte-integrity checks passed'
