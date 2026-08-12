---
id: DEC-011
type: decision
status: done
priority: medium
parent: gafieira-brussels-00
owner: dance-teacher
created: 2026-08-10
updated: 2026-08-10
---

# DEC-011 — Remove social media links from the site (temporary)

## Change

Requirement change on 2026-08-10, owner: dance-teacher. Applied to `00_Overview.md`, `COPY-bilingue-fr-en.md`, `DESIGN-brief-open-design.md`.

## Decisions

| # | Decision | Impact |
|---|---|---|
| 1 | **No social media links (Instagram/Facebook) on the site for the moment.** | Contact section = WhatsApp + email only. No social icons in header/contact/footer. |
| 2 | **Secondary conversion goal removed** — the site no longer drives social follows. | Primary conversion (contact / free discovery initiation attendance) is the only conversion. |
| 3 | Social URLs were placeholders (`[@instagram]`, `[facebook]`) — nothing was live. | Removes the pending-URL gap; no risk of dead links. |

## Rationale

- No social URLs finalized yet; keep the page minimal and avoid shipping placeholders.
- "For the moment" = reversible: if the teacher later wants Instagram/Facebook links, re-add them in `COPY-bilingue-fr-en.md` §6 and `DESIGN-brief-open-design.md` §3.6, and restore the secondary conversion metric in `00_Overview.md` §2/§11.

## Notes

- `MEDIA-spec.md` §2 mentions "link to the Instagram/YouTube video" as an optional video-delivery mechanism — reviewed and left unchanged: it is a delivery option, not a social-follow link, and video is not part of v1 anyway.

## Status

- Done. Applied to `00_Overview.md`, `COPY-bilingue-fr-en.md`, `DESIGN-brief-open-design.md`.
