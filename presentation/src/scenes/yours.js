// Two devices, each with a line of its own. The network joins them or it does not;
// neither ever waits for it. In the end they are one line again.

import { tr } from '../core/lang.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { capsule, label, COLORS, rgb } from '../core/draw.js';
import { segmented, segmentedHtml } from '../core/parts.js';

const KINDS = [
  [tr('Study', 'الدراسة'), COLORS.blue, 60], [tr('Run', 'الجري'), COLORS.green, 40], [tr('Reading', 'القراءة'), COLORS.amber, 20], [tr('Walk', 'المشي'), COLORS.coral, 40],
];
const SIDES = ['phone', 'laptop'];
const KEPT = 12; // entries remembered; older ones are off the screen by then
const other = (side) => (side === 'phone' ? 'laptop' : 'phone');

const time = (min) => {
  const h = Math.floor(min / 60), m = min % 60;
  return [h && `${h} ${tr('h', 'س')}`, m && `${m} ${tr('min', 'د')}`].filter(Boolean).join(' ');
};

let entries, now, online, conflict, queue, control;

/** Where things stand for this size of screen. */
function plan({ w, h, side, short }) {
  const stacked = w < 820;
  const phone = clamp(h * 0.1, 40, 108), laptop = phone * 0.7;
  return {
    stacked, phone, laptop,
    now: stacked ? w - side - laptop * 0.85 : Math.min(w * 0.76, w - side - 268),
    slot: clamp(w * 0.105, 96, 200),
    thick: short || w < 720 ? 18 : 24,
    size: w < 720 || short ? 13 : 16,
    middle: h * (short ? 0.56 : stacked ? 0.51 : 0.48),
    joined: (phone + laptop) / 4 + 14,
    apart: h * (short ? 0.13 : 0.11),
    fork: w * 0.24,
  };
}

const calm = (ctx) => ctx.spring('calm', 0, { response: 0.9 });
const belly = (ctx) => ctx.spring('belly', 0, { response: 0.6 });
const ends = (ctx) => ctx.spring('ends', 0, { response: 0.75 });
const clock = (ctx) => ctx.spring('clock', 0, { response: 0.6 });
const link = (ctx) => ctx.spring('link', 1, { response: 0.4 });
const part = (ctx, entry, name, start, response = 0.6) => ctx.spring(`${entry.n % KEPT}-${name}`, start, { response });

const middle = (ctx, p) => lerp(p.middle, ctx.view.h * 0.62, calm(ctx).value);

/** The height of a device's line at `x`. Their past is one line; it parts on the way to now. */
function lineY(ctx, p, side, x) {
  const half = lerp(belly(ctx).value, ends(ctx).value, smooth(p.now - p.slot * 0.6, p.now - 8, x));
  return middle(ctx, p) + (side === 'phone' ? -1 : 1) * half * smooth(0, p.fork, x);
}

const later = (seconds, act) => queue.push({ in: seconds, act });

function add(ctx, sides, n = ++now) {
  const [name, color, min] = KINDS[((n % KINDS.length) + KINDS.length) % KINDS.length];
  const entry = { n: n + KEPT * 100, at: n, name, color, phone: null, laptop: null, lost: 0 };
  for (const side of SIDES) {
    const has = sides.includes(side);
    entry[side] = has ? min : null;
    part(ctx, entry, side).jump(has ? 1 : 0);
    part(ctx, entry, `${side}-min`).jump(min);
  }
  part(ctx, entry, 'aside').jump(0);
  part(ctx, entry, 'below').jump(sides.includes('phone') ? 0 : 1);
  entries.push(entry);
  if (entries.length > KEPT) entries.shift();
}

function log(ctx, side) {
  add(ctx, [side]);
  clock(ctx).to(now);
}

const differs = (entry) => entry.phone && entry.laptop && entry.phone !== entry.laptop;

function change(ctx) {
  const entry = conflict;
  if (!entry || differs(entry)) return;
  entry.phone *= 1.5;
  entry.laptop *= 0.75;
  entry.lost = 0;
  part(ctx, entry, 'aside').jump(0);
  say(ctx, tr('Changed on both.', 'تغيّر على الجهازين.'));
}

