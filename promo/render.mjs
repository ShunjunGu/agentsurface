/* Reproducible frame renderer for agentsurface-promo.html
 *
 * Usage:
 *   npm i playwright-core
 *   node render.mjs                # renders 30s * 60fps into ./frames
 *   node render.mjs --test         # renders 9 keyframes into ./test
 *
 * Env:
 *   CHROMIUM_PATH  optional explicit Chromium/Chrome executable
 *
 * Then encode:
 *   ffmpeg -framerate 60 -i frames/f_%05d.png -c:v libx264 -pix_fmt yuv420p \
 *          -crf 18 -preset slow -movflags +faststart agentsurface-promo.mp4
 */
import { chromium } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const HTML = path.join(HERE, 'agentsurface-promo.html');
const URL = pathToFileURL(HTML).href + '?render=1';
const mode = process.argv.includes('--test') ? 'test' : 'full';

const launchOpts = { headless: true, args: ['--force-color-profile=srgb', '--disable-lcd-text', '--hide-scrollbars'] };
if (process.env.CHROMIUM_PATH) launchOpts.executablePath = process.env.CHROMIUM_PATH;

const browser = await chromium.launch(launchOpts);
const page = await browser.newPage({ viewport: { width: 1920, height: 1080 }, deviceScaleFactor: 1 });

const errors = [];
page.on('console', (m) => { if (m.type() === 'error') errors.push('console: ' + m.text()); });
page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));

await page.goto(URL, { waitUntil: 'load' });
await page.waitForFunction('window.__promoReady === true', null, { timeout: 15000 });

const { duration, fps } = await page.evaluate(() => ({ duration: window.__promo.duration, fps: window.__promo.fps }));
console.log(`promo: ${duration}s @ ${fps}fps`);

async function shoot(t, file) {
  await page.evaluate((tt) => window.__promo.render(tt), t);
  await page.screenshot({ path: file, type: 'png' });
}

if (mode === 'test') {
  const dir = path.join(HERE, 'test');
  fs.mkdirSync(dir, { recursive: true });
  for (const t of [0.3, 4.3, 9.7, 12.6, 17.6, 22.4, 25.9, 29.0]) {
    const f = path.join(dir, 't_' + t.toFixed(1).replace('.', '_') + '.png');
    await shoot(t, f);
    console.log('shot', t, '->', f);
  }
} else {
  const dir = path.join(HERE, 'frames');
  fs.mkdirSync(dir, { recursive: true });
  const total = Math.round(duration * fps);
  const start = Date.now();
  for (let i = 0; i < total; i++) {
    await page.evaluate((tt) => window.__promo.render(tt), i / fps);
    await page.screenshot({ path: path.join(dir, 'f_' + String(i).padStart(5, '0') + '.png'), type: 'png' });
    if (i % 120 === 0) console.log(`frame ${i}/${total}  ${((Date.now() - start) / 1000).toFixed(1)}s`);
  }
  console.log('done:', total, 'frames in', ((Date.now() - start) / 1000).toFixed(1) + 's');
}

console.log(errors.length ? 'PAGE_ERRORS: ' + errors.join(' | ') : 'PAGE_ERRORS: none');
await browser.close();
