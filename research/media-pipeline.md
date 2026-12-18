# Research: build-time responsive images and video on a static host

Ticket: [#4](https://github.com/igorissen/gafieira-brussels-website/issues/4) · 2026-12-18
Scope: the new `igorissen/gafieira-brussels` Next.js static export (Render static site). The
current repo is still the hand-written prototype (`index.html` + `build.sh`, no `package.json`),
so none of this is wired here; it is the input for the media-pipeline build slice.

All byte sizes below were measured on 2026-12-18 by actually encoding the five real photos in
`medias/` with **sharp 0.35.6** (libvips 8.18.8, mozjpeg, libwebp 1.6.0, libaom 3.15.3) on
Apple Silicon, Node 24.21.0. Video numbers come from **ffmpeg/x264** against the real
`video-gafieira.mp4`. This is measurement, not vendor guidance.

No research-notes convention exists in the repo, so this file creates `research/`.

---

## TL;DR — the table to implement

Four widths per class, three formats. `sharp` settings:

| Format | Setting | Why |
|---|---|---|
| AVIF | `quality: 60`, `effort: 4` | ≈ WebP q80 quality at 18–25% fewer bytes; effort 6 saved ~1% for 2.5× the time |
| WebP | `quality: 78`, `effort: 4` | The size/quality knee; q80 costs +8–11% bytes for +0.003 SSIM |
| JPEG | `quality: 78`, `mozjpeg: true` | Fallback only; q78 keeps SSIM within 0.012 of WebP q78 |

Widths (from DEC-016, confirmed as the right classes):

| Class | Sources | Widths |
|---|---|---|
| `hero` (hero + contact bg) | `IMG_4414.jpeg`, `hero.jpeg` | 960 / 1280 / 1920 / 2560 |
| `action` | `IMG_5122.jpeg`, `IMG_2932.JPG` | 750 / 1024 / 1600 / 2048 |
| `portrait` | `teacher.JPG` | 600 / 800 / 1200 / 1600 |

Measured output (KiB, `bytes/1024`), AVIF q60 / WebP q78 / JPEG q78:

| Class / asset | Width | AVIF | WebP | JPEG |
|---|---:|---:|---:|---:|
| hero / contact (`hero.jpeg`, 5712×4284) | 960 | **88** | 108 | 111 |
| | 1280 | **146** | 179 | 185 |
| | 1920 | **282** | 351 | 375 |
| | 2560 | **435** | 543 | 606 |
| hero / action (`IMG_4414.jpeg`, 4032×3024) | 960 | **66** | 76 | 86 |
| | 1280 | **99** | 112 | 135 |
| | 1920 | **179** | 197 | 252 |
| | 2560 | **270** | 277 | 390 |
| action (`IMG_5122.jpeg`, 4032×3024 → rotated 3024×4032) | 750 | **86** | 100 | 116 |
| | 1024 | **130** | 149 | 184 |
| | 1600 | **250** | 265 | 356 |
| | 2048 | 364 | **358** | 522 |
| action (`IMG_2932.JPG`, 3520×1980 → rotated 1980×3520) | 750 | **109** | 127 | 141 |
| | 1024 | **188** | 219 | 235 |
| | 1600 | **450** | 505 | 517 |
| | 2048 → **1980** (source cap) | **675** | 685 | 788 |
| portrait (`teacher.JPG`, 5064×3712) | 600 | **25** | 30 | 32 |
| | 800 | **41** | 49 | 52 |
| | 1200 | **84** | 104 | 109 |
| | 1600 | **140** | 176 | 186 |

The portrait row is a straight width resize, matching DEC-016. `teacher.JPG` is landscape but
displayed in a 4:5 frame; see §1.4 before freezing the portrait widths.

Totals: 60 files, **14.1 MB** on disk (AVIF 4.01 MB, WebP 4.50 MB, JPEG 5.25 MB). Encode time
**29.3 s** on an M-series laptop; expect ~1–2 min on Render's 2-vCPU Starter build tier.

Initial mobile load (390 px, DPR 3 → 1280 hero): **146 KiB AVIF** or **179 KiB WebP**, versus
the 119 KiB single-size WebP the prototype ships today at 1200 px. So the new pipeline costs
~25–50% more bytes at the hero but adds the missing 960 px step, correct `sizes`, and AVIF/JPEG
fallbacks; the current prototype's non-WebP fallback is the full 2.3 MB `IMG_4414.jpeg` (and
the 5.4 MB `hero.jpeg` for the lazy contact background).

