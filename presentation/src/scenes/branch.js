// One task that slips. Each postponement takes it a lane further from the line, in the open.

import { tr } from '../core/lang.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { COLORS, capsule, diamond, label, rgb, ring } from '../core/draw.js';

const AMBER = rgb(COLORS.amber);
const LANES = 4;
// Days from now: when it was put off, how long a bend takes, when it is due.
const SLIPS = [-3, -2.15, -1.35, -0.62], BEND = 0.5, DUE = 1.2, TONIGHT = 0.3;
const COUNT = tr(['Planned for Friday', 'Postponed once', 'Postponed twice', 'Postponed 3 times', 'Postponed 4 times'],
  ['مخطّطة يوم الجمعة', 'تأجلت مرة', 'تأجلت مرتين', 'تأجلت 3 مرات', 'تأجلت 4 مرات']);

const state = { count: 0, back: false, done: false };
let play = null; // seconds into the first postponement, which happens by itself

function layout({ w, h, mobile, short }) {
  const small = mobile || short, now = w * (mobile ? 0.7 : 0.72), day = w * (mobile ? 0.2 : 0.165);
  return {
    small, now, day, y: h * (short ? 0.57 : mobile ? 0.68 : 0.7),
    lane: h * (short ? 0.1 : mobile ? 0.066 : 0.105),
    size: small ? 13 : clamp(Math.min(w, 1.7 * h) * 0.0125, 15, 22),
    ring: small ? 8 : 13,
    x: (days) => now + days * day,
  };
}

/** How far out the task is at `days`, in lanes. */
function laneAt(ctx, days) {
  let lanes = 0;
  SLIPS.forEach((from, i) => { lanes += ctx.spring(`lane${i}`).value * smooth(from, from + BEND, days); });
  const home = Math.max(ctx.spring('back').value, ctx.spring('done').value);
  return lanes * (1 - home * smooth(-0.55, 0, days));
}

function apply(ctx) {
  SLIPS.forEach((_, i) => ctx.spring(`lane${i}`).to(i < state.count ? 1 : 0));
  ctx.spring('back').to(state.back ? 1 : 0);
  ctx.spring('done').to(state.done ? 1 : 0);
  const [postpone, back, complete] = ctx.$$('.actions button');
  postpone.disabled = state.done || (state.count === LANES && !state.back);
  back.disabled = state.done || state.back || state.count === 0;
  complete.textContent = state.done ? tr('Reopen', 'أعِد فتحها') : tr('Complete', 'أنجزت');
  ctx.$('.count').textContent = state.done ? `${tr('Done.', 'أُنجزت.')} ${COUNT[state.count]}.` : `${COUNT[state.count]}${state.back ? tr(', planned for tonight', '، ومخطّطة الليلة') : ''}.`;
}

