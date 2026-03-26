-- ============================================================
-- Flipbook Analytics — Metabase Report Queries
-- Table: flipbook_events
-- ============================================================


-- ------------------------------------------------------------
-- 1. DAILY ACTIVE USERS (last 30 days)
--    Unique devices that opened the app each day.
-- ------------------------------------------------------------
SELECT
  DATE(created_at) AS day,
  COUNT(DISTINCT device_id) AS active_users
FROM flipbook_events
WHERE event_type = 'app_opened'
  AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY day
ORDER BY day;


-- ------------------------------------------------------------
-- 2. TOTAL UNIQUE USERS (all time + last 7 / 30 days)
-- ------------------------------------------------------------
SELECT
  COUNT(DISTINCT device_id)                                             AS total_all_time,
  COUNT(DISTINCT CASE WHEN created_at >= NOW() - INTERVAL '7 days'
                      THEN device_id END)                               AS last_7_days,
  COUNT(DISTINCT CASE WHEN created_at >= NOW() - INTERVAL '30 days'
                      THEN device_id END)                               AS last_30_days
FROM flipbook_events
WHERE event_type = 'app_opened';


-- ------------------------------------------------------------
-- 3. STORY POPULARITY
--    Most opened stories with open → completion funnel.
-- ------------------------------------------------------------
SELECT
  story_id,
  COUNT(*)                                                              AS opens,
  COUNT(DISTINCT device_id)                                            AS unique_openers,
  SUM(CASE WHEN event_type = 'story_completed' THEN 1 ELSE 0 END)      AS completions,
  ROUND(
    100.0 * SUM(CASE WHEN event_type = 'story_completed' THEN 1 ELSE 0 END)
          / NULLIF(COUNT(*), 0), 1
  )                                                                     AS completion_pct
FROM flipbook_events
WHERE event_type IN ('story_opened', 'story_completed')
  AND story_id IS NOT NULL
GROUP BY story_id
ORDER BY opens DESC;


-- ------------------------------------------------------------
-- 4. STORY COMPLETION RATE OVER TIME (weekly)
-- ------------------------------------------------------------
SELECT
  DATE_TRUNC('week', created_at)                                        AS week,
  story_id,
  SUM(CASE WHEN event_type = 'story_opened'    THEN 1 ELSE 0 END)       AS opens,
  SUM(CASE WHEN event_type = 'story_completed' THEN 1 ELSE 0 END)       AS completions,
  ROUND(
    100.0 * SUM(CASE WHEN event_type = 'story_completed' THEN 1 ELSE 0 END)
          / NULLIF(SUM(CASE WHEN event_type = 'story_opened' THEN 1 ELSE 0 END), 0), 1
  )                                                                     AS completion_pct
FROM flipbook_events
WHERE event_type IN ('story_opened', 'story_completed')
GROUP BY week, story_id
ORDER BY week DESC, opens DESC;


-- ------------------------------------------------------------
-- 5. AUDIO ENGAGEMENT PER STORY
--    How often audio is played, and which slides get listened to most.
-- ------------------------------------------------------------
SELECT
  story_id,
  slide_index,
  COUNT(*)                       AS play_count,
  COUNT(DISTINCT device_id)      AS unique_listeners
FROM flipbook_events
WHERE event_type = 'audio_played'
  AND story_id IS NOT NULL
GROUP BY story_id, slide_index
ORDER BY story_id, slide_index;


-- ------------------------------------------------------------
-- 6. AUDIO ENGAGEMENT SUMMARY PER STORY
-- ------------------------------------------------------------
SELECT
  story_id,
  COUNT(*)                       AS total_plays,
  COUNT(DISTINCT device_id)      AS unique_listeners,
  COUNT(DISTINCT slide_index)    AS slides_with_plays
FROM flipbook_events
WHERE event_type = 'audio_played'
GROUP BY story_id
ORDER BY total_plays DESC;


-- ------------------------------------------------------------
-- 7. LANGUAGE DISTRIBUTION
--    Which language are users reading in?
-- ------------------------------------------------------------
SELECT
  lang,
  COUNT(DISTINCT device_id)  AS unique_users,
  COUNT(*)                   AS total_events
FROM flipbook_events
WHERE lang IS NOT NULL
GROUP BY lang
ORDER BY unique_users DESC;


