# Render cutover runbook — gafieira.brussels

Moves `gafieira.brussels` from the prototype's Render service to the new static
site built from `igorissen/gafieira-brussels`. Written for the human at the
dashboard; every code-side artefact is committed and linked here.

- Blueprint: [`render.yaml`](../../render.yaml)
- Checks: [`scripts/cutover-check.sh`](../../scripts/cutover-check.sh)
- Origin of the findings: Render research on the migration map, measured
  2026-12-18.

## Ownership

| Area | Owner | Scope |
| --- | --- | --- |
| Repo, `render.yaml`, check script, runbook | agent | change by PR only |
| Render dashboard | human | create the service, add/remove domains, Verify, delete the old service |
| Combell DNS | human | delete the stale A record, edit ALIAS and `www`, add the Search Console TXT |
| Google Search Console | human (teacher's account) | verify the domain property, submit the sitemap |
| Merge to `main` | human | review the PR; Render auto-deploys on merge |

Nothing in this runbook needs the agent during the window. If a step fails,
stop and record it on the ticket rather than improvising.

## What is deployed

- Service `gafieira-brussels`: `type: web` + `runtime: static`, branch `main`,
  `autoDeployTrigger: commit`. No `plan`, no `region`, no `startCommand` —
  Render rejects them on static sites.
- Build `npm ci && npm run build`; publish `out`.
- Env: `SKIP_INSTALL_DEPS=true` only. Render installs dependencies
  automatically for static sites; without the flag the build installs twice.
  No secrets, no `NEXT_PUBLIC_*` values.
- Node comes from the repo's `.node-version`, which Render reads. **Do not also
  set `NODE_VERSION`** — it would silently win and split the source of truth.
- PR previews: automatic, free on Hobby, own `onrender.com` URL, built-in
  `X-Robots-Tag: noindex`, never the custom domain.
- `domains:` stays out of the blueprint until Phase 4.

## Facts this runbook relies on

- NS is **Combell**. There is no Cloudflare zone to pause; `server: cloudflare`
  on responses is Render's own CDN. `www` → apex is Render's automatic
  pairing, not a DNS redirect.
- The apex ALIAS is a Combell `TYPE65402` record →
  `gafieira-brussels-website.onrender.com`; TTL 3600.
- A **stale Combell A record `217.21.190.139`** is live and serves a 2017 nginx
  page over plain HTTP. It must be deleted. No AAAA records exist.
- Every `onrender.com` site resolves to Render's shared edge
  (`216.24.57.16` / `.18`); Render routes by Host/SNI. Moving the ALIAS early
  does not move traffic.
- The domain hand-off is **not zero-downtime**: remove → add → Verify, with a
  documented 502 of seconds to ~3 minutes.
- MP4 range requests are native (`206`); CSS/JS are not range-served.
- Current default headers are `cache-control: public, max-age=0, s-maxage=300`;
  the blueprint replaces them.
- Hobby egress is 5 GB/month. The MP4 is 6.99 MB → ~700 full plays/month
  before overage.

## Access checklist (before the day)

- [ ] Render account can see the old service and **Settings → Custom Domains**.
- [ ] Combell login can edit DNS for `gafieira.brussels`, including TXT.
- [ ] The teacher's Google account can add a Search Console domain property.
- [ ] `main` in the new repo is green (all required checks) and Render has
      deployed the current `main`.
- [ ] The old service is untouched and still serving.

## Phase 0 — pre-flight (day before; no risk, no traffic change)

1. **Combell — delete the stale A record.** Remove `217.21.190.139` from the
   apex and from `www` if present. Leave every other record alone. Confirm with
   `dig A gafieira.brussels` and `dig AAAA gafieira.brussels` (no AAAA).
2. **Record the old service.** Service id, name, custom domains, build command,
   publish path, resulting `onrender.com` hostname; screenshot *Custom Domains*.
3. **Record DNS verbatim.** ALIAS target and type, TTL, MX, TXT, CAA. This is
   the rollback reference; paste the values into the ticket.
4. **Confirm both hostnames on the old service** — `gafieira.brussels` and
   `www.gafieira.brussels`. Both have to be removed in Phase 2.
5. **Search Console — verify now.** Add a **Domain property** for
   `gafieira.brussels` in the teacher's account; it gives a TXT record. Add
   that TXT at Combell and verify. TXT has no effect on serving.
6. **Build locally from a clean clone:** `npm ci && npm run build`. Confirm
   `out/index.html`, `out/en/index.html`, `out/404.html`, `out/sitemap.xml`,
   `out/robots.txt`, the MP4 and `out/media/`.
7. **Create the service from the blueprint.** Render → **New → Blueprint** →
   select `igorissen/gafieira-brussels`, branch `main` → service
   `gafieira-brussels` appears → apply. The build command, publish path, env
   var, headers, routes and previews come from `render.yaml`; the service is
   created **without a custom domain**. Record the `onrender.com` URL.
8. **Verify on the preview only** —
   `./scripts/cutover-check.sh https://<service>.onrender.com --preview`, plus
   the manual list in Phase 3. Fix anything red before touching DNS.
9. **One-time Lighthouse** (mobile preset) against the preview URL. Floors:
   performance ≥ 0.90, accessibility ≥ 0.95, best-practices ≥ 0.95, SEO ≥ 0.95.
   Prototype baseline on a compressed server: 0.95 / 1.00 / 0.96 / 1.00.
   Record the four numbers on the ticket. Not a recurring gate.
10. **Manual keyboard pass** on the preview: tab order follows the page, focus
    is visible everywhere, the mobile menu traps focus and closes with Escape,
    video play/pause works from the keyboard, the language toggle lands on the
    same section, and the calendar is reachable without a mouse.
11. **Confirm preview behaviour:** open a PR and check its preview URL exists
    and sends `X-Robots-Tag: noindex`; confirm the production preview URL still
    has the canonical pointing at `https://gafieira.brussels`.

## Phase 1 — pre-point DNS (user-invisible)

12. **Combell — point the records at the new host.** Apex ALIAS target →
    `gafieira-brussels.onrender.com`; `www` record → the same target using the
    record type already in use; TTL 3600.
13. **Prove nothing moved yet.** `curl -sI https://gafieira.brussels` must
    still return 200 with an `rndr-id` header (the old service still owns the
    hostname). Check `dig` from a second network.
14. **Do not add the custom domain yet.** The routing still belongs to the old
    service; only Render's verification data changed.

## Phase 2 — the swap (scheduled window)

Window: a weekday **09:00–11:00 Brussels**, when class traffic is lowest.
Record the chosen date on the ticket.

15. **Old service → Settings → Custom Domains** → remove
    `gafieira.brussels`, then `www.gafieira.brussels`.
16. **New service → Settings → Custom Domains → + Add Custom Domain** →
    `gafieira.brussels` → Save. Render auto-adds `www` as a 301 to the apex.
17. **Verify** the apex (and `www` if listed separately). Wait for *Verified*
    and a TLS certificate.
18. **Expect a 502.** Retry up to **5 minutes** before declaring failure. Do
    not roll back inside that window; the window is documented.
19. **Run the checks:** `./scripts/cutover-check.sh https://gafieira.brussels --live`.

## Phase 3 — verify (same sitting)

20. The check script is green, including: apex 200, `www` one-hop 301, `/fr`
    and `/fr/` 301 to `/`, bare `/en` either 301 to `/en/` or 200 with the
    `/en/` canonical as the only indexed form, MP4 206 with `content-range`,
    immutable `/_next/static/*`, `max-age=0` HTML, security headers, no
    `x-robots-tag` on the live host, `sitemap.xml` and `robots.txt` served as
    files, a real `404` for a missing path, and a valid certificate.
21. **Browser pass, both locales** (`/`, `/en/`): anchors and the language
    toggle (hash preserved), both calendar venues and their months, tooltips,
    video plays with its poster, `mailto:`/`wa.me` links, the 404 page, and
    images at **420 / 720 / 820 / 1024** plus a DPR-2 viewport (correct
    `srcset` variant, no upscaling, AVIF/WebP chosen). December renders the
    **regular** copy; the seasonal swap is covered by Playwright, do not fake a
    clock in production.
22. **Search Console:** submit `https://gafieira.brussels/sitemap.xml`; confirm
    it fetches and lists `/` and `/en/` with the `fr-BE` / `en` / `x-default`
    alternates. URL-inspect `/` and `/en/`; the declared canonical must match.
23. **Metadata spot-checks:** live `hreflang` set and self-canonicals use the
    trailing-slash absolute URLs; JSON-LD parses (Rich Results Test, one
    `EducationalOrganization` + `Course`); the absolute OG image returns 200;
    the favicon returns 200.
24. **Confirm noindex scope:** a PR preview still sends `X-Robots-Tag:
    noindex`; the live domain does not.
25. **Keep the old service deployed and idle.** It is the rollback. Announce
    the cutover.

## Phase 4 — tidy (7 days later, if nothing regressed)

26. **Add `domains: [gafieira.brussels]`** to `render.yaml` in a PR. Trigger a
    blueprint sync and confirm it does not try to re-add or duplicate the
    hostname. If the sync is refused, leave it dashboard-only and say so in the
    PR — do not force it.
27. Optional: `renderSubdomainPolicy: disabled` in the blueprint, if the
    public `onrender.com` URL should stop answering.
28. **Delete the old service.**
29. Re-check Combell: no stale A/AAAA, ALIAS → the new host, MX/TXT untouched.
30. No temporary dashboard headers were added, so nothing to remove. If one
    ever was, remove it and re-sync the blueprint.

## Rollback

**Triggers** — any one is enough:

- `502`/`503` continuing more than 5 minutes after Verify.
- A red check in the script that is not fixable within 10 minutes.
- TLS failure or a wrong certificate on the apex.
- Wrong content or a wrong canonical on the live apex.

**Steps** (minutes, symmetric):

1. New service → Settings → Custom Domains → remove `gafieira.brussels` (and
   `www`).
2. Old service → Settings → Custom Domains → add `gafieira.brussels` → Save →
   Verify.
3. Optionally point the Combell ALIAS back at the old `onrender.com` target.
   Routing follows the service that owns the hostname, so this is belt and
   braces, not a requirement.
4. Re-run `./scripts/cutover-check.sh https://gafieira.brussels --live` and
   confirm 200 + the old content.
5. Leave the new service deployed for debugging.

**Bad build, not bad routing:** new service → *Deploys* → *Rollback* →
*Rollback to this deploy*. No DNS or domain change; the previous deploy keeps
serving.

**Rollback window:** 7 days. After Phase 4 the old service is deleted and
rollback means a fresh cutover.

## Verification matrix

| Check | Expected | How |
| --- | --- | --- |
| Apex | 200, `rndr-id` | script |
| `http://` apex | 301 → `https://` | script |
| `www` | 301 → apex, one hop | script (`--live`) |
| `/fr`, `/fr/` | 301 → `/` | script |
| Bare `/en` | 301 → `/en/`, or 200 with `/en/` canonical | script |
| Canonicals | trailing-slash absolute, self-referencing | script |
| Hreflang | `fr-BE`, `en`, `x-default` | script + Rich Results |
| HTML cache | `max-age=0, must-revalidate` | script |
| `/_next/static/*` | `max-age=31536000, immutable` | script |
| `/media/*` | `max-age=604800` | script |
| MP4 | 206 + `content-range` | script |
| Missing path | real 404 page, status 404 | script |
| `robots.txt` | 200, sitemap line | script |
| `sitemap.xml` | 200, two URLs + alternates | script |
| Security headers | nosniff, referrer, frame, permissions, HSTS | script |
| Noindex | present on preview, absent on live | script |
| TLS | valid chain, hostname, > 1 day left | script |

## Unconfirmed on purpose — assert, don't assume

These were not established by the Render research. The runbook checks them on
the preview; if one behaves differently, record it on the ticket and adjust
before Phase 2.

- Whether a blueprint `domains:` entry can claim a hostname the old service
  still owns (hence Phase 4).
- Whether `/en` 301s or serves 200 (a directory may beat the rule).
- Whether `404.html` is served with a 404 status by Render.
- Whether the specific `Cache-Control` paths beat the `/*` catch-all.
- The exact PR-preview URL pattern — read it from the PR, never construct it.
- Whether TLS is reused or re-issued during the move (the `openssl` check
  covers it).
- Whether the auto-added `www` counts against Hobby's 2-domain allowance.
