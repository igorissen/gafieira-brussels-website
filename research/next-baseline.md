---
id: research-next-baseline
type: research
status: done
ticket: 2
date: 2026-12-18
applies_to: Next.js 16.5.3
---

# Next.js baseline for a fully static FR/EN site

Research for issue **#2**. Every claim below is tied to the version it was checked against. Findings were verified two ways: against first-party docs (fetched 2026-12-18) and by building a throwaway project with the exact versions in §1 (`next build` with `output: 'export'`, run on Node 24.21.0). Probe outputs are quoted in §7.

**Baseline in one line:** Next.js **16.5.3** + React **19.3.1** + Node **≥ 20.9** (pin the Render build to **24.22.1**) + Tailwind **4.3.5**, with `cacheComponents` **off** and `images.unoptimized` **on**.

## 1. Version baseline

| Package | Pin | Basis |
|---|---|---|
| `next` | **16.5.3** | npm `latest` on 2026-12-17; current stable major is 16.x [S1] |
| `react`, `react-dom` | **19.3.1** | npm `latest` on 2026-10-14; Next 16 App Router ships a React canary that includes React 19.2 features [S2][S4][S20] |
| `@types/react` | 19.3.4 | npm `latest` 2026-12-14 [S1a] |
| `@types/react-dom` | 19.3.0 | npm `latest` 2026-09-09 [S1a] |
| `typescript` | ≥ **5.1.0** | Next 16 minimum; 7.1.2 was the npm `latest` at probe time and type-checked the probe build [S3][S4][S1a] |
| `tailwindcss` | **4.3.5** | npm `latest` 2026-11-06; Tailwind docs are v4.3 [S13][S14][S1b] |
| `@tailwindcss/postcss` | **4.3.5** | same release train as `tailwindcss`; required PostCSS plugin in v4 [S13][S15] |
| `postcss` | 8.5.35 (8.5.6 used in probe) | npm `latest` 2026-12-11; any 8.x worked [S1b] |
| `eslint-config-next` | 16.5.3 | versioned in lockstep with `next` [S1b] |
| `sharp` | 0.35.6 | npm `latest` 2026-11-28; build-time image variants [S1b] |
| Node.js (Next) | **≥ 20.9.0** | Next 16 system requirement [S3][S4] |
| Node.js (Render) | **24.22.1** default | default for services created on/after 2026-10-21 [S16] |

**React requirement.** Next 16's App Router uses a bundled React canary that includes React 19.2 (`ViewTransition`, `useEffectEvent`, `<Activity/>`) [S4][S20]. The `peerDependencies` published in `next@16.5.3` are still the permissive `react: ^18.2.0 || ^19.0.0`, but the docs tell you to install `react@latest`, and the probe built with 19.3.1 [S1][S3]. Pin 19.3.1 for both `react` and `react-dom`; they must match.

**Node on Render.** Next 16 needs ≥ 20.9.0 [S3]. Render's default depends on when the service was created: 24.22.1 for services created on/after 2026-10-21, older services keep their original default [S16]. Precedence for overriding is `NODE_VERSION` env var → `.node-version` → `.nvmrc` → `package.json#engines`; always give a range an upper bound [S16]. Because the existing static site predates the current default, the version must be pinned in the repo rather than assumed.

**Render build shape.** A static site is a build command plus a publish directory; Render builds once, copies the result to its CDN, and there is no runtime [S18]. Render's own Next.js static-export guide configures a build command plus publish path `out` [S17]. With `distDir: 'dist'`, Next writes the export to `dist/` instead of `out/` (verified, §7); the publish path then follows. Render persists `$XDG_CACHE_HOME` but not `.next/cache` between builds [S17].

## 2. App Router surface that matters — survival under `output: 'export'`

All results below are from the probe on Next 16.5.3 (§7), cross-checked with the static-export guide [S5].

