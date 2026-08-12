---
id: DEC-010
type: decision
status: done
priority: medium
parent: gafieira-brussels-00
owner: dance-teacher
created: 2026-08-08
updated: 2026-08-08
---

# DEC-010 — Google Maps links instead of embedded map

## Change

Design decision on 2026-08-08, owner: dance-teacher. Applied to `00_Overview.md` (§4, §5), `COPY-bilingue-fr-en.md`, `DESIGN-brief-open-design.md`.

## Decision

| # | Decision | Impact |
|---|---|---|
| 1 | **No embedded map.** Each venue address links out to Google Maps in a new tab. | Zero map payload on page load — respects the fast-on-bad-connection constraint. |

## Links

- **The Sister Brussels Café:** `https://www.google.com/maps/search/?api=1&query=Rue%20Chair%20et%20Pain%203%2C%201000%20Brussels`
- **GC de Maalbeek:** `https://www.google.com/maps/search/?api=1&query=Rue%20G%C3%A9n%C3%A9ral%20Leman%20118%2C%201040%20Etterbeek`

## Link labels

- FR: `Ouvrir dans Google Maps`
- EN: `Open in Google Maps`

## Notes for the build

- Open links with `target="_blank" rel="noopener"`.
- Links should be verified once before launch (copy into a browser and confirm they resolve to the right place).

## Status

- Done. Supersedes the earlier "optional embedded map" wording in the overview.
