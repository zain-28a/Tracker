// The reel: the presentation's line of light, cut to thirty seconds, upright, in Arabic or, with ?lang=en, in English.
// Every frame is a function of its time alone, so frames can be rendered in any order.
// Lengths are in half pixels of the 1080 by 1920 picture. sound.py follows the same times.

import { Thread } from '../presentation/src/core/thread.js';
import { clamp, lerp, settle, smooth } from '../presentation/src/core/motion.js';
import { capsule, COLORS, diamond, label, rgb, ring } from '../presentation/src/core/draw.js';
import { DAY, dateAt, dayStart, days, hoursAt, items, logs } from '../presentation/src/scenes/timeline-model.js';

const W = 540, H = 960, Y = 470, NOW = 330;
export const LENGTH = 31.2;
export const T = {
  split: 1.15, merge: 3.3, out: 5.7, back: 7.75, slip: [9.75, 10.55], home: 11.5, done: 12.05,
  phone: 12.95, screens: [13.1, 14.75, 16.2, 17.65, 19.1, 20.55], apart: 22.25, join: 23.7,
  name: 25.0, fall: 26.35, words: [27.35, 27.85], credit: 28.7,
};
const ENGLISH = new URLSearchParams(location.search).get('lang') === 'en';
const TEXT = ENGLISH ? {
  twice: 'Every day happens twice.', planned: 'As you planned it', went: 'And as it went',
  one: 'Put them on one line.', day: 'Your day.', year: 'Or a whole year.',
  slips: 'Nothing slips away.', task: 'Call the landlord', once: 'Postponed once', twiceLate: 'Postponed twice', done: 'Done',
  now: 'Now', phone: 'Phone', laptop: 'Laptop', offline: 'It works offline.', yours: 'And it stays with you.',
  see: 'See where your days go.', decide: 'Decide where they go next.',
} : {
  twice: 'كل يوم يحدث مرّتين.', planned: 'كما خطّطت له', went: 'وكما مضى',
  one: 'اجمعهما في خطّ واحد.', day: 'يومك', year: 'أو سنة كاملة.',
  slips: 'ما تؤجّله لا يختفي.', task: 'الاتصال بصاحب البيت', once: 'تأجلت مرة', twiceLate: 'تأجلت مرتين', done: 'تمّت',
  now: 'الآن', phone: 'الهاتف', laptop: 'الحاسوب', offline: 'يعمل بلا إنترنت.', yours: 'وبياناتك تبقى معك.',
  see: 'اعرف أين تمضي أيامك.', decide: 'وقرّر أين تمضي القادمة.',
};
const SCREENS = ENGLISH ? [
  { name: 'day-1210', row: 0.655, says: 'Write it like you say it.', more: 'It reads the day and the time in your words' },
  { name: 'tasks', row: 0.5, says: 'Tasks, made clear.', more: 'A day to work on it, and a day it is due' },
  { name: 'day-0920', row: 0.488, says: 'Timers, side by side.', more: 'And the time logs itself' },
  { name: 'appointment', row: 0.5, says: 'Appointments, too.', more: 'With a reminder before they start' },
  { name: 'day-1930', row: 0.37, says: 'Write, or draw.', more: 'Text, pictures and a pen in one note' },
  { name: 'review', row: 0.5, says: 'Your week writes back.', more: 'A report from your own records' },
] : [
  { name: 'day-1210', row: 0.655, says: 'اكتبها كما تقولها.', more: 'يفهم اليوم والوقت من كلامك' },
  { name: 'tasks', row: 0.5, says: 'مهامّك واضحة.', more: 'يوم للعمل عليها، وموعد نهائي' },
  { name: 'day-0920', row: 0.485, says: 'مؤقّتات تعمل معًا.', more: 'والوقت يُسجَّل وحده' },
  { name: 'appointment', row: 0.745, says: 'مواعيدك في يومك.', more: 'مع تذكير قبل أن تبدأ' },
  { name: 'day-1930', row: 0.37, says: 'اكتب، أو ارسم.', more: 'نصّ وصور وقلم في ملاحظة واحدة' },
  { name: 'review', row: 0.5, says: 'وأسبوعك يكتب لك.', more: 'تقرير من سجلّاتك أنت' },
];
const PICTURES = ENGLISH ? '../presentation/assets/screens' : 'screens';