**Verdicts**

1. **AVIF: yes, but it is not a uniform 25% win.** Across all 20 variants AVIF is 11% smaller
   than WebP q78; at ≤1280 px it is 12–19% smaller; on grainy action shots at 2048 px it ties or
   loses (`IMG_5122` 2048: 364 vs 358 KiB). Build cost is +18 s local (~1 min Render) and
   +4 MB of output. Worth one extra `<source>` because the bytes it saves are the ones on the
   critical mobile path.
2. **`next/image` cannot do this job.** With `unoptimized` it emits **no `srcset` and no `sizes`**
   (verified against the Next 16.5.3 build output below). Use a plain `<picture>` component.
3. **Do not re-encode the MP4.** It is already 1.27 Mbps for 720×1280@60. Every encode that
   beats 7 MB loses 20+ VMAF points; duration is the only honest lever.
4. **Range requests work** on the live Render/Cloudflare static site (verified `206` +
   `Content-Range`).

**Four things that surprised the measurements**

- `next/image` silently drops `sizes` (and never emits `srcset`) when unoptimized. It looks
  like a responsive-image component and is not one under `output: 'export'`.
- Re-encoding the 7 MB video at a "good" CRF produces a **bigger** file (13 MB at CRF 26).
  The current export is already at the bottom of the curve.
- AVIF's advantage is content-dependent: ~19% smaller on the smooth hero, but ~0% on
  `IMG_5122` at 2048 px — and actually 6 KiB larger than WebP there.
- Two of the five sources are sideways in EXIF (orientation 6). A new photo dropped into the
  pipeline will be too, so `.rotate()` is not optional.

---

## 1. The sharp pipeline

### 1.1 Settings and why

```js
sharp(source)
  .rotate()                                     // bake EXIF orientation, then strip EXIF
  .resize({ width, withoutEnlargement: true })  // never upscale a small source
  .avif({ quality: 60, effort: 4 })
  // .webp({ quality: 78, effort: 4 })
  // .jpeg({ quality: 78, mozjpeg: true })
```

Notes that matter for these particular files:

- **`rotate()` is mandatory.** `IMG_5122.jpeg` and `IMG_2932.JPG` carry EXIF orientation 6
  (rotate 90° CW). Without `.rotate()` the two action shots come out sideways. The prototype's
  `IMG_5122.webp` (900×1200) and `IMG_2932.webp` (675×1200) were already rotated by hand —
  the build script must reproduce that. `.rotate()` with no argument also removes the
  orientation tag, so the output cannot be double-rotated.
- **EXIF is stripped by default** (sharp drops metadata unless `withMetadata()` is called).
  All five sources currently carry EXIF, and phone photos routinely carry GPS; stripping is a
  privacy win as well as a few KB.
- **ICC profiles** on three sources are dropped and converted to sRGB by default, which is what
  the page wants. Colour stays consistent because sharp converts rather than merely tagging.
- **`withoutEnlargement: true`** protects the pipeline if someone drops in a source narrower
  than the largest breakpoint; it emits a smaller final width instead of an upscaled one.
  `IMG_2932` is the live example: after EXIF rotation it is 1980 px wide, so its "2048" variant
  is really 1980 px. **Name the output by the actual width** (`img-2932-1980.webp`) and use the
  manifest's width as the `srcset` descriptor; a `2048w` descriptor on a 1980 px file is a lie.
