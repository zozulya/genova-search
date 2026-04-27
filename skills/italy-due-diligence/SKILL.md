---
name: italy-due-diligence
description: >
  Maintain and update the per-property due-diligence checklist for Italian real
  estate. Use this skill when a document is received, when the user wants to review
  the legal readiness of a shortlisted property, or when deciding whether to
  proceed to a visit or make an offer. Blocks shortlist promotion until the minimum
  document set is present. Provides a risk summary suitable for sharing with a
  notary or geometra.
permissions:
  - read
  - write
  - exec
---

# Italy Due Diligence

## Purpose
Enforce a systematic document and legal-readiness check for every serious
candidate property in Genova before the user commits time or money.
Italian property transactions carry specific legal risks — cadastral non-conformity,
undisclosed mortgages, planning abuses, condo debts — that are invisible without
the right documents.

---

## Checklist model

Each property has one checklist stored in `data/dd_<property_id>.json`.
The checklist has three tiers. Tier 1 is required before a visit.
Tier 2 is required before making an offer. Tier 3 is required before signing
the preliminary contract (compromesso).

### Tier 1 — Pre-visit minimum (target: before scheduling visit)

| # | Document | Italian name | Source | Status field |
|---|---|---|---|---|
| 1 | Cadastral record | Visura catastale | Agenzia delle Entrate / broker | t1_visura |
| 2 | Floor plan | Planimetria catastale | Agenzia delle Entrate / broker | t1_planimetria |
| 3 | Energy certificate | APE | Broker / seller | t1_ape |
| 4 | Occupancy status confirmed | Stato occupazione | Broker / seller | t1_occupancy |
| 5 | Monthly condo fees confirmed | Spese condominiali | Broker / seller | t1_condo_fees |

### Tier 2 — Pre-offer (target: before submitting proposta d'acquisto)

| # | Document | Italian name | Source | Status field |
|---|---|---|---|---|
| 6 | Mortgage/lien search | Visura ipotecaria | Conservatoria / notary | t2_visura_ipo |
| 7 | Title deed / provenance | Atto di provenienza | Broker / notary | t2_provenienza |
| 8 | Last 3 condo meeting minutes | Verbali assemblea (3 anni) | Condo admin | t2_verbali |
| 9 | Condo accounts — no arrears | Stato pagamenti condominio | Condo admin | t2_condo_accounts |
| 10 | Building permits (if renovated) | Concessione / SCIA / DIA | Comune / broker | t2_permits |

### Tier 3 — Pre-compromesso (target: before signing preliminary contract)

| # | Document | Italian name | Source | Status field |
|---|---|---|---|---|
| 11 | Habitability certificate | Certificato di agibilità | Comune di Genova | t3_agibilita |
| 12 | Cadastral plan vs. actual state | Conformità catastale | Geometra inspection | t3_conformita |
| 13 | Urban planning conformity | Conformità urbanistica | Geometra / Comune | t3_urbanistica |
| 14 | No outstanding extraordinary condo levies | Delibere lavori straordinari | Condo admin | t3_no_extra_levies |
| 15 | Notary preliminary title check | Visure notarili | Notary | t3_notary_check |

---

## Checklist record schema

```json
{
  "property_id": "<portal>_<id>",
  "last_updated": "<ISO date>",
  "tier1_complete_pct": 0,
  "tier2_complete_pct": 0,
  "tier3_complete_pct": 0,
  "overall_pct": 0,
  "items": {
    "t1_visura":          {"status": "not_requested|requested|received|ok|issue", "date_requested": null, "date_received": null, "notes": ""},
    "t1_planimetria":     {"status": "not_requested", ...},
    "t1_ape":             {"status": "not_requested", ...},
    "t1_occupancy":       {"status": "not_requested", ...},
    "t1_condo_fees":      {"status": "not_requested", ...},
    "t2_visura_ipo":      {"status": "not_requested", ...},
    "t2_provenienza":     {"status": "not_requested", ...},
    "t2_verbali":         {"status": "not_requested", ...},
    "t2_condo_accounts":  {"status": "not_requested", ...},
    "t2_permits":         {"status": "not_applicable|not_requested", ...},
    "t3_agibilita":       {"status": "not_requested", ...},
    "t3_conformita":      {"status": "not_requested", ...},
    "t3_urbanistica":     {"status": "not_requested", ...},
    "t3_no_extra_levies": {"status": "not_requested", ...},
    "t3_notary_check":    {"status": "not_requested", ...}
  },
  "red_flags": [],
  "recommended_next_action": ""
}
```

Status values:
- `not_requested` — not yet asked for
- `requested` — included in broker-outreach-it Type B message, awaiting reply
- `received` — document in hand but not yet reviewed
- `ok` — reviewed, no issues found
- `issue` — reviewed, problem found (detail in `notes`)
- `not_applicable` — e.g. no renovation so no permits required

---

## Completion gating rules

| Gate | Condition to pass |
|---|---|
| Visit may be scheduled | tier1_complete_pct = 100 % AND no Tier 1 item = "issue" |
| Offer may be submitted | tier2_complete_pct ≥ 80 % AND no Tier 1 or Tier 2 item = "issue" |
| Compromesso may be signed | overall_pct ≥ 90 % AND no item = "issue" AND geometra conformity check = "ok" |

If a gate is not met, the agent must explain exactly which items are blocking
and what action is needed to unblock them.

---

## Red flag rules

Automatically add to `red_flags` if:

- `t2_visura_ipo` = "issue" → "Mortgage or lien found — do not proceed without notary clearance"
- `t3_conformita` = "issue" → "Cadastral non-conformity — geometra must quantify remediation cost and timeline"
- `t3_urbanistica` = "issue" → "Planning non-conformity (abuso edilizio) — may be unsaleable or unmortgageable"
- `t2_verbali` shows deliberated extraordinary works > €5 000 → "Extraordinary condo levy risk — confirm who pays: seller or buyer"
- `t1_occupancy` status = tenanted with no confirmed exit date → "Tenancy exit date unknown — do not proceed to offer"
- Any Tier 1 item status = "issue" → "Tier 1 issue — visit not recommended until resolved"

---

## Key contacts to maintain in MEMORY.md

For each property reaching Tier 2, the user should have:
- Independent Italian notary (notaio) — recommend engaging one in Genova
  (Consiglio Notarile di Genova: https://www.notariato.it/it/trova-notaio)
- Geometra for conformity checks — independent, not broker-referred
- Condominium administrator (amministratore condominiale) — contact via broker

---

## Visura catastale reference

The Agenzia delle Entrate offers free cadastral record lookup at:
https://wwwt.agenziaentrate.gov.it/servizi/Consultazione/Consultazione.htm
(requires Italian SPID or CIE, or can be requested via a delegated Italian professional)

For a foreign buyer without SPID, request the visura via:
- The selling broker (should provide)
- An Italian geometra or notary (small fee)
- Third-party cadastral services (e.g., visurasi.it, docuto.it)

---

## Output on update

After any checklist update, produce a compact status card:

```
Due Diligence — <property_id> — <neighbourhood> — updated <date>
Tier 1 (pre-visit):    <pct>% [<gate emoji: ✅ / ⚠️ / 🔴>]
Tier 2 (pre-offer):    <pct>%
Tier 3 (pre-sign):     <pct>%
Red flags: <list or "none">
Next action: <recommended_next_action>
```

Emit this as a Telegram message when status changes (new item received or issue found).