const canvas = document.querySelector('canvas');
const thread = new Thread(canvas), g = thread.g;
thread.resize(W, H, 2);

/** The way from 0 to 1 of a spring let go at `from`. */
const go = (t, from, length = 1.1) => settle((t - from) / length);
const across = (u) => lerp(-40, W + 40, u);

// Words

/** Whole words rise one after the other, as they are read; they leave together. */
function say(text, t, from, to, y, { size = 42, weight = 750, color = '#fff', gap = 0.075 } = {}) {
  if (t < from || t > to + 0.35) return;
  const out = 1 - smooth(to, to + 0.3, t);
  g.save();
  // Never wider than the picture leaves room for.
  g.font = `${weight} ${size}px ${ENGLISH ? 'Figtree' : 'Vazirmatn'}`;
  size *= Math.min(1, 484 / g.measureText(text).width);
  g.font = `${weight} ${size}px ${ENGLISH ? 'Figtree' : 'Vazirmatn'}`;
  g.letterSpacing = ENGLISH ? `${-0.022 * size}px` : '0px';
  g.direction = ENGLISH ? 'ltr' : 'rtl';
  g.textAlign = ENGLISH ? 'left' : 'right';
  const way = ENGLISH ? 1 : -1;
  g.textBaseline = 'alphabetic';
  g.fillStyle = color;
  const words = text.split(' '), space = g.measureText(' ').width;
  const widths = words.map((word) => g.measureText(word).width);
  let x = W / 2 - way * widths.reduce((a, b) => a + b + space, -space) / 2;
  words.forEach((word, i) => {
    const p = go(t, from + i * gap, 0.95);
    g.globalAlpha = smooth(0, 0.7, p) * out;
    g.fillText(word, x, y + (1 - p) * size * 0.75 - (1 - out) * 10);
    x += way * (widths[i] + space);
  });
  g.restore();
}

// The line

/** Hours late over the day: the shape of what happened. */
const drift = (x) => {
  const d = (x) / W;
  return 26 * smooth(0.05, 0.2, d) + 62 * Math.exp(-(((d - 0.62) / 0.12) ** 2)) - 14 * Math.exp(-(((d - 0.38) / 0.09) ** 2)) + 8 * Math.sin(d * 9);
};
const nowX = (t) => lerp(70, NOW, smooth(T.merge + 0.5, T.merge + 2.1, t));
const pastAndPlan = (x, now, out) => {
  const ahead = smooth(now - 5, now + 5, x);
  out.w = lerp(5, 1.4, ahead);
  out.l = lerp(1, 0.42, ahead);
};

const SHAPES = [
  { at: 0, to(u, out, t) { // light runs in
    const run = clamp((t - 0.12) / 0.72) ** 1.5 * (W + 90) - 40;
    out.x = Math.min(across(u), run); out.y = Y; out.l = t > 0.12 ? 1 : 0;
    out.w = lerp(1.5, 6.5, smooth(0, 210, run - out.x));
  } },
  { at: T.split, to(u, out) { out.x = across(u); out.y = Y + drift(out.x); out.w = 5; } },
  { at: T.merge, to(u, out, t) { out.x = across(u); out.y = Y; pastAndPlan(out.x, nowX(t), out); } },
  { at: T.phone - 0.15, to(u, out) { out.x = across(u); out.y = 540; out.w = 4.5; } },
  { at: T.apart, to(u, out, t) { out.x = across(u); out.y = Y - 78 * (1 - go(t, T.join, 1)); out.w = 4.5; } },
  { at: T.name - 0.35, to(u, out, t) { out.x = across(u); out.y = Y; out.w = 15 + ripple(out.x, t); } },
];

function mainAt(u, out, t) {
  const next = {};
  SHAPES.forEach((shape, i) => {
    if (t < shape.at) return;
    const p = i ? go(t - 0.3 * u, shape.at, 0.95) : 1;
    if (p <= 0) return;
    Object.assign(next, { x: 0, y: 0, w: 4, l: 1 });
    shape.to(u, next, t);
    for (const key of ['x', 'y', 'w', 'l']) out[key] = i ? lerp(out[key], next[key], p) : next[key];
  });
}

