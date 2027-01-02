// Every day twice: a straight thin strand is the plan, a thick wandering one is the day as it
// went. How far they are apart at any hour is how late the day runs, taken from DAY.

import { tr } from '../core/lang.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { arrowSteps, draggable } from '../core/parts.js';
import { COLORS, label, ring } from '../core/draw.js';

/** One sample day, in hours: [start, end] or [start]. `real: null` was not done. */
export const DAY = [
  { name: tr('Wake up', 'الاستيقاظ'), color: COLORS.violet, plan: [7], real: [7 + 20 / 60] },
  { name: tr('Study', 'الدراسة'), color: COLORS.blue, plan: [9, 11], real: [9 + 40 / 60, 11 + 40 / 60] },
  { name: tr('Lunch', 'الغداء'), color: COLORS.coral, plan: [13, 13.75], real: [13 + 25 / 60, 14 + 5 / 60] },
  { name: tr('Call the landlord', 'الاتصال بصاحب البيت'), color: COLORS.amber, plan: [15], real: null },
  { name: tr('Run', 'الجري'), color: COLORS.green, plan: [18, 18.5], real: [18 + 50 / 60, 19 + 10 / 60] },
  { name: tr('Read', 'القراءة'), color: COLORS.cyan, plan: [21, 22], real: [21.5, 22 + 10 / 60] },
  { name: tr('Sleep', 'النوم'), color: COLORS.violet, plan: [23, 31], real: [23 + 50 / 60, 31] },
];

/** 9.5 as "9:30 AM". */
export function clock(hour) {
  const minutes = Math.round(hour * 60);
  const h = Math.floor(minutes / 60) % 24;
  return `${h % 12 || 12}:${String(minutes % 60).padStart(2, '0')} ${h < 12 ? tr('AM', 'ص') : tr('PM', 'م')}`;
}

const START = 6, SPAN = 18.5; // hours between the margins
const FIRST = 7, LAST = 24, REST = 16; // it comes to rest where the two are furthest apart
const SWEEP = 4.2; // seconds the hairline takes on its own

// Hours late, by the hour. What was not done has no time: it counts as later than all the rest.
const NOT_DONE = 1.6;
const DRIFT = [[START, 0], ...DAY.map(({ plan, real }) => (real ? [real[0], real[0] - plan[0]] : [REST, NOT_DONE]))];

function driftAt(hour) {
  const next = DRIFT.findIndex(([at]) => at > hour);
  if (next === 0) return 0;
  if (next < 0) return DRIFT.at(-1)[1];
  const [a, from] = DRIFT[next - 1], [b, to] = DRIFT[next];
  return lerp(from, to, smooth(a, b, hour));
}

const itemAt = (hour) => Math.max(0, DAY.findLastIndex(({ plan }) => plan[0] <= hour));

function layout({ w, h, side, short, mobile }) {
  const u = Math.min(w, 1.7 * h) / 100;
  const planY = h * (short ? 0.5 : 0.56), depth = h * (short ? 0.145 : 0.19);
  const width = w - 2 * side;
  const name = clamp(u * 2.1, 20, 40), sub = clamp(u * 1.15, 14, 22), pad = short ? 12 : 22;
  const hourOf = (x) => START + ((x - side) / width) * SPAN;
  const dayY = (hour) => planY + (driftAt(hour) / NOT_DONE) * depth;
  return {
    right: w - side, planY, name, sub, pad, hourOf, dayY,
    xOf: (hour) => side + ((hour - START) / SPAN) * width,
    head: planY - pad - sub * 1.5 - name,
    dot: mobile || short ? 5 : clamp(u * 0.5, 6, 9),
  };
}

let sweep = null; // seconds into the self-demonstration, null once it is over or someone took hold

function aim(ctx, hour) {
  sweep = null;
  ctx.spring('hour').to(clamp(hour, FIRST, LAST));
}

function widthOf(g, text, size, weight) {
  g.font = `${weight} ${size}px Figtree, Vazirmatn`;
  return g.measureText(text).width;
}

