---
id: DEC-013
type: decision
status: done
priority: high
parent: gafieira-brussels-00
owner: dance-teacher
created: 2026-08-10
updated: 2026-08-10
---

# DEC-013 — sambacana.be: let expire, with managed transition

## Change

Domain decision on 2026-08-10, owner: dance-teacher. Resolves open question 9 in `00_Overview.md` §12. Applied to `00_Overview.md` (§10, §12).

## Decisions

| # | Decision | Impact |
|---|---|---|
| 1 | **Let `sambacana.be` expire** (do not renew). | Ends the old brand/domain; the main site stays on `gafieira.brussels`. |
| 2 | **301 redirect in place now** from `sambacana.be` (apex + `www`) to `gafieira.brussels`. | Preserves The Sister's existing calendar link during the transition. Only works while the domain is registered. |
| 3 | **Notify The Sister Brussels Café** to update their page link to the new domain. | Removes the permanent dependency on the redirect. |
| 4 | **Migrate Mailchimp** sending domain / from-address to `gafieira.brussels` (`info@gafieira.brussels`; verify domain, DKIM/SPF, sender). | Avoids broken mail delivery after expiry. Must complete **before** the domain expires. |

## Transition order (dependency chain)

1. Set up the 301 redirect (immediate).
2. Notify The Sister (immediate).
3. Migrate Mailchimp to the new domain (before expiry).
4. Confirm The Sister has updated their link (before expiry).
5. Let `sambacana.be` expire — only after steps 3 and 4 are confirmed.

## Risks

| Risk | Mitigation |
|---|---|
| Domain expires before The Sister updates its link | Redirect keeps the link alive in the meantime; confirm update before letting expiry happen |
| Mailchimp still configured on the old domain at expiry | Migrate first; verify a test send from the new domain |
| Third party registers `sambacana.be` after expiry | Acceptable residual risk (teacher's choice); The Sister link will no longer point there once updated |

## Status

- Done. Open question 9 resolved. Next operational step for the teacher: check the exact registrar expiry date (registered 2019-12-28; next renewal window ~December 2026) to set the transition deadline.
