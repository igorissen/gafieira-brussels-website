---
id: DEC-001
type: decision
status: done
priority: high
parent: gafieira-brussels-00
owner: dance-teacher
created: 2026-08-08
updated: 2026-08-08
---

# DEC-001 — One-page site requirements (revision 1)

## Change

Requirement change on 2026-08-08, owner: dance-teacher. Applied to `00_Overview.md`.

## Decisions

| # | Decision | Rationale |
|---|---|---|
| 1 | No trial-booking option. CTA is a **free discovery initiation** proposed during summer break. | Teacher's actual offer; avoids building a booking flow. |
| 2 | **No price displayed** anywhere. | Teacher's choice; price inquiries go through contact. |
| 3 | Display **2 venues, each with the day of the week** only. No times, no schedule table. | Keeps page simple; schedule detail lives in contact. |
| 4 | **Remove** testimonials, FAQ, private lessons, and classes/schedule sections. | Scope trim; one-page focus on discovery + venues + contact. |
| 5 | **2 languages: French and English, French default.** | Brussels audience; FR is the local default. |
| 6 | **Mobile-first, accessible, fast even on bad connection** (hard constraint). | Audience browses on phones; performance budget < ~500 KB initial load, minimal JS. |

## Status

- Applied to `00_Overview.md` (revision 1).
- Remaining open items tracked in `00_Overview.md` §12 Open questions.
