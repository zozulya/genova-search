---
name: genova-market-scout
description: >
  Scrape Idealista, Immobiliare.it, and Casa.it for residential property listings
  in Genova, Italy. Detect new listings, price changes, relistings, and disappeared
  listings against the previous snapshot. Write results to data/listings.json and
  send a Telegram delta digest. Use this skill on every scheduled portal scan or
  when the user asks to check for new Genova listings.
requires:
  bins:
    - jq
    - sqlite3
permissions:
  - browser
  - exec
  - message
  - read
  - write
---

# Genova Market Scout

## Purpose
Systematic portal monitoring that detects signal (new strong candidates, price drops,
relistings) and suppresses noise (unchanged listings already in the database).

---

## Portals and saved-search URLs

Open each URL in the `genova-portals` browser profile so session cookies and saved
filters persist between runs.

### Immobiliare.it (primary - largest Genova inventory)
This is the example of the query in browser:
https://www.immobiliare.it/vendita-appartamenti/genova/?criterio=data&ordine=desc&prezzoMinimo=30000&prezzoMassimo=60000&tipoProprieta=1&noAste=1 

- City sale: https://www.immobiliare.it/vendita-case/genova/
- Private sellers: https://www.immobiliare.it/vendita-appartamenti/genova/da-privati/
- With terrace: https://www.immobiliare.it/vendita-appartamenti/genova/con-terrazzo/
- With garden: https://www.immobiliare.it/vendita-appartamenti/genova/con-giardino/

### Idealista (secondary - good alternative)
- City sale (all): https://www.idealista.it/vendita-case/genova-genova/
- Province (wider net): https://www.idealista.it/vendita-case/genova-provincia/
- Private sellers: https://www.idealista.it/vendita-case/genova-genova/?ordine=da-privati-desc
- Terrace filter: https://www.idealista.it/vendita-case/genova-genova/con-terrazzo/
- Villa/house: https://www.idealista.it/vendita-case/genova-genova/con-ville/


### Casa.it (supplementary — catches exclusives)
- City sale: https://www.casa.it/vendita/residenziale/genova/
- Private sellers: https://www.casa.it/vendita/appartamenti/genova/con-da-privati/

---

### Filter paramaters for web portals.
- For each portal select the listing in the ranger from 30k to 60k eur.
- exclude listing that on a high floor, above 4, and it's expicitly indicated that the building doesn't have an elevator
- exclude auctions
- exclude properties that require extensive renovations

  ## Exclusion Filters

  Before adding a listing to listings.json, exclude it if ANY of these apply:

  | Signal | Italian keywords / patterns | Reason |
  |---|---|---|
  | **Future availability** | "disponibile da", "libero da", "liberabile", "locato", "affittato", "inquilino", or any future month/year (e.g. "febbraio 2027", "da settembre") | Cannot move in now |
  | **Nuda proprietà** | "nuda proprietà", "usufrutto", "usufruttuario" with age mentioned | Cannot occupy for decades |
  | **Auction** | "asta", "all'asta", "esecuzione", "tribunale" | Already excluded by `noAste=1` but catch any that slip through |

  For any matched listing:
  - Do NOT add to `data/listings.json`
  - Log the exclusion in the scan output: `⏭ EXCLUDED: <id> — <reason>`
  - Count excluded listings in the digest summary: `Excluded: N (X future availability, Y nuda proprietà, Z auctions)`

## Extraction schema

For every listing card on each results page, extract the following fields.
Leave field null if not present rather than guessing.

```json
{
  "id": "<portal>_<listing_id>",
  "portal": "idealista | immobiliare | casa",
  "url": "<full listing URL>",
  "first_seen": "<ISO date>",
  "last_seen": "<ISO date>",
  "status": "active | disappeared",
  "asking_price_eur": <number or null>,
  "price_history": [{"date": "<ISO>", "price_eur": <number>}],
  "sqm": <number or null>,
  "price_per_sqm": <number or null>,
  "neighbourhood": "<string>",
  "address_hint": "<string or null>",
  "floor": "<string or null>",
  "total_floors": <number or null>,
  "has_elevator": <true|false|null>,
  "has_terrace": <true|false|null>,
  "has_balcony": <true|false|null>,
  "has_garden": <true|false|null>,
  "has_parking": <true|false|null>,
  "sea_view": <true|false|null>,
  "bedrooms": <number or null>,
  "bathrooms": <number or null>,
  "condition": "new | renovated | good | needs_work | ruin | unknown",
  "energy_class": "<A4–G or null>",
  "condo_fee_monthly_eur": <number or null>,
  "seller_type": "private | agency | unknown",
  "agency_name": "<string or null>",
  "raw_title": "<string>",
  "raw_description_snippet": "<string, first 300 chars>",
  "scout_score": null
}
```

---

## Pagination
Scroll or click "next page" until either:
- All pages for that URL filter are exhausted, OR
- 50 listings have been collected from that URL (sufficient for delta detection)

---

## Delta detection procedure

1. Load `data/listings.json` (current snapshot).
2. For each newly scraped listing, check if `id` exists in current snapshot.
   - **New listing**: append with `first_seen = today`, `status = active`.
   - **Existing, same price**: update `last_seen`, no alert.
   - **Existing, price changed**: append to `price_history`, flag as `price_drop` if reduced.
   - **Previously active, now missing**: set `status = disappeared`, log date.
3. Write updated `data/listings.json`.
4. Write delta summary to `logs/scout_<YYYYMMDD_HHMM>.log`.

---

## Filtering before alert

Only include in the Telegram digest if the listing meets ALL of:
- `asking_price_eur` ≤ 60 000 (exclude null)
- `sqm` ≥ 40
- `has_elevator` ≠ false if apprtment on the 3rd floor or higher
- neighbourhood in anywhere
- Condition not "ruin"
- Exlcude apartment for auction

**Also include unconditionally:**
- Any price drop ≥ 7 % on a listing already in data/listings.json
- Any relisting (disappeared → reappeared) within 60 days

---

## Telegram digest format

```
🏘 Genova Scout — <date>
New: <N> | Drops: <N> | Disappeared: <N>

🆕 NEW
• [<neighbourhood>] <sqm> sqm | €<price> (€<price_per_sqm>/sqm) | <portal> | <URL>
  ↳ <1-line highlight: elevator, terrace, sea view, condition>

📉 PRICE DROPS
• [<neighbourhood>] <sqm> sqm | €<old> → €<new> (-<pct>%) | <portal> | <URL>

⚠️ DISAPPEARED (was shortlisted)
• <address_hint> | was €<price> | gone since <date>
```

Omit any section that has zero entries. Cap digest at 8 listing lines total;
if more qualify, add "…and N more in data/listings.json".

---

## Notes
- If a portal shows a CAPTCHA or cookie wall, take a screenshot, save to
  `logs/captcha_<portal>_<date>.png`, skip that portal for this run, and
  mention it in the digest.
- Do not re-scrape the full detail page for every listing — card-level data is
  sufficient at scout time. Detail pages are fetched only when a listing reaches
  the shortlist (handled by `italy-due-diligence` skill).