/** Light that falls into the line runs out to both ends. */
function ripple(x, t) {
  let sum = 0;
  for (const [at, x0, strength] of pours) {
    const s = t - at;
    if (s <= 0) continue;
    sum += strength * Math.exp(-(((Math.abs(x - x0) - s * 420) / 34) ** 2)) * Math.exp(-s * 1.7);
  }
  return sum;
}

function slips(t) {
  const steps = T.slip.map((at) => go(t, at, 0.9)), home = go(t, T.home, 0.95);
  return { steps, home, lanes: (d) => (steps[0] * smooth(-3, -2.45, d) + steps[1] * smooth(-1.9, -1.35, d)) * (1 - home * smooth(-0.62, 0, d)) };
}
const LANE = 58, dayWidth = 98;

function strands(t) {
  const list = [{ at: (u, out) => mainAt(u, out, t), glow: 1 }];
  if (t > T.split && t < T.merge + 1.2) {
    const p = go(t, T.split, 1.1) * (1 - go(t, T.merge, 1));
    list.push({ id: 'plan', width: 1.6, glow: 0.6, alpha: 0.85 * smooth(0, 0.2, p), at(u, out) { out.x = across(u); out.y = Y - 46 * p; } });
  }
  if (t > T.slip[0] && t < T.phone + 0.6) {
    const { steps, lanes } = slips(t);
    list.push({
      id: 'slip', color: rgb(COLORS.amber), width: 3.6, alpha: smooth(0, 0.12, steps[0]) * (1 - smooth(T.phone - 0.3, T.phone + 0.1, t)),
      at(u, out) { const d = lerp(-3, 0, u); out.x = NOW + d * dayWidth; out.y = Y - LANE * lanes(d); },
    });
  }
  if (t > T.apart && t < T.join + 1.1) {
    // It leaves the very line that ran through the phone.
    const goal = Y + 78 * (1 - go(t, T.join, 1));
    list.push({ id: 'laptop', width: 4.5, at(u, out) { out.x = across(u); out.y = lerp(540, goal, go(t - 0.3 * u, T.apart, 0.95)); } });
  }
  return list;
}

// The day coming together, then the year

const PLAN = [ // where on the line, how long, when it was planned
  [18, 40, COLORS.violet], [96, 34, COLORS.green], [150, 78, COLORS.blue], [262, 30, COLORS.coral], [382, 44, COLORS.cyan], [452, 34, COLORS.green],
];
export const LANDS = PLAN.map(([x]) => T.merge + 0.5 + 1.6 * inverse((x + 6 - 70) / (NOW - 70)));
function inverse(v) { let a = 0, b = 1; for (let i = 0; i < 30; i++) { const m = (a + b) / 2; if (smooth(0, 1, m) < v) a = m; else b = m; } return a; }

function drawDay(t) {
  const shown = go(t, T.merge + 0.35, 0.8) * (1 - smooth(T.out - 0.1, T.out + 0.25, t));
  if (shown < 0.01) return;
  const now = nowX(t);
  for (const [x, width, color] of PLAN) {
    const grown = shown, h = 21;
    g.save();
    g.globalAlpha = grown;
    g.strokeStyle = color;
    g.lineWidth = 1.4;
    g.fillStyle = '#000';
    g.beginPath();
    g.roundRect(x, Y - h / 2, width, h, h / 2);
    if (now < x) g.fill();
    g.globalAlpha = grown * (now > x ? 0.4 : 0.9);
    g.stroke();
    g.restore();
    if (now > x + 3) capsule(g, x, Math.min(now, x + width), Y, 12, color, shown);
  }
}

const HOURS = { near: 26, year: 400 * DAY, branch: W / dayWidth * DAY };
function camera(t) {
  const far = go(t, T.out, 2), near = go(t, T.back, 1.7);
  const span = Math.exp(lerp(lerp(Math.log(HOURS.near), Math.log(HOURS.year), far), Math.log(HOURS.branch), near));
  const scale = W / span;
  return { span, scale, x: (h) => NOW + h * scale, time: (x) => (x - NOW) / scale };
}

