---
name: weekly-shortlist-review
description: >
  Every Sunday morning, produce a full ranked shortlist review: compare all active
  candidates, surface price and status changes from the past 7 days, highlight
  any property that should be promoted or demoted, flag overdue broker follow-ups,
  and recommend the top 1–2 actions for the coming week. Send the digest to
  Telegram and update data/shortlist.md.
permissions:
  - read
  - write
  - exec
  - message
---

# Weekly Shortlist Review

## Purpose
Give the user one coherent weekly decision-support document rather than a stream
of disconnected alerts. By Sunday morning, the week's signals are synthesised
into a clear ranked shortlist with next-action recommendations.

---

## Inputs
- `data/listings.json` — full listing database
- `data/shortlist.md` — current shortlist
- `data/dd_<property_id>.json` — due-diligence checklists for all shortlisted properties
- `outreach/<property_id>_*.md` — broker correspondence threads
- `logs/scout_*.log` — all scout logs from the past 7 days
- `MEMORY.md` — price benchmarks, broker contacts, pending documents

---

## Step 1 — Rebuild the ranked shortlist

1. Load all listings from `data/listings.json` with `status = active`
   and `scout_score ≥ 5.0`.
2. Sort by `scout_score` descending.
3. For each property, compute a `week_delta` flag:
   - `price_dropped` — price fell this week
   - `new_this_week` — first_seen within last 7 days
   - `docs_progressed` — due-diligence pct increased this week
   - `broker_unresponsive` — outreach sent > 5 days ago with no reply logged
   - `gate_cleared` — passed a new due-diligence gate this week
   - `red_flag_added` — new red flag appeared this week

---

## Step 2 — Neighbourhood price benchmark update

For all listings scraped this week with `asking_price_eur` and `sqm` present,
compute the median `price_per_sqm` per neighbourhood and update MEMORY.md.

Report the benchmark table in the weekly digest:

| Neighbourhood | Median €/sqm | Sample (7d) | Trend |
|---|---|---|---|
| Castelletto | ... | ... | ↑/↓/→ |
| Carignano | ... | ... | ... |
| Albaro | ... | ... | ... |
| Quarto dei Mille | ... | ... | ... |
| Nervi | ... | ... | ... |

---

## Step 3 — Overdue follow-up scan

Check all entries in MEMORY.md "Document requests pending" where:
- `received = no` AND `due_date < today`

For each overdue item, recommend whether to:
- Send a Type D follow-up via `broker-outreach-it`
- Downgrade broker responsiveness rating
- Deprioritize the property if multiple documents are overdue > 7 days

---

## Step 4 — Action recommendations

Produce a prioritized action list for the coming week (max 5 items), ranked by
decision impact. Examples:

- "Schedule visit to property X — all Tier 1 docs received, score 8.2"
- "Send document request to broker Y for property Z — 10 days no docs"
- "Consider lowball offer on property W — on market 120 days, two price drops"
- "Remove property V from shortlist — tenancy exit date refused, unresponsive broker"
- "Request geometra quote for property U before offer — conformity unknown"

---

## Telegram weekly digest format

```
📋 Genova Weekly Review — <date>
────────────────────────────
🏆 SHORTLIST (scored ≥ 5.0, active)

1. [<score>] <neighbourhood> — <sqm> sqm — €<price> — <portal>
   DD: T1 <pct>% | T2 <pct>% | Flags: <red_flags or none>
   This week: <week_delta flags>
   → <URL>

2. ... (up to 8 properties)

────────────────────────────
📊 MARKET THIS WEEK
New listings scanned: <N> | Avg new listings/day: <N>
Price drops: <N> | Avg drop: <pct>%
Neighbourhood medians: [see full table in data/shortlist.md]

────────────────────────────
⚠️ ATTENTION NEEDED
• <overdue_doc_or_broker_issue>

────────────────────────────
✅ TOP ACTIONS THIS WEEK
1. <action>
2. <action>
3. <action>
```

---

## Update data/shortlist.md

Overwrite `data/shortlist.md` with the full ranked table after each weekly review:

```markdown
# Genova Shortlist — updated <date>

## Ranked candidates

| Rank | Score | Neighbourhood | Sqm | Price | €/sqm | DD% | Flags | Portal |
|------|-------|--------------|-----|-------|-------|-----|-------|--------|
| 1 | 8.2 | Castelletto | 110 | €380k | €3 454 | T1:100 T2:60 | none | [link]() |
...

## Benchmark medians (last 7 days)
...

## Rejected this week
...
```
