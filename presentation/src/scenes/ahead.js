// The project on its own line. Behind now: the versions, solid and bright. Ahead: what the
// documents consider, open rings on a thread that gets thinner the less is decided.
// Sources: git log, pubspec.yaml, docs/decisions.md, docs/security.md.

import { tr } from '../core/lang.js';
import { arrowSteps, draggable } from '../core/parts.js';
import { COLORS, label, ring } from '../core/draw.js';
import { clamp, lerp, smooth } from '../core/motion.js';

const MARKS = [
  { name: tr('28 December', '28 كانون الأول'), words: tr('First decisions', 'أول القرارات'), status: tr('28 December 2026.', '28 كانون الأول 2026.'), text: tr('The first decisions are written down. One of them: no code before the product is agreed.', 'كُتبت أول القرارات. ومنها: لا كود قبل الاتفاق على المنتج.') },
  { name: '1.1.0', words: tr('Timeline', 'الخط الزمني'), status: tr('29 December 2026.', '29 كانون الأول 2026.'), text: tr('By now it has the branching timeline, tasks, notes, and timers that run side by side.', 'صار فيه الخط الزمني المتفرّع، والمهام، والملاحظات، ومؤقّتات تعمل معًا.') },
  { name: '1.2.0', words: tr('Written reports', 'التقارير المكتوبة'), status: tr('29 December 2026.', '29 كانون الأول 2026.'), text: tr('Reports and a weekly review in words. Notes take ink and pictures, and can be saved as PDF.', 'تقارير ومراجعة أسبوعية بالكلمات. والملاحظات تقبل القلم والصور، وتُحفظ PDF.') },
  { name: '1.3.0', words: tr('Accounts and sync', 'الحسابات والمزامنة'), status: tr('30 December 2026.', '30 كانون الأول 2026.'), text: tr('An account, if you want one, syncs your devices. Sleep and heart rate come in from the watch.', 'حساب لمن يريد، يزامن أجهزتك. ويصل النوم ونبض القلب من الساعة.') },
  { name: '1.4.0', words: tr('Screen time', 'وقت الشاشة'), status: tr('30 December 2026.', '30 كانون الأول 2026.'), text: tr('Screen time on Android, with a daily limit that counts in your day.', 'وقت الشاشة على أندرويد، بحد يومي يُحتسب في يومك.') },
  { name: '1.4.2', words: tr('Steadier timeline', 'خط زمني أثبت'), status: tr('Now, version 1.4.2.', 'الآن، النسخة 1.4.2.'), text: tr('Lines and names on the timeline hold still, and every branch has a real start.', 'خطوط وأسماء الخط الزمني ثابتة، ولكل فرع بداية حقيقية.') },
  { name: tr('Laptop version', 'نسخة اللابتوب'), status: tr('Decided. Not released.', 'مقرّرة. لم تُطلق.'), text: tr('The same app in a browser, from the same code.', 'التطبيق نفسه في المتصفح، من الكود نفسه.') },
  { name: tr('App lock', 'قفل التطبيق'), status: tr('Considered. Not built.', 'قيد التفكير. لم تُبنَ.'), text: tr('A fingerprint or the screen lock before the app opens.', 'بصمة أو قفل الشاشة قبل فتح التطبيق.') },
  { name: tr('Full encryption', 'تشفير كامل'), status: tr('Considered. Not built.', 'قيد التفكير. لم تُبنَ.'), text: tr('End to end, as an option: nobody but you could read the copy in the cloud.', 'من طرف إلى طرف، كخيار: لا يقرأ النسخة السحابية أحد سواك.') },
  { name: tr('Weights', 'الأوزان'), status: tr('Considered. Not built.', 'قيد التفكير. لم تُبنَ.'), text: tr('You say how much each tracker counts. Today they all count the same.', 'أنت تحدد وزن كل متتبّع. واليوم كلها متساوية.') },
  { name: tr('AI reports', 'تقارير ذكية'), status: tr('Considered. Not built.', 'قيد التفكير. لم تُبنَ.'), text: tr('A language model could write the reports. Today, rules on your device do.', 'قد يكتب نموذج لغوي التقارير. واليوم تكتبها قواعد على جهازك.') },
];
const NOW = 5, LAST = MARKS.length - 1;

