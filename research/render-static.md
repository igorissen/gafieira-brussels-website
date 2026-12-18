---
id: research-render-static
type: research
status: complete
parent: 3
owner: dance-teacher
created: 2026-12-18
updated: 2026-12-18
---

# Render static sites — config-as-code, previews, headers/redirects and the domain cutover

Research for issue **#3**. All Render facts below were read from Render's own docs (fetched
2026-12-18), Render's published JSON Schema for `render.yaml`
(<https://render.com/schema/render.yaml.json>), Render's API reference
(<https://api-docs.render.com>), or measured directly against the live site with `dig`/`curl`/`openssl`.
Anything I could not confirm is listed in [Unconfirmed](#unconfirmed) and marked *(unconfirmed)* inline.

> **Measurement snapshot:** the live site `gafieira.brussels` is today served by the **existing Render
> static site** `gafieira-brussels-website.onrender.com` (build `./build.sh`, publish `dist/`). Its
> responses carry `rndr-id: …` and `server: cloudflare` (Render's own CDN), and its certificate is
> `CN=gafieira.brussels`, issuer **Google Trust Services WE1**, valid **2026-12-07 → 2027-03-08**.

---

## 1. Verdicts (what the decision ticket needs)

| Question | Verdict |
|---|---|
| Build command / publish dir for a Next.js `output: 'export'` site | `npm run build`, publish **`out`** (Render's own Next.js static-site example uses publish dir `out`). |
| Is `npm ci` right? | **Yes, but only with `SKIP_INSTALL_DEPS=true`.** By default Render *already* auto-installs dependencies for static sites; `npm ci` on top would install twice. |
| Node pinning: `.node-version` vs `NODE_VERSION` | Both supported. `NODE_VERSION` env var **wins** over `.node-version`. New services created after **2026-12-09 default to Node `24.24.0`**. Commit `.node-version`; use `NODE_VERSION` only to override. |
| Blueprint for a static site | `type: web` + `runtime: static`; `buildCommand`, `staticPublishPath`, `envVars`, `branch`, `autoDeployTrigger`, `previews.generation`, `headers`, `routes`, `domains`. **No `plan`, no `region`, no `startCommand`** (schema `additionalProperties: false`). |
| `headers` in blueprint | **Supported.** `[{ path, name, value }]`, all three required. |
| `redirects` in blueprint | **Supported, but the key is `routes:`**, not `redirects:`. `[{ type: redirect\|rewrite, source, destination }]`. Redirects are **always 301** — no status-code field. |
| `/fr` → `/` redirect | Possible, with two caveats: rules are **skipped if a file exists at that path**, and `source` must be a path (`/fr`, `/fr/*`). |
| PR previews on static sites | **Available on Hobby** ("single-service previews"). Each PR gets its own `onrender.com` URL, `X-Robots-Tag: noindex`, **no custom domain**. **Free** when the base service is a free static site. Pattern `<service>-pr-<number>.onrender.com` (community-observed, *(unconfirmed)*). |
| Can the domain move be zero-downtime? | **Not guaranteed, but near-zero.** See §6. Render forces a serial hand-off (a domain can only belong to one service), so there is a bounded window of seconds-to-a-few-minutes. It can be *made* near-invisible with the ordering in §7, but do not promise "zero". |
| Does Cloudflare proxying have to be paused? | **Moot today: the domain is not on Cloudflare.** Authoritative DNS is **Combell** (`ns1.combell.eu`, `ns3/ns4.combell.net`). The `server: cloudflare` header is Render's own CDN. Only Render's setup guide *asks* you to use "DNS only" during first-time verification. |
| Range requests for the 7 MB MP4 | **Yes — verified.** `HTTP/2 206` + `content-range: bytes 0-1023/6995430` served natively by the Render static site. |

---

## 2. Build command, publish directory, Node version

### Build command and publish path

Render's Next.js guide, static-export branch, says to create a **Static Site** with:

| Field | Value |
|---|---|
| Build Command | `yarn; yarn build` (i.e. install + build) |
| Publish Directory | `out` |

Source: <https://render.com/docs/deploy-nextjs-app.md> → "Deploy as a static site".

For this project the equivalent is `npm run build` → `out/` (Next.js `output: 'export'` writes `out`).
`staticPublishPath` is documented as *"the path to the directory that contains the static files to
publish, relative to `rootDir`"* (schema description), so `./out` is the right value.

### Does Render install dependencies itself?

Yes, for static sites — this is the part people get wrong:

> "By default, Render automatically attempts to detect and install your static site's dependencies. If
> you prefer to install dependencies manually, add a `SKIP_INSTALL_DEPS` environment variable to your
> site and set it to `true`. You can then include your own dependency installation as part of your
> site's build command."
> — <https://render.com/docs/static-sites.md> → "Dependency installation"

Consequences:

- `buildCommand: npm ci && npm run build` **without** `SKIP_INSTALL_DEPS=true` installs twice.
- The deterministic setup is: `SKIP_INSTALL_DEPS=true` + `buildCommand: npm ci && npm run build`, and a
  committed `package-lock.json` (`npm ci` fails hard if the lockfile is out of sync — which is the point).
- The zero-config setup is: no `SKIP_INSTALL_DEPS`, `buildCommand: npm run build`. Simpler, but you don't
  control the install flags. *(Which exact command auto-install runs — `npm install` vs `npm ci` — is
  not documented.)* *(unconfirmed)*

`envVars` on a static site are documented in the schema as *"environment variables for the static site
**build** process"* — i.e. build-time only. `NEXT_PUBLIC_*` values must therefore be set in Render's
env vars (or defaulted in code), because there is no runtime on a static site.

### Node version pinning — `.node-version` vs `NODE_VERSION`

Render resolves the Node version in **descending order of precedence**
(<https://render.com/docs/node-version.md>):

1. `NODE_VERSION` environment variable set on the service (dashboard / `render.yaml` `envVars`)
2. `.node-version` file at the repo root (single line, e.g. `20.18.0`)
3. `.nvmrc` at the repo root
4. `package.json` → `engines.node` (always give an upper bound)

Defaults that matter *right now*:

| Service creation date | Default Node |
|---|---|
| **2026-12-09 and later** | **`24.24.0`** |
| 2026-10-21 | `24.22.1` |
| 2026-01-14 | `22.22.0` |

So a static site created for the cutover in **December 2026 will build on Node 24.24.0 unless pinned**.

Recommendation: commit **`.node-version`** (it travels with the repo, is reviewable, and matches the
local dev version), and treat `NODE_VERSION` as the break-glass override. Don't set both.

Also relevant: Next.js keeps its compiler cache in `.next/cache`, which Render does **not** persist by
default; the Next.js guide's "Caching Next.js builds" section documents how to persist that directory.
Optional for a one-pager.

---

## 3. `render.yaml` blueprint for a static site (verified against the schema)

Authoritative source: the published JSON Schema at <https://render.com/schema/render.yaml.json>
(fetched 2026-12-18), cross-checked with <https://render.com/docs/blueprint-spec.md>.

### Allowed fields for a static site

From `definitions.staticService` (the schema's dedicated static-site object), with
`additionalProperties: false`:

```
type, name, runtime, buildCommand, staticPublishPath, previews,
pullRequestPreviewsEnabled (deprecated), buildFilter, headers, routes, envVars,
rootDir, repo, branch, domain, domains, autoDeploy, autoDeployTrigger,
preDeployCommand, ipAllowList, renderSubdomainPolicy
```

Notes:

- **`type: web` + `runtime: static`.** `type` accepts `web` for "a web service *or* static site"; the
  runtime discriminates. `type` and `runtime` cannot be changed after creation (`runtime: static` can
  never be changed at all).
- `required: ["type", "name", "runtime"]`; `buildCommand` is documented as required for non-Docker
  services.
- **Not allowed:** `plan` (static sites have no compute plan), `region` (global CDN), `startCommand`
  (static sites set `staticPublishPath` instead).
- `autoDeploy` (boolean) is **deprecated**; the current field is **`autoDeployTrigger`**:
  `commit` | `checksPass` | `off`. `autoDeployTrigger` wins if both are present; omitted ⇒ `commit` for
  a new service.
- `branch`: omit ⇒ repo default branch. **Omit it if you use preview environments**, otherwise every
  preview builds that branch instead of the PR branch (explicit warning in the blueprint reference).
- `previews.generation`: `automatic` | `manual` | `off` (static sites support only this subfield; no
  `numInstances`/`plan`). Deprecated equivalent: `pullRequestPreviewsEnabled: true`.
- `domains`: list of custom domains; adding a **root** domain auto-adds `www` redirecting to it (and
  vice versa) — matches the live `www → apex` 301 observed today.
- **Root-level** `previews.generation` (`automatic|manual|off`) controls *preview environments*, which is
  a different feature (Pro plan) from per-service PR previews.

### Draft blueprint (shape verified; values project-specific)

```yaml
# render.yaml — verified against https://render.com/schema/render.yaml.json (2026-12-18)
services:
  - type: web
    name: gafieira-brussels
    runtime: static
    repo: https://github.com/igorissen/<new-repo>
    # branch omitted on purpose: repo default branch == the deployed branch
    buildCommand: npm ci && npm run build
    staticPublishPath: ./out

    autoDeployTrigger: commit # commit | checksPass | off  (replaces autoDeploy)

    envVars:
      - key: SKIP_INSTALL_DEPS # we run `npm ci` ourselves
        value: "true"
      - key: NEXT_PUBLIC_SITE_URL
        value: https://gafieira.brussels

    previews:
      generation: automatic # automatic | manual

    headers:
      - path: /*
        name: X-Content-Type-Options
        value: nosniff
      - path: /*
        name: Referrer-Policy
        value: strict-origin-when-cross-origin
      - path: /*
        name: Permissions-Policy
        value: camera=(), microphone=(), geolocation=()
      - path: /_next/static/*
        name: Cache-Control
        value: public, max-age=31536000, immutable
      - path: /medias/*
        name: Cache-Control
        value: public, max-age=604800

    routes:
      - type: redirect
        source: /fr
        destination: /
      - type: redirect
        source: /fr/*
        destination: /

    # domains:              # deliberately NOT declared before the cutover:
    #   - gafieira.brussels # a domain can only belong to ONE service at a time
```

**Status of the example:** every field name/shape above is verified against the published schema.
What is *not* verified is the dashboard's behaviour when a Blueprint declares a domain that another
service still owns (see §6) — so keep `domains:` out of `render.yaml` until after the move, then add it
in the dashboard (or a second sync) if you want it declared as code.

---

## 4. `headers` and `routes` — exact schema

### Headers

Schema `definitions.header`:

```yaml
headers:
  - path: /*                     # string, required
    name: X-Frame-Options        # string, required
    value: sameorigin            # string, required
```

`path` is a relative path matched against **all** custom domains of the site; wildcards:
`/*` (everything), `/blog/*` (everything under `/blog/`), `/**/*` (paths with ≥2 slashes),
`/*.css`, `/**/*.css`. `name` is case-insensitive; `value` is sent verbatim. Source:
<https://render.com/docs/static-site-headers.md>.

For cache-control: the documented example values are of the form `public, max-age=86400`, and a
long-lived immutable policy for hashed assets is exactly what the field is for.

Observed default (measured, not documented): Render serves static files with
`cache-control: public, max-age=0, s-maxage=300`, both for HTML and for binaries. So today assets are
revalidated by the browser on every visit and only kept 5 minutes at the edge. A
`Cache-Control` rule for `/_next/static/*` is the single highest-value header rule for the new site.

### Redirects / rewrites

Schema `definitions.route`:

```yaml
routes:
  - type: redirect     # enum: redirect | rewrite   (required)
    source: /fr        # path only, no domain             (required)
    destination: /     # path or full public URL          (required)
```

Facts that constrain the `/fr` → `/` requirement:

- **Redirect is always `301 Moved Permanently`.** There is no status-code field — no 302/307/308.
  Source: <https://render.com/docs/redirects-rewrites.md>.
- **A rule never fires if a resource exists at that path.** Matching order is: file exists → serve it;
  else first matching rule; else 404. So if the export produces `/fr/index.html`, a `/fr` redirect will
  **not** apply. Either don't generate `/fr`, or redirect at the `/fr/*` level *and* remove the page.
- `source` must be a path; the docs also state you **can't apply rules to the domain root** while
  simultaneously saying `/` counts as a path component — contradictory. Use `/fr` and `/fr/*`, don't
  rely on `/` as a source. *(root-source behaviour: unconfirmed)*
- Wildcards: in `source`, `*` matches the rest of the path; in `destination`, `*` is replaced by the
  captured string (`/*` → `/blog/*`). Placeholders (`:postid`) are also supported.
- Trailing-slash nicety: `destination: /` from `/fr/*` will collapse nested FR paths to the home page.

The dashboard also exposes these (docs: "Setting redirect and rewrite rules in the Render Dashboard"),
but the docs don't name the panel. *(exact dashboard label: unconfirmed)*

---

## 5. PR previews on static sites

Two different features; don't mix them up.

| | **Service previews** (PR previews) | **Preview environments** |
|---|---|---|
| Scope | one service | whole Blueprint (all services + datastores) |
| Plan needed | **Hobby** ("single-service previews ✓") | **Pro or higher** |
| For a static site | yes, first-class | yes, but pointless for a one-service site |
| Enable | service **Previews** page → *Pull Request Previews* → *Edit* → **Manual**/**Automatic** → *Save*; or `previews.generation` | root `previews.generation` in `render.yaml` |
| Trigger (manual) | label `render-preview`, or `[render preview]` in the **PR title** | — |
| Skip (automatic) | label `render-preview-skip`, or `[skip preview]` / `[preview skip]` in the PR title | — |
| URL | its own `onrender.com` URL | per-service `onrender.com` URLs |
| Cost | **same rate as the base service**, prorated by the second ⇒ **free** for a free static site | compute of the copies |
| Custom domain | **no** — previews are `onrender.com` only | no |
| Lifecycle | created/updated per push, auto-deleted on PR merge/close | deleted on merge/close, or `expireAfterDays` |

Source: <https://render.com/docs/service-previews.md>, <https://render.com/docs/preview-environments.md>,
<https://render.com/pricing.md>.

URL shape: the docs only say *"its own `onrender.com` URL"*; a Render community/support answer shows
`https://my-app-pr-12.onrender.com/` (service name + `-pr-` + PR number). *(exact pattern: unconfirmed —
it is an implementation detail, so hard-code nothing against it; read the URL from the PR's deployment
link.)*

Other preview facts worth knowing:

- All previews get `X-Robots-Tag: noindex` automatically.
- Previews copy the base service's settings **at creation time** — later base-service changes don't
  propagate.
- The app can detect a preview via `IS_PULL_REQUEST=true`.
- `branch:` in `render.yaml` breaks previews for the reason quoted in §3.

For this project: `previews.generation: automatic` is free and gives a real URL per PR — useful for
reviewing the one-pager before the cutover, and harmless afterwards (no domain involvement).

---

## 6. Moving a custom domain between two Render services

### The hard constraint

A hostname can belong to **exactly one** Render service at a time. Attempting to add it elsewhere fails
with:

> "This domain already exists on another site. Please delete it from that site and try again."

And Render support's own instruction for the same situation:

> "You'll need to remove the domain from the old service before adding it to the new one." … "you may
> have some missed requests to the custom domain between removing it from one service, adding it to the
> other and updating the CNAME."
> — Render community threads `t/how-to-change-region/3566` and `t/unable-to-reuse-custom-domain/39514`
> (quoted from search results; the forum is not fetchable from this environment — *(secondary source,
> support-authored)*).

The API reference documents **`409 Conflict`** as a response of `POST /services/{serviceId}/custom-domains`
(<https://api-docs.render.com/reference/create-custom-domain.md>), consistent with that error. There is
**no** "move domain" endpoint and **no** documented transfer procedure — the docs only describe
add → DNS → verify. So the runbook below is derived from the documented primitives plus the
support-quoted constraint.

### What is actually serialized, and what is not

Three separate things are in play; only one of them forces an outage window:

1. **DNS** — where the name resolves. Apex is a Combell **ALIAS** (a `TYPE65402` script record whose body
   resolves `gafieira-brussels-website.onrender.com`), `www` resolves the same way. Measured today:
   both apex and `www` resolve to `216.24.57.16` / `216.24.57.18`, which are **Render edge IPs shared by
   every Render service** (`…onrender.com` → `gcp-us-west1-1.origin.onrender.com` → `cdn.cloudflare.net`).
   `svelte.onrender.com` resolves to the exact same pair. **Conclusion: Render routes by `Host`/SNI at a
   shared edge, not by which `onrender.com` name the CNAME points at.** Changing the ALIAS target
   therefore does not change where packets go — it only changes which service *name* Render's
   verification sees. *(Routing model: strongly inferred from measurement; not stated in the docs —
   treat as working hypothesis and re-verify with `curl --resolve` before relying on it.)*
2. **Domain ownership inside Render** — this is the serialized part. Remove from A, add to B.
3. **TLS** — Render issues per-hostname certs from Let's Encrypt / Google Trust Services at verification
   time. Today's cert is GTS `WE1`, `CN=gafieira.brussels`, valid to 2027-03-08. TLS is terminated at
   Render's edge; browsers talking HTTPS to `gafieira.brussels` hit the same shared edge regardless of
   which service answers. Whether the existing certificate object is **reused** during the move or
   **re-issued** (and whether there is a window where the handshake fails or serves a wrong cert) is
   **not documented**. *(unconfirmed)*

### Cloudflare

The brief said the site sits "behind Cloudflare". Measured: it does **not**. Authoritative NS are
**Combell**; there is no Cloudflare zone/proxy/orange cloud in the path. `server: cloudflare` and
`cf-ray` are Render's own CDN/DDoS layer, which fronts *every* `onrender.com` site. So:

- There is **no proxying to pause** and **no Cloudflare "DNS only" toggle** for this domain.
- Render's Cloudflare guide (`configure-cloudflare-dns.md`) is irrelevant unless the domain is moved to
  Cloudflare first — don't add that step.
- If you *did* move DNS to Cloudflare and proxy it, browser-facing TLS would become Cloudflare's
  (removing TLS risk from the swap) and `s-maxage=300` would give ~5 minutes of stale-while-broken cover
  during the swap. That is the only documented-ish way to harden against the window, and it is a
  separate decision, not required.

### Measured DNS/TLS facts to carry into the runbook

| Item | Value (2026-12-18) |
|---|---|
| NS | `ns1.combell.eu`, `ns3.combell.net`, `ns4.combell.net` |
| Apex | ALIAS (`TYPE65402`) → `gafieira-brussels-website.onrender.com`; records TTL **3600** |
| Apex A records returned | `216.24.57.16`, `216.24.57.18` (Render edge) **+ `217.21.190.139`** |
| `217.21.190.139` | **Combell static hosting.** Over HTTP it serves a **2017 nginx page** (`last-modified: Tue, 26 Dec 2017`); nothing on 443. → a **stale/leftover A record that leaks traffic to Combell on plain HTTP.** Remove it in pre-flight. |
| `www` | same target set; `https://www.gafieira.brussels` → **301 → `https://gafieira.brussels/`** (Render's automatic `www` → apex) |
| AAAA | **none** (good — Render is IPv4-only and docs say remove AAAA) |
| Cert | GTS `WE1`, `CN=gafieira.brussels`, 2026-12-07 → 2027-03-08 |
| Default cache headers | `cache-control: public, max-age=0, s-maxage=300` |

### Expected downtime — honest answer

Not zero. The unavoidable window is between *"removed from the old service"* and *"verified on the new
service"*:

- Render's own docs for `Verify` warn that after verification you may still see a **502 Bad Gateway**
  *"Render might still be updating routing rules for your service"* — i.e. routing updates are not
  instantaneous after the click.
- During the gap the hostname is unattached: expect `404` (`x-render-routing: no-server`) or `502`,
  not a graceful fallback.
- Practically: **seconds to a couple of minutes**. It is *not* minutes-to-hours, because (a) DNS does not
  need to change for routing and (b) both services already exist and are built. Schedule it off-peak
  (Brussels evening/night) and have the rollback tab open.
- Edge cache gives accidental cover: pages already cached at Render's edge (`s-maxage=300`) may keep
  serving for up to 5 minutes for some visitors. That is luck, not a plan.

### Ordering that minimises the window (and why)

1. **Change the DNS target first**, while the *old* service still owns the domain. Because the apex/www
   ALIAS points at an `onrender.com` name that resolves to the same shared edge IPs, traffic keeps
   flowing to the old service (Host-based routing) — the site stays up while Render's verification of the
   *new* service becomes satisfiable. This is the step that buys you "instant verify later".
2. **Then** swap ownership (remove from old → add to new → Verify) in one sitting.
3. Never point DNS at the new service *after* removing it from the old one and then wait for TTL — that
   adds DNS propagation (TTL 3600) on top of the routing gap. Not needed, because the IPs are identical.

### Rollback path

Symmetric and fast, because the old service is untouched and still has its build artifacts:

1. New service: remove `gafieira.brussels` (and the auto-added `www`).
2. Old service: add `gafieira.brussels` → `Save`; auto-adds `www`.
3. Click **Verify** (DNS still resolves to Render's edge, so verification should pass quickly).
4. Optionally point the Combell ALIAS back at `gafieira-brussels-website.onrender.com`.

Separately, Render's **Rollbacks** feature (<https://render.com/docs/rollbacks.md>) reverts a *deploy*
within a service: service → **Deploys** → pick a successful deploy → **Rollback** → **Rollback to this
deploy**. It reuses retained build artifacts, and the dashboard triggers disable auto-deploys as a
safety. That covers "new site built badly", not "domain attached to the wrong service".

---

## 7. Draft cutover runbook (human-executed)

Legend: **[C]** = Combell DNS panel, **[R-old]** = Render dashboard, old service
(`gafieira-brussels-website`), **[R-new]** = Render dashboard, new service.

### Phase 0 — pre-flight (day before, no risk)

1. [C] **Delete the stale A record `217.21.190.139`** for `@` (and for `www` if present). Confirm no
   `AAAA` records exist for `@` or `www`. Re-check with `dig +short gafieira.brussels A` → must return
   only `216.24.57.16`/`.18`.
2. [R-old] **Record the current state** before touching anything: service name/ID, custom domains list,
   publish path, build command, a screenshot of the *Custom Domains* panel. Confirm the `onrender.com`
   hostname (`gafieira-brussels-website.onrender.com`).
3. [C] Record the current DNS records verbatim (ALIAS target, TTL 3600, any TXT/MX).
4. Confirm **which service holds both hostnames**: after adding the apex, Render also lists `www`; both
   must be removed from the old service at cutover. Check both appear in [R-old]'s *Custom Domains*.
5. Build the new site in the new repo; check locally that `out/index.html` exists and the MP4 is copied.
6. [R-new] Create the **static site** (see §3 for values): *New* → *Static Site* → connect repo →
   **Build Command** `npm ci && npm run build`, **Publish Directory** `out`, env vars
   (`SKIP_INSTALL_DEPS=true`, any `NEXT_PUBLIC_*`), branch = default.
7. [R-new] **Verify on the `onrender.com` URL only** (never add the domain yet):
   - `curl -sI https://<new>.onrender.com` → 200
   - `curl -sI -H 'Range: bytes=0-1023' https://<new>.onrender.com/medias/video-gafieira.mp4` → **206** with `content-range`
   - `curl -sI https://<new>.onrender.com/_next/static/...` → check the `cache-control` you configured
   - `curl -sI https://<new>.onrender.com/fr` → 301 to `/` (if you rely on the route rule)
   - visual diff against the old site; check mobile + the MP4 autoplay
8. [R-new] Optional but cheap: enable *Previews* → *Pull Request Previews* → **Automatic** so the site
   gets free per-PR URLs before cutover.

### Phase 1 — make verification instant (day before or morning of; user-invisible)

9. [C] Point the apex **ALIAS** at the **new** `onrender.com` hostname; do the same for `www`.
   TTL stays 3600. **The site stays up** because both targets resolve to Render's shared edge and the
   domain still belongs to the old service. *(Re-verify this assumption right after the change:
   `curl -sI https://gafieira.brussels` must still return 200 with an `rndr-id` header.)*
10. Wait for propagation, then confirm from a second network: `dig +short gafieira.brussels A` →
    Render IPs; `curl -sI https://gafieira.brussels` → 200.

> **If you don't trust step 9's assumption** (routing by Host, not by CNAME target), do it in the same
> sitting as Phase 2 instead: step 9 → step 11 → step 12 → step 13, back-to-back. Nothing breaks either
> way; you only trade "the verification is already satisfiable" for "I changed DNS one minute ago".
> Do **not** skip step 9 and then wait for DNS **after** taking the domain off the old service — that
> stacks a 3600 s TTL on top of the routing gap.

### Phase 2 — the swap (low-traffic window; expect a short error window)

11. [R-old] *Settings* → *Custom Domains* → **remove** `gafieira.brussels` (and the auto-added `www`).
    From here until step 13 the hostname is unattached.
12. [R-new] *Settings* → *Custom Domains* → **+ Add Custom Domain** → `gafieira.brussels` → *Save*.
    Render auto-adds `www` redirecting to the apex.
13. [R-new] Click **Verify** next to `gafieira.brussels` (and `www` if listed separately). Wait for
    *Verified* and for TLS issuance. If verification fails: wait 2–3 minutes, retry, then check
    `dig` against the authoritative NS.
14. Watch for the documented post-verify **502** window; retry for up to ~5 minutes before concluding
    anything is broken.

### Phase 3 — verify the cutover (within minutes)

15. `curl -sI https://gafieira.brussels` → 200, `rndr-id` present.
16. `curl -sI https://www.gafieira.brussels` → **301** → `https://gafieira.brussels/`.
17. TLS: `openssl s_client -connect gafieira.brussels:443 -servername gafieira.brussels` → cert for
    `CN=gafieira.brussels`, not expired (a *new* validity window is expected if it was re-issued).
18. Range: `curl -sI -H 'Range: bytes=0-1023' https://gafieira.brussels/medias/video-gafieira.mp4`
    → **206** + `content-range` (this is the ticket's MP4 question, verified end-to-end on the old site
    today and expected identical on the new one).
19. TTFB / HTML size sanity (`curl -so /dev/null -w '%{time_starttransfer}\n'`), redirects for `/fr`,
    and a real browser check (video plays, no mixed content, no 404s in devtools).
20. [R-old] Leave the old service **deployed and idle** for at least a week — it is the rollback. Don't
    delete it, don't disable its deploys before you're sure.

### Phase 4 — tidy up (after ~1 week of clean traffic)

21. Optionally declare `domains: [gafieira.brussels]` in `render.yaml` so the domain is code-managed
    from then on (verify a sync shows no destructive change first).
22. Optionally set *Render Subdomain* → **Disabled** (`renderSubdomainPolicy: disabled`) so the old
    `onrender.com` name stops being an indexable duplicate.
23. Delete the old service's domain entries (they're already gone), then the old service itself.
24. Re-check Combell: no stale `A`/`AAAA`, ALIAS → new hostname, MX/TXT untouched.

### If it goes wrong

- **Rollback (fast, symmetric):** [R-new] remove the domain → [R-old] add `gafieira.brussels` → *Save* →
  **Verify**. Optionally point the Combell ALIAS back. Total time: minutes, and the old service's
  artifacts are still there.
- **Bad build on the new service:** service → *Deploys* → *Rollback* → *Rollback to this deploy*.
- **TLS oddity:** remove/re-add the domain to force re-verification; if it persists, that's a Render
  support ticket (the domain is a `.brussels` apex, which is ordinary).

---

## 8. Range requests — measured, not inferred

`GET` with `Range: bytes=0-1023` against the **current Render static site**, both through the custom
domain and directly at the `onrender.com` hostname (so no Cloudflare-proxy ambiguity):

```
HTTP/2 206
content-type: video/mp4
content-range: bytes 0-1023/6995430
cache-control: public, max-age=0, s-maxage=300
rndr-id: …            ← Render served it
cf-cache-status: MISS  ← direct origin fetch, and still 206
```

(No `accept-ranges` header is sent, but `206` + `content-range` is the authoritative signal.)

File size in the repo: `medias/video-gafieira.mp4` = **6 995 430 bytes** (6.99 MB, "7 MB" in the ticket).
Also confirmed 206 on a plain PNG asset of another Render static site (`svelte.onrender.com/favicon.png`),
which rules out a per-file quirk.

Nuance: **text** assets (`/global.css`, `/build/bundle.css`) returned `200` for a range request, both with
and without `Accept-Encoding: identity`. Compressed text is not range-served. Irrelevant for an MP4 (not
compressible, served as-is).

So: seeking in the 7 MB video works natively on a Render static site. No special config.

---

## 9. Cost/limits worth knowing before the decision

- **Static sites have no compute plan ⇒ no monthly compute charge.** Hosting cost is bandwidth + build
  pipeline minutes.
- **Hobby ($0/mo):** 5 GB outbound bandwidth included, then **$0.15/GB**; **2 custom domains** included,
  then $0.25/domain/mo; **500 pipeline minutes/mo**, then $5 per 1 000; up to 25 services.
- **Pro ($25/mo):** 25 GB bandwidth, 15 custom domains, 1 000 pipeline minutes, full-stack previews.
- **Bandwidth reality check for this site:** the MP4 alone is ~7 MB per full load. 5 GB ≈ **~700 full
  video plays/month** before overage. If the video autoplays on the landing page and the site gets any
  traffic, Hobby's 5 GB is the number to watch — 25 GB (Pro) ≈ ~3 600 plays. Mitigations that don't cost
  money: `preload="none"` + poster (already in the design), or serve the video from a cheaper host.
- Apex + `www` are two entries in the Custom Domains list, and adding one auto-adds the other. On Hobby
  (2 included) that plausibly consumes the whole allowance, so a third hostname (e.g. a staging domain)
  would cost $0.25/mo. *(Whether the auto-added redirect entry is billed as a domain: unconfirmed.)*
- Static sites count against **pipeline minutes** (build time), not compute.
- PR previews are billed like the base service ⇒ **free** for a free static site.

Sources: <https://render.com/pricing.md>, <https://render.com/docs/static-sites.md>.

---

## 10. Unconfirmed

These are the gaps; the runbook above is written so that none of them can cause data loss.

1. **Exact PR-preview URL pattern.** Docs say only "its own `onrender.com` URL". Community evidence:
   `<service>-pr-<number>.onrender.com`. Read the URL from the PR deployment link instead of building it.
2. **Whether a newly added domain serves traffic before `Verify` succeeds.** Docs imply verification then
   routing; assume 404/502 until *Verified* and don't plan around pre-verify serving.
3. **TLS during the move:** reused cert vs. fresh ACME issuance, and whether a handshake gap exists.
   Mitigate by having the rollback ready; check `openssl s_client` in step 17.
4. **Whether the dashboard's Custom Domains list has a per-domain remove action and its exact label.**
   The API documents `DELETE /services/{serviceId}/custom-domains/{id|name}`; the dashboard is implied by
   the error message ("delete it from that site").
5. **Exact dashboard panel names** for headers and redirects/rewrites (docs show screenshots, not labels).
   Verified verbatim labels used above: *New > Static Site*, *Deploy Static Site*, *Settings*,
   *Custom Domains*, *+ Add Custom Domain*, *Save*, *Verify*, *Render Subdomain*, *Previews*,
   *Pull Request Previews*, *Edit*, *Deploys*, *Rollback*, *Rollback to this deploy*.
6. **Which command Render's automatic dependency install runs** (`npm install` vs `npm ci`).
7. **Hobby bandwidth after overage for static sites:** the pricing table lists 5 GB + $0.15/GB workspace-
   wide; whether static-site CDN traffic is metered identically to service egress is *stated*, not
   separately documented.
8. **Blueprint `domains:` behaviour during the overlap** (declaring a domain on the new service while the
   old one still holds it). Don't do it; add the domain in the dashboard.
9. **Root-path (`/`) as a redirect `source`** — the docs contradict themselves.
10. **Host-header routing inference** (§6.1) — measured indirectly, not documented. One `curl --resolve`
    after step 9 is the check that makes it safe.

---

## 11. Sources

Primary (fetched 2026-12-18):

- <https://render.com/docs/static-sites.md> — static site features, PR previews, dependency install, `SKIP_INSTALL_DEPS`, custom domains, bandwidth/pipeline accounting
- <https://render.com/docs/blueprint-spec.md> — field-by-field reference, `type`/`runtime`, `autoDeployTrigger`, `branch`, `previews`, `domains`, `headers`, `routes`
- <https://render.com/schema/render.yaml.json> — **authoritative** field list for `staticService`, `header`, `route`, `staticServicePreviews`, `previewsGeneration`
- <https://render.com/docs/custom-domains.md> — add → DNS → verify, auto `www` pairing, TLS issuance, `onrender.com` disabling, 502-after-verify warning
- <https://render.com/docs/configure-cloudflare-dns.md> — "DNS only" during verification (not applicable here: DNS is Combell)
- <https://render.com/docs/configure-other-dns.md> — apex via ALIAS/ANAME, `216.24.57.1` fallback, remove AAAA
- <https://render.com/docs/tls.md> — Let's Encrypt + Google Trust Services, auto-renewal
- <https://render.com/docs/static-site-headers.md> — header syntax and path wildcards
- <https://render.com/docs/redirects-rewrites.md> — 301-only, resource-wins ordering, wildcards/placeholders, root restriction
- <https://render.com/docs/service-previews.md> — PR previews, manual/automatic, labels, billing, `noindex`, `IS_PULL_REQUEST`
- <https://render.com/docs/preview-environments.md> — Pro requirement, Blueprint-wide copies, `expireAfterDays`
- <https://render.com/docs/node-version.md> — precedence, default `24.24.0` for services created ≥ 2026-12-09
- <https://render.com/docs/deploy-nextjs-app.md> — static export build `out`
- <https://render.com/docs/rollbacks.md> — dashboard rollback, artifact retention, auto-deploy disable
- <https://render.com/docs/infrastructure-as-code.md> — Blueprint setup and sync behaviour
- <https://render.com/pricing.md> — Hobby/Pro bandwidth, custom-domain allowances, preview tiers, pipeline minutes
- <https://api-docs.render.com/reference/create-custom-domain.md> — `POST /services/{serviceId}/custom-domains`, `409 Conflict`, `verificationStatus`, `redirectForName`
- <https://api-docs.render.com/reference/delete-custom-domain.md> — `DELETE` by id or name (rollback primitives)

Secondary / support-authored:

- <https://community.render.com/t/how-to-change-region/3566> — "remove the domain from the old service before adding it to the new one"; "you may have some missed requests"
- <https://community.render.com/t/unable-to-reuse-custom-domain/39514> — the "already exists on another site" error
- <https://community.render.com/t/static-site-and-web-service-communication-in-pull-requests/5218> — `my-app-pr-12.onrender.com` preview hostname example

Measured (this session):

- `dig` / `dig @ns1.combell.eu` for `gafieira.brussels` and `www` (NS, ALIAS `TYPE65402`, A set, AAAA)
- `curl -I`, `curl -H 'Range: …'` against `gafieira.brussels`, `www.gafieira.brussels`, `gafieira-brussels-website.onrender.com`, `svelte.onrender.com`
- `openssl s_client` for the live certificate (issuer/dates)
- `curl --resolve` against `217.21.190.139` (Combell static host, 2017 page over HTTP)