| Feature | Works under export? | What actually happens |
|---|---|---|
| `generateStaticParams` | **Yes** | Each returned param is prerendered to its own HTML file. Probe: `/venues/[slug]` → `dist/venues/la-tentation.html`, `dist/venues/studio.html`; route table marks them `● (SSG)` [S7] |
| Static `metadata` object | **Yes** | Emitted into `<head>` at build time. Metadata exports are Server-Component-only [S8] |
| `metadata.alternates.languages` | **Yes** | Emits `<link rel="alternate" hrefLang="fr" …>` etc. With `metadataBase` set, hrefs are absolute; without it they are relative (`href="/en"`), verified §7 [S8] |
| `sitemap.ts` | **Yes, with a caveat** | Emits `dist/sitemap.xml`, including `xhtml:link` alternates, **only if** the file exports `const dynamic = 'force-static'`. Without it the build fails, verified §7 [S9][S21][S22] |
| `robots.ts` | **Yes, same caveat** | Emits `dist/robots.txt` only with `export const dynamic = 'force-static'` [S10][S21] |
| `not-found.tsx` | **Yes** | Root not-found becomes `404.html` (and `404/index.html` with `trailingSlash: true`). Next injects `<meta name="robots" content="noindex">`; the probe's 404 had no `<title>` because none was exported [S11] |
| Route handlers (`route.ts`) | **GET only, static only** | Must opt in with `export const dynamic = 'force-static'`; cannot read the request [S5] |
| Middleware / `proxy.ts` | **No** | Listed as unsupported under static export. In Next 16 `middleware` is renamed `proxy`; the proxy runtime is Node and is not available without a server [S4][S5] |
| `next/image` default loader | **No, silently** | The build succeeds but emits `/_next/image?url=…` URLs with no `_next/image` output. Must set `images.unoptimized: true` or a custom loader, verified §7 [S6][S5] |
| `redirects` / `rewrites` / `headers` | **No** | Config is accepted with a warning and not applied: “rewrites, redirects, and headers are not applied when exporting your application”, verified §7 [S5] |
| ISR / `revalidate` | **No** | There is no server at request time; all HTML is generated during `next build` [S5] |
| `cookies`, `headers`, `draftMode`, Server Actions | **No** | Request-time APIs and mutations are unsupported [S5] |
| Cache Components / PPR / Partial Prefetching | **No** | `cacheComponents` and `partialPrefetching` are “not yet supported with static exports”; must be disabled. A route-level `dynamic = 'force-static'` is rejected when Cache Components is on, verified §7 [S5] |

## 3. What export disables or changes

### 3.1 No middleware, no proxy

Next 16 renamed `middleware.ts` to `proxy.ts` and `middleware()` to `proxy()`; `middleware.ts` still exists for Edge but is deprecated [S4][S20]. Under `output: 'export'`, **Proxy** appears in the unsupported list alongside rewrites and redirects [S5]. There is no request interception layer in a static export, so `/` → FR and `/en` → EN must be real generated files, not negotiated by a proxy.

### 3.2 Route handlers are build-time file generators

Static export supports route handlers that render a static response, `GET` only, and only when marked `export const dynamic = 'force-static'`; handlers that read the incoming request are unsupported [S5]. This applies to metadata routes too: `sitemap.ts` and `robots.ts` are “special Route Handlers” and fail the export build without the same marker on 16.5.3 [S9][S10][S21].

Exact failure observed without the marker:

```
Error: export const dynamic = "force-static"/export const revalidate not configured
on route "/robots.txt" with "output: export".
Error: export const dynamic = "force-static"/export const revalidate not configured
on route "/sitemap.xml" with "output: export".
```

### 3.3 `next/image` — the quiet failure

The docs say image optimization with the default loader is unsupported and that you need a custom loader or `unoptimized` [S5][S6]. On 16.5.3 the default-loader build **does not fail**; it writes optimizer URLs that nothing serves:

```html
<!-- default loader, output: 'export' -->
<img … srcSet="/_next/image?url=%2Fpic.png&amp;w=32&amp;q=75 1x"
     src="/_next/image?url=%2Fpic.png&amp;w=32&amp;q=75"/>

<!-- images.unoptimized: true -->
<img … src="/pic.png"/>
```

`images.unoptimized: true` applies to every `next/image` instance (available since 12.3.0) [S6]; a custom `loader`/`loaderFile` is the alternative [S5]. Note also that `priority` is deprecated in Next 16 in favour of `preload` [S6].

### 3.4 Redirects, rewrites, headers

They are not applied in an export. Next emits two warnings but completes the build:

```
⚠ Specified "redirects" will not automatically work with "output: export".
⚠ rewrites, redirects, and headers are not applied when exporting your application, detected (redirects).
```

Host-level redirects are a separate mechanism: Render static sites support redirect/rewrite rules in the dashboard/`render.yaml` [S19]. `output: 'export'` gives you no in-app equivalent.

### 3.5 No ISR, no request-time data

ISR, Draft Mode, Server Actions, `cookies()`, `headers()`, and anything reading the request are unsupported [S5]. Every page must be fully renderable with build-time data. For this site that is compatible with the current design (seasonal switch and calendar are computed in the browser today), but the seasonal decision must be encoded at build time or hydrated client-side; a static export cannot re-render on a schedule.

