import { tr } from '../core/lang.js';
import { capsule, COLORS } from '../core/draw.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { arrowSteps, draggable, phoneHtml } from '../core/parts.js';

// Places in the picture of the app, 390 by 844. They are the same in both languages.
const PICTURE = { w: 390, h: 844, strip: 104, now: 184 };
const LOGGED = [[56.5, 66.5, COLORS.green], [84.5, 116, COLORS.blue], [147.5, 163.5, COLORS.blue]];

// The demonstration on entry: [seconds after it, side]. English, then Arabic, then both.
const DEMO = [[1.5, 'ar'], [3.9, 'both']];

let place = {};
let demo = null; // { since, next } while it runs

/** Where the divider stands for a side. English lies left of it, Arabic right. */
const stop = (view, side) => ({ en: view.w + 2, ar: -2, both: view.cx })[side];

function move(ctx, x, response) {
  const divider = ctx.spring('divider');
  divider.response = response;
  divider.to(clamp(x, -2, ctx.view.w + 2));
  place.side = null;
}

function show(ctx, side, response) {
  move(ctx, stop(ctx.view, side), response);
  place.side = side;
}

/** It never rests on a headline: past the phone it goes on to the end. */
function letGo(ctx, response) {
  const { target } = ctx.spring('divider');
  if (target > place.left + place.width) show(ctx, 'en', response);
  else if (target < place.left) show(ctx, 'ar', response);
  else if (Math.abs(target - ctx.view.cx) < 14) show(ctx, 'both', response);
}

