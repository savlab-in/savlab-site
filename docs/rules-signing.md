# Rule packs and their signing key

## Layout

```
rules/<country>/<tax-year>.json     one pack per tax year, e.g. rules/in/2026-27.json
rules/<country>/manifest.json       SHA-256 and size of every pack, plus a serial number
rules/<country>/manifest.json.sig   detached Ed25519 signature of manifest.json (base64)
keys/rules-public.pem               the public key apps use to check the signature
```

- `<country>` is a lowercase ISO 3166-1 alpha-2 code (`in`, `us`, …).
- `<tax-year>` is `YYYY` or `YYYY-YY`.
- `manifest.json` looks like this:

  ```json
  {
    "format": 1,
    "country": "in",
    "serial": 3,
    "files": [
      { "path": "2026-27.json", "sha256": "…", "size": 1234 }
    ]
  }
  ```

  `serial` goes up by one each time the packs change, so an app can refuse a manifest older than the one it already has.

An app downloads `manifest.json` and `manifest.json.sig` from `https://savlab.in/rules/<country>/`, checks the signature with the public key built into the app, then downloads each pack and checks its SHA-256 against the manifest.

## Signing

```bash
SAVLAB_RULES_SIGNING_KEY=~/.savlab/rules-signing.pem scripts/sign-rules.sh in
scripts/verify-rules.sh
```

- Both scripts need OpenSSL 3 or later and `python3`. macOS's `/usr/bin/openssl` is LibreSSL and can't do this: `brew install openssl` and, if needed, set `OPENSSL=/opt/homebrew/bin/openssl`.
- `sign-rules.sh` refuses a key stored inside the repo and a key that doesn't match `keys/rules-public.pem`.
- CI runs `verify-rules.sh` and `tests/rules-test.sh` on every push.

## Generating the real key (once, by hand)

1. Create the private key outside the repo:

   ```bash
   mkdir -p ~/.savlab && chmod 700 ~/.savlab
   /opt/homebrew/bin/openssl genpkey -algorithm ed25519 -out ~/.savlab/rules-signing.pem
   chmod 600 ~/.savlab/rules-signing.pem
   ```

2. Write the public key into the repo and commit it:

   ```bash
   /opt/homebrew/bin/openssl pkey -in ~/.savlab/rules-signing.pem -pubout -out keys/rules-public.pem
   ```

3. Back up the private key somewhere offline, such as a password manager. If it is lost, every app has to ship an update with a new public key before rules can change again. If it leaks, someone could sign fake tax rules: rotate it and ship app updates.
4. For the apps: the raw 32-byte public key, base64-encoded, is

   ```bash
   /opt/homebrew/bin/openssl pkey -pubin -in keys/rules-public.pem -outform DER | tail -c 32 | base64
   ```