/** The rule: what one side lacks is taken over; changed on both, the later one holds. */
function settleEntry(ctx, entry) {
  if (differs(entry)) {
    for (const old of entries) if (old.lost) { old.lost = 0; }
    entry.lost = entry.phone;
    entry.phone = entry.laptop;
    part(ctx, entry, 'aside', 0, 0.9).jump(0).to(1);
    say(ctx, tr('The later change wins.', 'التغيير الأحدث يفوز.'));
    return;
  }
  const side = SIDES.find((s) => entry[s] === null);
  if (!side) return;
  entry[side] = entry[other(side)];
  part(ctx, entry, `${side}-min`).jump(entry[side]);
}

function sync(ctx) {
  const waiting = entries.filter((e) => !e.phone || !e.laptop || differs(e));
  if (!waiting.length) return;
  // The lines come close enough to touch, hand over, and part again.
  const p = plan(ctx.view);
  if (ctx.beat === 0) {
    belly(ctx).to(p.thick / 2 + 3);
    later(0.95 + waiting.length * 0.12, () => belly(ctx).to(p.joined));
  }
  waiting.forEach((entry, i) => later(0.4 + i * 0.12, () => settleEntry(ctx, entry)));
}

function connect(ctx, on) {
  online = on;
  control.set(on ? 'on' : 'off', { silent: true });
  const p = plan(ctx.view);
  link(ctx).to(on ? 1 : 0);
  belly(ctx).to(on ? p.joined : p.apart);
  ends(ctx).to(on ? p.joined : p.apart);
  conflict = on ? null : entries.findLast((e) => e.phone && e.laptop) ?? null;
  say(ctx, on ? tr('Both hold the same.', 'الجهازان متطابقان.') : tr('No network. Nothing waits.', 'لا شبكة. ولا شيء ينتظر.'));
}

function say(ctx, text) { ctx.$('.state').textContent = text; }

/** Whatever the audience does ends the demonstration and what it had planned. */
function act(ctx, what) {
  queue = [];
  what();
  if (online) sync(ctx);
}

function rest(ctx, jump) {
  const p = plan(ctx.view);
  const half = ctx.beat === 1 ? 0 : online ? p.joined : p.apart;
  for (const spring of [belly(ctx), ends(ctx)]) jump ? spring.jump(half) : spring.to(half);
}

function drawEntry(ctx, g, p, entry) {
  const quiet = 1 - calm(ctx).value;
  const right = p.now - 16 - (clock(ctx).value - entry.at + 0.1) * p.slot;
  const length = (min) => Math.max(p.thick, (min / 60) * p.slot * 0.5);
  const left = right - length(90);
  if (right < -p.slot) return;
  // It comes out of now, as a running timer does.
  const end = p.now - 14;
  if (left > end - p.thick) return;
  const seen = smooth(p.fork * 0.55, p.fork, left) * smooth(end, end - p.slot * 0.4, left) * quiet;

  const aside = part(ctx, entry, 'aside').value;
  const top = lineY(ctx, p, 'phone', left);
  if (entry.lost && aside > 0.01) {
    const y = top - aside * (p.thick * 1.5 + p.size * 2.9), r = p.thick / 2;
    g.save();
    g.globalAlpha *= quiet;
    g.strokeStyle = entry.color;
    g.lineWidth = 1.5;
    g.beginPath();
    g.roundRect(left, y - r, length(entry.lost), p.thick, r);
    g.stroke();
    label(g, time(entry.lost), left, y - r - p.size * 2.1, { size: p.size, alpha: aside * seen });
    label(g, tr('Kept for 30 days', 'تُحفظ 30 يومًا'), left, y - r - p.size * 0.85, { size: p.size, weight: 450, color: COLORS.muted, alpha: aside * seen });
    g.restore();
  }

  for (const side of SIDES) {
    const has = part(ctx, entry, side).to(entry[side] ? 1 : 0).value;
    if (has < 0.01) continue;
    const width = length(part(ctx, entry, `${side}-min`).to(entry[side] ?? 0).value);
    const x1 = Math.min(end, left + width), mid = (left + x1) / 2;
    if (x1 - left < p.thick) continue;
    const at = (x) => lerp(lineY(ctx, p, other(side), x), lineY(ctx, p, side, x), has);
    g.save();
    g.translate(mid, at(mid));
    g.rotate(Math.atan2(at(x1) - at(left), x1 - left));
    capsule(g, left - mid, x1 - mid, 0, p.thick, entry.color);
    g.restore();
  }

  const two = differs(entry);
  const words = (min, note, y, alpha) => {
    label(g, entry.name, left, y, { size: p.size, alpha });
    label(g, time(min) + note, left, y + p.size * 1.25, { size: p.size, weight: 450, color: COLORS.muted, alpha });
  };
  const above = part(ctx, entry, 'phone').value;
  words(entry.phone ?? entry.laptop, two ? ', earlier' : '', top - p.thick / 2 - p.size * 2.1, seen * above);
  const below = part(ctx, entry, 'below').to(two || !entry.phone ? 1 : 0).value;
  if (entry.laptop) {
    words(entry.laptop, two ? tr(', later', '، الأحدث') : '', lineY(ctx, p, 'laptop', left) + p.thick / 2 + p.size * 0.95, seen * below);
  }
}

