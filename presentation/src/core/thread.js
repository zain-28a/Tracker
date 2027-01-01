// The thread: the one line of light that runs through the whole presentation.
//
// Each scene says where the line runs (its strands) and the thread carries it from
// one scene's shape to the next. A strand that a scene does not have grows out of
// the main one and goes back into it, so nothing ever appears from nowhere.

import { clamp, lerp, settle } from './motion.js';

const SAMPLES = 220;
const TRAVEL = 1.15; // seconds a change of shape takes
const SPREAD = 0.28; // of it, how much later the far end leaves
const OWN_LIGHT = [0, 0.12, 0.5, 0.8, 0.9]; // of each level of the glow, fine to wide
const WHITE = [255, 255, 255];

class Shape {
  constructor() {
    this.x = new Float32Array(SAMPLES);
    this.y = new Float32Array(SAMPLES);
    this.w = new Float32Array(SAMPLES);
    this.l = new Float32Array(SAMPLES);
    this.color = [255, 255, 255];
    this.glow = 1;
  }

  copy(other, light = 1) {
    this.x.set(other.x);
    this.y.set(other.y);
    this.w.set(other.w);
    for (let i = 0; i < SAMPLES; i++) this.l[i] = other.l[i] * light;
    this.color = [...other.color];
    this.glow = other.glow;
    return this;
  }

  read(strand) {
    const out = { x: 0, y: 0, w: 2, l: 1 };
    const alpha = strand.alpha ?? 1;
    for (let i = 0; i < SAMPLES; i++) {
      out.w = strand.width ?? 4;
      out.l = 1;
      strand.at(i / (SAMPLES - 1), out);
      this.x[i] = out.x;
      this.y[i] = out.y;
      this.w[i] = Math.max(0, out.w);
      this.l[i] = clamp(out.l * alpha);
    }
    this.color = strand.color ?? WHITE;
    this.glow = strand.glow ?? 1;
    return this;
  }

  /** Where the line is at `x`, between the two samples beside it. */
  heightAt(x) {
    let near = 0;
    for (let i = 1; i < SAMPLES; i++) if (Math.abs(this.x[i] - x) < Math.abs(this.x[near] - x)) near = i;
    const next = clamp(near + (x > this.x[near] === this.x[SAMPLES - 1] > this.x[0] ? 1 : -1), 0, SAMPLES - 1);
    const width = this.x[next] - this.x[near];
    return width ? lerp(this.y[near], this.y[next], clamp((x - this.x[near]) / width)) : this.y[near];
  }

  mix(a, b, progressAt) {
    for (let i = 0; i < SAMPLES; i++) {
      const p = progressAt(i / (SAMPLES - 1));
      this.x[i] = lerp(a.x[i], b.x[i], p);
      this.y[i] = lerp(a.y[i], b.y[i], p);
      this.w[i] = lerp(a.w[i], b.w[i], p);
      this.l[i] = lerp(a.l[i], b.l[i], p);
    }
    const p = progressAt(0.5);
    this.color = a.color.map((c, i) => lerp(c, b.color[i], p));
    this.glow = lerp(a.glow, b.glow, p);
    return this;
  }
}

export class Thread {
  constructor(canvas) {
    this.canvas = canvas;
    this.g = canvas.getContext('2d', { alpha: false });
    this.shown = new Map();
    this.from = null;
    this.bead = { x: 0, y: 0, r: 0, glow: 1, alpha: 0 };
    this.fromBead = { ...this.bead };
    this.elapsed = Infinity;
    this.forward = true;
    this.mips = [0, 1, 2, 3, 4, 5].map(() => {
      const c = document.createElement('canvas');
      return { c, g: c.getContext('2d') };
    });
  }

  resize(w, h, dpr) {
    const { w: oldW, h: oldH } = this;
    Object.assign(this, { w, h, dpr });
    this.canvas.width = Math.round(w * dpr);
    this.canvas.height = Math.round(h * dpr);
    this.mips.forEach((mip, i) => {
      mip.c.width = Math.max(1, Math.ceil(w / 2 ** (i + 1)));
      mip.c.height = Math.max(1, Math.ceil(h / 2 ** (i + 1)));
    });
    if (!oldW) return;
    // A turn of the screen in the middle of a change keeps the old shape in view.
    for (const shape of this.from?.values() ?? []) {
      for (let i = 0; i < SAMPLES; i++) {
        shape.x[i] *= w / oldW;
        shape.y[i] *= h / oldH;
      }
    }
  }

  /** From what is on screen now to whatever the scene says from here on. */
  depart({ forward = true, instant = false } = {}) {
    this.from = new Map([...this.shown].map(([id, shape]) => [id, new Shape().copy(shape)]));
    this.fromBead = { ...this.bead };
    this.forward = forward;
    this.elapsed = instant ? Infinity : 0;
  }

  /** How far the change of scene is, 0 to 1. */
  get progress() { return settle(this.elapsed / TRAVEL); }

