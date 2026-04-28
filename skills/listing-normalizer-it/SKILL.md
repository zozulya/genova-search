---
name: listing-normalizer-it
description: >
  Normalize a raw Italian real-estate listing (from Idealista, Immobiliare.it, or
  Casa.it) into a structured, scored record. Use this skill when the user pastes or
  provides a listing URL or raw listing text for deeper analysis, or after the scout
  has flagged a candidate worth promoting to the shortlist. Produces a scored and
  annotated record ready for data/shortlist.md.
requires:
  bins:
    - jq
permissions:
  - browser
  - exec
  - read
  - write
---

# Listing Normalizer — Italy

## Purpose
Convert messy Italian listing language into a structured, scored, and risk-annotated
record. Italian listings use inconsistent terminology, euphemisms for condition, and
hidden cost signals — this skill makes them comparable.

---

## Input
Either:
- A listing URL (agent opens the full detail page via browser), or
- A raw listing ID from data/listings.json (agent loads stored record and optionally
  fetches the live page for the full description)

---

## Step 1 — Fetch full detail page

Open the listing URL in the `genova-portals` browser profile.
Extract the full description text, all photos count, floor plan availability,
listed documents (APE label, planimetry), virtual tour availability, agency contact,
and any "history" data the portal exposes (days on market, previous price).

---

## Step 2 — Italian condition vocabulary mapping

Apply the following normalisation rules to `condition` field:

| Italian phrase | Normalized condition | Risk flag |
|---|---|---|
| ottimo stato, perfetto, ristrutturato, pronto abitare | renovated | none |
| buone condizioni, abitabile, ben tenuto | good | none |
| da personalizzare, da riordinare, piccoli lavori | needs_light_work | moderate |
| da ristrutturare, da restaurare, lavori necessari | needs_full_reno | high |
| da demolire, rudere, grezzo | ruin | very high |
| libero subito, libero | vacant | positive |
| locato, affittato, con inquilino | tenanted | flag — ask for vacancy date |

---

## Step 3 — Cost normalisation

Compute and populate:

```
acquisition_cost_estimate = asking_price
  + notary_fee (approx 1.5–2% of cadastral value, floor €2 000)
  + registration_tax:
      - prima casa (primary residence): 2% of cadastral value (min €1 000)
      - seconda casa / investor:        9% of cadastral value
  + agency_fee (typically 2–4% of asking, both sides, if agency involved)
  + estimated_renovation_cost (if condition != "renovated" or "new"):
      - needs_light_work: €400–800/sqm
      - needs_full_reno:  €1 000–1 500/sqm
      - ruin:             €1 500–2 500/sqm
```

Flag if `acquisition_cost_estimate > 650 000`.

---

## Step 4 — Neighbourhood scoring

Score neighbourhood base on proximity to bocadesso beach and train stations Brignole or Principe by public transport.
5 - Excellent: close to bocadesso beach and train stations (15 min by public transport)
4 - Good: 15-30 min by public transport to bocadesso beach and train stations
3 - Fair: 30-45 min by public transport to bocadesso beach and train stations
2 - Poor: 45-60 min by public transport to bocadesso beach and train stations
1 - Very poor: more than 60 min by public transport to bocadesso beach and train stations


---

## Step 5 — Composite scout_score (0–10)

| Criterion | Max pts | Logic |
|---|---|---|
| Neighbourhood fit | 2.0 | neighbourhood_score / 5 × 2.0 |
| Price per sqm | 1.5 | < €700 = 1.5; €700-800 = 1.0; €800-1000 = 0.5; > €1 k = 0 |
| Size fit | 1.5 | > 70 sqm = 1.5; 60-70 sqm= 1.0; < 60 = 0.5; otherwise 0 |
| Outdoor space | 1.0 | terrace + garden = 1.0; balcony only = 0.5; none/null = 0 |
| Elevator | 1.0 | true = 1.0; no elevatror and floor <3 = 0.5; otherwise = 0 |
| Condition | 2.0 | renovated/new = 2.0; good = 1.5; light = 1.0; full/ruin = 0 |
| Sea view / desirability bonus | 0.5 | sea_view = 0.5; private parking = 0.25 |
| Private seller bonus | 0.5 | seller_type = private → 0.5 |

