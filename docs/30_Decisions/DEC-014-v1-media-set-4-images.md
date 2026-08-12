---
id: DEC-014
type: decision
status: done
priority: high
parent: gafieira-brussels-00
owner: dance-teacher
created: 2026-08-10
updated: 2026-08-10
---

# DEC-014 — v1 media set: 4 images, hero trimmed (venue shot dropped)

## Change

Media decision on 2026-08-10, owner: dance-teacher. Applied to `DESIGN-brief-open-design.md` (§6.1), `MEDIA-spec.md` (§5a).

## Problem

The design brief's recommended 5-image set totals **496 KB** — but the hard constraint is **< ~500 KB initial load for the whole page**, including HTML + CSS + JS (~15–40 KB). The 5-image set left ~0–10 KB of headroom: effectively over budget once code exists.

## Decisions

| # | Decision | Impact |
|---|---|---|
| 1 | **v1 ships 4 images** (not 5): `hero.webp`, `teacher.webp`, `IMG_5122.webp`, `IMG_2932.webp`. | Image payload ≈ 419 KB at current sizes → ~390–400 KB after hero trim. |
| 2 | **`IMG_3391.webp` (The Sister venue shot) dropped from v1**, kept as an alternate. | Venue cards work without a photo: address + "Open in Google Maps" link (DEC-010). |
| 3 | **Trim `hero.webp`** from 153 KB → target **~110–120 KB** (re-encode WebP, keep 1400 px wide, quality tuned). | Frees ~35–40 KB; hero stays within MEDIA-spec target (80–150 KB). |
| 4 | Alternates for future: `IMG_4414.webp`, `IMG_5096.webp`, `IMG_3391.webp` — **only if the load budget allows** (not in v1). | No payload change to v1. |

## Result

- v1 image payload: **~390–400 KB**, leaving **~100 KB headroom** for HTML/CSS/JS under the ~500 KB initial-load constraint.
- Video (3–5 MB, poster + tap-to-play) does **not** count against initial load — can be added later without revisiting this budget.

## Pre-build task

- Re-encode `hero.webp` (source `images/hero.jpeg`, 5712×4284) to 1400 px wide WebP, ~110–120 KB, quality tuned; keep the existing `teacher.webp`, `IMG_5122.webp`, `IMG_2932.webp` as-is.

## Status

- Done. Applied to `DESIGN-brief-open-design.md` §6.1 and `MEDIA-spec.md` §5a.
