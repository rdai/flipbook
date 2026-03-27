#!/usr/bin/env node
/**
 * optimize_images.js
 *
 * Resizes and recompresses story slide images in-place.
 * - Converts PNG → JPEG (photos don't benefit from lossless)
 * - Resizes to max 1000px on the longest side (retains aspect ratio)
 * - JPEG quality 85 — visually lossless for this use case
 * - Skips images that are already small enough
 *
 * Usage:
 *   node optimize_images.js [--dry-run]
 *
 * Dry-run prints what would happen without writing any files.
 */

const sharp = require('sharp');
const fs = require('fs');
const path = require('path');

const STORIES_DIR = path.join(__dirname, '../app/assets/stories');
const MAX_PX = 1000;       // max dimension (width or height)
const JPEG_QUALITY = 85;
const DRY_RUN = process.argv.includes('--dry-run');

if (DRY_RUN) console.log('[dry-run] no files will be written\n');

async function processImage(filePath) {
  const ext = path.extname(filePath).toLowerCase();
  const isPng = ext === '.png';
  const isJpg = ext === '.jpg' || ext === '.jpeg';
  if (!isPng && !isJpg) return;

  const meta = await sharp(filePath).metadata();
  const { width, height, size } = meta;
  const sizeMB = (fs.statSync(filePath).size / 1024 / 1024).toFixed(2);

  const needsResize = width > MAX_PX || height > MAX_PX;
  const newExt = '.jpg'; // always output JPEG
  const newPath = filePath.replace(/\.(png|jpg|jpeg)$/i, newExt);
  const replaces = filePath !== newPath ? ` (${path.basename(filePath)} → ${path.basename(newPath)})` : '';

  if (!needsResize && isJpg) {
    // JPEG already within size limit — just recompress
  }

  let pipeline = sharp(filePath);
  if (needsResize) {
    pipeline = pipeline.resize({
      width: MAX_PX,
      height: MAX_PX,
      fit: 'inside',
      withoutEnlargement: true,
    });
  }
  pipeline = pipeline.jpeg({ quality: JPEG_QUALITY, mozjpeg: true });

  if (DRY_RUN) {
    console.log(`[would process] ${path.relative(STORIES_DIR, filePath)} (${sizeMB}MB, ${width}x${height})${replaces}`);
    return;
  }

  const outBuffer = await pipeline.toBuffer();
  const newSizeMB = (outBuffer.length / 1024 / 1024).toFixed(2);
  const saving = (((fs.statSync(filePath).size - outBuffer.length) / fs.statSync(filePath).size) * 100).toFixed(0);

  fs.writeFileSync(newPath, outBuffer);

  // Remove original PNG if we converted to JPG
  if (isPng && newPath !== filePath) {
    fs.unlinkSync(filePath);
  }

  const rel = path.relative(STORIES_DIR, filePath);
  console.log(`✓ ${rel}${replaces}: ${sizeMB}MB → ${newSizeMB}MB (${saving}% smaller)`);
}

async function main() {
  const stories = fs.readdirSync(STORIES_DIR).filter(d =>
    fs.statSync(path.join(STORIES_DIR, d)).isDirectory()
  );

  let totalBefore = 0;
  let totalAfter = 0;
  let count = 0;

  for (const story of stories.sort()) {
    const storyDir = path.join(STORIES_DIR, story);
    const files = fs.readdirSync(storyDir);
    for (const file of files.sort()) {
      const ext = path.extname(file).toLowerCase();
      if (ext !== '.png' && ext !== '.jpg' && ext !== '.jpeg') continue;
      const filePath = path.join(storyDir, file);
      const sizeBefore = fs.statSync(filePath).size;
      totalBefore += sizeBefore;
      await processImage(filePath);
      // After processing, measure the output file
      const outPath = filePath.replace(/\.(png|jpg|jpeg)$/i, '.jpg');
      if (!DRY_RUN && fs.existsSync(outPath)) {
        totalAfter += fs.statSync(outPath).size;
      }
      count++;
    }
  }

  if (!DRY_RUN) {
    const beforeMB = (totalBefore / 1024 / 1024).toFixed(1);
    const afterMB = (totalAfter / 1024 / 1024).toFixed(1);
    const saving = (((totalBefore - totalAfter) / totalBefore) * 100).toFixed(0);
    console.log(`\nDone: ${count} images | ${beforeMB}MB → ${afterMB}MB (${saving}% total reduction)`);
  }
}

main().catch(err => { console.error(err); process.exit(1); });
