// Draws frames with Playwright: node render.mjs <address> <folder> <fps> <part> <parts>
// REEL_LANG=en for the English one; or stills: node render.mjs <address> <folder> at 1.2,3.4
import { createRequire } from 'node:module';
import { writeFileSync } from 'node:fs';
const { chromium } = createRequire(import.meta.url)('playwright');

const [address, folder, fps, first, parts] = process.argv.slice(2);
const browser = await chromium.launch();
const page = await browser.newPage();
page.on('pageerror', (error) => { console.error(error.stack); process.exitCode = 1; });
await page.goto(`${address}/reel/index.html?still&lang=${process.env.REEL_LANG ?? 'ar'}`);
await page.waitForFunction('globalThis.reel');
const length = await page.evaluate('reel.LENGTH');
const save = async (t, name) => {
  const data = await page.evaluate((time) => reel.shoot(time), t);
  writeFileSync(`${folder}/${name}.jpg`, Buffer.from(data.slice(23), 'base64'));
};
if (fps === 'at') {
  for (const t of first.split(',')) await save(Number(t), `at-${t.padStart(5, '0')}`);
} else {
  const count = Math.round(length * fps), size = Math.ceil(count / parts);
  for (let i = first * size; i < Math.min(count, (Number(first) + 1) * size); i++) await save(i / fps, String(i).padStart(5, '0'));
}
await browser.close();
