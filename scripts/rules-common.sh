# Shared helpers for sign-rules.sh and verify-rules.sh. Sourced, not run.

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
RULES_DIR="$REPO_ROOT/rules"
PUBLIC_KEY="$REPO_ROOT/keys/rules-public.pem"
OPENSSL=${OPENSSL:-openssl}
PYTHON=${PYTHON:-python3}

die() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

require_tools() {
    command -v "$PYTHON" >/dev/null 2>&1 || die "$PYTHON not found (set PYTHON=...)"
    command -v "$OPENSSL" >/dev/null 2>&1 || die "$OPENSSL not found (set OPENSSL=...)"
    # LibreSSL (macOS /usr/bin/openssl) cannot do Ed25519 with -rawin; OpenSSL 3+ can.
    "$OPENSSL" version | grep -q '^OpenSSL [3-9]' \
        || die "$("$OPENSSL" version) cannot sign Ed25519; install OpenSSL 3+ (brew install openssl) and set OPENSSL=..."
}

manifest_tool() {
    "$PYTHON" -I "$REPO_ROOT/scripts/rules_manifest.py" "$@"
}
