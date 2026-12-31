// What the opening and the end share: the glowing bar of the logo, letters that rise out
// of it and fall back into it, and the wave their light makes in it.

import { lerp } from '../core/motion.js';

/** Where the word stands and how thick the line under it is. The same in both scenes. */
export function stage({ w, h, mobile }) {
  const size = Math.min(w * (mobile ? 0.182 : 0.158), h * 0.3);
  return { size, y: h * 0.56, bar: size * 0.15, gap: size * 0.075 };
}

const COUNT = 220, SPEED = 130; // samples of the line, and how many of them a wave passes in a second

/** The line as water: light poured in at one place runs out to both ends and leaves the screen. */
export class Surface {
  height = new Float32Array(COUNT);
  speed = new Float32Array(COUNT);

  /** `amount` 1 raises the line by about its own thickness, `bar`. */
  pour(u, amount, bar) {
    const spread = 5, volume = amount * bar * 45 / (spread * 2.5);
    for (let i = 0; i < COUNT; i++) {
      this.height[i] += volume * Math.exp(-(((i - u * (COUNT - 1)) / spread) ** 2) / 2);
    }
  }

  step(dt) {
    const { height: h, speed: v } = this, steps = Math.ceil(dt * 240), d = dt / steps;
    for (let n = 0; n < steps; n++) {
      for (let i = 1; i < COUNT - 1; i++) v[i] += SPEED ** 2 * (h[i - 1] - 2 * h[i] + h[i + 1]) * d;
      for (let i = 1; i < COUNT - 1; i++) h[i] += v[i] * d;
      h[0] = lerp(h[0], h[1], SPEED * d);
      h[COUNT - 1] = lerp(h[COUNT - 1], h[COUNT - 2], SPEED * d);
    }
  }

  at(u) { return this.height[Math.round(Math.min(1, Math.max(0, u)) * (COUNT - 1))]; }

  still() { this.height.fill(0); this.speed.fill(0); }
}

/** Letters over the line, each on its own. `root` ends at the line, so what is lower is in it. */
export class Letters {
  constructor(root, text) {
    this.root = root;
    root.innerHTML = `<span class="probe" aria-hidden="true"></span>${[...text].map((c) => `<i aria-hidden="true">${c}</i>`).join('')}`;
    this.probe = root.firstElementChild;
    this.items = [...root.querySelectorAll('i')].map((element) => ({ element, low: 1, speed: 0, up: false, wait: 0 }));
  }

  /** The left edge of each letter of `text` as the browser itself sets it, kerning included, from the middle. */
  measure(text) {
    this.probe.innerHTML = `${text}<b></b>`;
    const node = this.probe.firstChild, range = document.createRange();
    const box = this.probe.getBoundingClientRect();
    this.baseline = this.probe.lastElementChild.getBoundingClientRect().bottom - box.top;
    return [...text].map((_, i) => {
      range.setStart(node, i);
      range.setEnd(node, i + 1);
      return range.getBoundingClientRect().left - box.left - box.width / 2;
    });
  }

  send(up, stagger = 0.045, wait = 0) {
    this.items.forEach((item, i) => { if (item.up !== up) Object.assign(item, { up, wait: wait + i * stagger }); });
  }

  put(up) { for (const item of this.items) Object.assign(item, { up, low: up ? 0 : 1, speed: 0, wait: 0 }); }

  /** Up is a spring, down is a fall. `onPour(i, share)` tells what went into the line. */
  step(dt, onPour) {
    this.items.forEach((item, i) => {
      if ((item.wait -= dt) > 0) return;
      const before = item.low;
      if (item.up) {
        const k = 2 * Math.PI / 0.75, kick = (item.speed + k * item.low) * dt, fade = Math.exp(-k * dt);
        item.low = (item.low + kick) * fade;
        item.speed = (item.speed - k * kick) * fade;
      } else if (item.low < 1) {
        item.speed += 9 * dt;
        item.low = Math.min(1, item.low + item.speed * dt);
      } else item.speed = 0;
      if (item.low !== before) onPour?.(i, item.low - before);
    });
  }

  /** `depth`: how far down a letter is out of sight. */
  show(i, x, y, depth, stretch = 1) {
    const { element, low } = this.items[i];
    element.style.visibility = low >= 0.999 ? 'hidden' : 'visible';
    element.style.transformOrigin = `0 ${this.baseline}px`;
    element.style.transform = `translate(${x}px, ${y - this.baseline + low * depth}px) scaleY(${stretch})`;
  }
}