const named = (options) => (date) => date.toLocaleString(ENGLISH ? 'en-GB' : 'ar-u-nu-latn', options);
const TICKS = [
  { size: 6, name: named({ hour: 'numeric', hour12: true }), next: (d, n) => new Date(d.getFullYear(), d.getMonth(), d.getDate(), (Math.floor(d.getHours() / 6) + n) * 6) },
  { size: 24, name: named({ weekday: 'long' }), next: (d, n) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + n) },
  { size: 168, name: named({ day: 'numeric', month: 'long' }), next: (d, n) => new Date(d.getFullYear(), d.getMonth(), d.getDate() - d.getDay() + 7 * n) },
  { size: 730, name: named({ month: 'long' }), next: (d, n) => new Date(d.getFullYear(), d.getMonth() + n, 1) },
  { size: 2190, name: named({ month: 'long' }), next: (d, n) => new Date(d.getFullYear(), (Math.floor(d.getMonth() / 3) + n) * 3, 1) },
];

function drawTimeline(t) {
  const shown = smooth(T.out - 0.1, T.out + 0.3, t) * (1 - smooth(T.phone - 0.35, T.phone, t));
  if (shown < 0.01) return;
  const cam = camera(t), axis = Y + 66;
  g.save();
  g.globalAlpha = shown;
  let finer = 0;
  for (const tick of TICKS) {
    const room = smooth(62, 96, tick.size * cam.scale), alpha = room * (1 - finer);
    finer = Math.max(finer, room);
    if (alpha < 0.02) continue;
    for (let d = tick.next(dateAt(cam.time(-60)), 0); ; d = tick.next(d, 1)) {
      const x = cam.x(hoursAt(d));
      if (x > W + 60) break;
      g.fillStyle = `rgb(255 255 255 / ${0.28 * alpha})`;
      g.fillRect(x - 0.5, axis - 24, 1, 7);
      label(g, tick.name(d), x, axis, { size: 13.5, weight: 500, color: COLORS.muted, align: 'center', alpha: alpha * smooth(26, 50, Math.abs(x - NOW)) });
    }
  }
  label(g, TEXT.now, NOW, axis, { size: 14.5, weight: 700, align: 'center' });

  const far = 1 - smooth(48, 95, cam.scale * DAY);
  if (far > 0.01) {
    // A week is one bar once days are too thin to tell apart.
    const weekly = 1 - smooth(3.2, 6, cam.scale * DAY);
    const bars = (list, length, share) => {
      if (share < 0.02) return;
      const pitch = length * DAY * cam.scale, width = clamp(pitch * 0.6, 1.4, 11), k = 9.5 / length;
      g.save();
      g.globalAlpha *= far * share;
      for (const [day, study, run] of list) {
        const x = cam.x(dayStart(day)) + pitch / 2;
        if (x < -20 || x > W + 20) continue;
        for (const [reach, color] of [[run ? (study + run) * k : 0, COLORS.green], [study * k, COLORS.blue]]) {
          if (!reach) continue;
          const r = Math.max(2.5, reach);
          g.fillStyle = color;
          g.beginPath();
          g.roundRect(x - width / 2, Y - r, width, r * 2, width / 2);
          g.fill();
        }
      }
      g.restore();
    };
    bars(days, 1, 1 - weekly);
    bars(weeks, 7, weekly);
  }
  if (far < 0.99) {
    for (const { color, from, to } of logs) {
      const a = cam.x(from), b = cam.x(to);
      if (b > -20 && a < W + 20) capsule(g, a, b, Y, 12, color, 1 - far);
    }
  }
  // Ahead: what is planned, thinning out as it moves together.
  let last = -99;
  for (const { kind, color, from, to } of items) {
    const a = cam.x(from), b = cam.x(to);
    if (from < 0 || a > W + 20 || a - last < 13) continue;
    last = Math.max(a, b);
    if (b - a > 14) {
      g.save();
      g.beginPath();
      g.roundRect(a, Y - 9, b - a, 18, 9);
      g.fillStyle = '#000'; g.fill();
      g.strokeStyle = color; g.lineWidth = 1.6; g.stroke();
      g.restore();
    } else if (kind === 'deadline') diamond(g, a, Y, 4, color);
    else if (kind === 'task') ring(g, a, Y, 5, color, { width: 1.8 });
    else capsule(g, a - 4.5, a + 4.5, Y, 9, color);
  }
  g.fillStyle = '#fff';
  g.beginPath();
  g.arc(NOW, Y, 9, 0, Math.PI * 2);
  g.fill();
  g.restore();
}
const weeks = Array.from({ length: Math.ceil(days.length / 7) }, (_, i) => {
  const part = days.slice(i * 7, i * 7 + 7);
  return [part[0][0], part.reduce((sum, d) => sum + d[1], 0), part.reduce((sum, d) => sum + d[2], 0)];
});

