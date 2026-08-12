---
id: DEC-012
type: decision
status: done
priority: high
parent: gafieira-brussels-00
owner: dance-teacher
created: 2026-08-10
updated: 2026-08-10
---

# DEC-012 — Seasonal switch: automatic by date + visitor-facing manual switch

## Change

Requirement refinement on 2026-08-10, owner: dance-teacher. **Refines DEC-003** (single-place seasonal CTA switch). Applied to `00_Overview.md`, `COPY-bilingue-fr-en.md`, `DESIGN-brief-open-design.md`.

## Decisions

| # | Decision | Impact |
|---|---|---|
| 1 | **Automatic switch by date:** summer mode runs **July 1 → August 31** (inclusive). Default mode follows the visitor's local date. | No manual edit needed at season change; no stale-offer risk; end-of-summer reminder no longer required for correctness. |
| 2 | **Manual switch is visitor-facing:** during summer mode, a visible control lets the visitor switch the seasonal elements to the **regular** "Contact us for more information" content. | A summer visitor who prefers class info over the free initiation can reach it directly. |
| 3 | **One-directional:** the manual switch reveals regular content during summer; summer content is **never** shown outside July 1–Aug 31. | Preserves DEC-003 business rule: no free offer proposed after summer. |
| 4 | **Single source of truth:** all five seasonal elements (header CTA, hero subheadline, hero button, venues note, contact intro) flip together from one place. | Consistent state; no partial-seasonality bugs. |

## Assumptions (to confirm at build time)

- Dates are inclusive: summer mode active from July 1 00:00 through August 31 23:59, Brussels local time.
- The visitor's manual choice is a **session preference** (not persisted across visits) — page reloads default back to the date-driven mode.
- Suggested control copy (FR/EN) is proposed in `COPY-bilingue-fr-en.md` and needs the teacher's approval before build.

## Status

- Done. Refines DEC-003 — the "seasonal-review reminder" requirement is superseded by the automatic switch for correctness, but a build-time test of the date logic is still required before launch.
