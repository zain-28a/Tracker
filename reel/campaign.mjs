// The launch: node campaign.mjs <address> <folder> pictures            every picture as PNG
//             node campaign.mjs <address> <folder> say|slips|day <part> <parts>   a film's frames
//             node campaign.mjs <address> <folder> say|slips|day at 1.2,3.4       stills of it
// REEL_LANG=en for English.
import { createRequire } from 'node:module';
import { writeFileSync } from 'node:fs';
const { chromium } = createRequire(import.meta.url)('playwright');

const [address, folder, what, part, parts] = process.argv.slice(2);
const browser = await chromium.launch();
const page = await browser.newPage();
page.on('pageerror', (error) => { console.error(error.stack); process.exitCode = 1; });
await page.goto(`${address}/reel/campaign.html?lang=${process.env.REEL_LANG ?? 'ar'}`);
await page.waitForFunction('globalThis.reel');
const save = (file, data) => writeFileSync(`${folder}/${file}`, Buffer.from(data.split(',')[1], 'base64'));
if (what === 'pictures') {
  for (const name of await page.evaluate('reel.names')) save(`${name}.png`, await page.evaluate((n) => reel.picture(n), name));
} else {
  const shoot = (t) => page.evaluate(([film, time]) => reel.shoot(film, time), [what, t]);
  if (part === 'at') for (const t of parts.split(',')) save(`${what}-${t.padStart(5, '0')}.jpg`, await shoot(Number(t)));
  else {
    const count = Math.round(60 * await page.evaluate((film) => reel.lengthOf(film), what)), size = Math.ceil(count / parts);
    for (let i = part * size; i < Math.min(count, (Number(part) + 1) * size); i++) save(`${String(i).padStart(5, '0')}.jpg`, await shoot(i / 60));
  }
}
await browser.close();