export default {
  id: 'languages',
  title: tr('Two languages', 'لغتان'),
  html: `
    <h2 class="display words" data-in="0">
      <span class="tongue en"><span class="first">The words<br>change<br>direction.</span>
        <span class="second">Time<br>does not.</span></span>
      <span class="tongue ar" lang="ar" dir="rtl"><span class="first">الكلمات<br>تغيّر<br>اتجاهها،</span>
        <span class="second">أمّا الزمن<br>فلا.</span></span>
    </h2>
    <div class="device" data-in="1">${phoneHtml(`
      <img src="assets/screens/today-en.webp" alt="The Today screen in English" draggable="false">
      <img class="ar" src="assets/screens/today-ar.webp" alt="The same screen in Arabic: text and rows are turned round, the day and the chart are not" draggable="false">`)}
    </div>
    <div class="turn" data-in="3">
      <span class="divider" aria-hidden="true"></span>
      <div class="grip" role="group" aria-label="Language">
        <button type="button" data-side="en">English</button>
        <span class="handle" role="slider" tabindex="0" aria-label="Divider between English and Arabic"
          aria-valuemin="0" aria-valuemax="100"></span>
        <button type="button" data-side="ar" lang="ar">العربية</button>
      </div>
    </div>`,

  mount(ctx) {
    const grip = ctx.$('.grip'), handle = ctx.$('.handle');
    let from = 0, offset = 0, moved = false;
    draggable(grip, {
      onStart({ x }) {
        const box = grip.getBoundingClientRect();
        demo = null;
        from = x;
        offset = box.left + box.width / 2 - x;
        moved = false;
        handle.focus({ preventScroll: true });
      },
      onMove({ x }) {
        moved ||= Math.abs(x - from) > 5;
        // Near an edge the grip has to stop, the divider goes on under the finger.
        if (moved) move(ctx, x + offset * clamp(Math.min(x, ctx.view.w - x) / 120), 0.16);
      },
      onEnd({ x, y }) {
        if (moved) return letGo(ctx, 0.6);
        // The drag holds the pointer, so a tap has to find its button itself.
        const button = document.elementFromPoint(x, y)?.closest('[data-side]');
        if (button) show(ctx, button.dataset.side, 1.1);
      },
    });
    for (const button of ctx.$$('[data-side]')) {
      button.addEventListener('click', (event) => {
        if (event.detail) return; // a pointer, answered above
        demo = null;
        show(ctx, button.dataset.side, 1.1);
      });
    }
    arrowSteps(handle, (by) => {
      demo = null;
      const { left, width } = place, { target } = ctx.spring('divider');
      move(ctx, clamp(target, left - 1, left + width + 1) + by * width / 8, 0.4);
      letGo(ctx, 0.8);
    });
    this.resize(ctx);
  },

  resize(ctx) {
    const { w, h, cx, short, tall, side, foot } = ctx.view;
    const width = tall ? Math.min(w * 0.74, h * 0.4) : short ? h * 0.6 : Math.min(w * 0.3, h * 0.445);
    const scale = width / PICTURE.w, left = cx - width / 2;
    const above = Math.max(short ? 14 : 28, h * 0.05);
    let line, size, gap;
    if (tall) {
      // Both sentences stand over the phone, on either side of the divider.
      size = Math.min((w / 2 - side - 10) / 4.5, h * 0.06);
      gap = size * 0.4;
      line = Math.round(above + size * 5.4 + gap + h * 0.035 + PICTURE.strip * scale);
    } else {
      line = Math.round(h * 0.42);
      gap = Math.max(12, h * 0.034);
      size = Math.min((left - side - w * 0.03) / 4.5, (line - above - gap) / 3.24);
    }
    place = { line, left, width, scale, side: place.side };
    const { style } = ctx.element;
    const lengths = {
      line, gap, size, above, left, 'phone-top': line - PICTURE.strip * scale, 'phone-h': PICTURE.h * scale, floor: h - foot,
    };
    for (const [name, value] of Object.entries(lengths)) style.setProperty(`--${name}`, `${value}px`);
    style.setProperty('--scale', scale);
    ctx.element.classList.toggle('stacked', tall);
    ctx.spring('divider').jump(stop(ctx.view, place.side ?? 'both'));
  },

  enter(ctx, { forward }) {
    const shows = forward && !ctx.reduced;
    demo = shows ? { since: 0, next: 0 } : null;
    place.side = shows ? 'en' : 'both';
    ctx.spring('divider').jump(stop(ctx.view, place.side));
  },

  strands: ({ view }) => [{
    at(u, out) {
      out.x = lerp(-40, view.w + 40, u);
      out.y = place.line;
      const past = clamp((place.left + PICTURE.now * place.scale - out.x) / 6);
      out.w = lerp(2, 5, past);
      out.l = lerp(0.5, 1, past);
    },
  }],

  bead: () => ({ x: place.left + PICTURE.now * place.scale, y: place.line, r: Math.max(6, 8 * place.scale) }),

  draw(ctx, g) {
    const { line, left, scale } = place;
    const landed = smooth(0.6, 1, ctx.presence); // they wait for the line to arrive
    for (const [from, to, color] of LOGGED) {
      capsule(g, left + from * scale, left + to * scale, line, 10 * scale, color, landed);
    }
  },

  frame(ctx, t, dt) {
    if (demo) {
      demo.since += dt;
      const [at, side] = DEMO[demo.next];
      if (demo.since > at) {
        show(ctx, side, 1.9);
        if (++demo.next === DEMO.length) demo = null;
      }
    }
    const { w, side } = ctx.view, x = ctx.spring('divider').value;
    const grip = ctx.$('.grip'), handle = ctx.$('.handle'), half = grip.offsetWidth / 2;
    ctx.element.style.setProperty('--x', `${x}px`);
    ctx.element.style.setProperty('--grip', `${clamp(x, side + half, w - side - half)}px`);
    const share = Math.round(clamp((x - place.left) / place.width) * 100);
    const shows = share > 90 ? 'en' : share < 10 ? 'ar' : 'both';
    grip.dataset.shows = shows;
    handle.ariaValueNow = share;
    handle.ariaValueText = { en: 'English', ar: 'Arabic', both: `English ${share}%, Arabic ${100 - share}%` }[shows];
  },
};
