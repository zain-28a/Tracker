import { tr } from '../core/lang.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { Letters, Surface, stage } from './on-the-line.js';

const P = 5; // the letter that lets go
const DARK = 0.35, CROSS = 1.25; // seconds of black, then of light running across
const FALL = 3.3;

const surface = new Surface();
let word, wide, closed, place, descent;
let clock = 0, rate = 1, lit = false, rail = null;

/** When the light has run under `x`. */
const passes = (x, w) => DARK + CROSS * (clamp(x / w) * 0.72) ** (1 / 1.6);

function measure({ view, $ }) {
  place = stage(view);
  word.root.style.fontSize = `${place.size}px`;
  wide = word.measure('Discipline');
  const left = word.measure('Disciline');
  closed = [...left.slice(0, P), wide[P], ...left.slice(P)];
  const g = document.createElement('canvas').getContext('2d');
  g.font = `800 ${place.size}px Sora`;
  descent = g.measureText('p').actualBoundingBoxDescent * 1.12;
  $('.under').style.top = `${place.y + place.bar / 2 + place.size * 0.26}px`;
}

function show(ctx) {
  const { view } = ctx, shut = ctx.spring('shut').value;
  const top = place.y - place.bar / 2;
  // At first the foot of the p touches the line and holds the word up.
  const baseline = lerp(top - descent, top - place.gap, shut);
  word.root.style.height = `${place.y}px`;
  word.items.forEach((_, i) => {
    const x = view.cx + lerp(wide[i], closed[i], shut);
    word.show(i, x, baseline - surface.at((x + 40) / (view.w + 80)) / 2, place.size * 1.35, 1.12);
  });
}

function finish(ctx) {
  clock = 60;
  word.put(true);
  Object.assign(word.items[P], { up: false, low: 1 });
  ctx.spring('shut').jump(1);
}

export default {
  id: 'open',
  title: 'Disciline',
  beats: 2,
  html: `
    <h1 class="mark wordmark" role="img" aria-label="Disciline"></h1>
    <p class="lede under" data-beat="1">${tr('Discipline, drawn as one line.', 'الانضباط، مرسومًا في خطّ واحد.')}</p>
    <p class="note hint"><span class="keys">${tr('Arrow keys or scroll to move on', 'تابع بالأسهم أو بالتمرير')}</span><span class="touch">${tr('Swipe to move on', 'اسحب للمتابعة')}</span></p>`,

  mount(ctx) {
    word = new Letters(ctx.$('.mark'), 'Discipline');
    ctx.spring('shut', 0, { response: 0.85 });
    measure(ctx);
  },
  resize: measure,

  enter(ctx, { from, beat }) {
    const first = from === null;
    clock = 0;
    rate = first ? 1 : 1.6;
    lit = !first;
    surface.still();
    word.put(false);
    ctx.spring('shut').jump(0);
    if (beat > 0 || ctx.reduced) finish(ctx);
    // The first frame is black: the way through waits until the name is there.
    else if (first) {
      rail = document.getElementById('progress')
        .animate([{ opacity: 0 }, { opacity: 1 }], { delay: 4300, duration: 900, fill: 'backwards' });
    }
    ctx.$('.hint').classList.toggle('wanted', first);
    ctx.$('.hint').classList.remove('on');
    show(ctx);
  },

  beat(ctx, n) {
    if (n === 0) return;
    if (clock < 5) rate = 2.6; // someone in a hurry still sees how the name is made
    if (rail) rail.currentTime = Math.max(rail.currentTime ?? 0, 4300);
  },

  leave() { rail?.finish(); },

  strands(ctx) {
    const { view } = ctx, reach = view.w * 0.38;
    const run = lit ? 9 : Math.max(0, (clock - DARK) / CROSS) ** 1.6;
    const front = -40 + run * (view.w + 80) / 0.72;
    const bar = place.bar * lerp(0.74, 1, ctx.spring('shut').value);
    return [{
      at(u, out) {
        const x = lerp(-40, view.w + 40, u);
        out.x = Math.min(x, front);
        out.y = place.y;
        out.w = lerp(2, bar, smooth(0, reach, front - x)) + surface.at(u);
        out.l = run > 0 ? 1 : 0;
      },
    }];
  },

  frame(ctx, t, dt) {
    const { view } = ctx, d = dt * rate;
    clock += d;
    word.items.forEach((item, i) => {
      item.up = clock > passes(view.cx + wide[i], view.w) + 0.3 && !(i === P && clock > FALL);
    });
    if (clock > FALL + 0.36) ctx.spring('shut').to(1);
    word.step(d, (i, share) => surface.pour((view.cx + wide[i] + place.size * 0.3 + 40) / (view.w + 80), share * (share > 0 ? 1.1 : 0.12), place.bar));
    surface.step(d);
    if (clock > FALL + 1.6) ctx.$('.hint').classList.add('on');
    show(ctx);
  },
};