function drawSlip(t) {
  if (t < T.slip[0] - 0.4 || t > T.phone) return;
  const { steps, lanes, home } = slips(t), done = go(t, T.done, 0.6);
  const gone = 1 - smooth(T.phone - 0.35, T.phone - 0.05, t), first = NOW - 3 * dayWidth;
  const moved = smooth(0, 0.4, steps[0]);
  const x = lerp(first, NOW, moved), y = Y - LANE * lanes((x - NOW) / dayWidth);
  g.save();
  g.globalAlpha = smooth(T.slip[0] - 0.4, T.slip[0] - 0.05, t) * gone;
  ring(g, first, Y, 5, COLORS.amber, { width: 2, alpha: 0.8 });
  const pop = 1 + 0.35 * Math.sin(Math.PI * clamp((t - T.done) / 0.35));
  ring(g, x, y, 10 * pop, COLORS.amber, { width: 3, fill: done });
  const up = smooth(0.5, 1, moved) * (1 - smooth(0.05, 0.5, home)), back = smooth(0.6, 1, home);
  label(g, TEXT.task, NOW + 14, y - 49, { size: 19, weight: 700, align: 'right', alpha: up });
  label(g, steps[1] > 0.3 ? TEXT.twiceLate : TEXT.once, NOW + 14, y - 26, { size: 15, weight: 450, color: COLORS.muted, align: 'right', alpha: up * smooth(0.12, 0.3, Math.abs(steps[1] - 0.3)) });
  label(g, TEXT.done, NOW + 22, Y - 30, { size: 20, weight: 700, color: COLORS.amber, alpha: back * done });
  g.restore();
}

// The phone

const images = {};
const PH = 690, PW = PH * 390 / 844;
function drawPhone(t) {
  if (t < T.phone - 0.1 || t > T.apart + 0.7) return;
  const rise = go(t, T.phone, 1.25), leave = go(t, T.apart - 0.1, 1.1);
  const at = SCREENS.findLastIndex((_, i) => t >= T.screens[i] - 0.05 || i === 0);
  let row = SCREENS[0].row;
  for (let i = 1; i <= at; i++) row = lerp(row, SCREENS[i].row, go(t, T.screens[i], 1.15));
  const line = 540, top = clamp(line - row * PH, 214, 290) + (1 - rise) * 780 + leave * 760;
  const scale = lerp(0.94, 1, rise) * lerp(1, 0.94, leave), left = W / 2 - PW / 2, r = 43;
  g.save();
  g.translate(W / 2, line);
  g.scale(scale, scale);
  g.translate(-W / 2, -line);
  const frame = (grow, color) => {
    g.fillStyle = color;
    g.beginPath();
    g.roundRect(left - grow, top - grow, PW + grow * 2, PH + grow * 2, r + grow);
    g.fill();
  };
  frame(9.5, '#5d5d65');
  frame(8.5, '#0a0a0b');
  frame(1, '#2b2b2f');
  g.beginPath();
  g.roundRect(left, top, PW, PH, r);
  g.clip();
  g.fillStyle = '#000';
  g.fillRect(left, top, PW, PH);
  // The next screen comes over the one before, as pages do in the app.
  const p = at ? go(t, T.screens[at], 0.95) : 1;
  g.imageSmoothingQuality = 'high';
  if (p < 1) {
    g.drawImage(images[SCREENS[at - 1].name], left - PW * 0.28 * p, top, PW, PH);
    g.fillStyle = `rgb(0 0 0 / ${0.65 * p})`;
    g.fillRect(left, top, PW, PH);
  }
  const x = left + PW * (1 - p);
  g.drawImage(images[SCREENS[at].name], x, top, PW, PH);
  if (p < 1) {
    g.fillStyle = `rgb(255 255 255 / ${0.8 * (1 - p)})`;
    g.fillRect(x - 0.75, top, 1.5, PH);
  }
  g.restore();
  // It runs out into the dark at the bottom, where the app that plays the reel has its own words.
  const fade = g.createLinearGradient(0, 800, 0, 960);
  fade.addColorStop(0, 'rgb(0 0 0 / 0)');
  fade.addColorStop(1, 'rgb(0 0 0 / .85)');
  g.fillStyle = fade;
  g.fillRect(0, 800, W, 160);
  g.globalAlpha = 1;
}