- **Effort:** WebP and AVIF both default to `effort: 4`. Raising WebP to 6 saved 6%
  (351.5 → 330.3 KiB at hero/1920) for +40% time; AVIF effort 6 saved 1% for 2.5× time.
  Stay at 4.
- **Do not use `smartSubsample` / 4:4:4.** WebP effort 6 alone produced 330.3 KiB at
  hero/1920; adding `smartSubsample` made it 333.2 KiB with no measurable quality gain. AVIF
  `4:4:4` produced byte-identical output. These photographs have heavy chroma noise, so the
  default 4:2:0 is the right trade.

### 1.2 Measured quality (SSIM / PSNR vs. a lossless downscale)

Sharp decoded each variant and compared it with a lossless PNG resized to the same width:

| Asset @ width | WebP q75 | WebP q78 | WebP q80 | JPEG q78 | AVIF q60 |
|---|---:|---:|---:|---:|---:|
| `hero` (contact) 1280 | .9692 / 39.1 dB | .9733 / 40.0 | .9766 / 40.7 | .9610 / 35.9 | **.9757 / 40.0** |
| `IMG_4414` 1280 | .9735 / 40.7 | .9771 / 41.5 | .9790 / 42.0 | .9749 / 39.3 | **.9829 / 42.4** |
| `IMG_2932` 1024 | .9519 / 39.1 | .9582 / 39.8 | .9625 / 40.3 | .9486 / 37.9 | **.9706 / 40.9** |
| `teacher` 800 | .9703 / 40.0 | .9749 / 40.9 | .9778 / 41.6 | .9673 / 37.9 | **.9771 / 41.6** |

Reading it:

- WebP q78 sits on the knee: q75→78 buys ~0.004 SSIM for ~11–17% more bytes; q80 buys another
  ~0.003 for ~8–11%. q78 is the defensible middle for low-light gradients.
- AVIF q60 is within 0.001 SSIM of WebP q80 at 18–25% fewer bytes on the smooth images. It is
  not "lower quality because the number is 60" — the scales are not comparable.
- JPEG q78 trails WebP by 0.002–0.012 SSIM, which is fine for a fallback that only very old
  browsers fetch. `mozjpeg: true` is ~75% slower per sharp's docs but the absolute cost is
  small (~5.6 s for all 20 JPEGs here) and it saves bytes.

### 1.3 Encode cost

Measured per file, effort 4:

| Format | Total, 20 files | Slowest file |
|---|---:|---:|
| WebP q78 | 5.8 s | hero 2560, 0.72 s |
| JPEG q78 | 5.6 s | hero 2560, 0.71 s |
| AVIF q60 | 18.4 s | hero 2560, 2.05 s |

AVIF is ~63% of the build time. On Render's Starter tier (2 vCPU) assume 2–3× these numbers;
still ~1–2 minutes for a full rebuild, well inside the 120-minute build limit.

### 1.4 Aspect-ratio gotcha: the portrait is landscape

`teacher.JPG` is 5064×3712 landscape, but the layout renders it in a **4:5 portrait** frame
(`aspect-ratio:4/5; object-fit:cover; object-position:center top`). A width-based resize keeps
the full 4:3 frame, so the browser crops the sides away and the effective vertical resolution is
lower than the variant name suggests:

- 1600w landscape = 1600×1173. In a 440×550 box that is ~2.1× vertically, but the browser never
  picks it for a DPR-2 screen: it asks for ~880w and gets the 1200w variant (1200×880), whose
  880 px height gives only 1.6× in a 550 px-tall box. At DPR 3 it asks for ~1320w, gets 1600w
  (1600×1173), and still falls short of the ~1650 px height it needs.
- the 600w "portrait" variant is 600×440 — only 440 px tall in a 550 px-tall box, so it is
  upscaled even at DPR 1.

Width descriptors assume the image is displayed at its intrinsic aspect ratio. A landscape file
in a portrait `cover` box breaks that assumption, so `srcset` always undershoots the height.
Cropping to the display aspect in the pipeline fixes it and stops shipping pixels the layout
throws away:

