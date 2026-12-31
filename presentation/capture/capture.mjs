// Photographs the capture build with Playwright. Used by capture.sh:
//   node capture.mjs <address of the build> <folder for the PNGs> [names, comma separated]
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');

const [address, folder, only] = process.argv.slice(2);
const tab = { timeline: [126, 790], analytics: [265, 790], library: [336, 790] };
const phone = { width: 390, height: 844 };

// `at`: minutes after midnight. `act`: places to click and { type }, one after the other.
const shots = [
  { name: 'day-0506', at: 306 },
  { name: 'day-0920', at: 560 },
  { name: 'day-1210', at: 730, act: [[195, 775], [195, 424], { type: 'gym tomorrow 6pm for 1h' }] },
  { name: 'day-1610', at: 970, act: [tab.timeline] },
  { name: 'day-1930', at: 1170, query: '&notes=1', act: [tab.library, [312, 91], [100, 260]] },
  { name: 'day-2215', at: 1335, act: [tab.analytics, [88, 97]] },
  { name: 'day-0130', at: 1530 },
  { name: 'timeline-week', at: 970, act: [tab.timeline, [135, 506]] },
  { name: 'timeline-year', at: 970, act: [tab.timeline, [291, 506]] },
  { name: 'today-en', at: 970 },
  { name: 'today-ar', at: 970, lang: 'ar' },
  { name: 'today-laptop', at: 970, size: { width: 1280, height: 800 } },
].filter(({ name }) => !only || only.split(',').includes(name));

const browser = await chromium.launch();

async function take({ name, at, lang = 'en', query = '', size = phone, act = [] }) {
  const context = await browser.newContext({
    viewport: size, deviceScaleFactor: 2, timezoneId: 'Europe/Berlin', locale: 'en-US',
  });
  const page = await context.newPage();
  page.on('pageerror', (error) => console.error(name, error.message));
  await page.goto(`${address}/?at=${at}&lang=${lang}${query}`);
  await page.waitForSelector('flutter-view, flt-glass-pane', { state: 'attached' });
  // Drawn by the processor, the first pictures and every change of screen take a while.
  await page.waitForTimeout(9000);
  for (const step of act) {
    if (step.type) await page.keyboard.type(step.type, { delay: 40 });
    else await page.mouse.click(...step);
    await page.waitForTimeout(3000);
  }
  await page.screenshot({ path: `${folder}/${name}.png` });
  await context.close();
}

// Few at a time: more of them starve each other and miss their clicks.
const queue = [...shots];
await Promise.all([0, 1, 2].map(async () => {
  while (queue.length) await take(queue.shift());
}));
await browser.close();