Round to 1 decimal. Score ≥ 7.0 = Strong candidate; 5–6.9 = Worth watching;
< 5 = Low priority.

---

## Step 6 — Risk flags

Append a `risk_flags` array with any of the following that apply:

- `tenanted` — ask for vacancy date and exit clause before visiting
- `needs_full_renovation` — budget impact significant; request renovation quote
- `no_floor_plan` — planimetry not shown; must request and verify against cadastral
- `days_on_market_high` (> 90 days) — may indicate hidden defect or overpricing
- `price_drop_history` — multiple drops suggest motivated seller; note negotiation lever
- `ground_floor` — reduced privacy and security; confirm garden compensates
- `no_elevator_high_floor` (floor > 3 and no elevator) — accessibility concern
- `cost_over_budget` — acquisition_cost_estimate > €650 000
- `condo_fee_high` (monthly > €400) — verify what is included
- `agency_both_sides` — agency represents both parties; consider independent notary review

---

## Step 7 - OMI price check section
Query OMI price database to check if the listing price is fair:
https://www1.agenziaentrate.gov.it/servizi/Consultazione/risultato.php 

- How to query OMI — browser automation steps for the 4-step server-side form:
    1. Select province GENOVA → click "Cerca comuni"
    2. Select semester (keep latest) + comune GENOVA → click "Avanti"
    3. Select zone matching the listing → keep "Residenziale" → click "Mostra valori"
    4. Extract results table (Abitazioni civili and Abitazioni di tipo economico min/max €/sqm)
- Zone mapping table — Genova zones with codes and area coverage (B01 Centro, C06 Albaro-Boccadasse, D49 Rivarolo, etc.)
- Verdict logic — below_market / fair / overpriced based on comparing listing €/sqm to OMI min–max
- JSON schema for storing in the listing record:
```json
  {
    "omi_zone": "D49",
    "omi_zone_name": "Rivarolo TU.M.",
    "omi_abitazioni_civili": { "min": 910, "max": 1350 },
    "omi_abitazioni_economiche": { "min": 630, "max": 930 },
    "omi_verdict": "below_market"
  }
```
- While working with OMI save all the relevant information how to navigate it in memory for future use. This should make next queries faster.

- Fallback — link to the OMI map version (geopoi_omi/index.php) for uncertain zones

## Step 7 — Output

Update the record in `data/listings.json` with all normalized fields and the
computed `scout_score`, `acquisition_cost_estimate`, and `risk_flags`.

Write a shortlist card to `data/shortlist.md` in this format:

```markdown
## [<score>] <neighbourhood> — <sqm> sqm — €<price> (<€/sqm>/sqm)
**Portal**: <name> | **URL**: <url>
**Seller**: <private|agency_name> | **On market**: <days> days
**Condition**: <normalized_condition> | **Energy**: <class>
**Outdoor**: <terrace/balcony/garden/none> | **Elevator**: <yes/no/unknown>
**Est. acquisition cost**: €<total> (<breakdown>)
**Score**: <X.X>/10 | **Risks**: <risk_flags comma-separated or "none">
**Due-diligence status**: not started
**Notes**:
```

## Step 8 - Filter out properties wiht low score.
For all listings where scout_score < 5, ask the user if the want to keep it. Sent these properties and short reasoning why they should not be added to shortlist. If the user agrees to skip them, they should be added to the `data/blacklisted.json` file, with a short reasoning, why they are rejected. These lising should be expluded from the `data/listings.json` and `data/shortlist.md` files.

---

## Notes
- If the listing is in Italian and ambiguous, include the original Italian phrase
  in `raw_description_snippet` and your interpretation in `notes`.
- Photos count matters: listings with < 5 photos are harder to evaluate; note it.
- If a floor plan image is present, download it to `data/<listing_id>_floorplan.jpg`.