### 3.6 Cache Components must be off

`cacheComponents` and `partialPrefetching` are not supported with static exports [S5]. This matters because `create-next-app`'s “recommended defaults” path includes **Cache Components** [S3], and the generated config sets `cacheComponents: true` and `partialPrefetching: true`. Turning it on also makes the required `force-static` marker illegal:

```
Error: Route segment config "dynamic" is not compatible with `nextConfig.cacheComponents`.
```

So the export baseline is: `output: 'export'`, `cacheComponents` absent/false, `partialPrefetching` absent/false, and `force-static` on `sitemap.ts`/`robots.ts`.

### 3.7 Dynamic routes

A dynamic route without `generateStaticParams()` cannot be exported; with it, every path is generated at build time [S5][S7]. There is no runtime fallback generation: a path not returned by `generateStaticParams` has no file and is a host-level 404. The docs list `dynamicParams: true` as unsupported, though 16.5.3 builds successfully with the default and simply emits only the listed paths (§7).

## 4. `next/font` under export (Spectral + Work Sans)

`next/font/google` downloads CSS and font files **at build time** and self-hosts them with the rest of the static assets; the browser makes no requests to Google [S12]. This is exactly the export model, so it survives unchanged.

Verified in the probe with both families:

- `Spectral` is not a variable font, so weights are required: `weight: ['400', '600']` (or whichever weights are used).
- `Work_Sans` is variable, so no `weight` is required.
- Fonts were emitted to `dist/_next/static/media/*.woff2` and referenced from `dist/_next/static/chunks/*.css` with `font-family: Spectral` / `Work Sans`.
- With both loaded in the root layout, the exported `<head>` contained three `<link rel="preload" as="font" … type="font/woff2">` tags (Spectral 400, Spectral 600, Work Sans), plus generated fallback families (`Spectral Fallback`, `Work Sans Fallback`).
- Integration with Tailwind v4 is the CSS-variable route: set `variable: '--font-spectral'` / `'--font-work-sans'`, apply both variable classes on `<html>`, then map them in CSS with `@theme inline { --font-serif: var(--font-spectral); --font-sans: var(--font-work-sans); }` [S12][S14].

Operational note: the build fetches from Google, so the build host needs outbound network at build time. Nothing is fetched at runtime.

## 5. Tailwind v4 with Next 16

**Setup (Tailwind 4.3).** Install `tailwindcss`, `@tailwindcss/postcss`, and `postcss`; create `postcss.config.mjs` with `plugins: { "@tailwindcss/postcss": {} }`; import Tailwind in the global stylesheet with `@import "tailwindcss";` [S13]. In v4 the PostCSS plugin lives in `@tailwindcss/postcss`; `tailwindcss` is no longer a PostCSS plugin, and `postcss-import`/`autoprefixer` are no longer needed because v4 handles imports and prefixing [S15].

**`@theme` works as documented.** Theme variables must be declared top-level (not nested in a selector/media query) and generate utilities: `--color-brand` → `bg-brand`, `--font-serif` → `font-serif` [S14]. The probe confirmed `@theme` compiled to `.text-brand{color:…}` and `.font-serif{font-family:var(--font-spectral)}`.

**`@theme inline` is required when a theme variable references another variable** (the `next/font` case): without `inline`, the utility can resolve the referenced variable where it is defined and fall back to the default, not the font [S14]. The probe used `@theme inline` for both font families and produced the expected `var(--font-*)` output.

**CSS Modules caveat (relevant because the plan mixes Tailwind and CSS Modules).** In v4, stylesheets bundled separately from the main CSS file — including CSS Modules — do not see theme variables, custom utilities, or custom variants defined elsewhere. To use `@apply` there, add `@reference "../app/globals.css";` at the top of the module, or use the CSS variables directly [S15].

**Browser targets.** Tailwind v4 targets Safari 16.4+, Chrome 111+, and Firefox 128+ [S15]. Next 16 supports Chrome/Edge 111+, Firefox 111+, Safari 16.4+ [S3]; Tailwind's Firefox 128 floor is the stricter of the two.

**Version pinning.** `tailwindcss` and `@tailwindcss/postcss` are released together; pin both to 4.3.5. There is no `tailwind.config.js` auto-detection in v4; a JS config is only loaded via `@config` [S15].

## 6. Sharp edges a fresh scaffold should avoid

