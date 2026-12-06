#!/bin/sh
# End-to-end test of sign-rules.sh and verify-rules.sh with a throwaway key pair.
# Runs in a temporary copy of the scripts; never touches this repo's rules/ or keys/.
set -eu

here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
OPENSSL=${OPENSSL:-openssl}
export OPENSSL
work=$(mktemp -d)
keydir=$(mktemp -d)
trap 'rm -rf "$work" "$keydir"' EXIT INT TERM
passed=0

pass() { passed=$((passed + 1)); echo "PASS: $*"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
expect_fail() {
    desc=$1; shift
    if "$@" >"$work/out.txt" 2>&1; then
        cat "$work/out.txt" >&2
        fail "$desc (command succeeded)"
    fi
    pass "$desc"
}

mkdir -p "$work/scripts" "$work/keys" "$work/rules/xx"
cp "$here/scripts/rules-common.sh" "$here/scripts/rules_manifest.py" \
   "$here/scripts/sign-rules.sh" "$here/scripts/verify-rules.sh" "$work/scripts/"
printf '{"country":"xx","year":"2026-27","slabs":[{"upTo":400000,"rate":0}]}\n' > "$work/rules/xx/2026-27.json"
printf '{"country":"xx","year":"2025-26","slabs":[]}\n' > "$work/rules/xx/2025-26.json"

"$OPENSSL" genpkey -algorithm ed25519 -out "$keydir/throwaway.pem"
"$OPENSSL" pkey -in "$keydir/throwaway.pem" -pubout -out "$work/keys/rules-public.pem"
export SAVLAB_RULES_SIGNING_KEY="$keydir/throwaway.pem"

"$work/scripts/sign-rules.sh" xx && pass "sign-rules.sh signs and self-verifies"
"$work/scripts/verify-rules.sh" && pass "verify-rules.sh (all countries) passes"
grep -q '"serial": 1' "$work/rules/xx/manifest.json" || fail "first manifest has serial 1"
"$work/scripts/sign-rules.sh" xx >/dev/null
grep -q '"serial": 1' "$work/rules/xx/manifest.json" || fail "re-signing unchanged packs keeps serial"
pass "serial stays at 1 when nothing changed"

cp "$work/rules/xx/2026-27.json" "$work/orig.json"
# Change exactly one byte of a pack: '0' (0x30) -> '1' in the last rate.
sed 's/"rate":0}/"rate":1}/' "$work/orig.json" > "$work/rules/xx/2026-27.json"
cmp -l "$work/orig.json" "$work/rules/xx/2026-27.json" | wc -l | grep -q '^ *1$' || fail "exactly one byte changed"
expect_fail "verify fails after one byte of a pack changes" "$work/scripts/verify-rules.sh" xx
cp "$work/orig.json" "$work/rules/xx/2026-27.json"
"$work/scripts/verify-rules.sh" xx >/dev/null && pass "verify passes again once the pack is restored"

cp "$work/rules/xx/manifest.json" "$work/orig-manifest.json"
sed 's/"serial": 1/"serial": 9/' "$work/orig-manifest.json" > "$work/rules/xx/manifest.json"
expect_fail "verify fails when the manifest is edited without re-signing" "$work/scripts/verify-rules.sh" xx
cp "$work/orig-manifest.json" "$work/rules/xx/manifest.json"

printf '{"year":"2027-28"}\n' > "$work/rules/xx/2027-28.json"
expect_fail "verify fails when a pack is not in the manifest" "$work/scripts/verify-rules.sh" xx
"$work/scripts/sign-rules.sh" xx >/dev/null
grep -q '"serial": 2' "$work/rules/xx/manifest.json" || fail "serial goes up when packs change"
pass "adding a pack and re-signing bumps serial to 2"

"$OPENSSL" genpkey -algorithm ed25519 -out "$keydir/other.pem"
expect_fail "sign refuses a key that does not match keys/rules-public.pem" \
    env SAVLAB_RULES_SIGNING_KEY="$keydir/other.pem" "$work/scripts/sign-rules.sh" xx
cp "$keydir/other.pem" "$work/inside.pem"
"$OPENSSL" pkey -in "$work/inside.pem" -pubout -out "$work/keys/rules-public.pem"
expect_fail "sign refuses a private key stored inside the repo" \
    env SAVLAB_RULES_SIGNING_KEY="$work/inside.pem" "$work/scripts/sign-rules.sh" xx
expect_fail "verify fails with the wrong public key" "$work/scripts/verify-rules.sh" xx

# Malformed manifests that carry a valid signature must fail cleanly, never with a traceback.
"$OPENSSL" pkey -in "$keydir/throwaway.pem" -pubout -out "$work/keys/rules-public.pem"
"$work/scripts/sign-rules.sh" xx >/dev/null
good_sha=$(sed -n 's/.*"sha256": "\([0-9a-f]*\)".*/\1/p' "$work/rules/xx/manifest.json" | head -1)
resign() {
    printf '%s\n' "$1" > "$work/rules/xx/manifest.json"
    "$OPENSSL" pkeyutl -sign -inkey "$keydir/throwaway.pem" -rawin \
        -in "$work/rules/xx/manifest.json" -out "$work/sig.bin"
    "$OPENSSL" base64 -A -in "$work/sig.bin" > "$work/rules/xx/manifest.json.sig"
}
expect_clean_fail() {
    desc=$1 manifest=$2 message=$3
    resign "$manifest"
    expect_fail "$desc" "$work/scripts/verify-rules.sh" xx
    if grep -q Traceback "$work/out.txt"; then cat "$work/out.txt" >&2; fail "$desc: traceback"; fi
    grep -q "$message" "$work/out.txt" || { cat "$work/out.txt" >&2; fail "$desc: expected '$message'"; }
}
head='"format":1,"country":"xx","serial":5'
expect_clean_fail "manifest that is not an object" '[1,2]' 'must be a JSON object'
expect_clean_fail "files that is not a list" "{$head,\"files\":{}}" 'files must be a non-empty list'
expect_clean_fail "file entry that is not an object" "{$head,\"files\":[\"2026-27.json\"]}" 'files\[0\] must be an object'
expect_clean_fail "entry missing sha256" "{$head,\"files\":[{\"path\":\"2026-27.json\",\"size\":1}]}" 'exactly the keys'
expect_clean_fail "path that is not a string" "{$head,\"files\":[{\"path\":7,\"sha256\":\"$good_sha\",\"size\":1}]}" 'files\[0\].path'
expect_clean_fail "sha256 that is not hex" "{$head,\"files\":[{\"path\":\"2026-27.json\",\"sha256\":\"zz\",\"size\":1}]}" 'sha256 must be 64'
expect_clean_fail "size that is not an integer" "{$head,\"files\":[{\"path\":\"2026-27.json\",\"sha256\":\"$good_sha\",\"size\":\"1\"}]}" 'size must be a non-negative integer'
dup="{\"path\":\"2026-27.json\",\"sha256\":\"$good_sha\",\"size\":1}"
expect_clean_fail "duplicate pack path" "{$head,\"files\":[$dup,$dup]}" 'listed twice'
expect_clean_fail "serial that is not an integer" '{"format":1,"country":"xx","serial":"5","files":[]}' 'serial must be a positive integer'

# A signed manifest with no public key must fail even when there is nothing else to check.
rm "$work/keys/rules-public.pem"
expect_fail "verify fails when a manifest exists but the public key is missing" "$work/scripts/verify-rules.sh"
grep -q 'rules-public.pem is missing' "$work/out.txt" || fail "missing-key message names the key"
cp "$work/rules/xx/manifest.json" "$work/rules/manifest.json"
expect_fail "verify fails on files directly under rules/" "$work/scripts/verify-rules.sh"
rm "$work/rules/manifest.json"

rm -f "$keydir/throwaway.pem" "$keydir/other.pem" "$work/inside.pem"
[ ! -e "$keydir/throwaway.pem" ] || fail "throwaway key deleted"
pass "throwaway private keys deleted"
echo "all $passed checks passed"
