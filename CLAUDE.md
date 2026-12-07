# savlab-site: conventions

Public repo `savlab-in/savlab-site`, served by GitHub Pages at https://apps.savlab.in. The apex savlab.in is a separate server outside this repo. The apps live in the private monorepo `savlab-in/savlab-apps`, whose CLAUDE.md ("GitHub and releases", "Git workflow") also applies here.

- SHA-256 object format. Plain Jekyll only (what GitHub Pages builds natively); no tracking, analytics or third-party scripts, fonts or embeds.
- Work on `prompt/<id>-…` branches. Agents commit but never push, merge or tag.
- Never commit private keys (`*.pem` except `keys/rules-public.pem`, `*.key`) or `.env`. The rules signing key lives outside the repo; its path is in `SAVLAB_RULES_SIGNING_KEY`.
- Every change to `rules/` is followed by `scripts/sign-rules.sh <country>`; CI runs `scripts/verify-rules.sh`.
- Tax values in rule packs must come from cited official sources; never invent them.
- Values only the user supplies: `contact_email` in `_config.yml`, `publisher_id` in `_data/admob.yml`, `keys/rules-public.pem`.
- Scripts are POSIX shell, with Python 3 (standard library only) for JSON work.