function drawDevices(t) {
  const p = go(t, T.apart + 0.15, 0.9) * (1 - smooth(T.join, T.join + 0.35, t));
  if (p < 0.01) return;
  const apart = 78 * go(t, T.apart, 1.1) * (1 - go(t, T.join, 1));
  [[TEXT.phone, -1, [[90, 60, COLORS.blue], [220, 34, COLORS.green]]], [TEXT.laptop, 1, [[300, 52, COLORS.amber], [410, 40, COLORS.coral]]]].forEach(([name, side, marks]) => {
    const y = Y + side * apart;
    label(g, name, W - 40, y - 30, { size: 17, weight: 650, align: 'right', alpha: p });
    if (t < T.join) marks.forEach(([x, w, color], i) => capsule(g, x, x + w * go(t, T.apart + 0.45 + i * 0.3 + (side > 0 ? 0.15 : 0), 0.5), y, 13, color, p * smooth(0, 0.1, go(t, T.apart + 0.45 + i * 0.3 + (side > 0 ? 0.15 : 0), 0.5))));
  });
}
function drawJoined(t) {
  const p = (t >= T.join ? 1 : 0) * (1 - smooth(T.name - 0.4, T.name - 0.1, t));
  if (p < 0.01) return;
  const off = 78 * (1 - go(t, T.join, 1));
  for (const [x, w, color, side] of [[90, 60, COLORS.blue, -1], [220, 34, COLORS.green, -1], [300, 52, COLORS.amber, 1], [410, 40, COLORS.coral, 1]]) {
    capsule(g, x, x + w, Y + side * off, 13, color, p);
  }
}

// The name

const SIZE = 93, P = 5;
let wide, closed;
const pours = [];
function measureName() {
  g.font = `800 ${SIZE}px Sora`;
  g.letterSpacing = `${-0.022 * SIZE}px`;
  const lefts = (text) => { const all = g.measureText(text).width; return [...text].map((c, i) => W / 2 - all / 2 + g.measureText(text.slice(0, i + 1)).width - g.measureText(c).width); };
  wide = lefts('Discipline');
  const short = lefts('Disciline');
  closed = [...short.slice(0, P), wide[P], ...short.slice(P)];
  g.letterSpacing = '0px';
  pours.push([T.fall + 0.42, wide[P] + 24, 13]);
  wide.forEach((x, i) => pours.push([T.name + 0.12 + i * 0.045, x + 24, 1.6]));
}

function drawName(t) {
  if (t < T.name) return;
  const shut = go(t, T.fall + 0.36, 1.05), top = Y - 7.5;
  const base = lerp(top - 21, top - 7, shut);
  g.save();
  g.beginPath();
  g.rect(0, 0, W, Y - 2);
  g.clip();
  g.font = `800 ${SIZE}px Sora`;
  g.fillStyle = '#fff';
  g.textBaseline = 'alphabetic';
  [...'Discipline'].forEach((c, i) => {
    let low = 1 - go(t, T.name + i * 0.045, 1);
    if (i === P && t > T.fall) low = 5.2 * (t - T.fall) ** 2;
    if (low > 1.2) return;
    g.save();
    g.translate(lerp(wide[i], closed[i], shut), base - ripple(wide[i] + 24, t) * 0.5 + low * SIZE * 1.3);
    g.scale(1, 1.12);
    g.fillText(c, 0, 0);
    g.restore();
  });
  g.restore();
}