function drawDevices(ctx, g, p) {
  const alpha = 1 - calm(ctx).value;
  if (alpha < 0.01) return;
  const x = p.now, y1 = lineY(ctx, p, 'phone', x), y2 = lineY(ctx, p, 'laptop', x);
  const w1 = p.phone * 0.5, w2 = p.laptop * 1.5;
  g.save();
  g.globalAlpha *= alpha;
  g.strokeStyle = '#8a8a92';
  g.lineWidth = 1.25;
  g.beginPath();
  g.roundRect(x - w1 / 2, y1 - p.phone / 2, w1, p.phone, w1 * 0.2);
  g.roundRect(x - w2 / 2, y2 - p.laptop / 2, w2, p.laptop, 5);
  g.moveTo(x - w2 / 2 - 9, y2 + p.laptop / 2 + 5);
  g.lineTo(x + w2 / 2 + 9, y2 + p.laptop / 2 + 5);
  g.stroke();
  // The connection. Cut, its two ends draw back.
  const from = y1 + p.phone / 2 + 5, to = y2 - p.laptop / 2 - 5;
  const reach = ((to - from) / 2) * lerp(0.42, 1, link(ctx).value);
  g.strokeStyle = '#fff';
  g.lineWidth = 2;
  g.lineCap = 'round';
  g.beginPath();
  g.moveTo(x, from); g.lineTo(x, from + reach);
  g.moveTo(x, to); g.lineTo(x, to - reach);
  g.stroke();
  g.restore();
}

