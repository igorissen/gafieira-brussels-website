---
id: gafieira-brussels-00
type: overview
status: draft
priority: high
parent: null
owner: dance-teacher
created: 2026-08-08
updated: 2026-08-08
---

# Gafieira Brussels — One-Page Website Analysis

## 1. Business problem

The teacher teaches Samba de Gafieira in Brussels but has no owned web presence. Discovery today depends on social media and word of mouth. Interested people (beginners, partner dancers, the Brazilian/Portuguese community) have no single, trustworthy place to learn **what the class is, where it happens, and how to join a free discovery initiation**. Without a site, the teacher loses credibility, misses search traffic ("samba gafieira bruxelles"), and cannot turn interest into attendance.

## 2. Desired outcome

A single-page website that makes it obvious what Samba de Gafieira is, who teaches it, and where to try it for free — and that converts visitors into **free discovery initiation participants** (during summer break).

**Primary conversion:** visitor contacts the teacher / attends the free discovery initiation (summer offer).
~~**Secondary conversion:** visitor follows the Instagram/Facebook page.~~ Removed 2026-08-10 (DEC-011) — no social links on the site for now.

> Decision: no booking flow and no pricing on the site. During summer break the offer is a **free discovery initiation** ("initiation découverte gratuite"). **After summer: no free offer** — the CTA becomes "contact us for more information". Brand: **Gafieira Brussels**. See `30_Decisions/DEC-001`, `DEC-003`, `DEC-008`, `DEC-012`.

## 3. Target users

| Persona | Who they are | What they need from the site |
|---|---|---|
| Curious beginner | 25–45, individual or couple, Belgian or expat, no dance experience | A plain-language explanation of the dance, reassurance that no partner/experience is needed, clear "free discovery initiation" path |
| Partner dancer switching styles | Salsa/bachata/tango/kizomba dancer wanting something new | Credibility of the teacher, where the class happens |
| Brazilian/Portuguese community | Homesick for Brazilian culture, wants a taste of home | Authenticity, community feel, Portuguese-adjacent warmth in tone |

## 4. Content architecture (one-page sections)

Proposed order for the page — each section has a job to do:

1. **Header / sticky nav** — wordmark + anchors (La danse / About, Les lieux / Venues, Contact) + language toggle (FR | EN, French default) + CTA "Free discovery initiation"
2. **Hero** — brand **Gafieira Brussels**, one-line tagline ("Samba de Gafieira in Brussels — the elegant Brazilian partner dance"), CTA for the free discovery initiation, hero photo (small, optimized)
3. **What is Samba de Gafieira?** — 3 short points: Brazilian partner dance born in early-20th-century Rio; elegant spins, leg extensions, and playful connection, often compared to Argentine tango; danced to samba, samba-rock, chorinho, bossa nova, MPB
4. **About the teacher** — photo, bio, credentials/experience, why they teach, languages spoken
5. **Venues** — the 2 venues, each with the day(s) of the week it hosts the class (no times, no prices, no schedule table):
   - **The Sister Brussels Café** — Friday (partner venue) — Rue Chair et Pain 3, 1000 Brussels
   - **GC de Maalbeek** — Monday and Thursday, twice a month each — Rue Général Leman 118, 1040 Etterbeek
6. **Join our community / Contact** — WhatsApp + email, group photo as background (DEC-015). Venues section links to Google Maps (no embedded map — DEC-010)
7. **Footer**

**Explicitly removed (per decision DEC-001):** testimonials, FAQ, private lessons, classes/schedule table, pricing.

## 5. Functional requirements

