---
id: DEC-004
type: decision
status: done
priority: high
parent: gafieira-brussels-00
owner: dance-teacher
created: 2026-08-08
updated: 2026-08-08
---

# DEC-004 — Contact channels and email provider change

## Change

Requirement clarification on 2026-08-08, owner: dance-teacher. Applied to `00_Overview.md` (§5, §12).

## Decisions

| # | Decision | Impact |
|---|---|---|
| 1 | **Contact channels: WhatsApp + email `info@sambacana.be`. No contact form.** | Contact section = WhatsApp button (link to wa.me) + email link (mailto). No backend form needed. |
| 2 | Email backend is being migrated: **AWS WorkMail is being retired**; a new provider must be chosen. | The public address `info@sambacana.be` is tied to the domain, so it should survive the provider switch; but the change must be coordinated before/with the site launch so mail actually arrives. |

## Risk / dependency

| Item | Detail | Mitigation |
|---|---|---|
| Email provider migration | If the new provider changes the address or migration is delayed, the site's mailto link could point to a dead inbox. | Choose provider early; keep address `info@sambacana.be`; verify mail delivery before launch; update the site in one place if the address must change. |
| WhatsApp number | **Resolved:** `+32 486 53 06 13` (2026-08-08). | Use `https://wa.me/32486530613` for the WhatsApp button. |

## Status

- Open question 2: resolved (channels chosen). Remaining sub-item: WhatsApp number to link.
- Remaining open: questions 1, 3, 6 in `00_Overview.md` §12, plus WhatsApp number.
