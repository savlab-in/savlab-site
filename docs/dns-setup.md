# Point apps.savlab.in (Cloudflare DNS) at GitHub Pages

The site is the public repo `savlab-in/savlab-site`, published from `main` at `apps.savlab.in`. The apex `savlab.in` and `www` point at a separate server and stay as they are. The domain's nameservers are Cloudflare's, so every DNS record below is added in the Cloudflare dashboard.

Status (2026-12-07): all steps are done. https://apps.savlab.in is live with HTTPS, and https://savlab.in/app-ads.txt (and plain http) redirects to it. `app-ads.txt` still holds the placeholder publisher id until `_data/admob.yml` is filled in.

Checked on 2026-12-06 against:
- GitHub: [Managing a custom domain](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site), [Verifying your custom domain](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/verifying-your-custom-domain-for-github-pages), [Configuring a publishing source](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site), [Securing your site with HTTPS](https://docs.github.com/en/pages/getting-started-with-github-pages/securing-your-github-pages-site-with-https)
- AdMob: [app-ads.txt crawling](https://support.google.com/admob/answer/9679128)
- Cloudflare: [Create DNS records](https://developers.cloudflare.com/dns/manage-dns-records/how-to/create-dns-records/), [Proxy status](https://developers.cloudflare.com/dns/proxy-status/), [Encryption modes](https://developers.cloudflare.com/ssl/origin-configuration/ssl-modes/), [ERR_TOO_MANY_REDIRECTS](https://developers.cloudflare.com/ssl/troubleshooting/too-many-redirects/)

Re-check them if you do this much later.

In Cloudflare, every record is added the same way: select the `savlab.in` domain, go to **DNS → Records**, click **Add record**, fill in **Type**, **Name**, the target/content and **Proxy status**, then click **Save**. For **Name**, enter only the label (`apps`, `_github-pages-challenge-savlab-in`); Cloudflare adds `.savlab.in` itself.

## 1. Push `main`

```bash
git push -u origin main
```

The repo must stay public for Pages on GitHub's free plan.

## 2. Verify savlab.in for the organisation

Verifying `savlab.in` stops any other GitHub account from claiming it, or its immediate subdomains such as `apps.savlab.in`, for a Pages site. GitHub recommends doing it before adding the domain to the repo.

1. GitHub: your profile picture → **Settings** → **Organizations** → `savlab-in` → **Settings**.
2. In the sidebar, under "Code, planning, and automation", click **Pages**.
3. Click **Add a domain**, enter `savlab.in`, click **Add domain**. GitHub shows a TXT record; keep that page open.
4. Cloudflare: **DNS → Records → Add record**:

   | Type | Name | Content |
   |------|------|---------|
   | TXT | `_github-pages-challenge-savlab-in` | the value GitHub shows |

   TXT records are always DNS only, so there is no proxy setting. Click **Save**.
5. Check it resolves:

   ```bash
   dig _github-pages-challenge-savlab-in.savlab.in +nostats +nocomments +nocmd TXT
   ```

6. GitHub: back in the organisation's **Pages** settings, click **⋯** next to `savlab.in` → **Continue verifying** → **Verify**.
7. Leave the TXT record in Cloudflare for good; removing it un-verifies the domain.

## 3. Publish the repo from `main`

1. GitHub: `savlab-in/savlab-site` → **Settings** → in the sidebar, under "Code, planning, and automation", click **Pages**.
2. Under **Build and deployment** → **Source**, choose **Deploy from a branch**.
3. In the branch dropdown choose `main`, in the folder dropdown choose `/ (root)`, then click **Save**.
4. Under **Custom domain**, type `apps.savlab.in` and click **Save**. The `CNAME` file in the repo does not set this for you.

GitHub asks for the custom domain to be added here before the DNS record in step 4.

## 4. Point apps.savlab.in at GitHub Pages (DNS only)

First, in Cloudflare **DNS → Records**, delete any existing `A`, `AAAA` or `CNAME` record named `apps`. Today `apps.savlab.in` resolves through `savlab.in` to the apex server, either from an `apps` record or a wildcard (`*`) record. Leave the `@` and `www` records alone.

Add one record, with **Proxy status: DNS only** (grey cloud). Cloudflare turns the proxy on by default, so switch it off. With DNS only, visitors reach GitHub directly and GitHub can check DNS and issue the HTTPS certificate.

| Type | Name | Target | Proxy status |
|------|------|--------|--------------|
| CNAME | `apps` | `savlab-in.github.io` | DNS only |

- The target is the organisation's `github.io` host, without the repo name.
- An explicit `apps` record takes precedence over a wildcard for this name. GitHub still warns that a wildcard record (`*.savlab.in`) risks a domain takeover, so remove one if it exists and nothing else needs it.

Check the record (it must show `savlab-in.github.io` and GitHub's `185.199.x.153` addresses, not Cloudflare's or `savlab.in`):

```bash
dig apps.savlab.in +short
```

## 5. Wait for the certificate, then enforce HTTPS

1. GitHub: repo → **Settings** → **Pages**. Once the domain is saved, GitHub runs a DNS check and requests a Let's Encrypt certificate. DNS changes and the certificate can each take up to 24 hours.
2. When the **Enforce HTTPS** checkbox becomes available, tick it.
3. If the certificate is still missing long after DNS resolves, click **Remove** next to the custom domain, type `apps.savlab.in` again and click **Save**.

## 6. Optional: turn on the Cloudflare proxy afterwards

Only do this after step 5 works, and only with **Full (strict)**:

1. Cloudflare: select `savlab.in` → **SSL/TLS → Overview**. Under encryption mode, choose **Full (strict)**. GitHub's certificate is publicly trusted and matches `apps.savlab.in`, which is what Full (strict) requires. This mode applies to the whole zone, so check the apex server also has a valid certificate first.
2. Then in **DNS → Records**, edit the `apps` record and set **Proxy status** to **Proxied** (orange cloud).

Never use **Flexible**. In Flexible mode Cloudflare fetches the site from GitHub over plain HTTP. GitHub, with Enforce HTTPS on, answers every HTTP request with a redirect to HTTPS, so Cloudflare sends the visitor back to the same URL forever. Browsers then show `ERR_TOO_MANY_REDIRECTS` and the site is unreachable. The fix is **Full (strict)**, or setting the record back to DNS only.

If GitHub's Pages settings later report a DNS problem, or the certificate stops renewing, set the record back to **DNS only**.

## 7. Check it works

```bash
curl -sI https://apps.savlab.in/app-ads.txt | head -1
curl -sI https://apps.savlab.in/privacy/sample/ | head -1
curl -sI http://apps.savlab.in/ | grep -i '^location'
curl -s https://apps.savlab.in/app-ads.txt
```

Expect:
- `HTTP/2 200` for the first two;
- a redirect to `https://apps.savlab.in/` for the third;
- the AdMob line with your real publisher id for the fourth.

## 8. app-ads.txt for AdMob

Set `https://apps.savlab.in` as the developer website in each Play listing. AdMob's crawler starts from that hostname and probes up to one subdomain level, but its help pages also say the root domain must return `app-ads.txt` or redirect to it. So the apex server must answer for it too, with one of:

- a redirect from `https://savlab.in/app-ads.txt` to `https://apps.savlab.in/app-ads.txt` (preferred: one file to keep current);
- a copy of this repo's built `app-ads.txt`, kept identical.

Then check both:

```bash
curl -sIL https://savlab.in/app-ads.txt | grep -iE '^(HTTP|location)'
curl -s https://apps.savlab.in/app-ads.txt
```

The first must end in `HTTP/2 200` (after any redirect); the second must show the AdMob line. AdMob can take up to 24 hours to crawl.
