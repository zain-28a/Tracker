// The line is the score itself: across, the total of a day; upwards, what that day counts.
// Another kind of goal bends it, moving the goal mark moves its corner.

import { tr } from '../core/lang.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { capsule, label, COLORS, rgb } from '../core/draw.js';
import { segmentedHtml, segmented, draggable, arrowSteps } from '../core/parts.js';

// Hours. `span` is what fits across the stage, `figure` where the number stands under the line (0 left, 1 right).
const KINDS = [
  {
    type: 'atLeast', option: tr('At least', 'على الأقل'), tracker: tr('Study', 'الدراسة'), color: COLORS.blue, span: 5, step: 1 / 12, total: 2,
    goal: { lower: 2 }, room: { lower: [1, 3] }, figure: 0.92,
    words: (total, { lower }) => `${total} ${tr('of', 'من')} ${lower}`,
  },
  {
    type: 'atMost', option: tr('At most', 'على الأكثر'), tracker: tr('Phone', 'الهاتف'), color: COLORS.amber, span: 5, step: 1 / 12, total: 3,
    goal: { upper: 2 }, room: { upper: [1.5, 4] }, figure: 0,
    words: (total, { upper }) => `${total}${tr(', limit', '، الحد')} ${upper}`,
  },
  {
    type: 'between', option: tr('Between', 'بين حدّين'), tracker: tr('Sleep', 'النوم'), color: COLORS.violet, span: 12, step: 0.25, total: 6,
    goal: { lower: 7, upper: 9 }, room: { lower: [5, 8], upper: [8, 11] }, figure: 0.6,
    words: (total, { lower, upper }) => tr(`${total}, between ${lower} and ${upper}`, `${total}، بين ${lower} و${upper}`),
  },
];
const ENDS = ['lower', 'upper'];
const GOAL_STEP = 0.25;

// Until the app's own code has loaded: the same rule as lib/domain/scoring/goal_score.dart.
let scoreOf = ({ lower = 0, upper = Infinity }, total) =>
  total < lower ? total / lower : total > upper ? upper / total : 1;

const round = (value, step) => Math.round(value / step) * step;
const duration = (hours) => {
  const minutes = Math.round(hours * 60), h = Math.floor(minutes / 60), m = minutes % 60;
  return [h && `${h} ${tr('h', 'س')}`, (m || !h) && `${m} ${tr('min', 'د')}`].filter(Boolean).join(' ');
};

let kind, totals, goals, demo, held, box;
const active = () => KINDS[kind];

const reset = () => {
  totals = KINDS.map((k) => k.total);
  goals = KINDS.map((k) => ({ ...k.goal }));
  demo = [];
  held = null;
};

/** How much of the line is bent to goal `k` at `f` across: the left end goes first. */
const weight = (ctx, k, f) =>
  lerp(ctx.spring(`head${k}`).value, ctx.spring(`tail${k}`).value, clamp(f));

const goalSpring = (ctx, k, end) => ctx.spring(`goal${k}${end}`, KINDS[k].goal[end], { response: 0.3 });

/** The goals as they are drawn, on the way to where they were put. */
const drawnGoals = (ctx) => KINDS.map(({ type, goal }, k) => {
  const drawn = { type };
  for (const end of Object.keys(goal)) drawn[end] = goalSpring(ctx, k, end).value;
  return drawn;
});

function height(ctx, drawn, f) {
  let score = 0;
  drawn.forEach((goal, k) => {
    const w = weight(ctx, k, f);
    if (w > 1e-4) score += w * scoreOf(goal, Math.max(0, f) * KINDS[k].span);
  });
  return lerp(box.base, box.top, clamp(score));
}

/** Where the mark of a goal's lower or upper end stands across the stage, and how visible it is. */
function mark(ctx, end) {
  let alpha = 0, sum = 0;
  KINDS.forEach((k, i) => {
    if (!(end in k.goal)) return;
    const w = weight(ctx, i, 0.5);
    alpha += w;
    sum += (w * goalSpring(ctx, i, end).value) / k.span;
  });
  return { alpha, f: alpha > 1e-4 ? sum / alpha : 0 };
}

const toX = (f) => lerp(box.x0, box.x1, f);
const beadSpring = (ctx) => ctx.spring('bead', 0, { response: 0.95 });