const UP = -1, DOWN = 1;
/** Ways to place the labels, from the fullest to the one that fits everywhere. */
const PLANS = [
  { shown: () => true, side: (i) => (i % 2 ? DOWN : UP) },
  { shown: (i) => i <= NOW, side: (i) => (i > NOW || i % 2 ? DOWN : UP) },
  { shown: (i) => i === NOW, side: (i) => (i === NOW ? UP : DOWN) },
];

let place; // what `resize` works out
let started; // the opening walk along the line has begun

const probe = (ctx) => ctx.spring('probe', 0);

/** Between two marks the pointer runs evenly: 2.5 is half way from mark 2 to 3. */
function xOf(value) {
  const i = clamp(Math.floor(value), 0, LAST - 1);
  return lerp(place.x[i], place.x[i + 1], value - i);
}
function valueAt(x) {
  let i = 0;
  while (i < LAST - 1 && x > place.x[i + 1]) i++;
  return i + clamp((x - place.x[i]) / (place.x[i + 1] - place.x[i]));
}

function layOut({ view, canvas, $ }) {
  const { w, h, side, mobile, short } = view;
  const u = Math.min(w / 100, h * 0.017);
  const size = clamp(u * 1.6, 16, 34), small = clamp(u * 1.15, 14, 23), grow = short ? 1.2 : 1.3;
  // What is only considered speaks more quietly.
  const sizes = MARKS.map((_, i) => (i > NOW ? Math.max(15, size * 0.8) : size));
  const inset = mobile ? 14 : clamp(w * 0.03, 24, 60);
  const start = side + inset, end = w - side - inset, now = w * (mobile ? 0.5 : 0.58);
  const x = MARKS.map((_, i) => (i <= NOW ? lerp(start, now, i / NOW) : lerp(now, end, (i - NOW) / (LAST - NOW))));

  const g = canvas.getContext('2d');
  const measure = (text, px, weight) => {
    g.font = `${weight} ${px}px Figtree, Vazirmatn, sans-serif`;
    return g.measureText(text).width;
  };
  const half = MARKS.map(({ name, words = '' }, i) => Math.max(measure(name, sizes[i], 650), measure(words, small, 450)) / 2);
  const labelX = x.map((at, i) => clamp(at, side + half[i] * grow, w - side - half[i] * grow));

  // A plan fits when no two labels meet, whichever mark is open.
  const fits = (plan) => MARKS.every((_, open) => {
    const reach = (i) => half[i] * (i === open ? grow : 1);
    const seen = MARKS.map((__, i) => i).filter((i) => i === open || plan.shown(i));
    return seen.every((i) => seen.every((j) => j <= i || plan.side(i) !== plan.side(j)
      || labelX[j] - labelX[i] > reach(i) + reach(j) + size));
  });

  const words = $('.ahead-words'), ground = $('.ahead-ground');
  const top = words.offsetTop + words.offsetHeight, bottom = ground.offsetTop - (short ? 6 : 20);
  const y = (top + bottom) / 2;
  place = {
    x, labelX, y, bottom, size, sizes, small, grow, plan: PLANS.find(fits) ?? PLANS.at(-1),
    loupe: short ? 17 : clamp(u * 1.9, 22, 40), r: clamp(u * 0.62, 7, 13),
  };
  const height = Math.min(220, bottom - top);
  Object.assign($('.ahead-line').style, { top: `${y - height / 2}px`, height: `${height}px` });
}

/** Sends the pointer to `value` and opens the mark nearest to it. */
function open(ctx, value, response = 0.5) {
  const spring = probe(ctx).to(clamp(value, 0, LAST));
  spring.response = response;
  const index = Math.round(spring.target);
  ctx.$$('.ahead-open p').forEach((p, i) => p.classList.toggle('on', i === index));
  const { name, words, status, text } = MARKS[index];
  const slider = ctx.$('.ahead-line');
  slider.setAttribute('aria-valuenow', index);
  slider.setAttribute('aria-valuetext', `${words ? `${name}, ${words}` : name}. ${status} ${text}`);
}

