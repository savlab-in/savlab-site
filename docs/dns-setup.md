# Point savlab.in at GitHub Pages

The site is the public repo `savlab-in/savlab-site`, published from the `main` branch.
The `CNAME` file in the repo root already holds `savlab.in`.

Values below were checked against GitHub's docs on 2026-12-06:
- [Managing a custom domain](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site)
- [Verifying your custom domain](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/verifying-your-custom-domain-for-github-pages)
- [Securing your site with HTTPS](https://docs.github.com/en/pages/getting-started-with-github-pages/securing-your-github-pages-site-with-https)

Re-check them if you do this much later.

## 1. Verify the domain for the organisation (do this first)

Verifying stops anyone else's Pages site from claiming savlab.in.

1. GitHub → your profile picture → **Settings** → **Organizations** → `savlab-in` → **Settings**.
2. In the sidebar, under "Code, planning, and automation", click **Pages**.
3. Click **Add a domain**, enter `savlab.in`, click **Add domain**.
4. GitHub shows a TXT record. Add it at your DNS provider:

   | Type | Name | Value |
   |------|------|-------|
   | TXT | `_github-pages-challenge-savlab-in` (i.e. `_github-pages-challenge-savlab-in.savlab.in`) | the code GitHub shows |

5. Wait until it resolves (from minutes to 24 hours):

   ```bash
   dig _github-pages-challenge-savlab-in.savlab.in +nostats +nocomments +nocmd TXT
   ```

6. Back in the organisation's Pages settings, click **⋯** next to the domain → **Continue verifying** → **Verify**.
7. Leave the TXT record in place for good; removing it un-verifies the domain.

## 2. Turn on Pages for the repo

1. Push `main` to `savlab-in/savlab-site` (the repo must be public on the free plan).
2. Repo → **Settings** → **Pages**.
3. **Build and deployment** → Source: **Deploy from a branch**; Branch: `main`, folder `/ (root)`; **Save**.
4. **Custom domain**: enter `savlab.in` and **Save** (it should already show it, from the `CNAME` file).

GitHub recommends adding the custom domain in the repo (this step) before creating the DNS records below.

## 3. DNS records at your registrar

Remove any other `A`, `AAAA`, `ALIAS`, `ANAME` or `CNAME` records on `@` and `www` first (for example a registrar parking page); extra records can stop the HTTPS certificate from being issued.

Apex (`savlab.in`):

| Type | Name | Value |
|------|------|-------|
| A | `@` | `185.199.108.153` |
| A | `@` | `185.199.109.153` |
| A | `@` | `185.199.110.153` |
| A | `@` | `185.199.111.153` |
| AAAA | `@` | `2606:50c0:8000::153` |
| AAAA | `@` | `2606:50c0:8001::153` |
| AAAA | `@` | `2606:50c0:8002::153` |
| AAAA | `@` | `2606:50c0:8003::153` |

`www` (GitHub then redirects `www.savlab.in` to `savlab.in`):

| Type | Name | Value |
|------|------|-------|
| CNAME | `www` | `savlab-in.github.io` |

- The CNAME target is the organisation's `github.io` host, without the repo name.
- Don't create a wildcard record (`*.savlab.in`); GitHub warns it risks a domain takeover even with a verified domain.
- If your DNS has `CAA` records, one of them must allow `letsencrypt.org`, which issues the Pages certificate.

Check (changes can take up to 24 hours):

```bash
dig savlab.in +noall +answer -t A
dig savlab.in +noall +answer -t AAAA
dig www.savlab.in +noall +answer -t CNAME
```

## 4. Enable HTTPS

1. Repo → **Settings** → **Pages**: wait until the custom-domain DNS check passes and the certificate is issued. The **Enforce HTTPS** option can take up to 24 hours to become available.
2. Tick **Enforce HTTPS**.
3. If the certificate is still not issued long after DNS resolves, remove the custom domain, re-enter `savlab.in` and save again.

## 5. Final checks

```bash
curl -sI https://savlab.in/ | head -1
curl -sI http://savlab.in/ | grep -i '^location'
curl -s https://savlab.in/app-ads.txt
curl -sI https://savlab.in/privacy/sample/ | head -1
```

Expect `200`, a redirect to `https://savlab.in/`, the AdMob line with your real publisher id, and `200`.

Then set `https://savlab.in` as the developer website in each Play listing so AdMob can find `app-ads.txt`.