export function frame(t) {
  const inTimeline = t > T.merge + 0.35 && t < T.phone + 0.3;
  const beadOn = smooth(T.merge + 0.35, T.merge + 0.7, t) * (1 - smooth(T.phone - 0.3, T.phone, t));
  thread.step(0, strands(t), inTimeline ? { x: t < T.out ? nowX(t) : NOW, y: Y, r: 9, alpha: beadOn } : { x: NOW, y: Y, r: 9, alpha: 0 });
  thread.paint();
  g.globalCompositeOperation = 'source-over';
  drawDay(t);
  if (inTimeline && t < T.out + 0.4) {
    g.globalAlpha = beadOn;
    g.fillStyle = '#fff';
    g.beginPath();
    g.arc(nowX(t), Y, 9, 0, Math.PI * 2);
    g.fill();
    g.globalAlpha = 1;
  }
  drawTimeline(t);
  drawSlip(t);
  drawPhone(t);
  drawDevices(t);
  drawJoined(t);
  drawName(t);

  say(TEXT.twice, t, 0.42, T.merge - 0.35, 262, { size: 52 });
  say(TEXT.planned, t, T.split + 0.5, T.merge - 0.35, Y - 66, { size: 19, weight: 450, color: COLORS.soft });
  say(TEXT.went, t, T.split + 0.8, T.merge - 0.35, Y + 128, { size: 21, weight: 750 });
  say(TEXT.one, t, T.merge + 0.1, T.out - 0.6, 262, { size: 52 });
  say(TEXT.day, t, T.out - 0.28, T.out + 0.75, 268, { size: 58 });
  say(TEXT.year, t, T.out + 0.98, T.back + 0.3, 268, { size: 52 });
  say(TEXT.slips, t, T.slip[0] - 0.95, T.phone - 0.5, 232, { size: 52 });
  SCREENS.forEach(({ says, more }, i) => {
    const end = (T.screens[i + 1] ?? T.apart) - 0.22;
    say(says, t, T.screens[i] + 0.08, end, 138, { size: 41, gap: 0.06 });
    say(more, t, T.screens[i] + 0.24, end, 178, { size: 19.5, weight: 450, color: COLORS.soft, gap: 0.03 });
  });
  say(TEXT.offline, t, T.apart + 0.2, T.join - 0.2, 232, { size: 52 });
  say(TEXT.yours, t, T.join + 0.05, T.name - 0.3, 232, { size: 52 });
  say(TEXT.see, t, T.words[0], 99, 548, { size: 31 });
  // Whose work it is, quiet under it all.
  const credit = go(t, T.credit, 1.2);
  label(g, 'by', W / 2 - 18, 716 + (1 - credit) * 10, { size: 17, weight: 400, color: COLORS.muted, align: 'right', alpha: credit });
  label(g, 'Pelier', W / 2 - 12, 716 + (1 - credit) * 10, { size: 17, weight: 700, alpha: credit });
  say(TEXT.decide, t, T.words[1], 99, 594, { size: 31 });

  const dark = smooth(LENGTH - 0.45, LENGTH - 0.05, t);
  if (dark > 0) { g.fillStyle = `rgb(0 0 0 / ${dark})`; g.fillRect(0, 0, W, H); }
}

await Promise.all([
  document.fonts.load('800 40px Sora', 'Discipline'), document.fonts.load('700 40px Figtree'),
  document.fonts.load('750 40px Figtree'), document.fonts.load('450 40px Figtree'), document.fonts.load('750 40px Vazirmatn', 'خط'), document.fonts.load('450 40px Vazirmatn', 'خط'),
  ...SCREENS.map(async ({ name }) => { const img = new Image(); img.src = `${PICTURES}/${name}.webp`; await img.decode(); images[name] = img; }),
]);
measureName();
/** One frame as a JPEG, for render.mjs. */
globalThis.reel = { T, LANDS, LENGTH, frame, shoot(t) { frame(t); return canvas.toDataURL('image/jpeg', 0.97); } };
// Opened by hand it simply plays.
if (!location.search.includes('still')) {
  const start = performance.now();
  requestAnimationFrame(function play() { frame(((performance.now() - start) / 1000) % LENGTH); requestAnimationFrame(play); });
}