export default {
  id: 'ahead',
  title: tr('Ahead', 'القادم'),
  html: `
    <div class="ahead-words">
      <h2 class="title" data-in="0">${tr('Our own line.', 'خطّنا نحن.')}</h2>
      <div class="ahead-open lede" data-in="1" aria-hidden="true">
        ${MARKS.map(({ status, text }) => `<p><b>${status}</b> ${text}</p>`).join('')}
      </div>
    </div>
    <div class="ahead-line" role="slider" tabindex="0" aria-label="Along the project's line" aria-valuemin="0" aria-valuemax="${LAST}"></div>
    <div class="ahead-ground note" data-in="3">
      <span>${tr('One Flutter codebase', 'كود Flutter واحد')}</span><span>${tr('Scoring rules in pure Dart', 'قواعد الحساب بلغة Dart الخالصة')}</span><span>${tr('166 test files', '166 ملف اختبار')}</span>
    </div>`,

  mount(ctx) {
    layOut(ctx);
    const slider = ctx.$('.ahead-line');
    draggable(slider, {
      onStart() { started = true; },
      onMove: ({ x }) => open(ctx, valueAt(x), 0.22),
      onEnd: () => open(ctx, Math.round(probe(ctx).target)),
    });
    arrowSteps(slider, (step) => {
      started = true;
      open(ctx, Math.round(probe(ctx).target) + step);
    });
  },
  resize: layOut,

  enter(ctx, { forward }) {
    started = !forward;
    probe(ctx).jump(forward ? 0 : NOW);
    open(ctx, probe(ctx).target);
  },

  strands({ view: { w } }) {
    const now = place.x[NOW], end = place.x[LAST];
    const across = (u) => lerp(-40, w + 40, u);
    return [
      {
        at(u, out) {
          out.x = across(u);
          out.y = place.y;
          const past = 1 - smooth(now - 6, now + 6, out.x);
          const far = clamp((out.x - now) / (end - now));
          out.w = lerp(lerp(2.5, 1, far), 7, past);
          out.l = lerp(lerp(0.62, 0.3, far) * (1 - 0.7 * smooth(end, w + 40, out.x)), 1, past);
        },
      },
      { id: 'ground', glow: 0.4, alpha: 0.26, width: 1.5, at(u, out) { out.x = across(u); out.y = place.bottom; } },
    ];
  },
  bead: () => ({ x: place.x[NOW], y: place.y, r: place.r * 1.35 }),

  draw(ctx, g) {
    const value = probe(ctx).value;
    const { x, y, r, size, sizes, small, grow, loupe, plan, labelX } = place;
    const disc = (at, radius, color) => {
      g.fillStyle = color;
      g.beginPath();
      g.arc(at, y, radius, 0, Math.PI * 2);
      g.fill();
    };
    MARKS.forEach(({ name, words }, i) => {
      const near = 1 - smooth(0.1, 0.5, Math.abs(value - i));
      const far = Math.max(0, i - NOW) / (LAST - NOW), swell = 1 + near * 0.25;
      if (i < NOW) {
        // Black round the mark cuts it out of the line, as entries are in the app.
        disc(x[i], r * swell + 3.5, '#000');
        disc(x[i], r * swell, '#fff');
      } else if (i > NOW) {
        ring(g, x[i], y, r * (1 - far * 0.35) * swell, near > 0.5 ? COLORS.ink : COLORS.muted, { width: lerp(2.2, 1.4, far) });
      }

      const alpha = plan.shown(i) ? 1 : near;
      if (alpha < 0.01) return;
      const big = sizes[i] * lerp(1, grow, near), line = small * lerp(1, 1.12, near);
      const gap = loupe + size * 0.75, height = big + (words ? line * 1.35 : 0);
      const top = plan.side(i) === UP ? y - gap - height : y + gap;
      label(g, name, labelX[i], top + big / 2, { size: big, weight: 650, align: 'center', alpha, color: i > NOW && near < 0.5 ? COLORS.muted : COLORS.ink });
      if (words) label(g, words, labelX[i], top + big + line * 0.85, { size: line, weight: 450, align: 'center', alpha, color: near > 0.5 ? COLORS.soft : COLORS.muted });
    });

    g.strokeStyle = '#fff';
    g.lineWidth = ctx.$('.ahead-line').matches(':focus-visible') ? 3.5 : 1.5;
    g.beginPath();
    g.arc(xOf(value), y, loupe, 0, Math.PI * 2);
    g.stroke();
  },

  /** Once, on its own: from the first decision to now. */
  frame(ctx) {
    if (started || ctx.presence < 0.97) return;
    started = true;
    open(ctx, NOW, 2.4);
  },
};
