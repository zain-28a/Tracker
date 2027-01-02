// The line becomes a pen. It draws the leaf cell of the note in the picture, and then the
// audience has it.

import { tr, screen } from '../core/lang.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { draggable, phoneHtml } from '../core/parts.js';

const DRAW = 3; // seconds the drawing takes
const INNER = 0.84; // the membrane, of the size of the wall
let drawn = 0, strokes = [], pad = {};

function measure({ view, element }) {
  const { w, h, foot, tall, short } = view;
  const phone = tall || short ? 0 : Math.min(h - foot - 70, w * 0.52);
  pad = {
    x: phone ? w * 0.34 : tall ? w / 2 : w * 0.68, y: h * (tall ? 0.56 : short ? 0.44 : 0.6),
    r: tall ? Math.min(w * 0.28, h * 0.17) : h * (short ? 0.27 : 0.2),
  };
  element.style.setProperty('--phone-h', `${phone}px`);
  element.classList.toggle('alone', !phone);
}

/** One stroke through the whole stage: in from the left, round the wall and the membrane, and out. */
function pen(u, w) {
  const { x, y, r } = pad, start = x - r * 1.45;
  if (u < 0.18) return [lerp(-40, start, u / 0.18), y];
  if (u > 0.86) return [lerp(x + r * 1.45 * INNER, w + 40, (u - 0.86) / 0.14), y];
  const t = (u - 0.18) / 0.68, turn = t * 2.5;
  const angle = Math.PI + turn * Math.PI * 2, second = smooth(0.9, 1.12, turn);
  // The wall, and inside it the membrane; a hand is never quite round.
  const size = lerp(1, INNER, second) + 0.018 * Math.sin(angle * 3);
  return [x + Math.cos(angle) * r * 1.45 * size, y + Math.sin(angle) * r * size];
}

export default {
  id: 'notes',
  title: tr('Notes', 'الملاحظات'),
  html: `
    <div class="words">
      <h2 class="title" data-in="0">${tr('Write it. Or draw it.', 'اكتبها. أو ارسمها.')}</h2>
      <p class="lede" data-in="1">${tr('Text, checklists, pictures and a pen in one note. In folders, easy to search, and out as a PDF.', 'نص وقوائم وصور وقلم في ملاحظة واحدة. في مجلدات، سهلة البحث، وتُصدَّر PDF.')}</p>
    </div>
    <div class="paper" aria-hidden="true"></div>
    <div class="shot" data-in="2">${phoneHtml(`<img src="${screen('day-1930')}" alt="${tr('A note with a drawing in the app', 'ملاحظة فيها رسم داخل التطبيق')}" draggable="false">`)}</div>
    <div class="tools" data-in="4"><p class="note">${tr('The pen is yours. Draw on the page.', 'القلم لك. ارسم على الصفحة.')}</p><button type="button" class="chip">${tr('Clear', 'امسح')}</button></div>`,

  mount(ctx) {
    measure(ctx);
    const clear = ctx.$('.tools button');
    clear.disabled = true;
    clear.addEventListener('click', () => { strokes = []; clear.disabled = true; });
    draggable(ctx.$('.paper'), {
      onStart() { strokes.push([]); clear.disabled = false; },
      onMove({ x, y, event }) {
        const line = strokes.at(-1);
        // A real pen presses; a finger or a mouse is heavier the slower it goes.
        for (const e of event.getCoalescedEvents?.().length ? event.getCoalescedEvents() : [event]) {
          const last = line.at(-1), far = last ? Math.hypot(e.clientX - last.x, e.clientY - last.y) : 0;
          if (last && far < 1.5) continue;
          const aim = event.pointerType === 'pen' ? 1.5 + e.pressure * 6 : clamp(6 - far * 0.12, 2, 5.5);
          line.push({ x: e.clientX, y: e.clientY, w: last ? lerp(last.w, aim, 0.3) : 3.5 });
        }
        if (!line.length) line.push({ x, y, w: 3.5 });
      },
    });
  },
  resize(ctx) { measure(ctx); strokes = []; },

  enter(ctx, { forward }) {
    strokes = [];
    ctx.$('.tools button').disabled = true;
    drawn = forward && !ctx.reduced ? 0 : 1;
  },

  strands({ view }) {
    // What is not drawn yet waits in the tip of the pen.
    const tip = smooth(0, 1, drawn);
    return [{
      at(u, out) {
        const at = Math.min(u, tip);
        [out.x, out.y] = pen(at, view.w);
        const inside = smooth(0.8, 1, (at - 0.18) / 0.68 * 2.5);
        out.w = lerp(4.5, 2, inside);
        out.l = lerp(1, 0.55, inside);
      },
    }];
  },

  bead({ view }) {
    const [x, y] = pen(smooth(0, 1, drawn), view.w);
    return { x, y, r: 6, alpha: drawn < 1 ? 1 : 0 };
  },

  draw(ctx, g) {
    g.strokeStyle = '#fff';
    g.lineCap = 'round';
    for (const line of strokes) {
      line.forEach((p, i) => {
        const from = line[Math.max(0, i - 1)];
        g.lineWidth = p.w;
        g.beginPath();
        g.moveTo(from.x, from.y);
        g.lineTo(p.x, p.y);
        g.stroke();
      });
    }
  },

  frame(ctx, t, dt) { if (ctx.presence > 0.9) drawn = Math.min(1, drawn + dt / DRAW); },
};
