#!/bin/sh
set -eu
[ "${NEXO_P0_EPHEMERAL:-}" = yes ] || exit 1
[ "$#" -eq 2 ] || exit 2
root=$1
manifest=$2
[ -d "$root" ] && [ -s "$manifest" ] || { echo 'Missing restored fixture' >&2; exit 1; }
count=0
uuid='[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
# Fail closed on malformed paths, missing hash or size, and missing/restored corrupt objects.
while IFS='|' read -r key size digest; do
  printf '%s\n' "$key" | grep -Eq "^case/$uuid/$uuid$" || { echo 'Invalid restored object key' >&2; exit 1; }
  printf '%s\n' "$size" | grep -Eq '^[1-9][0-9]*$' || { echo 'Invalid restored object size' >&2; exit 1; }
  printf '%s\n' "$digest" | grep -Eq '^[0-9a-f]{64}$' || { echo 'Invalid restored object digest' >&2; exit 1; }
  path="$root/$key"
  [ -f "$path" ] && [ ! -L "$path" ] || { echo 'Missing restored object' >&2; exit 1; }
  [ "$(wc -c < "$path" | tr -d ' ')" = "$size" ] || { echo 'Restored object size mismatch' >&2; exit 1; }
  actual=$(sha256sum "$path"); actual=${actual%% *}
  [ "$actual" = "$digest" ] || { echo 'Restored object checksum mismatch' >&2; exit 1; }
  count=$((count+1))
done < "$manifest"
[ "$count" -gt 0 ] || exit 1
[ "$count" -eq "$(wc -l < "$manifest" | tr -d ' ')" ] || { echo 'Incomplete manifest' >&2; exit 1; }
echo "Coordinated restore: $count linked clean attachments matched restored DB size and SHA-256"