export default {
  id: 'branch',
  title: tr('What slips', 'ما يتأجل'),
  html: `
    <div class="words">
      <h2 class="title" data-in="0">${tr('Nothing slips in silence.', 'لا شيء يتأجل بصمت.')}</h2>
      <p class="lede" data-in="1">${tr('A postponed task leaves the line, one lane further out each time. It is never moved on without asking you.', 'المهمة المؤجلة تخرج عن الخط، وتبتعد مسارًا مع كل تأجيل. ولا تُرحَّل أبدًا دون سؤالك.')}</p>
      <div class="actions" data-in="3">
        <button type="button" class="btn quiet" data-do="postpone">${tr('Postpone', 'أجّل')}</button>
        <button type="button" class="btn quiet" data-do="back">${tr('Bring back', 'أعِدها')}</button>
        <button type="button" class="btn" data-do="complete">${tr('Complete', 'أنجزت')}</button>
      </div>
      <p class="unseen count" role="status"></p>
    </div>`,

  mount(ctx) {
    SLIPS.forEach((_, i) => ctx.spring(`lane${i}`, 0, { response: 0.75 }));
    ctx.spring('back', 0, { response: 0.7 });
    ctx.spring('done', 0, { response: 0.7 });
    ctx.$('.actions').addEventListener('click', (event) => {
      const act = event.target.closest('button')?.dataset.do;
      if (!act) return;
      play = null;
      if (act === 'postpone') Object.assign(state, { count: Math.min(LANES, state.count + 1), back: false });
      else if (act === 'back') state.back = true;
      else state.done = !state.done;
      apply(ctx);
    });
  },

  enter(ctx, { forward }) {
    const plays = forward && !ctx.reduced;
    play = plays ? 0 : null;
    Object.assign(state, { count: plays ? 0 : 2, back: false, done: false });
    apply(ctx);
    for (const name of ['lane0', 'lane1', 'lane2', 'lane3', 'back', 'done']) ctx.spring(name).jump(ctx.spring(name).target);
  },

  strands(ctx) {
    const { w } = ctx.view, at = layout(ctx.view), thick = at.small ? 4.5 : 6;
    const out0 = ctx.spring('lane0').value, home = ctx.spring('back').value * (1 - ctx.spring('done').value);
    const start = at.x(SLIPS[0]), end = at.x(TONIGHT * home);
    return [
      {
        at(u, out) {
          out.x = lerp(-40, w + 40, u);
          out.y = at.y;
          const ahead = smooth(at.now - 6, at.now + 6, out.x);
          out.w = lerp(thick, 1.5, ahead);
          out.l = lerp(1, 0.42, ahead);
        },
      },
      {
        id: 'landlord', color: AMBER, width: at.small ? 3 : 4, alpha: smooth(0, 0.15, out0),
        at(u, out) {
          out.x = lerp(start, end, u);
          out.y = at.y - at.lane * laneAt(ctx, (out.x - at.now) / at.day);
        },
      },
    ];
  },

  bead(ctx) {
    const at = layout(ctx.view);
    return { x: at.now, y: at.y, r: at.small ? 8 : 12 };
  },

  draw(ctx, g) {
    const at = layout(ctx.view), { w } = ctx.view;
    const done = ctx.spring('done').value, home = ctx.spring('back').value * (1 - done);
    const gone = smooth(0, 0.3, ctx.spring('lane0').value);

    tr(['Fri 25', 'Sat 26', 'Sun 27', 'Now', 'Tue 29'], ['الجمعة 25', 'السبت 26', 'الأحد 27', 'الآن', 'الثلاثاء 29']).forEach((name, i) => {
      const x = at.x(i - 3), isNow = i === 3;
      if (x < 24 || x > w - 24) return;
      if (!isNow) { g.fillStyle = COLORS.faint; g.fillRect(x - 0.5, at.y + 11, 1, 7); }
      label(g, name, x, at.y + at.size * 2.4, { size: at.size * 0.95, weight: isNow ? 650 : 450, color: isNow ? COLORS.ink : COLORS.muted, align: 'center' });
    });

    // Friday's place: full while it is still planned there, an empty mark once it has left.
    const first = at.x(SLIPS[0]);
    ring(g, first, at.y, at.ring * lerp(0.8, 0.5, gone), COLORS.amber, { width: 2.5, alpha: lerp(1, 0.75, gone) });

    const x = lerp(first, at.x(TONIGHT * home), gone);
    const y = at.y - at.lane * laneAt(ctx, (x - at.now) / at.day);

    // The thread to its deadline.
    const due = at.x(DUE), open = 1 - done;
    if (open > 0.01) {
      g.save();
      g.globalAlpha *= 0.55 * open * gone;
      g.strokeStyle = COLORS.amber;
      g.lineWidth = 1.5;
      g.setLineDash([2, 5]);
      g.lineCap = 'round';
      g.beginPath();
      g.moveTo(x + at.ring + 6, y);
      g.bezierCurveTo(lerp(x, due, 0.75), y, due, lerp(y, at.y, 0.35), due, at.y - at.ring);
      g.stroke();
      g.restore();
    }
    diamond(g, due, at.y, at.small ? 5 : 7.5, COLORS.amber, lerp(0.35, 1, open));
    label(g, tr('Due', 'الموعد'), due, at.y - at.ring * 1.9, { size: at.size * 0.95, color: COLORS.amber, align: due > w - 50 ? 'right' : 'center', alpha: open * (1 - home) });

    if (done > 0.02) capsule(g, x - at.ring * 1.8 * done, x, at.y, at.ring * 1.5, COLORS.amber, done);
    ring(g, x, y, at.ring, COLORS.amber, { width: at.small ? 2.5 : 3.5, fill: done, alpha: gone });

    const words = state.done ? tr('Complete', 'أُنجزت') : COUNT[state.count];
    // Over the end of the branch; back on the line, on the free side of now.
    const down = Math.max(home, done), side = gone < 0.5 || down > 0.5;
    const align = side && !(down > 0.5 && ctx.view.mobile) ? 'left' : 'right';
    const tx = !side ? x + at.ring : down <= 0.5 ? x + at.ring * 2 : align === 'left' ? at.now + at.ring * 1.6 : w - 16;
    const ty = y - at.ring - at.size * 1.2;
    const seen = Math.abs(gone - 0.5) * Math.abs(down - 0.5) * 4;
    label(g, tr('Call the landlord', 'الاتصال بصاحب البيت'), tx, ty - at.size * 1.35, { size: at.size * 1.25, weight: 650, align, alpha: seen });
    label(g, words, tx, ty, { size: at.size, weight: 450, color: COLORS.muted, align, alpha: seen });
  },

  frame(ctx, t, dt) {
    if (play === null || ctx.presence < 0.95) return;
    const before = play;
    play += dt;
    for (const [at, count] of [[0.7, 1], [2.3, 2]]) {
      if (before < at && play >= at) { state.count = count; apply(ctx); }
    }
    if (play > 3) play = null;
  },
};
