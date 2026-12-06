#!/bin/sh
# Usage: scripts/verify-rules.sh [<country> ...]
#
# Checks each rules/<country>/manifest.json against keys/rules-public.pem and checks
# that every pack's SHA-256 and size match the manifest. With no arguments, checks
# every country folder. Exits non-zero on the first failure.
set -eu
. "$(dirname -- "$0")/rules-common.sh"

stray=$(find "$RULES_DIR" -mindepth 1 -maxdepth 1 -type f ! -name .gitkeep)
[ -z "$stray" ] || die "files must live in rules/<country>/, not directly in rules/: $stray"
if [ -n "$(find "$RULES_DIR" -type f \( -name manifest.json -o -name manifest.json.sig \))" ] \
    && [ ! -f "$PUBLIC_KEY" ]; then
    die "rules/ has a signed manifest but $PUBLIC_KEY is missing; commit the public key (docs/rules-signing.md)"
fi

if [ $# -eq 0 ]; then
    set --
    for dir in "$RULES_DIR"/*/; do
        [ -d "$dir" ] || continue
        set -- "$@" "$(basename -- "$dir")"
    done
    if [ $# -eq 0 ]; then
        echo "no rule packs under rules/ yet; nothing to verify"
        exit 0
    fi
fi
require_tools
[ -f "$PUBLIC_KEY" ] || die "$PUBLIC_KEY is missing; cannot verify signatures"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT INT TERM
for country in "$@"; do
    folder="$RULES_DIR/$country"
    [ -d "$folder" ] || die "$folder does not exist"
    [ -f "$folder/manifest.json.sig" ] || die "$folder/manifest.json.sig is missing"
    "$OPENSSL" base64 -d -A -in "$folder/manifest.json.sig" -out "$tmp/sig.bin" \
        || die "$folder/manifest.json.sig is not valid base64"
    if ! "$OPENSSL" pkeyutl -verify -pubin -inkey "$PUBLIC_KEY" -rawin \
        -in "$folder/manifest.json" -sigfile "$tmp/sig.bin" >/dev/null 2>&1; then
        die "$folder/manifest.json: Ed25519 signature does not verify with keys/rules-public.pem"
    fi
    echo "ok: signature of $folder/manifest.json"
    manifest_tool check "$folder" "$country"
done