- One page with sticky navigation and smooth-scroll anchors
- **Bilingual FR/EN with French as default**; visible language toggle in the header; all copy translated, not paraphrased
- **Brand: Gafieira Brussels** (DEC-008). **No logo** — the site uses a **typographic wordmark** (styled text "Gafieira Brussels") in header/footer.
- CTA "Free discovery initiation" repeated in header, hero, venues, and contact sections — **during summer only** (auto: July 1 → August 31, DEC-012); after summer the same CTA slots show "Contact us for more information"
- **Seasonal switch (DEC-012):** automatic by date (July 1 → August 31) **plus** a visitor-facing manual switch — during summer, a visible control lets the visitor switch the seasonal elements to the regular "Contact us for more information" content. One-directional: summer content never appears outside the window.
- 2 venues displayed, each with its day of the week
- Contact options: **WhatsApp button (`+32 486 53 06 13`) + email link `info@gafieira.brussels`** (no contact form — decision DEC-004; email address to change with the new domain — DEC-008)
- ~~Social links (Instagram, Facebook) with icons~~ — removed 2026-08-10 (DEC-011); re-add when URLs are finalized
- **Google Maps links on the venues** (no embedded map — decision DEC-010): each address links out to Google Maps in a new tab; keeps load light
- **Media: confirmed available** — pictures and videos exist (DEC-005). Hero = action shot `IMG_4414.webp`; About = teacher photo; "Join our community" (Contact) uses the group photo as background (DEC-015); video = 44 s CapCut edit of `IMG_4190.MOV` in "What is Samba de Gafieira?" (DEC-017 + DEC-018). Videos only as lightweight elements (poster image + tap-to-play, or link out) to respect the load constraint
- **Image delivery (DEC-016):** every image served as **WebP with JPEG fallback**; each image optimized per breakpoint (mobile, tablet, desktop, TV). No fixed total-size cap.
- Mobile-first layout (most traffic will be mobile)

## 6. Non-functional requirements

- **Mobile-first**: designed for small screens first, scales up
- **Accessible**: readable contrast, alt text on images, keyboard-navigable nav, language attributes correct for FR/EN
- **Fast on bad connections**:
  - Minimal JavaScript; ideally no framework
  - **Responsive images (DEC-016):** WebP with JPEG fallback; per-breakpoint variants (mobile/tablet/desktop/TV); lazy-load below the fold
  - No auto-playing video or heavy embeds that block render
  - Inline critical CSS where practical
- GDPR: consent notice if analytics/embedded social tracking is used; photo consent for anyone pictured
- SEO basics: title/meta description targeting "samba gafieira bruxelles", Open Graph image, hreflang or equivalent for FR/EN
- Easy for the teacher to update: venue/day changes and seasonal offer text must be simple to edit

## 7. Business rules

- **No price may be displayed anywhere on the page**
- **No booking flow** — the CTA routes to contact/attendance, not a reservation system
- Venue + day info must be kept current; stale info destroys trust faster than no site
- All claims about teacher experience/credentials must be factual and verifiable
- Any photo/video featuring identifiable people needs their consent
- Do not copy text from other Brussels samba sites; write original copy
- The "free discovery initiation" is a **summer-break offer only** (July 1 → August 31, DEC-012). After summer, no free offer is proposed: the CTA switches to "contact us for more information". The seasonal switch is **automatic by date** with a **visitor-facing manual switch** to the regular content (DEC-012 refines DEC-003). Summer content must never be shown outside the summer window.

## 8. Assumptions

- No booking/payment system in v1 — a contact channel and the free discovery initiation are enough to start
- Teacher (or a non-technical helper) will maintain the site themselves
- **Domain `gafieira.brussels` purchased by the teacher** (2026-08-08, DEC-008). `sambacana.be` remains owned — a redirect from it is still under consideration (open question 9)
- Hero media (photos) exists or can be shot at the next class
- Both venues are confirmed and stable for the season

## 9. Constraints

- Scope: one page only; no blog, gallery, testimonials, FAQ, private-lessons page, or event calendar in v1
- No pricing, no booking
- Budget: likely low; prefer static-site or simple CMS hosting
- Time: teacher's priority is teaching, so the site must be low-maintenance
- No fixed total page-size cap (removed 2026-08-10, DEC-016) — performance via responsive images: WebP + JPEG fallback, per-breakpoint sizes (see §6)

## 10. Risks and dependencies