```js
sharp(src).rotate()
  .resize({ width, height: Math.round(width * 1.25), fit: 'cover', position: 'top' })
```

Measured for `teacher.JPG` cropped to 4:5 (AVIF q60 / WebP q78 / JPEG q78, KiB):

| Width | Output | AVIF | WebP | JPEG |
|---:|---|---:|---:|---:|
| 600 | 600×750 | 51 | 62 | 60 |
| 800 | 800×1000 | 86 | 108 | 103 |
| 1200 | 1200×1500 | 180 | 231 | 226 |
| 1600 | 1600×2000 | 288 | 378 | 382 |

Bytes roughly double versus the landscape variants, but that is the cost of actually having the
pixels the layout displays; the landscape 600w variant is both smaller and wrong. The same crop
logic applies to `IMG_2932` (9:16 source in a 3:4 box, ~25% of its height cropped away) and is a
no-op for `IMG_5122` (3:4 source in a 3:4 box). Either crop at build time or size these classes
by box height instead of width — but do not freeze the portrait table without deciding this.

---

## 2. Is AVIF worth it on top of WebP + JPEG?

**Yes for this site, with eyes open.** The numbers:

| Slice | AVIF vs WebP |
|---|---:|
| All 20 variants | **−11.0%** (4.01 vs 4.50 MB) |
| hero/contact class | −15% |
| portrait class | −19% |
| action class (grainy) | −6.5% |
| 960–1280 widths | −12…−19% |
| 1980–2048 action variants | ~0%, one case worse (364 vs 358 KiB) |

The pattern is content-dependent: AVIF wins big on the smooth hero/contact gradients and the
portrait, and loses its edge on the noisy 2048 px dance-floor shots. That is the opposite of the
usual "AVIF is always 30% smaller" claim, and it is why the 2048 variants should not be used as
the justification.

Costs:

