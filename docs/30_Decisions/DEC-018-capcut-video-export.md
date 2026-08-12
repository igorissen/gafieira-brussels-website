---
id: DEC-018
type: decision
status: done
priority: high
parent: gafieira-brussels-00
owner: dance-teacher
created: 2026-08-10
updated: 2026-08-10
---

# DEC-018 — CapCut video export: accept 44 s, target ≤ 8 MB

## Change

Media refinement on 2026-08-10, owner: dance-teacher. The teacher edited `IMG_4190.MOV` in CapCut (phone) and exported two vertical videos. **Refines DEC-017** (video selection) and **updates the MEDIA-spec duration/size targets** for this deliverable. Applied to `00_Overview.md` (§5), `DESIGN-brief-open-design.md` (§6.3), `MEDIA-spec.md` (§2, §4, §5a, §6).

## Facts (verified 2026-08-10)

- CapCut exports present in `videos/`:
  - `copy_6B9E4545-7810-4223-8A28-19A4CD1D32D3.mov` — **1080×1920, 60 fps, 44 s, 80 MB** (master)
  - `copy_BCD841D5-CEB6-46EB-90C6-E80373706A99.mov` — **720×1280, 60 fps, 44 s, 56 MB** (site-ready resolution)
- Content verified: social Gafieira event, multiple couples, warm hall, close hold, spins, playfulness. **No watermark, no text overlay.** H.264 + AAC, vertical 9:16.
- Original MOVs (IMG_4190 etc.) no longer in `videos/` — CapCut exports are now the referenced sources.

## Decisions

| # | Decision | Impact |
|---|---|---|
| 1 | **Accept the 44 s duration** — no further trim. | The CapCut edit is the final creative cut; spec target for THIS video becomes "≤ 45 s". |
| 2 | **Site file size target ≤ 8 MB** (re-encode at ~1.5–2 Mbps). | Replaces the < 3–5 MB target written for a 15–30 s clip. Video is tap-to-play only, so it does not affect initial load (DEC-016). |
| 3 | **Site deliverable derives from the 720×1280 export** (already at 720p resolution) — final compression pass only. The 1080×1920 export is kept as master. | No upscale needed; smaller source to compress. |
| 4 | Poster frame: extract from the 720p export. | Per MEDIA-spec. |

## Pre-processing task (before build)

- Re-encode `copy_BCD841D5-....mov` (720×1280, 44 s) to MP4 H.264+AAC, target ≤ 8 MB (~1.5–2 Mbps), keep 60 fps or drop to 30 fps if size requires.
- Extract 1 poster frame (JPG or WebP) from the chosen moment.
- **Consent:** video shows recognizable people — confirm permission before publishing (business rule, overview §7).

## Status

- Done. Refines DEC-017. v1 media: 5 photos + 1 video (44 s CapCut edit, poster + tap-to-play).