-- ------------------------------------------------------------
-- 8. STORY OPENS BY LANGUAGE
-- ------------------------------------------------------------
SELECT
  story_id,
  lang,
  COUNT(*)                   AS opens,
  COUNT(DISTINCT device_id)  AS unique_openers
FROM flipbook_events
WHERE event_type = 'story_opened'
  AND story_id IS NOT NULL
GROUP BY story_id, lang
ORDER BY story_id, opens DESC;


-- ------------------------------------------------------------
-- 9. GEOGRAPHIC DISTRIBUTION — BY COUNTRY
-- ------------------------------------------------------------
SELECT
  COALESCE(country, 'Unknown')       AS country,
  COALESCE(country_code, '??')       AS country_code,
  COUNT(DISTINCT device_id)          AS unique_users,
  COUNT(*)                           AS total_events
FROM flipbook_events
WHERE event_type = 'app_opened'
GROUP BY country, country_code
ORDER BY unique_users DESC;


-- ------------------------------------------------------------
-- 10. GEOGRAPHIC DISTRIBUTION — TOP CITIES
-- ------------------------------------------------------------
SELECT
  COALESCE(country_code, '??')  AS country_code,
  COALESCE(city, 'Unknown')     AS city,
  COUNT(DISTINCT device_id)     AS unique_users
FROM flipbook_events
WHERE event_type = 'app_opened'
  AND city IS NOT NULL
  AND city != ''
GROUP BY country_code, city
ORDER BY unique_users DESC
LIMIT 50;


-- ------------------------------------------------------------
-- 11. LOCATION SOURCE BREAKDOWN (GPS vs IP)
-- ------------------------------------------------------------
SELECT
  location_source,
  COUNT(DISTINCT device_id)  AS unique_users,
  ROUND(100.0 * COUNT(DISTINCT device_id)
      / NULLIF(SUM(COUNT(DISTINCT device_id)) OVER (), 0), 1) AS pct
FROM flipbook_events
WHERE location_source IS NOT NULL
GROUP BY location_source;


-- ------------------------------------------------------------
-- 12. SHARES — MOST SHARED STORIES
-- ------------------------------------------------------------
SELECT
  story_id,
  COUNT(*)                   AS share_count,
  COUNT(DISTINCT device_id)  AS unique_sharers
FROM flipbook_events
WHERE event_type = 'story_shared'
  AND story_id IS NOT NULL
GROUP BY story_id
ORDER BY share_count DESC;


-- ------------------------------------------------------------
-- 13. DEEP LINK vs HOME OPENS
-- ------------------------------------------------------------
SELECT
  extra->>'source'           AS open_source,
  COUNT(*)                   AS opens,
  COUNT(DISTINCT device_id)  AS unique_users
FROM flipbook_events
WHERE event_type = 'story_opened'
  AND extra IS NOT NULL
GROUP BY open_source
ORDER BY opens DESC;


-- ------------------------------------------------------------
-- 14. USER JOURNEY — events per session (by device, by day)
--    Useful for seeing how deeply users engage per visit.
-- ------------------------------------------------------------
SELECT
  device_id,
  DATE(created_at)          AS day,
  COUNT(*)                  AS events,
  COUNT(DISTINCT story_id)  AS stories_touched,
  STRING_AGG(DISTINCT event_type, ', ' ORDER BY event_type) AS event_types
FROM flipbook_events
GROUP BY device_id, day
ORDER BY day DESC, events DESC
LIMIT 200;


-- ------------------------------------------------------------
-- 15. RETENTION — NEW vs RETURNING users (by week)
--    First-seen week vs activity week.
-- ------------------------------------------------------------
WITH first_seen AS (
  SELECT device_id, DATE_TRUNC('week', MIN(created_at)) AS first_week
  FROM flipbook_events
  GROUP BY device_id
),
weekly_activity AS (
  SELECT DISTINCT device_id, DATE_TRUNC('week', created_at) AS activity_week
  FROM flipbook_events
)
SELECT
  wa.activity_week,
  COUNT(DISTINCT CASE WHEN wa.activity_week = fs.first_week THEN wa.device_id END) AS new_users,
  COUNT(DISTINCT CASE WHEN wa.activity_week > fs.first_week  THEN wa.device_id END) AS returning_users
FROM weekly_activity wa
JOIN first_seen fs USING (device_id)
GROUP BY wa.activity_week
ORDER BY wa.activity_week;