export default {
  id: 'two-lines',
  title: tr('Two days', 'يومان'),
  beats: 2,
  html: `
    <h2 class="display" data-in="0">${tr('Every day happens twice.', 'كل يوم يحدث مرّتين.')}</h2>
    <div class="says" data-in="1">
      <p class="lede" data-beat="0-0">${tr('Once as planned, and once as it went.', 'مرة كما خطّطت له، ومرة كما مضى.')}</p>
      <p class="lede" data-beat="1">${tr('The plan is kept in one place, the record in another. The distance between them shows in neither.', 'الخطة محفوظة في مكان، والسجلّ في مكان آخر. والمسافة بينهما لا تظهر في أيٍّ منهما.')}</p>
    </div>
    <div class="hour" role="slider" tabindex="0" aria-label="${tr('Hour of the day', 'ساعة اليوم')}" aria-valuemin="${FIRST}" aria-valuemax="${LAST}"></div>`,

  mount(ctx) {
    ctx.spring('hour', FIRST, { response: 0.4 });
    ctx.spring('links', 0, { response: 0.9 });
    DAY.forEach((_, i) => ctx.spring(`item${i}`, 0, { response: 0.35 }));

    const slider = ctx.$('.hour');
    const follow = ({ x }) => aim(ctx, layout(ctx.view).hourOf(x));
    draggable(slider, { onMove: follow });
    arrowSteps(slider, (step) => aim(ctx, Math.round((ctx.spring('hour').target + step * 0.5) * 2) / 2));
    // The mouse needs no button: it leads the hairline wherever it moves over the strands.
    ctx.element.addEventListener('pointermove', (event) => {
      if (event.pointerType !== 'mouse' || (!event.movementX && !event.movementY)) return;
      if (event.clientY > layout(ctx.view).head) follow({ x: event.clientX });
    });
  },

  enter(ctx, { forward, beat }) {
    const sweeps = forward && !ctx.reduced;
    sweep = sweeps ? 0 : null;
    const hour = ctx.spring('hour').jump(sweeps ? FIRST : REST).value;
    ctx.spring('links').jump(beat);
    DAY.forEach((_, i) => ctx.spring(`item${i}`).jump(i === itemAt(hour) ? 1 : 0));
  },

  beat(ctx, n) { ctx.spring('links').to(n); },

  strands({ view }) {
    const { planY, hourOf, dayY } = layout(view);
    const xAt = (u) => lerp(-40, view.w + 40, u);
    return [
      { width: view.mobile || view.short ? 4.5 : 6, at(u, out) { out.x = xAt(u); out.y = dayY(hourOf(out.x)); } },
      { id: 'plan', width: 1.75, glow: 0.5, at(u, out) { out.x = xAt(u); out.y = planY; out.l = 0.72; } },
    ];
  },

  draw(ctx, g) {
    const at = layout(ctx.view);
    const links = ctx.spring('links').value, x = at.xOf(ctx.spring('hour').value);
    let foot = 0, weight = 0;

    DAY.forEach((item, i) => {
      const on = ctx.spring(`item${i}`).value;
      const { name, color, plan, real } = item;
      const from = at.xOf(plan[0]), end = real ? real[0] : REST;
      const to = at.xOf(end), toY = at.dayY(end);

      // From where it was planned to where it happened. What was not done never arrives.
      const reach = real ? 1 : 0.62;
      g.save();
      g.globalAlpha *= Math.max(on, links) * 0.9;
      g.strokeStyle = color;
      g.lineWidth = 1.5;
      g.beginPath();
      g.moveTo(from, at.planY);
      g.lineTo(lerp(from, to, reach), lerp(at.planY, toY, reach));
      g.stroke();
      g.restore();
      ring(g, from, at.planY, at.dot, color, { width: 2 });
      if (real) {
        g.fillStyle = color;
        g.beginPath();
        g.arc(to, toY, at.dot + 1.5, 0, Math.PI * 2);
        g.fill();
      }
      if (on < 0.01) return;

      // The words beside the hairline, on the side that has room for as long as the item lasts.
      const planned = `${tr('Planned for', 'مخطّط عند')} ${clock(plan[0])}`;
      const happened = real ? `${tr('Happened at', 'حدث عند')} ${clock(real[0])}` : tr('Still open at midnight', 'لم يُنجز حتى منتصف الليل');
      const wide = Math.max(
        widthOf(g, name, at.name, 700), widthOf(g, planned, at.sub, 450), widthOf(g, happened, at.sub, 450));
      const flip = at.xOf(DAY[i + 1]?.plan[0] ?? LAST) + 16 + wide > at.right;
      const way = flip ? -1 : 1, tx = x + way * 16, align = flip ? 'right' : 'left';
      let low = 0;
      for (let k = 0; k <= 8; k++) low = Math.max(low, at.dayY(at.hourOf(x + (way * (16 + wide) * k) / 8)));
      const top = low + at.pad;
      foot += on * (top + at.name + at.sub * 1.5);
      weight += on;
      const words = (text, y, size, more) => label(g, text, tx, y, { size, align, alpha: on, ...more });
      const small = { weight: 450, color: COLORS.muted };
      words(name, at.head + at.name / 2, at.name, { weight: 350, color: COLORS.soft });
      words(planned, at.head + at.name + at.sub * 0.8, at.sub, small);
      words(real ? name : tr('Not today', 'ليس اليوم'), top + at.name / 2, at.name, { weight: 700 });
      words(happened, top + at.name + at.sub * 0.8, at.sub, small);
    });

    if (!weight) return;
    foot /= weight;
    g.fillStyle = '#fff';
    g.save();
    g.globalAlpha *= 0.45;
    g.fillRect(Math.round(x), at.head, 1, foot - at.head);
    g.restore();
    // A short white bar, the app's grip for what can be dragged.
    g.beginPath();
    g.roundRect(Math.round(x) - 1.5, foot - 22, 4, 22, 2);
    g.fill();
  },

  frame(ctx, t, dt) {
    const hour = ctx.spring('hour');
    if (sweep !== null && ctx.presence > 0.95) {
      sweep += dt;
      hour.to(lerp(FIRST, REST, smooth(0, SWEEP, sweep)));
      if (sweep >= SWEEP) sweep = null;
    }
    const now = itemAt(hour.value);
    DAY.forEach((_, i) => ctx.spring(`item${i}`).to(i === now ? 1 : 0));

    const slider = ctx.$('.hour'), at = layout(ctx.view);
    slider.style.transform = `translate(${at.xOf(hour.value)}px, ${at.head}px)`;
    const { name, plan, real } = DAY[now];
    const text = `${clock(hour.value)}. ${name}, ${tr('planned for', 'مخطّط عند')} ${clock(plan[0])}, ${real ? `${tr('happened at', 'حدث عند')} ${clock(real[0])}` : tr('not done', 'لم يُنجز')}`;
    if (hour.resting && slider.getAttribute('aria-valuetext') !== text) {
      slider.setAttribute('aria-valuenow', hour.value.toFixed(2));
      slider.setAttribute('aria-valuetext', text);
    }
  },
};