/** The number, the sentence and what a screen reader hears. */
function tell(ctx, { roll = true } = {}) {
  const k = active(), goal = goals[kind], total = totals[kind];
  const percent = Math.round(scoreOf({ type: k.type, ...goal }, total) * 100);
  const figure = ctx.$('.figure');
  figure.classList.toggle('live', !roll);
  const digits = String(percent).padStart(3, ' ');
  ctx.$$('.digit').forEach((digit, i) => {
    digit.classList.toggle('none', digits[i] === ' ');
    digit.style.setProperty('--digit', Number(digits[i]));
  });
  const words = Object.fromEntries(Object.entries(goal).map(([end, value]) => [end, duration(value)]));
  ctx.$('.tracker').textContent = k.tracker;
  ctx.$('.words').textContent = k.words(duration(total), words);
  ctx.element.style.setProperty('--dot', k.color);

  const bead = ctx.$('.handle-bead');
  bead.ariaLabel = `${k.tracker}${tr(', total of the day', '، مجموع اليوم')}`;
  bead.ariaValueMax = k.span;
  bead.ariaValueNow = total.toFixed(2);
  bead.ariaValueText = `${duration(total)}${tr(', counts', '، يُحتسب')} ${percent}%`;
  for (const end of ENDS) {
    const handle = ctx.$(`.handle-${end}`), there = end in goal;
    handle.hidden = !there;
    if (!there) continue;
    [handle.ariaValueMin, handle.ariaValueMax] = k.room[end];
    handle.ariaValueNow = goal[end];
    handle.ariaValueText = duration(goal[end]);
  }
}

function setTotal(ctx, value, { follow = false } = {}) {
  const k = active(), raw = clamp(value, 0, k.span);
  totals[kind] = round(raw, k.step);
  const spring = beadSpring(ctx);
  if (follow) spring.jump(raw / k.span);
  else spring.to(totals[kind] / k.span);
  tell(ctx, { roll: !follow });
}

function setGoal(ctx, end, value, { follow = false } = {}) {
  const raw = clamp(value, ...active().room[end]);
  goals[kind][end] = round(raw, GOAL_STEP);
  const spring = goalSpring(ctx, kind, end);
  if (follow) spring.jump(raw);
  else spring.to(goals[kind][end]);
  tell(ctx, { roll: !follow });
}

/** A handle that keeps the distance it was taken at, and lands on a round value. */
function slide(ctx, element, { get, set, step }) {
  let grip = 0;
  const at = (x) => ((x - box.x0) / (box.x1 - box.x0)) * active().span;
  draggable(element, {
    onStart: ({ x }) => {
      demo = [];
      held = element;
      grip = at(x) - get();
    },
    onMove: ({ x }) => set(at(x) - grip, { follow: true }),
    onEnd: () => {
      held = null;
      set(get());
    },
  });
  arrowSteps(element, (by) => {
    demo = [];
    set(get() + by * step());
  });
}

function measure(ctx) {
  const { view } = ctx, side = Math.max(view.side, 24);
  const header = ctx.$('header');
  const track = view.h - view.foot - (view.short ? 34 : 46);
  box = {
    x0: side,
    x1: view.w - side,
    track,
    base: track - (view.short ? 20 : 34),
    top: header.offsetTop + header.offsetHeight + (view.short ? 18 : view.h * 0.07),
  };
}

