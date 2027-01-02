// A walk through pictures of the app. The line runs through the phone at the very row that is
// being spoken of, out of it as a bead, and under the words. The phone moves, the line stays.

import { screen } from '../core/lang.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { phoneHtml } from '../core/parts.js';

/**
 * A scene of `steps`: [{ screen, row, says, more }], one a beat. `row` is how far down the picture
 * the line meets it, 0 to 1. `side`: where the phone stands, 'left' or 'right'.
 */
export function walk({ id, title, side, steps }) {
  const place = { x: 0, top: 0, w: 0, h: 0, line: 0 };
  const sign = side === 'left' ? 1 : -1;

  return {
    id,
    title,
    beats: steps.length,
    html: `
      <div class="walk-window" data-in="1">${phoneHtml(steps.map(({ screen: file }) => `<img src="${screen(file)}" alt="" draggable="false">`).join(''))}</div>
      ${steps.map(({ says, more }, i) => `<div class="walk-words" data-beat="${i}-${i}"><h2 class="title">${says}</h2><p class="lede">${more}</p></div>`).join('')}`,

    mount(ctx) {
      ctx.element.classList.add('walk');
      ctx.spring('row', steps[0].row, { response: 0.7 });
      steps.forEach((_, i) => ctx.spring(`screen${i}`, i ? 0 : 1, { response: 0.55 }));
      this.resize(ctx);
    },

    resize({ view, element }) {
      const { w, h, foot, tall, short } = view;
      place.h = tall ? h * 0.6 : short ? h * 1.25 : h - foot - 60;
      place.w = place.h * 390 / 844;
      place.x = tall ? w / 2 : side === 'left' ? w * 0.27 : w * 0.73;
      place.top = tall ? h - foot - 12 - place.h : short ? 16 : 30;
      place.line = place.top + place.h * 0.5 * (short ? 0.8 : 1);
      const edge = place.w / 2 + Math.max(36, w * 0.045);
      for (const [name, value] of Object.entries({
        h: place.h, x: place.x - place.w / 2, line: place.line,
        from: sign > 0 ? place.x + edge : view.side, to: sign > 0 ? view.side : w - place.x + edge,
      })) element.style.setProperty(`--walk-${name}`, `${value}px`);
      element.classList.toggle('tall', tall);
    },

    enter(ctx, { beat }) {
      ctx.spring('row').jump(steps[beat].row);
      steps.forEach((_, i) => ctx.spring(`screen${i}`).jump(i === beat ? 1 : 0));
    },

    beat(ctx, n) {
      ctx.spring('row').to(steps[n].row);
      steps.forEach((_, i) => ctx.spring(`screen${i}`).to(i === n ? 1 : 0));
    },

    strands({ view }) {
      const edge = place.x + sign * place.w / 2;
      return [{
        at(u, out) {
          out.x = lerp(-40, view.w + 40, u);
          out.y = place.line;
          // Bright where it has been, thin under the words.
          const past = sign > 0 ? 1 - smooth(edge - 4, edge + 4, out.x) : smooth(edge - 4, edge + 4, out.x);
          out.w = lerp(1.5, 5, view.tall ? 1 : past);
          out.l = lerp(0.4, 1, view.tall ? 1 : past);
        },
      }];
    },

    bead: () => ({ x: place.x + sign * (place.w / 2 + 16), y: place.line, r: 9 }),

    frame(ctx) {
      const phone = ctx.$('.phone');
      // Never so far that the phone leaves its window or, on a tall screen, reaches the words.
      const shift = clamp(place.line - place.top - ctx.spring('row').value * place.h, -place.h * (ctx.view.tall ? 0.02 : 0.32), place.h * 0.32);
      phone.style.transform = `translateY(${place.top + shift}px)`;
      ctx.$$('.phone img').forEach((img, i) => { img.style.opacity = ctx.spring(`screen${i}`).value; });
    },
  };
}
