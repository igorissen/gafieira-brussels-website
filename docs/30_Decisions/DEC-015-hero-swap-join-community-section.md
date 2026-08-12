---
id: DEC-015
type: decision
status: done
priority: high
parent: gafieira-brussels-00
owner: dance-teacher
created: 2026-08-10
updated: 2026-08-10
---

# DEC-015 — Hero swap + "Join our community" contact section (media set v2)

## Change

Media/structure decision on 2026-08-10, owner: dance-teacher. **Revises DEC-014's media set.** Applied to `00_Overview.md` (§4, §5), `DESIGN-brief-open-design.md` (§2, §6.1, §7), `MEDIA-spec.md` (§5a).

## Decisions

| # | Decision | Impact |
|---|---|---|
| 1 | **Hero image = `IMG_4414.webp`** (action/social scene, multiple couples dancing) instead of the group photo. | Hero now sells the dance itself; verified suitable (landscape 1200×900, motion, energy). |
| 2 | **New section "Join our community" = the Contact section**, using the **group photo `hero.webp` as background**. | Community message + contact CTA in one place: "come dance with us → reach out". Group photo fits the community message. |
| 3 | Media set back to **5 images** for v1: `IMG_4414.webp` (hero), `hero.webp` (contact bg), `teacher.webp`, `IMG_5122.webp`, `IMG_2932.webp`. | Requires trims to stay under the ~500 KB initial-load constraint (see budget below). |
| 4 | `IMG_5096.webp` remains the only alternate (wide scene, footer band potential). | No payload change. |

## Budget (5-image set, trim targets)

| Image | Current | Target | Section |
|---|---|---|---|
| `IMG_4414.webp` | 116 KB | **~100 KB** (re-encode 1400 px, q~80) | Hero |
| `hero.webp` (group photo) | 153 KB | **~95 KB** (re-encode q~70 — background can compress harder; use overlay for text readability) | Join our community / Contact bg |
| `teacher.webp` | 84 KB | keep | Teacher |
| `IMG_5122.webp` | 100 KB | **~90 KB** | What is Samba |
| `IMG_2932.webp` | 80 KB | keep | What is Samba |
| **Total** | **535 KB** | **≈ 449 KB** | leaves ~50 KB headroom for HTML/CSS/JS |

## Notes

- Group photo (~30 recognizable people) used as a full-bleed background still requires **photo consent** (business rule, overview §7) — same people, new placement.
- Contact section heading copy (FR/EN) **confirmed 2026-08-10**: FR `Rejoignez la communauté` / EN `Join our community`; nav anchor remains "Contact".
- Overlay/darkening required behind the background image so WhatsApp/email text stays readable (accessibility + contrast rule).

## Status

- Done. Applied to `00_Overview.md`, `DESIGN-brief-open-design.md`, `MEDIA-spec.md`.