export default {
  id: 'score',
  title: tr('What counts', 'ما يُحتسب'),
  beats: KINDS.length,
  html: `
    <header>
      <div>
        <h2 class="title" data-in>${tr('You decide what counts.', 'أنت تقرر ما يُحتسب.')}</h2>
        <p class="lede" data-in="1">${tr('Part of a goal counts as part of a day.', 'جزء من الهدف يُحتسب جزءًا من اليوم.')}</p>
      </div>
      <div class="choice" data-in="2">
        ${segmentedHtml('goal', tr('Kind of goal', 'نوع الهدف'), KINDS.map((k) => [k.type, k.option]), KINDS[0].type)}
        <p class="note">${tr('Drag the bead, or the goal below it.', 'اسحب النقطة، أو الهدف تحتها.')}</p>
      </div>
    </header>
    <div class="reading"><div data-in="3">
      <p class="figure" aria-hidden="true">${`<span class="digit"><span>${[...'0123456789'].map((n) => `<i>${n}</i>`).join('')}</span></span>`.repeat(3)}<b>%</b></p>
      <p class="lede"><span class="dot"></span><b class="tracker"></b> <span class="words"></span></p>
    </div></div>
    <div class="handle handle-lower" role="slider" tabindex="0" aria-label="${tr('Goal, from', 'الهدف، من')}"></div>
    <div class="handle handle-upper" role="slider" tabindex="0" aria-label="${tr('Goal, up to', 'الهدف، حتى')}"></div>
    <div class="handle handle-bead" role="slider" tabindex="0" aria-valuemin="0"></div>`,

  mount(ctx) {
    kind = 0;
    reset();
    KINDS.forEach((_, k) => {
      ctx.spring(`head${k}`, k ? 0 : 1, { response: 0.6 });
      ctx.spring(`tail${k}`, k ? 0 : 1, { response: 1.05 });
    });
    this.control = segmented(ctx.$('.segmented'), (type) => ctx.setBeat(KINDS.findIndex((k) => k.type === type)));
    slide(ctx, ctx.$('.handle-bead'), {
      get: () => totals[kind], set: (value, how) => setTotal(ctx, value, how), step: () => active().step,
    });
    for (const end of ENDS) {
      slide(ctx, ctx.$(`.handle-${end}`), {
        get: () => goals[kind][end], set: (value, how) => setGoal(ctx, end, value, how), step: () => GOAL_STEP,
      });
    }
    measure(ctx);
  },

  resize: measure,

  enter(ctx, { beat }) {
    ctx.loadEngine().then(({ score }) => { scoreOf = score; }, () => {});
    measure(ctx);
    reset();
    KINDS.forEach((k, i) => {
      for (const end of Object.keys(k.goal)) goalSpring(ctx, i, end).jump(k.goal[end]);
      for (const name of ['head', 'tail']) ctx.spring(name + i).jump(i === beat ? 1 : 0);
    });
    beadSpring(ctx).jump(KINDS[beat].total / KINDS[beat].span);
    if (beat === 0 && !ctx.reduced) {
      totals[0] = 0;
      beadSpring(ctx).jump(0);
      // Once by itself: half the goal, then all of it.
      demo = [{ wait: 1.5, total: 1 }, { wait: 1.7, total: 2 }];
    }
  },

  beat(ctx, n) {
    if (n !== kind) {
      if (demo.length) totals[kind] = active().total;
      demo = [];
    }
    kind = n;
    KINDS.forEach((_, i) => {
      for (const name of ['head', 'tail']) ctx.spring(name + i).to(i === n ? 1 : 0);
    });
    this.control.set(active().type, { silent: true });
    beadSpring(ctx).to(totals[n] / active().span);
    tell(ctx);
  },

  strands(ctx) {
    const drawn = drawnGoals(ctx), now = beadSpring(ctx).value;
    const thick = ctx.view.mobile || ctx.view.short ? 4.5 : 6;
    // The sample nearest to a corner stands exactly on it, or the corner would shiver as it moves.
    const corners = Object.keys(active().goal).map((end) => drawn[kind][end] / active().span);
    const left = -40, width = ctx.view.w + 80, half = width / 219 / 2 / (box.x1 - box.x0);
    return [{
      at(u, out) {
        let f = (left + u * width - box.x0) / (box.x1 - box.x0);
        f = corners.find((corner) => Math.abs(corner - f) < half) ?? f;
        const ahead = smooth(-half, half, f - now);
        out.x = toX(f);
        out.y = height(ctx, drawn, f);
        out.w = lerp(thick, 1.75, ahead);
        out.l = lerp(1, 0.5, ahead);
      },
    }];
  },

  bead(ctx) {
    const f = beadSpring(ctx).value, small = ctx.view.mobile || ctx.view.short;
    const grown = ctx.spring('grown', 0, { response: 0.25 }).to(held === ctx.$('.handle-bead') ? 1 : 0).value;
    return { x: toX(f), y: height(ctx, drawnGoals(ctx), f), r: (small ? 10 : 13) + grown * 3 };
  },

  draw(ctx, g) {
    const drawn = drawnGoals(ctx), now = beadSpring(ctx).value;
    const weights = KINDS.map((_, k) => weight(ctx, k, 0.5));
    const mix = (read) => KINDS.reduce((sum, k, i) => sum + weights[i] * read(k), 0);
    const color = [0, 1, 2].map((i) => Math.round(mix((k) => rgb(k.color)[i])));
    const { x0, x1, track, base, top } = box;

    // What has been reached, under the line.
    const x = toX(now), fill = g.createLinearGradient(0, top, 0, base);
    fill.addColorStop(0, `rgba(${color}, .2)`);
    fill.addColorStop(1, `rgba(${color}, 0)`);
    g.fillStyle = fill;
    g.beginPath();
    g.moveTo(x0, base);
    const corners = Object.keys(active().goal).map((end) => drawn[kind][end] / active().span);
    const stops = [...Array.from({ length: 121 }, (_, i) => (i / 120) * now), ...corners.filter((f) => f < now)];
    for (const f of stops.sort((a, b) => a - b)) g.lineTo(toX(f), height(ctx, drawn, f));
    g.lineTo(x, base);
    g.fill();

    // The hours of the day so far, lying on their own axis.
    g.fillStyle = '#38383d';
    g.fillRect(x0, track - 0.5, x1 - x0, 1);
    if (now > 0.002) capsule(g, x0, x, track, 10, `rgb(${color})`, smooth(0.002, 0.02, now));

    const marks = ENDS.map((end) => ({ end, ...mark(ctx, end) }));
    const span = mix((k) => k.span), hour = (x1 - x0) / span;
    const size = ctx.view.mobile || ctx.view.short ? 13 : 15, row = track + (ctx.view.short ? 21 : 27);
    for (let h = 0; h <= span + 0.001; h++) {
      const at = x0 + h * hour;
      const room = h % 2 ? smooth(44, 62, hour) : 1;
      const clear = marks.reduce((a, m) => a * (1 - m.alpha * (1 - smooth(34, 58, Math.abs(toX(m.f) - at)))), 1);
      if (room * clear > 0.01) {
        label(g, h ? `${h} ${tr('h', 'س')}` : '0', at, row, { size, weight: 500, color: COLORS.muted, align: h ? 'center' : 'left', alpha: room * clear });
      }
    }

    // The goal: a mark on the axis, and a thread to the corner that leaves the number free.
    for (const { end, f, alpha } of marks) {
      if (alpha < 0.01) continue;
      const at = toX(f), y = height(ctx, drawn, f);
      g.save();
      g.globalAlpha *= alpha;
      const thread = g.createLinearGradient(0, y, 0, track);
      for (const [stop, light] of [[0, 0.4], [0.24, 0], [0.86, 0], [1, 0.4]]) thread.addColorStop(stop, `rgb(255 255 255 / ${light})`);
      g.fillStyle = thread;
      g.fillRect(at - 0.5, y, 1, track - y);
      g.fillStyle = '#000';
      g.beginPath();
      g.roundRect(at - 5, track - 16, 10, 32, 5);
      g.fill();
      g.fillStyle = '#fff';
      g.beginPath();
      g.roundRect(at - 2.5, track - 13, 5, 26, 2.5);
      g.fill();
      g.restore();
      const value = goals[kind][end];
      if (value !== undefined) label(g, duration(value), at, row + 1, { size: size + 1, weight: 700, align: 'center', alpha });
    }
  },

  frame(ctx, t, dt) {
    if (demo.length && (demo[0].wait -= dt) <= 0) setTotal(ctx, demo.shift().total);

    const place = (selector, x, y) => { ctx.$(selector).style.transform = `translate3d(${x}px, ${y}px, 0)`; };
    const f = beadSpring(ctx).value;
    place('.handle-bead', toX(f), height(ctx, drawnGoals(ctx), f));
    for (const end of ENDS) place(`.handle-${end}`, toX(mark(ctx, end).f), box.track);

    const reading = ctx.$('.reading');
    const across = KINDS.reduce((sum, k, i) => sum + weight(ctx, i, 1) * (ctx.view.mobile && k.figure ? 1 : k.figure), 0);
    place('.reading', lerp(box.x0, box.x1 - reading.offsetWidth, across), box.base - reading.offsetHeight);
  },
};
