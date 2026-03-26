-- Flipbook analytics events table
-- Run this in the Supabase SQL editor for your project.

CREATE TABLE IF NOT EXISTS flipbook_events (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  device_id       text        NOT NULL,
  event_type      text        NOT NULL,  -- app_opened, story_opened, story_completed, audio_played, story_shared, language_changed
  story_id        text,
  slide_index     int,
  lang            text,
  extra           jsonb,
  created_at      timestamptz NOT NULL DEFAULT now(),

  -- Geo columns
  latitude        double precision,
  longitude       double precision,
  accuracy_meters double precision,
  location_source text,                 -- 'gps' or 'ip'
  country         text,
  country_code    text,                 -- ISO 3166-1 alpha-2 e.g. 'US'
  region          text,
  city            text,
  timezone        text
);

-- Index for common query patterns
CREATE INDEX IF NOT EXISTS idx_flipbook_events_event_type  ON flipbook_events (event_type);
CREATE INDEX IF NOT EXISTS idx_flipbook_events_story_id    ON flipbook_events (story_id);
CREATE INDEX IF NOT EXISTS idx_flipbook_events_created_at  ON flipbook_events (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_flipbook_events_device_id   ON flipbook_events (device_id);
CREATE INDEX IF NOT EXISTS idx_flipbook_events_country     ON flipbook_events (country_code);

-- RLS: allow the anon key to insert (the Flutter app uses the anon key)
ALTER TABLE flipbook_events ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow anon insert"
  ON flipbook_events FOR INSERT
  TO anon
  WITH CHECK (true);

-- The batch geocoding script uses the service_role key, which bypasses RLS.
-- No extra policy needed for that.