1. **`create-next-app` defaults include Cache Components.** The recommended-defaults path enables `cacheComponents` (and generated configs set `partialPrefetching: true`), which is incompatible with `output: 'export'` and with `force-static` metadata routes [S3][S5]. Choose “No” to Cache Components, or delete both options.
2. **`sitemap.ts` / `robots.ts` need `export const dynamic = 'force-static'`.** The docs describe them as cached route handlers, but under export on 16.5.3 the build fails without the marker [S9][S10][S21][S22].
3. **`next/image` fails silently under export.** Without `images.unoptimized: true` the build passes and ships `/_next/image` URLs that 404 on Render [S5][S6]; verified.
4. **`metadataBase` controls whether hreflang is absolute.** Omit it and `alternates.languages` emits `href="/en"` instead of `https://host/en`; set it in the root layout [S8]; verified.
5. **`trailingSlash` changes the emitted file shape.** `false` → `dist/en.html`; `true` → `dist/en/index.html` (+ `dist/404/index.html`). Verified. Render's static-site docs promise that files at a path are served but do not document `.html` extension resolution; directory-style output removes that host dependency [S18][S19].
6. **`distDir: 'dist'` moves the whole export.** `output: 'export'` normally writes `out/`; `distDir: 'dist'` writes `dist/` (verified), which is what a Render publish path of `dist` expects. The export also contains `.txt` RSC payloads and `_next/`; clean the directory before each build.
7. **`next lint` is gone in Next 16 and `next build` no longer lints.** A build script that relied on build-time linting loses that gate; run ESLint/Biome separately [S3][S4][S20].
8. **Turbopack is the default bundler in Next 16.** A custom `webpack` config makes `next build` fail unless you pass `--webpack` [S4]. A fresh scaffold should not add one.
9. **`params` / `searchParams` are async.** In 16 they are Promises (`await params`); synchronous access is removed [S4].
10. **Tailwind v4 CSS Modules are isolated.** `@apply` in a `.module.css` needs `@reference` to the global stylesheet; theme variables otherwise do not exist there [S15].
11. **Do not use `tailwindcss` as the PostCSS plugin.** v4 requires `@tailwindcss/postcss`; the old key fails [S15].
12. **Render's Node default is creation-date dependent.** Pin it in the repo (`.node-version`/`NODE_VERSION`/`engines`) because the existing static site may still be on an older default [S16].

## 7. Evidence: probe build

Scratch project (outside the repo):

- `next@16.5.3`, `react@19.3.1`, `react-dom@19.3.1`, `tailwindcss@4.3.5`, `@tailwindcss/postcss@4.3.5`, `postcss@8.5.6`, TypeScript 7.1.2 (auto-installed by Next).
- `next.config.ts`: `output: 'export'`, `distDir: 'dist'`, `trailingSlash: true`, `images: { unoptimized: true }`.
- Routes: `/`, `/en`, `/venues/[slug]` with `generateStaticParams`, root `not-found.tsx`, `sitemap.ts`, `robots.ts`.
- Root layout loads Spectral (400/600) and Work Sans via `next/font/google`, maps them with `@theme inline`.

Route table from `next build`:

```
Route (app)
┌ ○ /
├ ○ /_not-found
├ ○ /en
├ ○ /robots.txt
├ ○ /sitemap.xml
└   /venues/[slug]
  ├ ● /venues/la-tentation
  └ ● /venues/studio

○  (Static)  prerendered as static content
●  (SSG)     prerendered as static HTML (uses generateStaticParams)
```

Emitted files (`dist/`, `trailingSlash: true`):

```
dist/index.html
dist/en/index.html
dist/venues/la-tentation/index.html
dist/venues/studio/index.html
dist/404.html
dist/404/index.html
dist/sitemap.xml
dist/robots.txt
dist/_next/static/media/*.woff2
```

Head output for `/`:

```html
<link rel="preload" href="/_next/static/media/…woff2" as="font" crossorigin type="font/woff2"/>
<link rel="alternate" hrefLang="fr" href="https://example.com"/>
<link rel="alternate" hrefLang="en" href="https://example.com/en"/>
<link rel="alternate" hrefLang="x-default" href="https://example.com"/>
```

Negative tests, in order:

