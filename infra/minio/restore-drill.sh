#!/bin/sh
set -eu
[ "${NEXO_P0_EPHEMERAL:-}" = yes ] || exit 1
umask 077
work=$(mktemp -d)
bucket="nexo-p0-restore-$(basename "$work" | tr -cd 'a-zA-Z0-9' | tr 'A-Z' 'a-z')"
created=0
cleanup(){ if [ "$created" = 1 ]; then mc rb --force "local/$bucket" >/dev/null; fi; rm -rf "$work"; }
trap cleanup EXIT
mc alias set local http://minio:9000 local-root "$MINIO_ROOT_PASSWORD" >/dev/null
mkdir "$work/original" "$work/restored"
mode=${1:-objects-only}
case "$mode" in
  objects-only) ;;
  linked) cat > "$work/links"; [ -s "$work/links" ] || exit 1 ;;
  *) exit 2 ;;
esac
start=$(date +%s)
mc mirror --quiet local/nexo-clean "$work/original"
# Do not pass on an empty fixture. E2E intake must create a clean object.
[ -n "$(find "$work/original" -type f -print -quit)" ]
mc mb "local/$bucket"
created=1
mc anonymous set none "local/$bucket"
mc mirror --quiet "$work/original" "local/$bucket"
mc mirror --quiet "local/$bucket" "$work/restored"
diff -qr "$work/original" "$work/restored" >/dev/null
if [ "$mode" = linked ]; then
  /bin/sh /policies/verify-restored-links.sh "$work/restored" "$work/links"
fi
echo "Synthetic clean object backup/restore passed in $(($(date +%s)-start)) seconds"
