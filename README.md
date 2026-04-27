# Genova Property Search — OpenClaw Workspace

An OpenClaw workspace that monitors Italian real-estate portals, normalises and
scores listings, tracks per-property due diligence, and delivers daily + weekly
Telegram digests for a residential property search in Genova, Italy.

## Quick start
1. Read `docs/SETUP.md` and complete all 8 setup steps.
2. Run a manual scout: ask the agent *"Run genova-market-scout now"*.
3. Enable cron after validating extraction quality.

## Workspace files
| File | Purpose |
|---|---|
| `AGENTS.md` | Agent mission, daily rhythm, output channels |
| `USER.md` | Buyer profile, search criteria, budget |
| `SOUL.md` | Agent character and output style |
| `MEMORY.md` | Persistent records: shortlist, benchmarks, brokers, doc requests |
| `TOOLS.md` | Notes on browser, exec, message tool usage |

## Skills
| Skill | Trigger |
|---|---|
| `genova-market-scout` | Daily cron 07:30 + 19:00 CEST |
| `listing-normalizer-it` | On-demand when promoting a listing to shortlist |
| `broker-outreach-it` | On-demand when contacting broker or seller |
| `italy-due-diligence` | On-demand + after each document received |
| `weekly-shortlist-review` | Sunday cron 09:00 CEST |

## Data files (auto-created)
| File | Contents |
|---|---|
| `data/listings.json` | Canonical listing database |
| `data/shortlist.md` | Ranked shortlist with DD status |
| `data/dd_<id>.json` | Per-property due-diligence checklist |
| `outreach/<id>_<broker>.md` | Broker correspondence log |
| `logs/scout_*.log` | Scout run logs |

## Key portals monitored
- https://www.idealista.it/vendita-case/genova-genova/
- https://www.immobiliare.it/vendita-case/genova/
- https://www.casa.it/vendita/residenziale/genova/

## Legal reference
- Visure catastali: https://wwwt.agenziaentrate.gov.it
- Notai di Genova: https://www.notariato.it/it/trova-notaio