  step(dt, strands, bead) {
    this.elapsed += dt;
    const time = this.elapsed / TRAVEL;
    const moving = time < 1 && this.from?.size > 0;
    const at = (u) => settle((time - SPREAD * (this.forward ? u : 1 - u)) / (1 - SPREAD));
    const next = new Map();
    const main = new Shape().read(strands[0]);
    for (const strand of strands) {
      const id = strand.id ?? 'main';
      const goal = strand === strands[0] ? main : new Shape().read(strand);
      if (!moving) { next.set(id, goal); continue; }
      const origin = this.from.get(id) ?? this._stem(this.from.get('main'), goal);
      next.set(id, new Shape().mix(origin, goal, at));
    }
    if (moving) {
      for (const [id, shape] of this.from) {
        if (next.has(id)) continue;
        next.set(id, new Shape().mix(shape, this._stem(main, shape), at));
      }
    }
    this.shown = next;

    const goal = bead ?? { ...this.fromBead, alpha: 0 };
    const p = moving || time < 1 ? settle(time) : 1;
    for (const key of ['x', 'y', 'r', 'glow', 'alpha']) {
      const value = goal[key] ?? { r: 9, glow: 1, alpha: 1 }[key];
      // One that was out of sight lights up where it is wanted.
      const start = this.fromBead.alpha < 0.02 && key !== 'alpha' ? value : this.fromBead[key];
      this.bead[key] = lerp(start, value, p);
    }
    // While the line bends the bead rides on it, as far above or below as it was and will be.
    if (moving && goal.alpha !== 0) {
      const after = goal.y - main.heightAt(goal.x);
      const before = this.fromBead.alpha < 0.02 ? after
        : this.fromBead.y - this.from.get('main').heightAt(this.fromBead.x);
      this.bead.y = next.get('main').heightAt(this.bead.x) + lerp(before, after, p);
    }
  }

  /** `main` with no light, in the colour of a strand that leaves or enters it. */
  _stem(main, strand) {
    const stem = new Shape().copy(main, 0);
    stem.color = strand.color;
    return stem;
  }

  paint() {
    const { g, w, h, dpr } = this;
    g.setTransform(1, 0, 0, 1, 0, 0);
    g.globalCompositeOperation = 'source-over';
    g.fillStyle = '#000';
    g.fillRect(0, 0, this.canvas.width, this.canvas.height);

    // The light around the line: drawn small, made smaller and spread out again.
    const first = this.mips[0];
    first.g.setTransform(1, 0, 0, 1, 0, 0);
    first.g.globalCompositeOperation = 'source-over';
    first.g.fillStyle = '#000';
    first.g.fillRect(0, 0, first.c.width, first.c.height);
    first.g.setTransform(0.5, 0, 0, 0.5, 0, 0);
    this._strands(first.g, true);
    this._bead(first.g, 1.5);
    for (let i = 1; i < this.mips.length; i++) {
      const { c, g: small } = this.mips[i];
      small.globalCompositeOperation = 'copy';
      small.imageSmoothingQuality = 'medium';
      small.drawImage(this.mips[i - 1].c, 0, 0, c.width, c.height);
    }
    for (let i = this.mips.length - 2; i >= 0; i--) {
      const { c, g: large } = this.mips[i];
      large.setTransform(1, 0, 0, 1, 0, 0);
      large.imageSmoothingQuality = 'high';
      // The finest levels would show their pixels: they give way to the soft ones.
      large.globalCompositeOperation = 'source-over';
      large.globalAlpha = 1 - OWN_LIGHT[i];
      large.fillStyle = '#000';
      large.fillRect(0, 0, c.width, c.height);
      large.globalCompositeOperation = 'lighter';
      large.globalAlpha = 1;
      large.drawImage(this.mips[i + 1].c, 0, 0, c.width, c.height);
    }
    g.imageSmoothingQuality = 'high';
    g.globalCompositeOperation = 'lighter';
    g.globalAlpha = 0.85;
    g.drawImage(first.c, 0, 0, this.canvas.width, this.canvas.height);
    g.globalAlpha = 1;

    g.setTransform(dpr, 0, 0, dpr, 0, 0);
    this._strands(g, false);
    this._bead(g, 1);
    g.globalCompositeOperation = 'source-over';
  }

  _strands(g, forGlow) {
    g.globalCompositeOperation = 'lighten';
    g.lineCap = 'round';
    g.lineJoin = 'round';
    for (const { x, y, w, l, color, glow } of this.shown.values()) {
      const gain = forGlow ? glow : 1;
      if (gain <= 0.01) continue;
      let i = 0;
      while (i < SAMPLES - 1) {
        const width = Math.round((w[i] + w[i + 1]) * 2) / 4;
        const light = Math.round((l[i] + l[i + 1]) * 32) / 64;
        g.beginPath();
        g.moveTo(x[i], y[i]);
        let j = i;
        do {
          j++;
          g.lineTo(x[j], y[j]);
        } while (
          j < SAMPLES - 1 &&
          Math.round((w[j] + w[j + 1]) * 2) / 4 === width &&
          Math.round((l[j] + l[j + 1]) * 32) / 64 === light
        );
        if (width > 0 && light > 0) {
          const k = Math.min(1, light * gain);
          g.lineWidth = width * (forGlow ? 1.25 : 1);
          g.strokeStyle = `rgb(${color[0] * k},${color[1] * k},${color[2] * k})`;
          g.stroke();
        }
        i = j;
      }
    }
  }

  _bead(g, scale) {
    const { x, y, r, alpha, glow } = this.bead;
    if (alpha < 0.01 || r < 0.1) return;
    g.globalCompositeOperation = 'source-over';
    g.globalAlpha = alpha * (scale > 1 ? Math.min(1, glow) : 1);
    g.fillStyle = '#fff';
    g.beginPath();
    g.arc(x, y, r * scale, 0, Math.PI * 2);
    g.fill();
    g.globalAlpha = 1;
  }
}

/** A strand that runs straight across the screen at `y`. */
export const straight = (view, y, more = {}) => ({
  at(u, out) {
    out.x = lerp(-40, view.w + 40, u);
    out.y = y;
  },
  ...more,
});