export default {
  id: 'yours',
  title: tr('Yours', 'لك'),
  beats: 2,
  html: `
    <div class="touch" data-beat="0-0">
      <div class="on-line" data-side="phone"></div>
      <div class="on-line" data-side="laptop"></div>
      <button type="button" class="link" tabindex="-1" aria-hidden="true"></button>
      <button type="button" class="btn quiet change">${tr('Change it on both', 'غيّره على الجهازين')}</button>
    </div>
    <div class="words" data-beat="0-0">
      <h2 class="display">${tr('It stays with you.', 'تبقى معك.')}</h2>
      <p class="lede">${tr('Written on the device, no account needed. Sign in, and a copy in the cloud keeps your devices in step.', 'تُكتب على الجهاز، بلا حساب. وإن سجّلت الدخول، تبقي نسخة سحابية أجهزتك متطابقة.')}</p>
    </div>
    <div class="network" data-beat="0-0">
      ${segmentedHtml('network', tr('Network', 'الشبكة'), [['on', tr('Online', 'متصل')], ['off', tr('Offline', 'غير متصل')]], 'on')}
      <p class="note state" aria-live="polite"></p>
    </div>
    <div class="logs" data-beat="0-0">
      <button type="button" class="btn quiet" data-log="phone">${tr('Log on the phone', 'سجّل على الهاتف')}</button>
      <button type="button" class="btn quiet" data-log="laptop">${tr('Log on the laptop', 'سجّل على الحاسوب')}</button>
    </div>
    <h2 class="title never" data-beat="1"><span>${tr('Sleep and heart rate from your watch, the names of the apps you use:', 'النوم ونبض القلب من ساعتك، وأسماء التطبيقات التي تستخدمها:')}</span> ${tr('shown to you, never kept, never sent.', 'تُعرض لك، ولا تُحفظ ولا تُرسل.')}</h2>
    <p class="lede export" data-beat="1">${tr('The rest you can take with you: <b>your records as JSON, your entries as CSV.</b>', 'والباقي تأخذه معك: <b>بياناتك بصيغة JSON، وسجلّاتك بصيغة CSV.</b>')}</p>`,

  mount(ctx) {
    control = segmented(ctx.$('.segmented'), (value) => act(ctx, () => connect(ctx, value === 'on')));
    ctx.$('.link').addEventListener('click', () => act(ctx, () => connect(ctx, !online)));
    ctx.$('.change').addEventListener('click', () => act(ctx, () => change(ctx)));
    for (const button of ctx.$$('[data-log]')) {
      button.addEventListener('click', () => act(ctx, () => log(ctx, button.dataset.log)));
    }
    for (const line of ctx.$$('.on-line')) {
      line.addEventListener('click', () => act(ctx, () => log(ctx, line.dataset.side)));
    }
  },

  resize(ctx) { if (entries) rest(ctx, true); },

  enter(ctx, { beat }) {
    entries = [];
    queue = [];
    now = 0;
    for (let n = 1 - KEPT; n <= 0; n++) add(ctx, SIDES, n);
    clock(ctx).jump(0);
    connect(ctx, true);
    link(ctx).jump(1);
    calm(ctx).jump(beat);
    rest(ctx, true);
    if (beat > 0 || ctx.reduced) return;
    later(1.7, () => connect(ctx, false));
    later(2.5, () => log(ctx, 'phone'));
    later(3.3, () => log(ctx, 'laptop'));
    later(4.7, () => { connect(ctx, true); sync(ctx); });
  },

  beat(ctx, n) {
    calm(ctx).to(n);
    if (n === 1) {
      queue = [];
      connect(ctx, true);
      sync(ctx);
    }
    rest(ctx, false);
  },

  strands(ctx) {
    const { view } = ctx, p = plan(view);
    const run = (side) => (u, out) => {
      out.x = lerp(-40, view.w + 40, u);
      out.y = lineY(ctx, p, side, out.x);
      const ahead = out.x > p.now;
      out.w = ahead ? 1.5 : 4;
      out.l = ahead ? 0.4 : 1;
    };
    return [
      { at: run('phone') },
      { id: 'laptop', at: run('laptop') },
      // The second now: the core has one bead, so this is a strand no longer than a point.
      {
        id: 'laptop-now', width: 18, color: rgb(COLORS.ink),
        alpha: (1 - calm(ctx).value) * smooth(0.75, 1, ctx.presence),
        at(u, out) { out.x = p.now + u * 0.5; out.y = lineY(ctx, p, 'laptop', p.now); },
      },
    ];
  },

  bead(ctx) {
    const p = plan(ctx.view);
    return { x: p.now, y: lineY(ctx, p, 'phone', p.now), r: 9 };
  },

  draw(ctx, g) {
    const p = plan(ctx.view);
    drawDevices(ctx, g, p);
    for (const entry of entries) drawEntry(ctx, g, p, entry);
  },

  frame(ctx, t, dt) {
    const due = [];
    queue = queue.filter((item) => (item.in -= dt) > 0 || !due.push(item));
    for (const item of due) item.act();

    const p = plan(ctx.view);
    const put = (element, x, y) => { element.style.transform = `translate(${x}px, ${y}px)`; };
    const y = { phone: lineY(ctx, p, 'phone', p.now), laptop: lineY(ctx, p, 'laptop', p.now) };
    for (const line of ctx.$$('.on-line')) {
      line.style.width = `${p.now - p.phone / 2}px`;
      put(line, 0, line.dataset.side === 'phone' ? y.phone - 52 : y.laptop - 8);
    }
    put(ctx.$('.link'), p.now - 24, (y.phone + p.phone / 2 + y.laptop - p.laptop / 2) / 2 - 24);
    for (const button of ctx.$$('[data-log]')) {
      const phone = button.dataset.log === 'phone';
      if (p.stacked) button.style.transform = '';
      else put(button, ctx.view.w - ctx.view.side - button.offsetWidth, phone ? y.phone - 60 : y.laptop + 14);
    }
    const chip = ctx.$('.change');
    const x = conflict ? p.now - 16 - (clock(ctx).value - conflict.at + 0.3) * p.slot : 0;
    const offered = !online && conflict && !differs(conflict) && x > p.fork * 0.9;
    chip.classList.toggle('offered', Boolean(offered));
    chip.inert = !offered;
    if (offered) {
      const half = chip.offsetWidth / 2;
      put(chip, clamp(x, ctx.view.side + half, p.now - half - 30) - half, middle(ctx, p) - 22);
    }
  },

  leave() { queue = []; },
};
