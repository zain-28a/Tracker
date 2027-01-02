// The plan and the record on one line. Now is the bead: ahead of it things are outlines where
// they were planned, and as it passes they fill where they happened.

import { tr } from '../core/lang.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { arrowSteps, draggable } from '../core/parts.js';
import { COLORS, capsule, label } from '../core/draw.js';
import { DAY, clock } from './two-lines.js';

const FIRST = 5, LAST = 29; // a logical day, 5 AM to 5 AM
const MORNING = 8, EVENING = 19 + 20 / 60;
const TRAVEL = 4.6; // seconds now takes on its own

// The night before runs in from the left; then all of the day that takes time.
const ITEMS = [
  { name: tr('Sleep', 'النوم'), color: COLORS.violet, plan: [0, 7], real: [0, 7 + 20 / 60] },
  ...DAY.filter(({ plan, real }) => real && plan.length === 2),
];

function layout({ w, h, side, short, mobile }) {
  const u = Math.min(w, 1.7 * h) / 100, small = short || mobile;
  return {
    y: h * 0.56,
    xOf: (hour) => lerp(side, w - side, (hour - FIRST) / 24),
    hourOf: (x) => clamp(FIRST + ((x - side) / (w - 2 * side)) * 24, FIRST, LAST),
    sleeve: small ? 20 : clamp(u * 1.9, 22, 36),
    fill: small ? 10 : clamp(u * 0.95, 11, 18),
    words: mobile ? 16 : clamp(u * 2, 19, 38),
    names: clamp(u * 1.15, 13, 22),
    up: short ? 44 : mobile ? 54 : u * 5,
    down: short ? 34 : mobile ? 38 : u * 3.3,
    bead: small ? 10 : clamp(u * 0.9, 11, 17),
  };
}

let travel = null; // seconds into the self-demonstration, null once it is over or someone took hold

function aim(ctx, hour) {
  travel = null;
  ctx.spring('now').to(clamp(hour, FIRST, LAST));
}

export default {
  id: 'one-line',
  title: tr('One line', 'خط واحد'),
  html: `
    <h2 class="display" data-in="0">${tr('Put them on one line.', 'اجمعهما على خطّ واحد.')}</h2>
    <p class="note" data-in="4">${tr('Drag now through the day.', 'اسحب «الآن» عبر اليوم.')}</p>
    <div class="now" role="slider" tabindex="0" aria-label="${tr('Now', 'الآن')}" aria-valuemin="${FIRST}" aria-valuemax="${LAST}"></div>`,

  mount(ctx) {
    ctx.spring('now', EVENING, { response: 0.3 });
    const slider = ctx.$('.now');
    draggable(slider, { onMove: ({ x }) => aim(ctx, layout(ctx.view).hourOf(x)) });
    arrowSteps(slider, (step) => aim(ctx, Math.round((ctx.spring('now').target + step * 0.5) * 2) / 2));
  },

  enter(ctx, { forward }) {
    const travels = forward && !ctx.reduced;
    travel = travels ? 0 : null;
    ctx.spring('now').jump(travels ? MORNING : EVENING);
  },

  strands(ctx) {
    const { view } = ctx, at = layout(view);
    const now = at.xOf(ctx.spring('now').value), thick = view.mobile || view.short ? 4.5 : 6;
    const place = (u, out) => { out.x = lerp(-40, view.w + 40, u); out.y = at.y; };
    return [
      {
        at(u, out) {
          place(u, out);
          const ahead = smooth(now - 6, now + 6, out.x);
          out.w = lerp(thick, 1.75, ahead);
          out.l = lerp(1, 0.5, ahead);
        },
      },
      // The strand of the plan comes to lie on the same line, so it is seen to join it.
      { id: 'plan', width: 1.75, glow: 0.5, at(u, out) { place(u, out); out.l = 0.5; } },
    ];
  },

  bead(ctx) {
    const at = layout(ctx.view);
    return { x: at.xOf(ctx.spring('now').value), y: at.y, r: at.bead, glow: 1, alpha: 1 };
  },

  draw(ctx, g) {
    const { w } = ctx.view, at = layout(ctx.view);
    const now = ctx.spring('now').value, x = at.xOf(now);

    for (const { name, color, plan, real } of ITEMS) {
      const [a, b] = plan.map(at.xOf);
      const done = smooth(real[0], real[0] + 0.25, now);
      g.save();
      g.globalAlpha *= lerp(0.85, 0.5, done);
      g.fillStyle = '#000';
      g.strokeStyle = color;
      g.lineWidth = 1.5;
      g.beginPath();
      g.roundRect(a, at.y - at.sleeve / 2, b - a, at.sleeve, Math.min(at.sleeve, b - a) / 2);
      if (done < 1) g.fill();
      g.stroke();
      g.restore();
      if (done > 0) capsule(g, at.xOf(real[0]), at.xOf(Math.min(now, real[1])), at.y, at.fill, color, done);

      // Its name gives way to the hour under the bead.
      const middle = (Math.max(a, 0) + Math.min(at.xOf(Math.max(plan[1], real[1])), w)) / 2;
      const clear = smooth(at.names * 3.2, at.names * 4.4, Math.abs(middle - x));
      const text = { size: at.names, align: 'center' };
      label(g, name, middle, at.y + at.down, { ...text, weight: 450, color: COLORS.muted, alpha: clear * (1 - done) });
      label(g, name, middle, at.y + at.down, { ...text, weight: 650, color, alpha: clear * done });
    }

    // The bead lies over what it is passing.
    g.fillStyle = '#fff';
    g.beginPath();
    g.arc(x, at.y, at.bead, 0, Math.PI * 2);
    g.fill();
    label(g, clock(now), x, at.y + at.down, { size: at.names, weight: 600, align: 'center' });

    // Three words on the parts they name, as heavy as the line is there.
    const word = (text, from, to, weight, color) => {
      g.font = `${weight} ${at.words}px Figtree, Vazirmatn`;
      const room = Math.abs(to - from) - g.measureText(text).width - at.words * 3.4;
      label(g, text, (from + to) / 2, at.y - at.up, { size: at.words, weight, color, align: 'center', alpha: smooth(0, at.words, room) });
    };
    word(tr('What happened', 'ما حدث'), 0, x, 700, COLORS.ink);
    label(g, tr('Now', 'الآن'), x, at.y - at.up, { size: at.words, weight: 700, align: 'center' });
    word(tr('What you planned', 'ما خطّطت له'), x, w, 350, COLORS.soft);
  },

  frame(ctx, t, dt) {
    const now = ctx.spring('now');
    if (travel !== null && ctx.presence > 0.95) {
      travel += dt;
      now.to(lerp(MORNING, EVENING, smooth(0, TRAVEL, travel)));
      if (travel >= TRAVEL) travel = null;
    }
    const slider = ctx.$('.now'), at = layout(ctx.view);
    slider.style.transform = `translate(${at.xOf(now.value)}px, ${at.y}px)`;
    if (now.resting && slider.getAttribute('aria-valuetext') !== clock(now.value)) {
      slider.setAttribute('aria-valuenow', now.value.toFixed(2));
      slider.setAttribute('aria-valuetext', clock(now.value));
    }
  },
};
