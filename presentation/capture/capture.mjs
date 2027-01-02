// Photographs the capture build with Playwright. Used by capture.sh:
//   node capture.mjs <address of the build> <folder for the PNGs> [names, comma separated]
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');

const [address, folder, only] = process.argv.slice(2);
const tab = { timeline: [126, 790], analytics: [265, 790], library: [336, 790] };
const phone = { width: 390, height: 844 };

// `at`: minutes after midnight. `act`: places to click, { wheel } and { type }, one after the other.
const shots = [
  { name: 'day-0506', at: 306 },
  { name: 'day-0920', at: 560 },
  { name: 'day-1210', at: 730, act: [[195, 775], [195, 424], { type: 'gym tomorrow 6pm for 1h' }] },
  { name: 'day-1610', at: 970, act: [tab.timeline] },
  { name: 'day-1930', at: 1170, query: '&notes=1', act: [tab.library, [312, 91], [100, 260]] },
  { name: 'day-2215', at: 1335, act: [tab.analytics, [88, 97]] },
  { name: 'day-0130', at: 1530 },
  { name: 'tasks', at: 970, query: '&tasks=1', act: [tab.library, [195, 91]] },
  { name: 'appointment', at: 970, act: [{ wheel: 2000 }, [150, 545]] },
  { name: 'tracker', at: 970, act: [tab.library, [150, 260]] },
  { name: 'records', at: 970, query: '&screen=records' },
  { name: 'relations', at: 970, query: '&screen=relations' },
  { name: 'review', at: 970, query: '&screen=review' },
  { name: 'today-en', at: 970 },
  { name: 'today-ar', at: 970, lang: 'ar' },
];

// The same pictures of the Arabic app, named with -ar, for the Arabic presentation.
const arabic = shots.filter(({ name }) => !name.startsWith('today-')).map((shot) => ({
  ...shot, name: `${shot.name}-ar`, lang: 'ar',
  act: shot.act?.map((step) => (step.type ? { type: 'مراجعة فيزياء بكرا 5 المسا' } : step)),
}));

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
    else if (step.wheel) {
      await page.mouse.move(195, 500);
      await page.mouse.wheel(0, step.wheel);
    } else await page.mouse.click(...step);
    await page.waitForTimeout(3000);
  }
  await page.screenshot({ path: `${folder}/${name}.png` });
  await context.close();
}

// Few at a time: more of them starve each other and miss their clicks.
const queue = [...shots, ...arabic].filter(({ name }) => !only || only.split(',').includes(name));
await Promise.all([0, 1, 2].map(async () => {
  while (queue.length) await take(queue.shift());
}));
await browser.close();