- 20 more files, 4.01 MB of build output, 18 s local / ~1 min Render.
- One extra `<source type="image/avif">` line in the component — no runtime JS.
- Browser support is now effectively universal (Chrome 85+, Firefox 93+, Safari 16.4+; see
  [caniuse](https://caniuse.com/avif)), and the browsers that lack it fall through to
  WebP/JPEG because of source order.

If build minutes or moving parts are tight, **WebP + JPEG alone is defensible** — it delivers
the responsive requirement and 90% of the benefit. AVIF only pays because generation is
automatic; do not hand-maintain it.

---

## 3. Naming, manifest and `prebuild` wiring

### 3.1 Stable names

Use deterministic, human-readable names:

```
public/media/<slug>-<width>.<ext>
  hero-contact-960.avif   hero-contact-960.webp   hero-contact-960.jpg
  img-4414-1920.avif      img-4414-1920.webp      img-4414-1920.jpg
  teacher-800.avif        teacher-800.webp        teacher-800.jpg
```

- `<slug>` is the source basename lowercased, non-alphanumerics collapsed to `-`.
- Same source + same settings → same bytes (sharp is deterministic), so names never churn.
- **No content hash in the filename.** That keeps `srcset` readable and lets a designer diff two
  builds. Cache-busting is not needed: Render's default for static assets is
  `Cache-Control: public, max-age=0, s-maxage=300`, and every successful deploy invalidates the
  CDN cache ([Render static sites](https://render.com/docs/static-sites), verified on the live
  site). Only switch to `name-<hash8>.webp` if you later add an immutable
  `Cache-Control` rule for `/media/*`.
- Generated binaries go in `.gitignore` (`public/media/`); the small JSON manifest is committed
  so a dropped photo shows up as a reviewable diff.

### 3.2 Drop-in pickup

The class is the directory, the slug is the filename. A new photo is picked up by dropping it
into `media/src/<class>/`; the script globs the directory, so no list to edit. Anything in an
unknown directory (or at the root) is a hard error, so a photo can never silently ship
unoptimised.

```
media/src/
  hero/      hero.jpeg, IMG_4414.jpeg
  action/    IMG_5122.jpeg, IMG_2932.JPG
  portrait/  teacher.JPG
```

`scripts/media.mjs` (sketch, ~50 lines):

```js
import { readdir, mkdir, stat, writeFile } from 'node:fs/promises';
import path from 'node:path';
import sharp from 'sharp';

const CLASSES = {
  hero:     [960, 1280, 1920, 2560],
  action:   [750, 1024, 1600, 2048],
  portrait: [600, 800, 1200, 1600],
};
const SRC = 'media/src';
const DEST = 'public/media';
const MANIFEST = 'src/content/media.generated.json';
const IMAGE_EXT = new Set(['.jpg', '.jpeg', '.png', '.webp']);

const slugify = (s) =>
  s.toLowerCase().replace(/\.[^.]+$/, '').replace(/[^a-z0-9]+/g, '-');

await mkdir(DEST, { recursive: true });
await mkdir(path.dirname(MANIFEST), { recursive: true });
const manifest = {};

for (const [cls, widths] of Object.entries(CLASSES)) {
  const dir = path.join(SRC, cls);
  for (const file of await readdir(dir)) {
    if (!IMAGE_EXT.has(path.extname(file).toLowerCase())) continue; // .DS_Store etc.
    const slug = slugify(file);
    if (manifest[slug]) throw new Error(`duplicate media slug: ${slug}`);
    const src = path.join(dir, file);
    const oriented = sharp(src).rotate(); // apply EXIF orientation, strip metadata
    const meta = await sharp(src).metadata();
    const sideways = [5, 6, 7, 8].includes(meta.orientation);
    const rotatedWidth = sideways ? meta.height : meta.width;
    const seen = new Set();
    const entry = { class: cls, variants: [] };

    for (const width of widths) {
      const actual = Math.min(width, rotatedWidth); // never upscale
      if (seen.has(actual)) continue;
      seen.add(actual);
      const out = path.join(DEST, `${slug}-${actual}`);
      const resized = oriented.clone().resize({ width: actual, withoutEnlargement: true });

      // Skip work only when all three outputs are newer than the source.
      const fresh = await Promise.all(
        ['avif', 'webp', 'jpg'].map(async (ext) => {
          try { return (await stat(`${out}.${ext}`)).mtimeMs > (await stat(src)).mtimeMs; }
          catch { return false; }
        })
      ).then((r) => r.every(Boolean));

      let dims;
      if (fresh) {
        const { width: w, height: h } = await sharp(`${out}.webp`).metadata();
        dims = { width: w, height: h };
      } else {
        const info = await resized.clone()
          .webp({ quality: 78, effort: 4 }).toFile(`${out}.webp`);
        await resized.clone().avif({ quality: 60, effort: 4 }).toFile(`${out}.avif`);
        await resized.clone().jpeg({ quality: 78, mozjpeg: true }).toFile(`${out}.jpg`);
        dims = { width: info.width, height: info.height };
      }
      entry.variants.push(dims);
    }
    entry.lqip = 'data:image/webp;base64,' + (
      await sharp(src).rotate().resize({ width: 16 }).webp({ quality: 30 }).toBuffer()
    ).toString('base64');
    manifest[slug] = entry;
  }
}
await writeFile(MANIFEST, JSON.stringify(manifest, null, 2) + '\n');
```

The manifest stores the real output dimensions per width (after `withoutEnlargement` and EXIF
rotation), which is what the `<img width height>` needs. The mtime check makes local rebuilds
instant; on Render's clean build it always regenerates all 60 files.

Wire it in `package.json`:

```json
{
  "scripts": {
    "predev": "node scripts/media.mjs",
    "prebuild": "node scripts/media.mjs",
    "build": "next build"
  }
}
```

`npm run build` triggers `prebuild` automatically, so Render's build command can stay
`npm ci && npm run build`. `predev` matters because `next dev` does not run `prebuild`.

**Build caching:** Render exposes "Clear build cache & deploy" (so a dependency/build cache
exists) and native-runtime builds run on Debian 12 with Node preinstalled
([deploys](https://render.com/docs/deploys), [native runtimes](https://render.com/docs/native-runtimes)).
Dependency caching makes the fixed `sharp` install a non-issue. The encode itself is not cached
unless you commit `public/media/`; at ~1–2 min per deploy, don't. If that ever hurts, committing
the 14 MB of variants is the escape hatch (they change a few times a year).

---

## 4. `next/image` with `unoptimized` vs. plain `<picture>`

This was tested, not assumed: a scratch Next **16.5.3** app with `output: 'export'` and
`images.unoptimized: true` was built and its `out/index.html` inspected.

### What Next actually emits

```jsx
<Image src={hero} alt="…" sizes="100vw" placeholder="blur" />
```

becomes (attributes reordered for readability):

```html
<img
  alt="…" loading="lazy" width="5712" height="4284" decoding="async" data-nimg="1"
  style="color:transparent;background-image:url('data:image/svg+xml;…')"
  src="/_next/static/media/hero.25ssu5ci0dutf.jpeg">
```

**No `srcset`. No `sizes`.** The `sizes` prop is silently dropped when the image is
unoptimized. A string `src` behaves the same and does not even get the blur placeholder. So
`next/image` + `unoptimized` solves CLS and lazy-loading but contributes nothing to responsive
delivery — it cannot be the mechanism for the four variants.

Static imports do still give you: intrinsic `width`/`height`, `loading="lazy"` by default,
`decoding="async"`, an auto-generated SVG+base64 blur placeholder, and a content-hashed copy
under `/_next/static/media/`. That is the list of things you give up by going plain
`<picture>` — and all of them are reproducible in a 20-line component.

### What a custom loader would give (and why it still doesn't fit)

The docs' static-export path is `images.loader: 'custom'`
([static exports](https://nextjs.org/docs/app/guides/static-exports)). Tested: it does emit
`srcset` + `sizes`, but:

- it calls the loader once per **`deviceSizes`** entry (default 640/750/828/1080/1200/1920/2048/3840),
  so you would either build 8 widths per image or map several descriptors to the same file;
- each descriptor is **one URL**, so you cannot express `<source type="image/avif">`,
  `webp`, and a JPEG `<img>` fallback in one `<Image>`;
- for a static import the loader receives the hashed `/_next/static/media/hero.<hash>.jpeg`
  path, so the mapping back to your variants is awkward.

`getImageProps()` could generate one format's `srcset` for a manually assembled `<picture>`, and
if you set `images.deviceSizes` to exactly your four widths and `imageSizes: []` it would emit
exactly four candidates. It works, but it is more configuration than the plain component for the
same output, and it still needs a custom loader to map width → file.

### Recommendation

Write one server component, `ResponsiveImage`, that renders:

```jsx
<picture>
  <source type="image/avif" srcSet="… 960w, … 1280w, … 1920w, … 2560w" sizes={sizes} />
  <source type="image/webp" srcSet="…" sizes={sizes} />
  <img src="/media/hero-contact-1280.jpg" srcSet="…" sizes={sizes}
       width={1280} height={960} alt={alt}
       loading={priority ? 'eager' : 'lazy'} fetchPriority={priority ? 'high' : 'auto'}
       decoding="async" style={{ backgroundImage: `url(${lqip})`, backgroundSize: 'cover' }} />
</picture>
```

Keep the four Next wins by hand:

- **CLS:** `width`/`height` from the manifest on the `<img>`.
- **Lazy loading:** `loading="lazy"` (default), `eager` only for the hero.
- **Placeholder:** generate a 16 px-wide WebP LQIP per asset in the same script and inline it
  as a `background-image` (or use `placeholder="blur"`-style CSS). Costs under 200 bytes and
  removes the flash of empty hero.
- **Priority:** `fetchPriority="high"` on the hero `<img>`, plus
  `<link rel="preload" as="image" type="image/avif" imagesrcset="…" imagesizes="100vw">` in
  the document head. Browsers without AVIF ignore the preload by `type` and fetch the WebP
  normally; no double download.

`sizes` per placement, taken from the prototype's existing layout:

| Image | `sizes` |
|---|---|
| Hero (`IMG_4414`) | `100vw` |
| Contact background (`hero`) | `100vw` |
| Action `IMG_5122` | `(min-width:1024px) 380px, 100vw` |
| Action `IMG_2932` | `(min-width:1024px) 213px, 56vw` |
| Teacher portrait | `(min-width:820px) 440px, 100vw` |

This ships no client JS, gives exact control of the `srcset`, and is the only option that keeps
the AVIF/WebP/JPEG negotiation.

---

## 5. The MP4

### 5.1 What is actually in the file

```
H.264 High, 720×1280, 60 fps, yuv420p, ~1,123 kbps video
AAC, ~134 kbps audio
44.05 s · 6,995,430 bytes · 1,270 kbps total
moov atom at byte 40 (before mdat) — already faststart
```

**Serving:** `preload="none"` + `poster` is correct. The poster is fetched; the video is not
until the user presses play. That keeps the 7 MB off the initial load entirely.

**Range requests:** verified against the live Render static site (behind Cloudflare) on
2026-12-18:

```
GET /medias/video-gafieira.mp4  Range: bytes=1000-1999
→ 206 Partial Content
   accept-ranges: bytes
   content-range: bytes 1000-1999/6995430
   server: cloudflare · cache-control: public, max-age=0, s-maxage=300
```

So seeking and progressive playback work; no special host configuration needed. The existing
file is also already faststart, so the player can start before the whole file arrives.

### 5.2 Should it be re-encoded? No.

Measured encode ladder against the real source (VMAF vs. the source, 30 fps where noted):

| Encode | Size | Bitrate | VMAF |
|---|---:|---:|---:|
| **current source (720p60)** | **6.99 MB** | **1.27 Mbps** | **ref** |
| 720p30, x264 CRF 26 | 12.97 MB | 2.35 Mbps | 97.0 |
| 720p30, x264 CRF 30 | 8.81 MB | 1.60 Mbps | 89.6 |
| 720p30, x264 CRF 34 | 6.30 MB | 1.14 Mbps | **77.2** |
| 720p30, 2-pass 1000 k | 6.14 MB | 1.11 Mbps | 74.5 |
| 720p30, 2-pass 800 k | 5.05 MB | 0.92 Mbps | 64.3 |
| 540p30, x264 CRF 28 | 8.22 MB | 1.49 Mbps | 90.1 |
| 540p30, 2-pass 600 k | 3.92 MB | 0.71 Mbps | 64.5 |

The source is already at the bottom of the quality/bitrate curve: re-encoding to "good" CRF
settings makes the file *bigger*, and the only way to save ~30% is to drop VMAF from ~95 to ~64,
which on a dark, grainy dance-hall clip is visible blocking and smearing. The 540p variants do
not help either — at the same perceptual quality they cost as much as the 720p source, because
the noise is what costs bits, not the pixel count.

The honest lever is **duration**: the card is at most 340 CSS px wide, so 720×1280 is already
~2× DPR at that size; a 25 s cut of the same encode would be ~4 MB with zero generation loss.
That is a content decision (DEC-018 accepted 44 s), not a compression setting.

If a re-encode is ever forced, 720p30 2-pass 1000 k (6.1 MB, VMAF 74.5) is the least-bad point,
but it is not an improvement over shipping the current file.

**Poster:** 480×854, 66 KB, fine but oversized for a 340 px card at 2× DPR; a 720 px-wide WebP
poster at q78 would be ~30–40 KB. Minor.

---

## 6. sharp on Render's build image

- Render's native Node runtime is **Debian 12 (bookworm), x64**, with Node/npm and even
  `libvips-dev` preinstalled ([native runtimes](https://render.com/docs/native-runtimes)).
- sharp 0.35.6 ships **prebuilt** `@img/sharp-linux-x64` + `@img/sharp-libvips-linux-x64`
  binaries; Debian 12's glibc 2.36 satisfies the ≥2.28 requirement, and x64 has SSE4.2
  ([sharp install](https://sharp.pixelplumbing.com/install)). **No node-gyp, no compile, no
  system libvips needed.**
- Measured install: 6 packages, **20 MB** in `node_modules`, ~1 s with a cold npm cache and a
  13 MB download. A simulated Linux install (`npm ci --os=linux --cpu=x64 --libc=glibc`)
  installs exactly `@img/sharp-linux-x64` + `@img/sharp-libvips-linux-x64`, so the committed
  macOS-generated lockfile is fine.
- **Caching:** Render maintains a build cache for the service (the dashboard offers "Clear build
  cache & deploy"), so `npm ci` is normally warm. Even cold, sharp's download is smaller than
  Next's own install.
- Build tier: **2 vCPU / 8 GB**, 120-minute timeout, 500 included minutes/month on Hobby
  ([build pipeline](https://render.com/docs/build-pipeline)). A full 60-file rebuild at 2–3×
  the laptop time is ~1–2 minutes; 30 deploys a month is 30–60 pipeline minutes, i.e. 6–12% of
  the allowance. The variant generation is affordable even without caching.

Operational note: do not add `--omit=optional` to `npm ci`. sharp's platform binaries *are*
optional dependencies; omitting them produces the classic "Could not load the sharp module"
error at build time.

---

## 7. Concrete acceptance criteria for the build slice

1. `media/src/{hero,action,portrait}/` holds the five originals; unknown files/dirs fail the
   build.
2. `scripts/media.mjs` emits 60 files into `public/media/` with names
   `<slug>-<width>.{avif,webp,jpg}`, applies `.rotate()` and `withoutEnlargement`, and writes
   `src/content/media.generated.json` (dimensions + LQIP).
3. Encoder settings: AVIF q60/e4, WebP q78/e4, JPEG q78 mozjpeg.
4. `prebuild`/`predev` run the script; `npm run build` from a clean clone produces the whole set.
5. One `ResponsiveImage` component renders `<picture>` with AVIF → WebP → JPEG, correct `sizes`
   per placement, `width`/`height`, lazy except the hero, and an inline LQIP.
6. `public/media/` is gitignored; the manifest is committed.
7. Video ships as-is (7 MB, `preload="none"`, poster, click-to-play); no re-encode.
8. No `next/image` for these five assets; it cannot emit the responsive `srcset` under
   `output: 'export'`.

---

## Sources

- Next.js — Static Exports (image optimization requires a custom loader; default loader
  unsupported): https://nextjs.org/docs/app/guides/static-exports
- Next.js — Image component (`unoptimized`, `sizes`, `placeholder`, `preload`, `deviceSizes`):
  https://nextjs.org/docs/app/api-reference/components/image
- sharp — Installation / prebuilt binaries (Linux x64 glibc ≥ 2.28):
  https://sharp.pixelplumbing.com/install
- sharp — Output options (quality/effort defaults, `mozjpeg`, `chromaSubsampling`):
  https://sharp.pixelplumbing.com/api-output
- Render — Static Sites (global CDN, immediate cache invalidation, headers, dependency install):
  https://render.com/docs/static-sites
- Render — Build Pipeline (2 vCPU / 8 GB Starter tier, 120-min timeout, 500 min/month):
  https://render.com/docs/build-pipeline
- Render — Deploys (build cache / "Clear build cache & deploy", command timeouts):
  https://render.com/docs/deploys
- Render — Native Runtimes (Debian 12 bookworm, Node, libvips preinstalled):
  https://render.com/docs/native-runtimes
- Render — HTTP Headers for Static Sites (per-path `Cache-Control`):
  https://render.com/docs/static-site-headers
- Can I use — AVIF image format (browser support):
  https://caniuse.com/avif

Measurement artifacts (raw JSON, the 60 encoded files, video encodes) live outside the repo in
the scratch directory used for this ticket; the numbers above are reproducible with
`sharp@0.35.6` and `ffmpeg` against `medias/`.
