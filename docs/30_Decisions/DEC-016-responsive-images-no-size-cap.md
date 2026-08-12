---
id: DEC-016
type: decision
status: done
priority: high
parent: gafieira-brussels-00
owner: dance-teacher
created: 2026-08-10
updated: 2026-08-10
---

# DEC-016 — Remove fixed total-size cap; responsive images (WebP + JPEG fallback, per breakpoint)

## Change

Performance-requirement change on 2026-08-10, owner: dance-teacher. **Removes the < ~500 KB initial-load total cap** (introduced in DEC-001 #6, restated in DEC-014/DEC-015) and replaces it with a responsive image strategy. Applied to `00_Overview.md` (§5, §6, §9, §10), `DESIGN-brief-open-design.md` (§5, §6, §7), `MEDIA-spec.md` (§3, §4, §6).

## Decisions

| # | Decision | Impact |
|---|---|---|
| 1 | **No fixed total page-size cap.** The < ~500 KB initial-load budget is removed. | Trim targets in DEC-014/DEC-015 become optional optimizations, not compliance requirements. |
| 2 | **Every image served as WebP** with **JPEG fallback** for devices that do not support WebP (use `<picture>` + `<source type="image/webp">` + `<img>` fallback). | Broad device coverage; ~30% smaller payload on modern devices. |
| 3 | **Every image optimized per breakpoint: mobile, tablet, desktop, TV.** Each image has 4 size variants; the browser loads the variant matching the viewport (srcset/sizes). | Mobile gets small files, TV gets full-resolution (sources are 3520–5712 px wide — sufficient for 4K). |
| 4 | Performance goal **kept**: fast on bad connections via responsive delivery, lazy-load below the fold, no auto-playing video, minimal JS. | The goal stays; the mechanism changes from a blunt cap to per-device optimization. |

## Breakpoint variant guidance (build-time tunable)

| Asset | Mobile | Tablet | Desktop | TV |
|---|---|---|---|---|
| Hero (IMG_4414) | ~960 px wide | ~1280 px | ~1920 px | ~2560 px |
| Contact bg (hero.jpeg) | ~960 px | ~1280 px | ~1920 px | ~2560 px |
| Action shots | ~750 px | ~1024 px | ~1600 px | ~2048 px |
| Teacher portrait | ~600 px | ~800 px | ~1200 px | ~1600 px |

- Exact pixel widths and quality settings are implementation decisions; the requirement is 4 breakpoints per image with correct WebP/JPEG delivery.
- Fallback: at minimum one JPEG per image; ideally JPEG per breakpoint for non-WebP devices.

## Status

- Done. Refines DEC-001 #6 (removes the cap), supersedes the size-compliance parts of DEC-014/DEC-015 (image set unchanged).
