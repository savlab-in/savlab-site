#!/bin/sh
# Usage: SAVLAB_RULES_SIGNING_KEY=/path/outside/repo/key.pem scripts/sign-rules.sh <country>
#
# Recomputes the SHA-256 of every pack in rules/<country>/, writes manifest.json and
# signs it with Ed25519. The detached signature goes to manifest.json.sig (base64).
set -eu
. "$(dirname -- "$0")/rules-common.sh"

[ $# -eq 1 ] || die "usage: $0 <country>   (e.g. $0 in)"
country=$1
folder="$RULES_DIR/$country"
[ -d "$folder" ] || die "$folder does not exist"
require_tools

key=${SAVLAB_RULES_SIGNING_KEY:-}
[ -n "$key" ] || die "SAVLAB_RULES_SIGNING_KEY is not set (path to the Ed25519 private key)"
[ -f "$key" ] || die "SAVLAB_RULES_SIGNING_KEY=$key is not a file"
key_dir=$(CDPATH= cd -- "$(dirname -- "$key")" && pwd -P)
case "$key_dir/" in
    "$REPO_ROOT"/*) die "the private key must live outside the repository ($key_dir)" ;;
esac
"$OPENSSL" pkey -in "$key" -noout -text 2>/dev/null | grep -q '^ED25519 Private-Key' \
    || die "$key is not an Ed25519 private key"
[ -f "$PUBLIC_KEY" ] || die "$PUBLIC_KEY is missing; commit the public half of the signing key first"
"$OPENSSL" pkey -in "$key" -pubout | cmp -s - "$PUBLIC_KEY" \
    || die "the private key does not match $PUBLIC_KEY"

manifest_tool build "$folder" "$country"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT INT TERM
"$OPENSSL" pkeyutl -sign -inkey "$key" -rawin -in "$folder/manifest.json" -out "$tmp/sig.bin"
"$OPENSSL" base64 -A -in "$tmp/sig.bin" > "$folder/manifest.json.sig"
printf '\n' >> "$folder/manifest.json.sig"
echo "signed $folder/manifest.json -> manifest.json.sig"

"$REPO_ROOT/scripts/verify-rules.sh" "$country"
