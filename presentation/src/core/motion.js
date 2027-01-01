// One feel for everything that moves: critically damped springs, as in the app.
// They never overshoot, can be turned round at any moment and end without a tail.

/** A number that follows its target. Call `step` once a frame, or let `ctx.spring` do it. */
export class Spring {
  constructor(value = 0, { response = 0.45 } = {}) {
    this.value = value;
    this.target = value;
    this.velocity = 0;
    this.response = response;
  }

  to(target) { this.target = target; return this; }

  /** Goes there at once. */
  jump(value) { this.value = this.target = value; this.velocity = 0; return this; }

  get resting() { return this.value === this.target && this.velocity === 0; }

  step(dt) {
    const w = (2 * Math.PI) / this.response;
    const offset = this.value - this.target;
    const kick = (this.velocity + w * offset) * dt;
    const fade = Math.exp(-w * dt);
    this.value = this.target + (offset + kick) * fade;
    this.velocity = (this.velocity - w * kick) * fade;
    const small = 1e-4 * Math.max(1, Math.abs(this.target));
    if (Math.abs(this.value - this.target) < small && Math.abs(this.velocity) < small * 10) {
      this.jump(this.target);
    }
    return this.value;
  }
}

/** The way of such a spring from 0 to 1 over `t` from 0 to 1. */
export const settle = (t) => {
  if (t <= 0) return 0;
  if (t >= 1) return 1;
  const k = 7.5;
  return (1 - (1 + k * t) * Math.exp(-k * t)) / (1 - (1 + k) * Math.exp(-k));
};

export const clamp = (value, low = 0, high = 1) => Math.min(high, Math.max(low, value));
export const lerp = (a, b, t) => a + (b - a) * t;
export const smooth = (a, b, x) => {
  const t = clamp((x - a) / (b - a));
  return t * t * (3 - 2 * t);
};
