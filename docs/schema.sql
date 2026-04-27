-- Optional SQLite schema for larger listing inventories
-- Run: sqlite3 data/listings.db < docs/schema.sql

CREATE TABLE IF NOT EXISTS listings (
  id TEXT PRIMARY KEY,
  portal TEXT NOT NULL,
  url TEXT,
  first_seen DATE,
  last_seen DATE,
  status TEXT DEFAULT 'active',
  asking_price_eur INTEGER,
  sqm INTEGER,
  price_per_sqm REAL,
  neighbourhood TEXT,
  address_hint TEXT,
  floor TEXT,
  total_floors INTEGER,
  has_elevator INTEGER,   -- 0/1/NULL
  has_terrace INTEGER,
  has_balcony INTEGER,
  has_garden INTEGER,
  has_parking INTEGER,
  sea_view INTEGER,
  bedrooms INTEGER,
  bathrooms INTEGER,
  condition TEXT,
  energy_class TEXT,
  condo_fee_monthly_eur INTEGER,
  seller_type TEXT,
  agency_name TEXT,
  raw_title TEXT,
  raw_description_snippet TEXT,
  scout_score REAL,
  acquisition_cost_estimate INTEGER,
  risk_flags TEXT,        -- JSON array stored as text
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS price_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  listing_id TEXT REFERENCES listings(id),
  recorded_date DATE,
  price_eur INTEGER
);

CREATE TABLE IF NOT EXISTS dd_checklists (
  listing_id TEXT PRIMARY KEY REFERENCES listings(id),
  tier1_pct INTEGER DEFAULT 0,
  tier2_pct INTEGER DEFAULT 0,
  tier3_pct INTEGER DEFAULT 0,
  overall_pct INTEGER DEFAULT 0,
  items_json TEXT,        -- full checklist JSON
  red_flags TEXT,         -- JSON array
  last_updated DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_listings_score ON listings(scout_score DESC);
CREATE INDEX IF NOT EXISTS idx_listings_status ON listings(status);
CREATE INDEX IF NOT EXISTS idx_listings_neighbourhood ON listings(neighbourhood);
