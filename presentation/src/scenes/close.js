// The name on the line as at the opening, what the app is for, and where to get it.

import { tr } from '../core/lang.js';
import { lerp } from '../core/motion.js';
import { Letters, Surface, stage } from './on-the-line.js';

// Always the newest build: the workflow gives every release a file of this name.
const DOWNLOAD = 'https://github.com/zain-28a/disciline/releases/latest/download/Disciline-arm64.apk';

const surface = new Surface();
let word, wordX, place;

function measure({ view, $ }) {
  place = stage(view);
  place.y = view.h * (view.short ? 0.4 : view.tall ? 0.42 : 0.46);
  word.root.style.fontSize = `${place.size}px`;
  wordX = word.measure('Disciline');
  $('.last').style.top = `${place.y + place.bar / 2 + place.size * (view.short ? 0.16 : 0.24)}px`;
}

export default {
  id: 'close',
  title: tr('Get it', 'حمّله'),
  html: `
    <h2 class="mark wordmark" role="img" aria-label="Disciline"></h2>
    <div class="last">
      <p class="title" data-in="2">${tr('See where your days go.<br>Decide where they go next.', 'اعرف أين تمضي أيامك.<br>وقرّر أين تمضي القادمة.')}</p>
      <a class="btn" data-in="4" href="${DOWNLOAD}" target="_blank" rel="noopener">${tr('Download for Android', 'حمّله لأندرويد')}</a>
      <p class="note" data-in="5">${tr('The newest test build, for 64-bit phones. No account needed.', 'أحدث نسخة تجريبية، لهواتف 64-bit. بلا حساب.')}</p>
    </div>`,

  mount(ctx) {
    word = new Letters(ctx.$('.mark'), 'Disciline');
    ctx.spring('whole', 0, { response: 0.9 });
    measure(ctx);
  },
  resize: measure,

  enter(ctx) {
    surface.still();
    word.put(ctx.reduced);
    word.send(true, 0.045, 0.7);
    ctx.spring('whole').jump(0).to(1);
  },

  strands(ctx) {
    const { view } = ctx, whole = ctx.spring('whole').value;
    return [{
      at(u, out) {
        out.x = lerp(-40, view.w + 40, u);
        out.y = place.y;
        out.w = lerp(5, place.bar, whole) + surface.at(u);
      },
    }];
  },

  frame(ctx, t, dt) {
    const { view } = ctx;
    word.step(dt, (i, share) => surface.pour(
      (view.cx + wordX[i] + place.size * 0.25 + 40) / (view.w + 80), share * (share > 0 ? 0.3 : 0.1), place.bar));
    surface.step(dt);
    word.root.style.height = `${place.y}px`;
    word.items.forEach((_, i) => {
      const x = view.cx + wordX[i], wave = surface.at((x + 40) / (view.w + 80)) / 2;
      word.show(i, x, place.y - place.bar / 2 - place.gap - wave, place.size * 1.35, 1.12);
    });
  },
};
