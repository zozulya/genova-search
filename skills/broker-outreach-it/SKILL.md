---
name: broker-outreach-it
description: >
  Draft and log broker or private-seller outreach messages in Italian for a
  specific Genova property listing. Use this skill when the user wants to contact
  a broker or seller, request documents, ask due-diligence questions, schedule a
  visit, or follow up on a previous message. Always writes the draft to the
  outreach log file and asks for user approval before any message is sent.
permissions:
  - read
  - write
  - exec
---

# Broker Outreach — Italy

## Purpose
Ensure that every broker or seller contact is purposeful, covers the same core
questions, and is logged so follow-ups and document-request timers can be tracked.

---

## Before drafting

1. Read the listing record from `data/listings.json` for the requested property ID.
2. Read any existing outreach thread at `outreach/<property_id>_<broker_slug>.md`.
3. Identify what has already been asked and what is still missing.
4. Determine the outreach type (see below) and draft accordingly.

---

## Outreach types

### Type A — First contact (cold inquiry)

Subject / opening: express genuine interest, mention you are a Swiss-based buyer
looking for a primary or secondary residence in Genova, and that you are serious
and can move quickly once documents are in order.

**Always include these questions in the first message:**

```
1. Conferma della superficie netta (mq catastali e calpestabili)
2. Piano e numero totale di piani dell'edificio
3. Presenza di ascensore
4. Spese condominiali mensili attuali e cosa includono
5. Stato occupazione: libero subito o con inquilino? (se locato: contratto e scadenza)
6. Classe energetica (APE disponibile?)
7. Eventuali lavori straordinari deliberati o previsti dal condominio
8. Disponibilità della planimetria catastale
9. Possibilità di visita (date proposte)
```

### Type B — Document request (for shortlisted property)

Request the following document set:

```
Documenti richiesti:
- Visura catastale aggiornata (intestazione e dati oggetto)
- Planimetria catastale (e confronto con stato attuale)
- APE (Attestato di Prestazione Energetica) in corso di validità
- Atto di provenienza (rogito o donazione) — copia semplice
- Visura ipotecaria (per verifica assenza di ipoteche o pignoramenti)
- Verbali delle ultime 3 assemblee condominiali
- Estratto conto spese condominiali (12 mesi) e conferma assenza morosità
- Eventuale concessione/permesso edilizio (se ristrutturato)
- Certificato di agibilità/abitabilità
```

### Type C — Visit request

Keep short. Propose two or three specific date/time options.
Mention you are traveling from Switzerland so confirmed appointments are important.

### Type D — Follow-up (no response after 3 days)

One short follow-up only. If still no response after a further 3 days,
set broker responsiveness = "slow/none" in MEMORY.md and note it.

### Type E — Negotiation opener

Use only after visit and after risk_flags have been reviewed.
Reference specific documented issues (condition, days on market, price history)
as factual negotiation context, not as pressure tactics.

---

## Draft language rules

- Write in formal Italian (Lei form).
- Keep messages to ≤ 250 words for first contact; ≤ 120 words for follow-ups.
- Do not mention budget ceiling explicitly in broker messages.
- Do not translate to English in the sent message; include an English summary
  in the outreach log for the user's reference.

---

## Outreach log format

Append each draft (and later the sent/approved version) to
`outreach/<property_id>_<broker_slug>.md`:

```markdown
---
date: <YYYY-MM-DD>
type: <A|B|C|D|E>
status: draft | approved | sent
channel: email | WhatsApp | portal_message
to: <broker_name or "private seller">
---

**IT (to send):**
<Italian text>

**EN (summary for user):**
<English summary>

**Follow-up due**: <date if applicable>
**Documents requested**: <list if type B>
```

---

## After drafting

Present the Italian draft and English summary to the user.
Do NOT send or write "sent" status until the user explicitly approves.
Once approved, update the log status to `approved`, and to `sent` after delivery.

---

## Document tracking

After a Type B outreach, immediately add entries to MEMORY.md
"Document requests pending" section for each document requested,
with `received: no` and `due_date = today + 3 days`.

Run `italy-due-diligence` to update the property's checklist completion percentage.