| Risk | Impact | Mitigation |
|---|---|---|
| No booking channel makes conversion hard to measure | Can't count "trial bookings" | Define success as contact requests + discovery-initiation attendance; add a simple tracking pixel if GDPR-compliant |
| Venue/day info becomes stale | Visitors show up on the wrong day | Single source of truth + quarterly review |
| No photos available at launch | ~~Risk~~ **Resolved:** pictures and videos exist (DEC-005). | Use photos in hero/About; keep videos lightweight (poster + tap-to-play or link) |
| Language toggle done badly (partial translation) | French/English visitors feel ignored | Translate 100% of copy; test both languages before launch |
| Heavy embeds (maps, social feeds) hurt load on bad connection | Hurts load on bad connections | Keep embeds optional/minimal; prefer static venue address + day text |
| `gafieira.brussels` availability unconfirmed at decision time | Domain may be taken; brand locked to name | Check availability at registrar before buying; have fallback (e.g., `gafieira-brussels.be` or keep sambacana.be) |
| Email address must move from `info@sambacana.be` to the new domain | Broken contact if not coordinated | Set up new mailbox with the new domain before launch; verify delivery |
| `sambacana.be` expires before The Sister updates its link / Mailchimp migration | Link breaks again; mail deliverability fails | 301 redirect in place now; notify The Sister; migrate Mailchimp before expiry (DEC-013) |
| Summer offer ends and site is not updated | Visitors are promised a free initiation that no longer exists | **Mitigated — automatic date switch (July 1–Aug 31) + visitor manual switch (DEC-012);** verify date logic before launch |

## 11. Success metrics

- **Contact requests** per month (primary) — baseline 0, target ≥5/month within 3 months
- **Free discovery initiation attendance** during the summer offer
- ~~New Instagram follows attributed to the site~~ (removed 2026-08-10 — DEC-011)
- Appears on page 1 of Google for "samba gafieira bruxelles" within 6 months

## 12. Open questions (with owners)

| # | Question | Why it matters | Owner | Status |
|---|---|---|---|---|
| 1 | ~~Brand name?~~ **Resolved:** brand = **Gafieira Brussels** (DEC-008). No logo; typographic wordmark. | Hero, domain, identity | Teacher | resolved |
| 2 | ~~Primary contact channel?~~ **Resolved:** WhatsApp `+32 486 53 06 13` **and** email (address moves to new domain — see #8). | CTA design, backend needs | Teacher | resolved |
| 3 | ~~Are photos of classes available?~~ **Resolved:** pictures and videos available (DEC-005). | Hero and About sections | Teacher | resolved |
| 4 | ~~Names/addresses of the 2 venues and their confirmed days?~~ **Resolved:** The Sister, Friday (partner), Rue Chair et Pain 3, 1000 Brussels; GC de Maalbeek, Monday **and Thursday** (2×/month each), Rue Général Leman 118, 1040 Etterbeek. | Venues section | Teacher | resolved |
| 5 | ~~Relationship to existing Brussels samba scene?~~ **Resolved:** The Sister is a partner venue (Friday class); teacher owns sambacana.be. | Positioning/copy | Teacher | resolved |
| 6 | ~~Domain: keep sambacana.be or switch to gafieira.brussels?~~ **Resolved:** switch — **`gafieira.brussels` will be purchased** (DEC-008). | SEO continuity, branding, cost | Teacher | resolved |
| 7 | ~~What happens after summer break?~~ **Resolved:** no free offer after summer; visitors contact for more information. Seasonal switch auto (Jul 1–Aug 31) + visitor manual switch (DEC-012). | Seasonal copy (CTA switch) | Teacher | resolved |
| 8 | ~~Final email address on the new domain?~~ **Resolved:** `info@gafieira.brussels` created (2026-08-08). | Contact section | Teacher | resolved |
| 9 | ~~What to do with `sambacana.be`?~~ **Resolved (DEC-013):** let it expire, with a managed transition — 301 redirect now, notify The Sister, migrate Mailchimp, then expire. | SEO continuity, The Sister's existing link | Teacher | resolved |
| 10 | ~~Confirm `gafieira.brussels` availability before purchase.~~ **Resolved:** domain purchased 2026-08-08 (DEC-008). Next: point DNS to hosting. | Brand/domain lock | Teacher | resolved |

## 13. Recommended next step

1. Teacher buys `gafieira.brussels` (check availability first) and sets up the email mailbox.
2. Use `DESIGN-brief-open-design.md` (updated) as the brief to sketch the prototype with open-design: section order in §4, CTAs in §5, bilingual copy in the brief.
3. Validate the sketch against §6 (mobile-first, accessibility, load on bad connection).
4. Then decide build route: static site (e.g., one-page HTML/CSS), simple CMS (e.g., Carrd/Webflow/Framer), or handoff to a developer.
