#!/bin/sh
# Tests scripts/check-placeholders.sh in a temporary copy of the data files.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT INT TERM
mkdir -p "$work/scripts" "$work/_data"
cp "$here/scripts/check-placeholders.sh" "$work/scripts/"
# Fixtures stand in for the real files, which hold the real values once they are set.
printf 'contact_email: "CONTACT_EMAIL_PLACEHOLDER"\n' > "$work/_config.yml"
printf 'publisher_id: "pub-XXXXXXXXXXXXXXXX"\n' > "$work/_data/admob.yml"
passed=0
pass() { passed=$((passed + 1)); echo "PASS: $*"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
run() { "$work/scripts/check-placeholders.sh" >"$work/out.txt" 2>&1; }

printf '[]\n' > "$work/_data/apps.yml"
run || fail "placeholders are allowed while no app is listed"
pass "empty app list passes with placeholders"

printf -- '- slug: demo\n  name: "Demo"\n' > "$work/_data/apps.yml"
if run; then fail "a listed app with placeholders must fail"; fi
grep -q contact_email "$work/out.txt" && grep -q publisher_id "$work/out.txt" \
    || fail "both placeholders are reported"
pass "listed app with both placeholders fails and names both"

printf 'contact_email: "hello@savlab.in"\n' > "$work/_config.yml"
if run; then fail "a listed app with the publisher placeholder must fail"; fi
grep -q publisher_id "$work/out.txt" || fail "publisher id is reported"
pass "listed app with only the publisher placeholder fails"

printf 'publisher_id: "pub-1234567890123456"\n' > "$work/_data/admob.yml"
run || { cat "$work/out.txt" >&2; fail "real values pass"; }
pass "listed app with real values passes"

printf 'not: a list\n' > "$work/_data/apps.yml"
if run; then fail "apps.yml that is not a list must fail"; fi
pass "apps.yml that is not a list fails"
cp "$here/_config.yml" "$work/_config.yml"
cp "$here/_data/admob.yml" "$work/_data/admob.yml"
cp "$here/_data/apps.yml" "$work/_data/apps.yml"
run || { cat "$work/out.txt" >&2; fail "the site's own data passes"; }
pass "the site's own data passes"
echo "all $passed checks passed"