1. `sitemap.ts`/`robots.ts` without `force-static` → build fails with the `force-static` error quoted in §3.2.
2. `next/image` with default loader and `output: 'export'` → build succeeds, HTML contains `/_next/image?url=…`, `dist/_next/image` does not exist.
3. `redirects()` in config → build succeeds with the two warnings quoted in §3.4.
4. `cacheComponents: true` + `force-static` in `robots.ts` → build fails with “Route segment config "dynamic" is not compatible with `nextConfig.cacheComponents`”.
5. `metadataBase` removed → `hrefLang` hrefs become `/` and `/en` (relative).
6. `trailingSlash: false` → `dist/en.html`, `dist/venues/la-tentation.html`, `dist/404.html`; no directory indexes.

Versions checked:

```
next 16.5.3
react 19.3.1
node v24.21.0
tailwindcss 4.3.5
```

## 8. Sources

Fetched 2026-12-18 unless noted.

- [S1] npm registry, `next` dist-tags and `next@16.5.3` manifest — https://registry.npmjs.org/next (latest 16.5.3, published 2026-12-17; `engines.node >=20.9.0`; peer `react ^18.2.0 || ^19.0.0`)
- [S1a] npm registry, `react`, `@types/react`, `@types/react-dom`, `typescript` manifests — https://registry.npmjs.org/react
- [S1b] npm registry, `tailwindcss`, `@tailwindcss/postcss`, `postcss`, `eslint-config-next`, `sharp` manifests
- [S2] npm registry, `react` dist-tags — https://registry.npmjs.org/react (latest 19.3.1, published 2026-10-14)
- [S3] Next.js docs, “Installation” (lastUpdated 2026-12-04) — https://nextjs.org/docs/app/getting-started/installation
- [S4] Next.js docs, “How to upgrade to version 16” (lastUpdated 2026-12-15) — https://nextjs.org/docs/app/guides/upgrading/version-16
- [S5] Next.js docs, “How to create a static export” (lastUpdated 2026-12-02) — https://nextjs.org/docs/app/guides/static-exports
- [S6] Next.js docs, “Image Component” (lastUpdated 2026-12-04) — https://nextjs.org/docs/app/api-reference/components/image
- [S7] Next.js docs, “generateStaticParams” (lastUpdated 2026-11-12) — https://nextjs.org/docs/app/api-reference/functions/generate-static-params
- [S8] Next.js docs, “generateMetadata” (lastUpdated 2026-12-01) — https://nextjs.org/docs/app/api-reference/functions/generate-metadata
- [S9] Next.js docs, “sitemap.xml” (lastUpdated 2026-11-26) — https://nextjs.org/docs/app/api-reference/file-conventions/metadata/sitemap
- [S10] Next.js docs, “robots.txt” (lastUpdated 2026-05-01) — https://nextjs.org/docs/app/api-reference/file-conventions/metadata/robots
- [S11] Next.js docs, “not-found.js” (lastUpdated 2026-11-23) — https://nextjs.org/docs/app/api-reference/file-conventions/not-found
- [S12] Next.js docs, “Font Module” (lastUpdated 2026-12-15) — https://nextjs.org/docs/app/api-reference/components/font
- [S13] Tailwind CSS docs, “Install Tailwind CSS with Next.js” (v4.3) — https://tailwindcss.com/docs/installation/framework-guides/nextjs
- [S14] Tailwind CSS docs, “Theme variables” (v4.3) — https://tailwindcss.com/docs/theme
- [S15] Tailwind CSS docs, “Upgrade guide” (v4.0+) — https://tailwindcss.com/docs/upgrade-guide
- [S16] Render docs, “Setting Your Node.js Version” — https://render.com/docs/node-version (default 24.22.1; per-creation-date history; `NODE_VERSION`/`.node-version`/`.nvmrc`/`engines`)
- [S17] Render docs, “Deploy a Next.js App” — https://render.com/docs/deploy-nextjs-app (static export: build `next build`, publish `out`; `.next/cache` not persisted)
- [S18] Render docs, “Static Sites” — https://render.com/docs/static-sites
- [S19] Render docs, “Static Site Redirects and Rewrites” — https://render.com/docs/redirects-rewrites
- [S20] Next.js blog, “Next.js 16” (2025-10-21) — https://nextjs.org/blog/next-16
- [S21] vercel/next.js issue #68667, maintainer comment (2026-08-20): with `output: 'export'`, add `export const dynamic = 'force-static'` to `robots.ts`; verified on latest v15/v16 — https://github.com/vercel/next.js/issues/68667
- [S22] vercel/next.js issue #59136, maintainer comment (2026-09-03): sitemap metadata routes with `output: 'export'` need `force-static`; verified on latest v15/v16 — https://github.com/vercel/next.js/issues/59136
