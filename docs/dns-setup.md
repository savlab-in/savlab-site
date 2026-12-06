# Point savlab.in (Cloudflare DNS) at GitHub Pages

The site is the public repo `savlab-in/savlab-site`, published from `main`. The domain's nameservers are Cloudflare's, so every DNS record below is added in the Cloudflare dashboard.

Checked on 2026-12-06 against:
- GitHub: [Managing a custom domain](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site), [Verifying your custom domain](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/verifying-your-custom-domain-for-github-pages), [Configuring a publishing source](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site), [Securing your site with HTTPS](https://docs.github.com/en/pages/getting-started-with-github-pages/securing-your-github-pages-site-with-https)
- Cloudflare: [Create DNS records](https://developers.cloudflare.com/dns/manage-dns-records/how-to/create-dns-records/), [Zone apex records](https://developers.cloudflare.com/dns/manage-dns-records/how-to/create-zone-apex/), [CNAME flattening](https://developers.cloudflare.com/dns/cname-flattening/set-up-cname-flattening/), [Proxy status](https://developers.cloudflare.com/dns/proxy-status/), [Encryption modes](https://developers.cloudflare.com/ssl/origin-configuration/ssl-modes/), [ERR_TOO_MANY_REDIRECTS](https://developers.cloudflare.com/ssl/troubleshooting/too-many-redirects/)

Re-check them if you do this much later.

In Cloudflare, every record is added the same way: select the `savlab.in` domain, go to **DNS → Records**, click **Add record**, fill in **Type**, **Name**, the target/content and **Proxy status**, then click **Save**. For **Name**, enter only the label (`@` for the apex, `www`, `_github-pages-challenge-savlab-in`); Cloudflare adds `.savlab.in` itself.

## 1. Push `main`

```bash
git push -u origin main
```

The repo must stay public for Pages on GitHub's free plan.

## 2. Verify savlab.in for the organisation

Verifying stops any other GitHub account from claiming savlab.in for its Pages site. GitHub recommends doing it before adding the domain to the repo.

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
4. Under **Custom domain**, type `savlab.in` and click **Save**. The `CNAME` file in the repo does not set this for you.

GitHub asks for the custom domain to be added here before the DNS records in step 4.

## 4. Point the apex and www at GitHub Pages (DNS only)

First, in Cloudflare **DNS → Records**, delete any existing `A`, `AAAA` or `CNAME` record on `savlab.in` (`@`) or `www`, such as ones Cloudflare imported when the domain was added. GitHub warns that extra records on these names can stop the certificate from being issued.

Set every record below to **Proxy status: DNS only** (grey cloud). Cloudflare turns the proxy on by default, so switch it off on each record. With DNS only, visitors reach GitHub directly and GitHub can check DNS and issue the HTTPS certificate.

### Main option: flattened CNAME at the apex

| Type | Name | Target | Proxy status |
|------|------|--------|--------------|
| CNAME | `@` | `savlab-in.github.io` | DNS only |
| CNAME | `www` | `savlab-in.github.io` | DNS only |

- Cloudflare flattens a CNAME at the apex automatically on every plan, including Free. It answers queries for `savlab.in` with the A and AAAA addresses of `savlab-in.github.io`. That is the same result as the `ALIAS`/`ANAME` record GitHub lists for apex domains.
- The target is the organisation's `github.io` host, without the repo name.
- GitHub then redirects `www.savlab.in` to `savlab.in`.

### Fallback: A and AAAA records at the apex

Use this instead of the apex CNAME if GitHub's DNS check in step 5 doesn't pass with the flattened CNAME. Keep the `www` CNAME from the table above.

| Type | Name | IPv4 / IPv6 address | Proxy status |
|------|------|---------------------|--------------|
| A | `@` | `185.199.108.153` | DNS only |
| A | `@` | `185.199.109.153` | DNS only |
| A | `@` | `185.199.110.153` | DNS only |
| A | `@` | `185.199.111.153` | DNS only |
| AAAA | `@` | `2606:50c0:8000::153` | DNS only |
| AAAA | `@` | `2606:50c0:8001::153` | DNS only |
| AAAA | `@` | `2606:50c0:8002::153` | DNS only |
| AAAA | `@` | `2606:50c0:8003::153` | DNS only |

Delete the apex CNAME before adding these: a name can't have a CNAME alongside other records.

Either way, don't add a wildcard record (`*.savlab.in`). GitHub warns it risks a domain takeover, even with a verified domain.

Check the records (both options must show GitHub's `185.199.x.153` and `2606:50c0:800x::153` addresses, not Cloudflare's):

```bash
dig savlab.in +short A
dig savlab.in +short AAAA
dig www.savlab.in +short
```

## 5. Wait for the certificate, then enforce HTTPS

1. GitHub: repo → **Settings** → **Pages**. Once the domain is saved, GitHub runs a DNS check and requests a Let's Encrypt certificate. DNS changes and the certificate can each take up to 24 hours.
2. When the **Enforce HTTPS** checkbox becomes available, tick it.
3. If the certificate is still missing long after DNS resolves, click **Remove** next to the custom domain, type `savlab.in` again and click **Save**.

## 6. Optional: turn on the Cloudflare proxy afterwards

Only do this after step 5 works, and only with **Full (strict)**:

1. Cloudflare: select `savlab.in` → **SSL/TLS → Overview**. Under encryption mode, choose **Full (strict)**. GitHub's certificate is publicly trusted and matches `savlab.in`, which is what Full (strict) requires.
2. Then in **DNS → Records**, edit the apex and `www` records and set **Proxy status** to **Proxied** (orange cloud).

Never use **Flexible**. In Flexible mode Cloudflare fetches the site from GitHub over plain HTTP. GitHub, with Enforce HTTPS on, answers every HTTP request with a redirect to HTTPS, so Cloudflare sends the visitor back to the same URL forever. Browsers then show `ERR_TOO_MANY_REDIRECTS` and the site is unreachable. The fix is **Full (strict)**, or setting the records back to DNS only.

If GitHub's Pages settings later report a DNS problem, or the certificate stops renewing, set the records back to **DNS only**.

## 7. Check it works

```bash
curl -sI https://savlab.in/app-ads.txt | head -1
curl -sI https://savlab.in/privacy/sample/ | head -1
curl -sI http://savlab.in/ | grep -i '^location'
curl -s https://savlab.in/app-ads.txt
```

Expect:
- `HTTP/2 200` for the first two;
- a redirect to `https://savlab.in/` for the third;
- the AdMob line with your real publisher id for the fourth.

Then set `https://savlab.in` as the developer website in each Play listing so AdMob can find `app-ads.txt`.
