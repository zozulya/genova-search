# Tool notes for this workspace

## browser
Use the OpenClaw-managed browser (not raw web_search) for all portal scraping —
Idealista, Immobiliare.it, and Casa.it all require JavaScript rendering.
Always use a named browser profile for portal sessions so cookies/filters persist:
  browser open --profile genova-portals <url>

## exec
Shell is zsh on macOS gateway. SQLite3 is available for the listing database.
Use `exec` for JSON manipulation with `jq`, DB queries, and cron management.
Sandbox is OFF — use host=gateway only; never exec destructive commands without user confirmation.

## message (Telegram)
Channel alias: telegram (configured). Use for:
- Daily digest (concise, max 10 lines)
- High-priority alert (new strong candidate, price drop > 7 %, shortlist status change)
- Weekly review summary

## read / write / edit
All data files live under genova-search/data/.
Listings canonical store: data/listings.json
Shortlist document: data/shortlist.md
Broker outreach threads: outreach/<property_id>_<broker>.md
