# apps.savlab.in

The static site for [apps.savlab.in](https://apps.savlab.in), built by GitHub Pages with plain Jekyll. No tracking or analytics.

| Path | Source |
|------|--------|
| `/` | `index.html`, app list from `_data/apps.yml` |
| `/privacy/<app>/` | `privacy/<app>/index.md` using `_layouts/privacy.html`; copy `privacy/_template.md` for a new app |
| `/app-ads.txt` | `app-ads.txt`, publisher id from `_data/admob.yml` |
| `/rules/<country>/…` | signed rule packs; see [docs/rules-signing.md](docs/rules-signing.md) |

Before the first app is added to `_data/apps.yml`, fill in (CI fails otherwise):
- `contact_email` in `_config.yml`;
- `publisher_id` in `_data/admob.yml`;
- `keys/rules-public.pem`: generate the key pair outside the repo, commit the public half, and only then run `scripts/sign-rules.sh` (order and commands in [docs/rules-signing.md](docs/rules-signing.md)).

Live at https://apps.savlab.in; the apex https://savlab.in/app-ads.txt redirects here. DNS, Pages, HTTPS and redirect setup: [docs/dns-setup.md](docs/dns-setup.md).

## Build locally

With Docker, using the same builder as GitHub Pages:

```bash
docker run --rm --platform linux/amd64 -v "$PWD":/w/src:ro -v "$PWD/_site":/w/out -e GITHUB_WORKSPACE=/w -e INPUT_SOURCE=src -e INPUT_DESTINATION=out ghcr.io/actions/jekyll-build-pages:latest
```

Or with Ruby: `bundle install && bundle exec jekyll build`.

## Checks

```bash
scripts/verify-rules.sh
sh tests/rules-test.sh
scripts/check-placeholders.sh
sh tests/placeholders-test.sh
lychee --config lychee.toml '_site/**/*.html'
```
