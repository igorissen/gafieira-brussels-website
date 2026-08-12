---
id: media-spec
type: content
status: ready
priority: high
parent: gafieira-brussels-00
owner: dance-teacher
created: 2026-08-08
updated: 2026-08-08
---

# Gafieira Brussels — Media spec (photos & videos for the one-page site)

Companion to `DESIGN-brief-open-design.md`. Tuned to the site's constraints: mobile-first, responsive images (WebP + JPEG fallback, per breakpoint — DEC-016), no auto-playing video.

## 1. Photos — provide 5, minimum 3

| # | Where used | What it should show | Notes |
|---|---|---|---|
| 1 | **Hero** (most important) | Couple dancing — full body, energy, elegant spins | Landscape 16:9 *and* vertical 4:5 crops if possible |
| 2–3 | "What is Samba de Gafieira?" section | 2 action shots — different moves (spin, gancho, embrace) | Optional but recommended |
| 4 | **Teacher section** | Teacher — face visible, friendly, mid-dance or teaching | Portrait orientation preferred |
| 5 | Venues (optional) | One per venue (The Sister, GC de Maalbeek) | Only if available; easy to skip |

**Consent rule:** anyone recognizable in the photos needs permission to be published (business rule in `00_Overview.md` §7).

## 2. Videos — provide 1 (15–30 seconds; this project: 44 s CapCut edit, DEC-018)

- One short clip showing the essence: connection, spins, playfulness.
- Used **poster + tap-to-play** only — never auto-playing (bad-connection constraint).
- Provide a **poster frame** (a still from the video).
- One video max in v1; multiple videos double payload for little conversion gain.

**Selected (DEC-017 + DEC-018, 2026-08-10):** CapCut edit of `IMG_4190.MOV` — social Gafieira event, multiple couples, warm hall, joyful. Verified: connection, spins, playfulness all visible, no watermark. Vertical 9:16, 44 s. Exports: `copy_6B9E4545-....mov` (1080×1920 master), `copy_BCD841D5-....mov` (720×1280 site source).

## 3. Formats

| Asset | Format to provide | Why |
|---|---|---|
| Photos (originals) | JPG (or WebP if exportable) | No PNG for photos (huge) |
| Photos (site-ready) | WebP primary, JPG fallback | ~30% smaller; developer converts from originals. **Per-breakpoint variants (DEC-016):** mobile, tablet, desktop, TV |
| Video | MP4 (H.264 + AAC) | Universal playback |
| Video (optional) | WebM (VP9) | Smaller on modern browsers — nice-to-have |
| Poster | JPG or WebP | Frame shown before playback |

**Do not provide to the site:** RAW, TIFF, or giant phone-video originals. Keep originals for editing; the site gets compressed versions.

## 4. Sizes

### Photos (site-ready targets)

| Asset | Mobile | Tablet | Desktop | TV |
|---|---|---|---|---|
| Hero (IMG_4414) | ~960 px wide | ~1280 px | ~1920 px | ~2560 px |
| Contact bg (hero.jpeg) | ~960 px | ~1280 px | ~1920 px | ~2560 px |
| Action shots | ~750 px | ~1024 px | ~1600 px | ~2048 px |
| Teacher portrait | ~600 px | ~800 px | ~1200 px | ~1600 px |

No fixed total payload cap (DEC-016). Each breakpoint variant is optimized for its display size; each image served as WebP with JPEG fallback. Exact widths/quality are build-time tunable — the requirement is 4 breakpoints per image with correct WebP/JPEG delivery.

### Video

| Setting | Value |
|---|---|
| Resolution | 720p max — vertical 720×1280 (1080p master kept for archiving) |
| Duration | 15–30 seconds (this project: 44 s accepted, DEC-018) |
| File size | ≤ 8 MB (H.264, ~1.5–2 Mbps, AAC 128 kbps) |
| Orientation | Landscape 16:9; 9:16 fine for vertical phone footage |

## 5. Practical guidance for the teacher

- Don't overthink cropping/formatting — provide the best originals; the developer converts to WebP/MP4 and crops for the layout.
- The hero shot matters most: pick the photo that makes someone think "I want to dance like that."
- Shoot/collect before launch; verify consent for each person pictured.

## 5a. Current inventory (images/ folder, 2026-08-08)

| File | Content | Status |
|---|---|---|
| `hero.jpeg` | Group photo (~30 people, class/workshop celebration) | **Join our community / Contact background (DEC-015)** — use with dark overlay |
| `teacher.JPG` | Teacher head-and-shoulders portrait, brick bokeh | Use in About section |
| `IMG_5122.jpeg` | Couple mid-dip (action) | ✅ Rotated clockwise — `images/rotated/` + `images/webp/IMG_5122.webp` |
| `IMG_2932.JPG` | Couple low hold (action) | ✅ Rotated clockwise — `images/rotated/` + `images/webp/IMG_2932.webp` |
| `IMG_3391.jpeg` | Social dance at The Sister (venue sign visible) | Alternate — **not in v1 (DEC-014)**; venue cards use address + Google Maps link |
| `IMG_4414.jpeg` | Social dance, multiple couples | **Hero (DEC-015)** — action/social scene |
| `IMG_5096.jpeg` | Wide social-dance scene | Alternate |

All originals are 2–5.4 MB; all need WebP conversion at the sizes in §4. See `DESIGN-brief-open-design.md` §6 for exact page placement.

**Video inventory (videos/ folder):**

| File | Content | Status |
|---|---|---|
| `copy_6B9E4545-7810-4223-8A28-19A4CD1D32D3.mov` | CapCut edit — social Gafieira, 1080×1920, 44 s | ✅ **Master (DEC-018)** — kept for archiving |
| `copy_BCD841D5-CEB6-46EB-90C6-E80373706A99.mov` | CapCut edit — social Gafieira, 720×1280, 44 s | ✅ **Site source (DEC-018)** — re-encode to ≤ 8 MB + poster |

## 6. Acceptance criteria for media delivery

- 3–5 photos delivered in JPG (or WebP) at the sizes above.
- 1 video (44 s, CapCut edit of `IMG_4190.MOV`, ≤ 8 MB, 720×1280) + 1 poster frame delivered in MP4 (DEC-017 + DEC-018).
- Every photo served as WebP with JPEG fallback; per-breakpoint variants (mobile/tablet/desktop/TV) (DEC-016).
- No auto-playing video; video loads only on tap.
- Consent documented for all recognizable people.
