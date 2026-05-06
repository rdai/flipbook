#!/usr/bin/env node
/**
 * Batch reverse-geocoding script for flipbook_events.
 *
 * Finds rows that have lat/lon but are missing city AND region,
 * reverse-geocodes them via Nominatim, and patches the records.
 *
 * Usage:
 *   SUPABASE_URL=https://xxx.supabase.co \
 *   SUPABASE_SERVICE_KEY=your_service_role_key \
 *   node reverse_geocode.js
 *
 * Cron (every 6 hours):
 *   0 0,6,12,18 * * * cd /path/to/flipbook/scripts && \
 *     SUPABASE_URL=... SUPABASE_SERVICE_KEY=... node reverse_geocode.js >> geocode.log 2>&1
 */

const SUPABASE_URL = process.env.SUPABASE_URL;
const SUPABASE_SERVICE_KEY = process.env.SUPABASE_SERVICE_KEY;
const TABLE = 'flipbook_events';
const BATCH_SIZE = 50;
const RATE_LIMIT_MS = 1100; // Nominatim: max 1 req/sec
const ZOOM_LEVELS = [10, 8, 5];

if (!SUPABASE_URL || !SUPABASE_SERVICE_KEY) {
  console.error('Error: SUPABASE_URL and SUPABASE_SERVICE_KEY must be set.');
  process.exit(1);
}

const headers = {
  apikey: SUPABASE_SERVICE_KEY,
  Authorization: `Bearer ${SUPABASE_SERVICE_KEY}`,
  'Content-Type': 'application/json',
  Prefer: 'return=minimal',
};

async function fetchUngeocoded() {
  const url =
    `${SUPABASE_URL}/rest/v1/${TABLE}` +
    `?select=id,latitude,longitude` +
    `&latitude=not.is.null` +
    `&longitude=not.is.null` +
    `&city=is.null` +
    `&region=is.null` +
    `&limit=${BATCH_SIZE}`;

  const res = await fetch(url, { headers: { ...headers, Prefer: 'return=representation' } });
  if (!res.ok) throw new Error(`Fetch failed: ${res.status} ${await res.text()}`);
  return res.json();
}

async function reverseGeocode(lat, lon) {
  for (const zoom of ZOOM_LEVELS) {
    try {
      const url =
        `https://nominatim.openstreetmap.org/reverse` +
        `?format=json&lat=${lat}&lon=${lon}&zoom=${zoom}&addressdetails=1&accept-language=en`;
      const res = await fetch(url, {
        headers: {
          'User-Agent': 'flipbook-geocoder/1.0 (story.surehope.net)',
          'Accept-Language': 'en',
        },
      });
      if (!res.ok) continue;
      const data = await res.json();
      const addr = data.address || {};
      const city =
        addr.city || addr.town || addr.village || addr.county || '';
      if (city || zoom === ZOOM_LEVELS[ZOOM_LEVELS.length - 1]) {
        return {
          city: city || null,
          region: addr.state || addr.region || null,
          country: addr.country || null,
          country_code: addr.country_code
            ? addr.country_code.toUpperCase()
            : null,
          timezone: null, // Nominatim doesn't return timezone; use ipapi for that
        };
      }
    } catch (_) {}
  }
  return null;
}

async function patchRecord(id, fields) {
  const url = `${SUPABASE_URL}/rest/v1/${TABLE}?id=eq.${id}`;
  const res = await fetch(url, {
    method: 'PATCH',
    headers,
    body: JSON.stringify(fields),
  });
  if (!res.ok) {
    console.warn(`  PATCH failed for id=${id}: ${res.status}`);
  }
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

async function main() {
  console.log(`[${new Date().toISOString()}] Starting batch geocoding...`);
  const rows = await fetchUngeocoded();
  console.log(`  Found ${rows.length} ungeocoded rows.`);

  if (rows.length === 0) {
    console.log('  Nothing to do.');
    return;
  }

  let success = 0;
  let failed = 0;

  for (const row of rows) {
    const { id, latitude, longitude } = row;
    process.stdout.write(`  id=${id} (${latitude}, ${longitude}) → `);

    const geo = await reverseGeocode(latitude, longitude);
    if (geo) {
      await patchRecord(id, geo);
      console.log(`${geo.city || '?'}, ${geo.country_code || '?'}`);
      success++;
    } else {
      // Mark as un-geocodable so it isn't retried
      await patchRecord(id, { city: 'Unknown Location', region: '' });
      console.log('Unknown Location');
      failed++;
    }

    await sleep(RATE_LIMIT_MS);
  }

  console.log(
    `[${new Date().toISOString()}] Done. success=${success} failed=${failed}`
  );
}

main().catch((err) => {
  console.error('Fatal error:', err);
  process.exit(1);
});
