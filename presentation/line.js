// The line. One set of strands is on screen all the time; a scene only says
// where they should be, and they travel there. Nothing here knows about scenes.
const N = 160;       // points along a strand
const STRANDS = 10;
const still = matchMedia('(prefers-reduced-motion: reduce)');

const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const mix = (a, b, k) => a + (b - a) * k;
const smooth = (k) => k * k * (3 - 2 * k);
const ease = (k) => (k < 0.5 ? 4 * k * k * k : 1 - Math.pow(-2 * k + 2, 3) / 2);
const COLORS = {
  white: [255, 255, 255], dim: [150, 150, 158], blue: [127, 162, 255], green: [98, 210, 162], rose: [240, 143, 168],
  cyan: [92, 200, 217], gold: [227, 178, 90], violet: [183, 156, 255], orange: [255, 158, 122],
};

/** A strand along fn(k), k from 0 to 1, giving [x, y]. */
function strand(fn, { c = 'white', w = 4, a = 1, g = 1 } = {}) {
  const p = new Float32Array(N * 2);
  for (let i = 0; i < N; i++) {
    const [x, y] = fn(i / (N - 1));
    p[i * 2] = x; p[i * 2 + 1] = y;
  }
  return { p, c: COLORS[c], w, a, g };
}
const flat = (x0, x1, y, o) => strand((k) => [mix(x0, x1, k), y], o);

const Line = {
  canvas: document.getElementById('line'),
  now: null,       // the strands and the bead as drawn last
  from: null,      // where the journey began
  t0: 0, span: 1300,

  resize() {
    const d = Math.min(devicePixelRatio || 1, 2);
    this.W = innerWidth; this.H = innerHeight;
    this.canvas.width = this.W * d; this.canvas.height = this.H * d;
    this.ctx = this.canvas.getContext('2d');
    this.ctx.setTransform(d, 0, 0, d, 0, 0);
  },

  /** Starts a journey from what is on screen to whatever the next frames ask for. */
  depart(t, span = 1300) {
    this.from = this.now; this.t0 = t; this.span = still.matches ? 1 : span;
  },

  progress(t) { return this.from ? clamp((t - this.t0) / this.span) : 1; },

  /** Draws `want` ({strands, bead}), on its way there if a journey is under way. */
  draw(want, t) {
    const list = want.strands.slice(0, STRANDS);
    while (list.length < STRANDS) list.push({ ...list[0], a: 0 });
    const k = this.progress(t);
    let bead = want.bead || { x: this.W / 2, y: this.H / 2, r: 0 };
    let shown = list;
    if (k < 1) {
      shown = list.map((to, s) => {
        const from = this.from.strands[s];
        const p = new Float32Array(N * 2);
        for (let i = 0; i < N; i++) {
          const q = ease(clamp(k * 1.35 - (i / N) * 0.35)); // the left end leads
          p[i * 2] = mix(from.p[i * 2], to.p[i * 2], q);
          p[i * 2 + 1] = mix(from.p[i * 2 + 1], to.p[i * 2 + 1], q);
        }
        const q = ease(k);
        return { p, c: from.c.map((v, i) => mix(v, to.c[i], q)), w: mix(from.w, to.w, q), a: mix(from.a, to.a, q), g: mix(from.g, to.g, q) };
      });
      const q = ease(k), b = this.from.bead;
      bead = { x: mix(b.x, bead.x, q), y: mix(b.y, bead.y, q), r: mix(b.r, bead.r, q) };
    }
    this.now = { strands: shown, bead };
    const { ctx } = this;
    ctx.clearRect(0, 0, this.W, this.H);
    ctx.lineCap = ctx.lineJoin = 'round';
    for (let s = STRANDS - 1; s >= 0; s--) this.stroke(shown[s]);
    return smooth(clamp((k - 0.55) / 0.45));
  },

  stroke({ p, c, w, a, g }) {
    if (a < 0.01 || w < 0.05) return;
    const { ctx } = this;
    ctx.beginPath();
    ctx.moveTo(p[0], p[1]);
    for (let i = 1; i < N; i++) ctx.lineTo(p[i * 2], p[i * 2 + 1]);
    const rgb = c.map(Math.round).join();
    if (g > 0.02) {
      // Many faint layers, so that the light falls off without visible steps.
      const reach = 36 + w * 4, layers = 18;
      for (let j = layers; j > 0; j--) {
        ctx.lineWidth = w + reach * (j / layers) ** 1.7;
        ctx.strokeStyle = `rgba(${rgb},${a * g * (0.009 + 0.018 * (1 - j / layers))})`;
        ctx.stroke();
      }
    }
    ctx.lineWidth = w;
    ctx.strokeStyle = `rgba(${rgb},${a})`;
    ctx.stroke();
  },

  drawBead() {
    const { ctx, now: { bead: { x, y, r } } } = this;
    if (r < 0.5) return;
    const halo = ctx.createRadialGradient(x, y, r, x, y, r * 7);
    halo.addColorStop(0, 'rgba(255,255,255,.34)'); halo.addColorStop(0.35, 'rgba(255,255,255,.1)'); halo.addColorStop(1, 'rgba(255,255,255,0)');
    ctx.fillStyle = halo;
    ctx.beginPath(); ctx.arc(x, y, r * 7, 0, 7); ctx.fill();
    ctx.fillStyle = '#fff';
    ctx.beginPath(); ctx.arc(x, y, r, 0, 7); ctx.fill();
  },
};
