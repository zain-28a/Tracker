// Pictures and short films for the launch on Instagram. One idea holds them together: on the
// profile grid the line enters and leaves every picture at the same height, so that the whole
// account is one line. Lengths are in half pixels. ?lang=en for English.

import { Thread } from '../presentation/src/core/thread.js';
import { clamp, lerp, settle, smooth } from '../presentation/src/core/motion.js';
import { capsule, COLORS, diamond, label, rgb, ring } from '../presentation/src/core/draw.js';
import { days } from '../presentation/src/scenes/timeline-model.js';

const ENGLISH = new URLSearchParams(location.search).get('lang') === 'en';
const say = (ar, en) => (ENGLISH ? en : ar);
const W = 540, FACE = ENGLISH ? 'Figtree' : 'Vazirmatn';
const go = (t, from, length = 1.1) => settle((t - from) / length);

const canvas = document.body.appendChild(document.createElement('canvas'));
const thread = new Thread(canvas), g = thread.g;

function light(h, strands, bead) {
  if (thread.h !== h) thread.resize(W, h, 2);
  thread.step(0, strands, bead ?? { x: 0, y: 0, r: 0, alpha: 0 });
  thread.paint();
  g.globalCompositeOperation = 'source-over';
}

/** Lines of text round `x`, no wider than `room`. Whole words rise when `t` is given. */
function write(lines, y, { size = 50, weight = 750, color = '#fff', t = 1e6, from = 0, to = 1e7, x = W / 2, align = 'center', room = 470, lead = 1.32 } = {}) {
  const out = 1 - smooth(to, to + 0.3, t);
  if (t < from || out <= 0) return y;
  let n = 0;
  for (const line of [lines].flat()) {
    g.save();
    const font = (s) => { g.font = `${weight} ${s}px ${FACE}`; g.letterSpacing = ENGLISH ? `${-0.022 * s}px` : '0px'; };
    font(size);
    const s = size * Math.min(1, room / g.measureText(line).width);
    font(s);
    g.direction = ENGLISH ? 'ltr' : 'rtl';
    g.textAlign = ENGLISH ? 'left' : 'right';
    g.fillStyle = color;
    const words = line.split(' '), space = g.measureText(' ').width, widths = words.map((w) => g.measureText(w).width);
    const whole = widths.reduce((a, b) => a + b + space, -space), way = ENGLISH ? 1 : -1;
    let at = align === 'center' ? x - way * whole / 2 : x;
    words.forEach((word, i) => {
      const p = go(t, from + n++ * 0.07, 0.95);
      g.globalAlpha = smooth(0, 0.7, p) * out;
      g.fillText(word, at, y + (1 - p) * s * 0.7 - (1 - out) * 10);
      at += way * (widths[i] + space);
    });
    g.restore();
    y += size * lead;
  }
  return y;
}

// The name on its line

const nameSize = 93;
function name(y, t = 99, from = 0, size = nameSize) {
  g.save();
  g.beginPath();
  g.rect(0, 0, W, y);
  g.clip();
  g.font = `800 ${size}px Sora`;
  g.letterSpacing = `${-0.022 * size}px`;
  g.fillStyle = '#fff';
  const text = 'Disciline', all = g.measureText(text).width;
  [...text].forEach((c, i) => {
    const low = 1 - go(t, from + i * 0.045, 1);
    g.save();
    g.translate(W / 2 - all / 2 + g.measureText(text.slice(0, i + 1)).width - g.measureText(c).width, y - size * 0.15 + low * size * 1.3);
    g.scale(1, 1.12);
    g.fillText(c, 0, 0);
    g.restore();
  });
  g.restore();
}
function credit(y, alpha = 1) {
  label(g, 'by', W / 2 - 18, y, { size: 17, weight: 400, color: COLORS.muted, align: 'right', alpha });
  label(g, 'Pelier', W / 2 - 12, y, { size: 17, weight: 700, alpha });
}

const across = (u) => lerp(-40, W + 40, u);
const flat = (y, width = 5, l = 1) => ({ at(u, out) { out.x = across(u); out.y = y; out.w = width; out.l = l; } });
/** A curve that is on the middle line at both edges. */
const held = (x) => smooth(0, 90, x) * (1 - smooth(W - 90, W, x));
const split = (y, now, thick = 5) => ({
  at(u, out) { out.x = across(u); out.y = y; const a = smooth(now - 5, now + 5, out.x); out.w = lerp(thick, 1.5, a); out.l = lerp(1, 0.42, a); },
});
const outline = (x0, x1, y, h, color) => {
  g.save();
  g.beginPath();
  g.roundRect(x0, y - h / 2, x1 - x0, h, h / 2);
  g.fillStyle = '#000'; g.fill();
  g.strokeStyle = color; g.lineWidth = 2; g.stroke();
  g.restore();
};
const disc = (x, y, r) => { g.fillStyle = '#fff'; g.beginPath(); g.arc(x, y, r, 0, Math.PI * 2); g.fill(); };

const wander = (x) => held(x) * (20 + 62 * Math.exp(-(((x / W - 0.62) / 0.12) ** 2)) - 14 * Math.exp(-(((x / W - 0.38) / 0.09) ** 2)));
const SLIPS = [-3, -2.05, -1.1];
const slipAt = (d, steps, home) => SLIPS.reduce((sum, from, i) => sum + steps[i] * smooth(from, from + 0.55, d), 0) * (1 - home * smooth(-0.55, 0, d));

// Pictures, 1080 by 1350, and covers, 1080 by 1920

const H = 675, M = H / 2, TALL = 960, CM = TALL / 2;

/** A cover: the words over the line, all of it inside the part that the grid shows. */
function cover(words, strands, more) {
  light(TALL, strands);
  more?.();
  write(words, CM - 150 - (words.length - 1) * 30, { size: 56 });
}

const YEAR = 6; // slides in one piece
function year(slide) {
  const shift = slide * W, x = (at) => at - shift, now = 3.5 * W;
  const last = smooth(4.75 * W, 5.25 * W, shift + W / 2);
  light(H, [{
    at(u, out) {
      out.x = across(u);
      out.y = M;
      const at = out.x + shift, ahead = smooth(now - 5, now + 5, at), name = smooth(4.85 * W, 5.25 * W, at);
      out.w = lerp(lerp(5, 1.6, ahead), 15, name);
      out.l = lerp(lerp(1, 0.45, ahead), 1, name);
    },
  }], { x: x(now), y: M, r: 12, alpha: 1 });
  const weeks = 52, pitch = (now - 40) / weeks;
  for (let i = 0; i < weeks; i++) {
    const part = days.slice(1 + i * 7, 8 + i * 7), study = part.reduce((s, d) => s + d[1], 0), run = part.reduce((s, d) => s + d[2], 0);
    const at = x(20 + (i + 0.5) * pitch);
    if (at < -20 || at > W + 20) continue;
    for (const [reach, color] of [[(study + run) * 3.1, COLORS.green], [study * 3.1, COLORS.blue]]) {
      g.fillStyle = color;
      g.beginPath();
      g.roundRect(at - 9, M - Math.max(9, reach), 18, Math.max(18, reach * 2), 9);
      g.fill();
    }
  }
  [[3.72, 3.86, 'coral'], [4.1, 4.3, 'violet'], [4.42, 4.52, 'cyan'], [4.64, 4.82, 'green']].forEach(([a, b, c]) => outline(x(a * W), x(b * W), M, 30, COLORS[c]));
  diamond(g, x(3.97 * W), M, 8, COLORS.amber);
  disc(x(now), M, 12);
  const top = 148, low = M + 170;
  [
    () => { write(say(['سنة كاملة.', 'خطّ واحد.'], ['A whole year.', 'One line.']), 130, { size: 62, lead: 1.25 }); write(say('اسحب', 'Swipe'), 600, { size: 22, weight: 500, color: COLORS.muted }); },
    () => { write(say('كل عمود أسبوع.', 'Every bar is a week.'), top, { size: 46 }); write(say('دراسة، وجري، كما سجّلتهما', 'Study and running, as you logged them'), low, { size: 24, weight: 450, color: COLORS.soft }); },
    () => { write(say('خلفك: ما حدث.', 'Behind you: what happened.'), top, { size: 46 }); write(say('مضيء، لأنه صار', 'Bright, because it is done'), low, { size: 24, weight: 450, color: COLORS.soft }); },
    () => { write(say('وهنا: الآن.', 'Right here: now.'), top, { size: 46 }); },
    () => { write(say('أمامك: ما خطّطت له.', 'Ahead: what you planned.'), top, { size: 46 }); write(say('مهام ومواعيد تنتظر دورها', 'Tasks and appointments, waiting their turn'), low, { size: 24, weight: 450, color: COLORS.soft }); },
    () => { name(M - 7); write(say(['اعرف أين تمضي أيامك.', 'وقرّر أين تمضي القادمة.'], ['See where your days go.', 'Decide where they go next.']), M + 86, { size: 31, lead: 1.45 }); },
  ][slide]();
  return last;
}

const WEEK = [95, 130, 80, 125, 60, 0, 45];
// Word for word what the app's own report code wrote about this made-up week.
const LETTER = ENGLISH ? [
  ['Close to complete', ['The week ended at 86%,', 'and the gaps were small.']],
  ['', ['Nothing was kept better', 'than Sleep, at 99%.', '', 'The limit on Phone held', 'for 5 of 7 days.']],
  ['', ['Study fell short of its goal', 'on 5 of 7 days.', '', 'Tie it to something you', 'already do every day.']],
] : [
  ['«الدراسة» دون الهدف', ['أنجزت معظم ما أردته', 'هذا الأسبوع، بنسبة 86%.']],
  ['', ['جاء هدف «النوم» أولًا،', 'عند 99%.', '', 'وظل «الهاتف» في مكانه،', 'ضمن الحد في 5 أيام من 7.']],
  ['', ['حدّد من الآن أول يوم', 'وأول ساعة لـ«الدراسة»،', 'واترك الباقي لوقته.']],
];
const letterY = (at) => { // the week's curve, then a line to write on
  const points = WEEK.map((m, i) => [70 + i * 66.7, M + 92 - m * 0.95]);
  if (at < W) {
    const list = [[0, M], ...points, [W, M]], i = Math.max(1, list.findIndex(([x]) => x >= at)), [[x0, y0], [x1, y1]] = [list[i - 1], list[i]];
    return at <= 0 ? M : lerp(y0, y1, smooth(x0, x1, at));
  }
  return lerp(M, 560, smooth(W, W * 1.55, at)) + (M - 560) * smooth(3.6 * W, 4.2 * W, at);
};
function letter(slide) {
  const shift = slide * W;
  light(H, [{ width: 5, at(u, out) { out.x = across(u); out.y = letterY(out.x + shift); out.w = slide && slide < 4 ? 3 : 5; } }]);
  if (slide === 0) {
    WEEK.forEach((m, i) => { const x = 70 + i * 66.7; g.fillStyle = '#000'; g.beginPath(); g.arc(x, letterY(x), 9, 0, 7); g.fill(); g.fillStyle = COLORS.blue; g.beginPath(); g.arc(x, letterY(x), 6.5, 0, 7); g.fill(); });
    write(say(['أسبوعك كتب', 'لك رسالة.'], ['Your week', 'wrote to you.']), 112, { size: 58, lead: 1.25 });
    write(say('اسحب لتقرأها', 'Swipe to read it'), 590, { size: 22, weight: 500, color: COLORS.muted });
  } else if (slide < 4) {
    const [head, body] = LETTER[slide - 1], x = ENGLISH ? 52 : W - 52;
    let y = 150;
    if (head) y = write(head, y, { size: 42, align: 'start', x, room: 436 }) + 26;
    for (const line of body) { if (line) write(line, y, { size: 31, weight: 420, align: 'start', x, room: 436, color: '#ececf0' }); y += line ? 48 : 30; }
  } else {
    write(say(['كُتبت على جهازك،', 'من سجلّاتك أنت.'], ['Written on your phone,', 'from your own records.']), 150, { size: 44, lead: 1.35 });
    write(say('أسبوع تجريبي، والكلمات كتبها التطبيق نفسه', 'A sample week, in the app’s own words'), 520, { size: 21, weight: 450, color: COLORS.muted });
    label(g, 'Disciline', W / 2, 590, { size: 27, weight: 800, font: 'Sora', align: 'center' });
  }
}

const PICTURES = {
  half() {
    const ramp = (x) => M + held(x) * lerp(120, -150, smooth(0, 1, 0) + clamp((x - 110) / 250));
    const bead = 110 + 250 * 0.25;
    light(H, [{ at(u, out) { out.x = across(u); out.y = ramp(out.x); const a = smooth(bead - 5, bead + 5, out.x); out.w = lerp(6, 1.8, a); out.l = lerp(1, 0.5, a); } }], { x: bead, y: ramp(bead), r: 14, alpha: 1 });
    write(say(['نصف ساعة من ساعتين', 'ليست صفرًا.'], ['Half an hour of two', 'is not zero.']), 92, { size: 46, lead: 1.3 });
    g.textAlign = 'left';
    label(g, '25%', 236, M + 130, { size: 138, weight: 750 });
    write(say('اليوم الجزئي يُحسب بقدره', 'A partial day counts for its part'), 622, { size: 24, weight: 450, color: COLORS.soft });
  },
  missed() {
    light(H, [flat(M, 4)]);
    const gaps = new Set([8, 9, 17, 23]);
    for (let i = 0; i < 30; i++) {
      const x = 32 + i * (W - 64) / 29;
      g.fillStyle = '#000'; g.beginPath(); g.arc(x, M, 9.5, 0, 7); g.fill();
      if (gaps.has(i)) { g.strokeStyle = COLORS.muted; g.lineWidth = 1.8; g.beginPath(); g.arc(x, M, 5.5, 0, 7); g.stroke(); } else disc(x, M, 6.5);
    }
    write(say(['فاتك يوم؟', 'الخطّ مستمر.'], ['Missed a day?', 'The line goes on.']), 140, { size: 58, lead: 1.25 });
    write(say('26 من آخر 30 يومًا', '26 of the last 30 days'), M + 104, { size: 34 });
    write(say('هذا أول ما تراه، لا سلسلة انقطعت', 'That is what you see first, not a broken streak'), M + 146, { size: 22, weight: 450, color: COLORS.soft });
  },
  brand() {
    light(H, [flat(M, 15)]);
    name(M - 7);
    write(say(['اعرف أين تمضي أيامك.', 'وقرّر أين تمضي القادمة.'], ['See where your days go.', 'Decide where they go next.']), M + 86, { size: 31, lead: 1.45 });
    credit(615);
  },
  'cover-1-twice'() {
    cover(say(['كل يوم', 'يحدث مرّتين.'], ['Every day', 'happens twice.']), [
      { at(u, out) { out.x = across(u); out.y = CM + wander(out.x); out.w = 6; } },
      { id: 'plan', width: 1.8, glow: 0.6, alpha: 0.85, at(u, out) { out.x = across(u); out.y = CM - 44 * held(out.x); } },
    ]);
  },
  'cover-2-say'() {
    cover(say(['اكتبها', 'كما تقولها.'], ['Write it', 'like you say it.']), [flat(CM, 1.8, 0.5)], () => {
      const at = ENGLISH ? [[200, 365], [385, 445]] : [[215, 285], [75, 195]];
      g.fillStyle = '#fff';
      at.forEach(([a, b]) => { g.beginPath(); g.roundRect(a, CM - 3.5, b - a, 7, 3.5); g.fill(); });
      write(say('الأسنان بكرا 5 المسا', 'dentist tomorrow 5pm'), CM + 74, { size: 32, weight: 600, color: COLORS.soft });
    });
  },
  'cover-3-slips'() {
    const lanes = (x) => 27 * slipAt((x - 400) / 110, [1, 1, 1], 1);
    cover(say(['ما تؤجّله', 'لا يختفي.'], ['Nothing', 'slips away.']), [
      split(CM, 400, 6), { id: 's', color: rgb(COLORS.amber), width: 4, at(u, out) { out.x = lerp(70, 400, u); out.y = CM - lanes(out.x); } },
    ], () => ring(g, 400, CM, 12, COLORS.amber, { width: 3, fill: 1 }));
  },
  'cover-4-outside'() { cover(say(['الخطّ', 'في كل مكان.'], ['The line', 'is everywhere.']), [split(CM, 330, 6)], () => disc(330, CM, 12)); },
  avatar() { light(540, [flat(270, 38)]); },
  'story-poll'() {
    light(TALL, [
      { at(u, out) { out.x = across(u); out.y = 400 + wander(out.x); out.w = 5; } },
      { id: 'plan', width: 1.8, glow: 0.6, alpha: 0.85, at(u, out) { out.x = across(u); out.y = 400 - 44 * held(out.x); } },
    ]);
    write(say(['يومك أمس:', 'كما خطّطت، أم كما مضى؟'], ['Yesterday:', 'as planned, or as it went?']), 215, { size: 42 });
  },
  'story-question'() {
    const lanes = (x) => 46 * slipAt((x - 440) / 130, [1, 1, 1], 0);
    light(TALL, [split(470, 440, 5), { id: 's', color: rgb(COLORS.amber), width: 4, at(u, out) { out.x = lerp(50, 440, u); out.y = 470 - lanes(out.x); } }]);
    ring(g, 440, 470 - 138, 11, COLORS.amber, { width: 3 });
    write(say(['ما المهمة التي', 'تؤجّلها منذ أسابيع؟'], ['What have you been', 'putting off for weeks?']), 190, { size: 42 });
  },
  'story-new'() {
    light(TALL, [split(470, 330, 6)]);
    disc(330, 470, 12);
    write(say('نشرنا شيئًا جديدًا.', 'Something new is up.'), 300, { size: 46 });
  },
};
// Covers for the highlights: what the line does, seen from close by.
const middle = (x, a) => smooth(90, 180, x) * (1 - smooth(360, 450, x)) * a;
Object.assign(PICTURES, {
  'highlight-1-idea'() { light(TALL, [split(CM, W / 2, 9)]); disc(W / 2, CM, 20); },
  'highlight-2-inside'() { light(TALL, [flat(CM, 8)]); [['blue', 165, 245], ['green', 262, 302], ['coral', 320, 375]].forEach(([c, a, b]) => capsule(g, a, b, CM, 32, COLORS[c])); },
  'highlight-3-answers'() { light(TALL, [flat(CM, 8), { id: 's', color: rgb(COLORS.amber), width: 7, at(u, out) { out.x = across(u); out.y = CM - middle(out.x, 74); } }]); },
});
for (let i = 0; i < YEAR; i++) PICTURES[`year-${i + 1}`] = () => year(i);
for (let i = 0; i < 5; i++) PICTURES[`letter-${i + 1}`] = () => letter(i);

// Short films

const Y = 470;
/** The end that both share: the line fills, the name stands on it, and whose work it is. */
function ending(t, at, words) {
  name(Y - 7, t, at);
  write(words, Y + 78, { size: 31, lead: 1.45, t, from: at + 0.75 });
  credit(716, go(t, at + 1.3, 1.2));
}
const dark = (t, length) => { const k = smooth(length - 0.45, length - 0.05, t); if (k) { g.fillStyle = `rgb(0 0 0 / ${k})`; g.fillRect(0, 0, W, TALL); } };
const lit = (t, out, x) => { const run = clamp((t - 0.1) / 0.7) ** 1.5 * (W + 90) - 40; out.x = Math.min(x, run); out.l *= t > 0.1 ? 1 : 0; };

// What the app's own parser says of these lines: the words it understood, and what they mean.
const LINES = ENGLISH ? [
  { at: 1.75, text: ['dentist', 'tomorrow', '5pm'], read: { 1: 'Tomorrow', 2: '5:00 PM' } },
  { at: 5.0, text: ['physics', 'review', 'every thursday', '#uni'], read: { 2: 'Every week', 3: 'Tag' } },
  { at: 8.4, text: ['hand in', 'the project', 'before sunday'], read: { 2: 'Deadline' } },
] : [
  { at: 1.75, text: ['موعد الأسنان', 'بكرا', '5 المسا'], read: { 1: 'غدًا', 2: '5:00 م' } },
  { at: 5.0, text: ['مراجعة فيزياء', 'كل خميس', '#جامعة'], read: { 1: 'كل أسبوع', 2: 'وسم' } },
  { at: 8.4, text: ['تسليم المشروع', 'قبل الأحد'], read: { 1: 'موعد نهائي' } },
];
const WORD = 0.34, LAND = 2.5, PLACES = ENGLISH ? [150, 290, 420] : [150, 290, 420];
const TONES = [COLORS.pink, COLORS.violet, COLORS.amber];

// One day on a real phone. The photograph has a hole for a screen; its line is the thread's.

const HOURS = [
  { at: 1.9, hour: 9 + 1 / 3, screen: 'day-0920', says: 'Two timers, one morning.' },
  { at: 3.75, hour: 12 + 1 / 6, screen: 'day-1210', says: 'A plan, written in a line.' },
  { at: 5.6, hour: 16 + 1 / 6, screen: 'day-1610', says: 'Everything so far.' },
  { at: 7.45, hour: 19.5, screen: 'day-1930', says: 'A note, drawn by hand.' },
  { at: 9.3, hour: 22.25, screen: 'day-2215', says: 'How the day went.' },
];
const photo = {};
const SHOT = { f: 0.815, x: 308, y: 253, w: 279, h: 616, line: 559.5, r: 27 }; // the screen in the photograph
function clockAt(hour) {
  const minutes = Math.round(hour * 60), h = Math.floor(minutes / 60) % 24;
  return [`${h % 12 || 12}:${String(minutes % 60).padStart(2, '0')}`, h < 12 ? 'AM' : 'PM'];
}

/** The phone in its room, showing the day at `t`. `lit` is how much of the room the light has reached. */
function room(t, lit, zoom, leave = 0) {
  const { f, x, y, w, h, line, r } = SHOT;
  g.save();
  g.translate(W / 2, CM);
  g.scale(f * zoom, f * zoom);
  g.translate(-447.5, -line);
  const on = go(t, HOURS[0].at - 0.35, 0.8) * (1 - smooth(0, 0.45, leave));
  g.fillStyle = '#000';
  g.fillRect(x - 6, y - 6, w + 12, h + 12);
  if (on > 0) {
    g.save();
    g.beginPath();
    g.roundRect(x - 1, y - 1, w + 2, h + 2, r);
    g.clip();
    g.globalAlpha = on;
    g.imageSmoothingQuality = 'high';
    const at = Math.max(0, HOURS.findLastIndex((stop) => t >= stop.at - 0.05)), p = at ? go(t, HOURS[at].at, 0.95) : 1;
    const wide = h * 390 / 844 + 2, left = x + w / 2 - wide / 2;
    if (p < 1) {
      g.drawImage(photo[HOURS[at - 1].screen], left - w * 0.28 * p, y - 1, wide, h + 2);
      g.fillStyle = `rgb(0 0 0 / ${0.6 * p})`;
      g.fillRect(x - 2, y - 2, w + 4, h + 4);
    }
    g.drawImage(photo[HOURS[at].screen], left + wide * (1 - p), y - 1, wide, h + 2);
    g.restore();
  }
  g.drawImage(photo.phone, 0, 0);
  g.restore();
  const end = (CM + 560 * f * zoom) / TALL;
  // The light comes in from the left, and the photograph ends in the dark above and below.
  const veil = (gradient, stops) => { stops.forEach(([at, a]) => gradient.addColorStop(clamp(at), `rgb(0 0 0 / ${a})`)); g.fillStyle = gradient; g.fillRect(0, 0, W, TALL); };
  if (lit < 1) veil(g.createLinearGradient(0, 0, W, 0), [[lit * 1.5 - 0.5, 0], [lit * 1.5, 1]]);
  veil(g.createLinearGradient(0, 0, 0, TALL), [[0, 1], [0.1, 0.55], [0.22, 0], [end - 0.17, 0], [end - 0.02, 1]]);
  if (leave) { g.fillStyle = `rgb(0 0 0 / ${leave})`; g.fillRect(0, 0, W, TALL); }
}
/** The clock, in the sky over the phone. */
function hour(t, alpha) {
  let at = HOURS[0].hour - 2.4 * (1 - go(t, HOURS[0].at - 0.3, 1.2));
  for (let i = 1; i < HOURS.length; i++) at = lerp(at, HOURS[i].hour, go(t, HOURS[i].at, 1.05));
  const [time, half] = clockAt(at);
  g.save();
  g.font = '750 84px Figtree';
  const wide = g.measureText(time).width;
  g.restore();
  const left = W / 2 - (wide + 52) / 2;
  label(g, time, left, 104, { size: 84, weight: 750, alpha });
  label(g, half, left + wide + 11, 125, { size: 28, weight: 600, color: COLORS.muted, alpha });
}

Object.assign(PICTURES, {
  'phone-post'() { // for the feed, 4 by 5, on the same line as all the others
    light(H, [flat(M, 0, 0)]);
    g.save();
    g.translate(0, M - CM);
    room(HOURS[2].at + 1.5, 1, 0.82);
    g.restore();
  },
  'cover-4-day'() {
    light(TALL, [flat(CM, 0, 0)]);
    room(HOURS[2].at + 1.5, 1, 0.8);
    write(['One whole day.'], 196, { size: 56 });
  },
});

const FILMS = {
  day: {
    length: 15.4,
    frame(t) {
      const end = 11.7, leave = smooth(end - 0.75, end - 0.15, t), full = go(t, end - 0.35, 1);
      light(TALL, [{
        at(u, out) { out.x = across(u); out.y = CM; out.l = 1; out.w = lerp(5, 15, full); if (t < 1.2) lit(t, out, out.x); },
      }]);
      const seen = smooth(0.2, 1.25, t);
      if (leave < 1) {
        g.save();
        // The thread hands over to the line of the photograph, and takes it back at the end.
        g.globalAlpha = smooth(0.15, 0.7, t) * (1 - leave);
        if (g.globalAlpha > 0) room(t, seen, 1 + 0.07 * smooth(0, end, t));
        g.restore();
      }
      write('This is one day.', 142, { size: 56, t, from: 0.25, to: 1.45 });
      hour(t, smooth(1.65, 2.05, t) * (1 - smooth(end - 0.8, end - 0.5, t)));
      HOURS.forEach(({ at, says }, i) => write(says, 184, { size: 25, weight: 500, color: COLORS.soft, t, from: at + 0.12, to: (HOURS[i + 1]?.at ?? end - 0.6) - 0.2 }));
      if (t > end) {
        name(CM - 7, t, end);
        write(['See where your days go.', 'Decide where they go next.'], CM + 88, { size: 31, lead: 1.45, t, from: end + 0.75 });
        credit(726, go(t, end + 1.3, 1.2));
      }
      dark(t, 15.4);
    },
  },
  say: {
    length: 15.6,
    frame(t) {
      const end = 12.9, full = go(t, end - 0.35, 1);
      const live = LINES.findLast((line) => t >= line.at - 0.05 && t < line.at + LAND + 0.7);
      const parts = [];
      if (live) {
        g.save();
        const font = (s) => { g.font = `700 ${s}px ${FACE}`; g.letterSpacing = ENGLISH ? `${-0.02 * s}px` : '0px'; };
        font(44);
        const space = g.measureText(' ').width, all = live.text.reduce((sum, w) => sum + g.measureText(w).width + space, -space);
        live.size = 44 * Math.min(1, 480 / all);
        font(live.size);
        const gap = g.measureText(' ').width, widths = live.text.map((w) => g.measureText(w).width), sum = widths.reduce((a, b) => a + b + gap, -gap);
        let x = W / 2 + (ENGLISH ? -1 : 1) * sum / 2;
        widths.forEach((w) => { parts.push(ENGLISH ? [x, x + w] : [x - w, x]); x += (ENGLISH ? 1 : -1) * (w + gap); });
        g.restore();
      }
      const fall = live ? go(t, live.at + LAND, 0.7) : 0;
      const strands = [{
        at(u, out) {
          out.x = across(u); out.y = Y; out.l = 1;
          out.w = lerp(lerp(4, 1.8, go(t, 1.2, 0.8)), 15, full);
          out.l = lerp(lerp(1, 0.5, go(t, 1.2, 0.8)), 1, full);
          if (t < 1) lit(t, out, out.x);
        },
      }];
      let caret = null;
      if (live) {
        live.text.forEach((_, i) => {
          const on = live.read[i] ? go(t, live.at + (i + 1) * WORD + 0.12, 0.6) : 0;
          if (on <= 0) return;
          const [a, b] = ENGLISH ? parts[i] : [parts[i][1], parts[i][0]], goal = PLACES[LINES.indexOf(live)];
          strands.push({ id: `w${i}`, width: 6.5, alpha: smooth(0, 0.2, on) * (1 - smooth(0.5, 1, fall)), at(u, out) { out.x = lerp(lerp(a, lerp(a, b, on), u), goal, fall); out.y = Y; } });
        });
        const typed = clamp(Math.floor((t - live.at) / WORD) + 1, 0, live.text.length);
        if (typed) { const [a, b] = parts[typed - 1]; caret = ENGLISH ? b + 10 : a - 10; }
      }
      light(TALL, strands, caret === null ? null : { x: lerp(caret, PLACES[LINES.indexOf(live)], fall), y: Y, r: 7, alpha: 1 - smooth(0.7, 1, fall) });
      LINES.forEach((line, i) => {
        // While the next line is written the line under it is kept clear.
        const busy = live && live !== line ? smooth(live.at - 0.25, live.at + 0.1, t) * (1 - smooth(live.at + LAND + 0.3, live.at + LAND + 0.65, t)) : 0;
        const p = go(t, line.at + LAND + 0.35, 0.6) * (1 - full) * (1 - busy);
        if (p <= 0) return;
        if (i === 0) capsule(g, PLACES[i] - 15, PLACES[i] + 15, Y, 19 * p, TONES[i], p);
        else if (i === 1) ring(g, PLACES[i], Y, 9 * p, TONES[i], { width: 3, alpha: p });
        else diamond(g, PLACES[i], Y, 7.5 * p, TONES[i], p);
      });
      if (live) {
        g.save();
        g.font = `700 ${live.size}px ${FACE}`;
        g.letterSpacing = ENGLISH ? `${-0.02 * live.size}px` : '0px';
        g.direction = ENGLISH ? 'ltr' : 'rtl';
        g.textAlign = ENGLISH ? 'left' : 'right';
        g.fillStyle = '#fff';
        const goal = PLACES[LINES.indexOf(live)], k = lerp(1, 0.06, fall);
        live.text.forEach((word, i) => {
          const p = go(t, live.at + i * WORD, 0.5);
          if (p <= 0) return;
          g.save();
          g.globalAlpha = smooth(0, 0.5, p) * (1 - smooth(0.45, 0.95, fall));
          g.translate(lerp(ENGLISH ? parts[i][0] : parts[i][1], goal, fall), lerp(Y - 26, Y, fall) + (1 - p) * 10);
          g.scale(k, k);
          g.fillText(word, 0, 0);
          g.restore();
          const shown = live.read[i] ? go(t, live.at + (i + 1) * WORD + 0.25, 0.7) * (1 - smooth(live.at + LAND - 0.1, live.at + LAND + 0.15, t)) : 0;
          if (shown > 0) label(g, live.read[i], (parts[i][0] + parts[i][1]) / 2, Y + 36 + (1 - shown) * -12, { size: 19, weight: 500, align: 'center', color: COLORS.soft, alpha: shown });
        });
        g.restore();
      }
      write(say(['كيف تقولها', 'لصديقك؟'], ['How would you', 'tell a friend?']), 205, { size: 54, t, from: 0.35, to: 4.3 });
      write(say(['اكتبها', 'كما تقولها.'], ['Write it', 'like you say it.']), 205, { size: 54, t, from: 4.9, to: 11.3 });
      write(say('والتطبيق يفهم الباقي.', 'The app gets the rest.'), 232, { size: 46, t, from: 11.5, to: end - 0.5 });
      if (t > end) ending(t, end, say(['اعرف أين تمضي أيامك.', 'وقرّر أين تمضي القادمة.'], ['See where your days go.', 'Decide where they go next.']));
      dark(t, 15.6);
    },
  },
  slips: {
    length: 14.6,
    frame(t) {
      const AT = [1.7, 2.95, 4.2], HOME = 8.6, DONE = 9.15, end = 11.2, NOW = 420, DAY = 120;
      const steps = AT.map((at) => go(t, at, 0.95)), home = go(t, HOME, 0.95), done = go(t, DONE, 0.6), full = go(t, end - 0.35, 1);
      const gone = 1 - smooth(end - 0.75, end - 0.4, t), base = Y + 70 * go(t, 1, 1) * (1 - full);
      const lanes = (d) => 50 * slipAt(d, steps, home);
      const strands = [{
        at(u, out) {
          out.x = across(u); out.y = base;
          const a = smooth(NOW - 5, NOW + 5, out.x) * go(t, 0.9, 0.9);
          out.w = lerp(lerp(5.5, 1.5, a), 15, full); out.l = lerp(lerp(1, 0.42, a), 1, full);
          if (t < 1) lit(t, out, out.x);
        },
      }];
      if (t > AT[0]) strands.push({ id: 's', color: rgb(COLORS.amber), width: 4, alpha: smooth(0, 0.1, steps[0]) * gone, at(u, out) { const d = lerp(-3, 0, u); out.x = NOW + d * DAY; out.y = base - lanes(d); } });
      const on = smooth(0.9, 1.3, t) * gone;
      light(TALL, strands, { x: NOW, y: base, r: 10, alpha: on });
      g.save();
      g.globalAlpha = on;
      say(['الجمعة', 'السبت', 'الأحد', 'الآن'], ['Fri', 'Sat', 'Sun', 'Now']).forEach((day, i) => label(g, day, NOW + (i - 3) * DAY, base + 40, { size: 17, weight: i === 3 ? 700 : 500, color: i === 3 ? '#fff' : COLORS.muted, align: 'center' }));
      const moved = smooth(0, 0.45, steps[0]), x = lerp(NOW - 3 * DAY, NOW, moved), y = base - lanes((x - NOW) / DAY);
      ring(g, NOW - 3 * DAY, base, 6, COLORS.amber, { width: 2, alpha: 0.8 });
      disc(NOW, base, 10);
      ring(g, x, y, 12 * (1 + 0.35 * Math.sin(Math.PI * clamp((t - DONE) / 0.35))), COLORS.amber, { width: 3.5, fill: done });
      const up = smooth(0.5, 1, moved) * (1 - smooth(0.05, 0.4, home)), count = AT.filter((at) => t > at + 0.3).length;
      const counts = say(['', 'تأجلت مرة', 'تأجلت مرتين', 'تأجلت 3 مرات'], ['', 'Postponed once', 'Postponed twice', 'Postponed 3 times']);
      const fresh = Math.min(...AT.map((at) => Math.abs(t - at - 0.3)));
      label(g, say('الاتصال بصاحب البيت', 'Call the landlord'), NOW + 18, y - 56, { size: 23, weight: 700, align: 'right', alpha: up });
      label(g, counts[count], NOW + 18, y - 29, { size: 18, weight: 450, color: COLORS.muted, align: 'right', alpha: up * smooth(0.02, 0.18, fresh) });
      label(g, say('تمّت', 'Done'), NOW + 26, base - 34, { size: 23, weight: 700, color: COLORS.amber, alpha: done });
      g.restore();
      write(say(['كم مرة', 'أجّلتها؟'], ['How many times', 'did you put it off?']), 185, { size: 54, t, from: 0.3, to: 4.9 });
      write(say(['هنا، التأجيل', 'لا يختفي.'], ['Here, putting off', 'stays in sight.']), 185, { size: 54, t, from: 5.5, to: 8.1 });
      write(say('إلى أن تُنهيها.', 'Until you get it done.'), 210, { size: 50, t, from: 8.5, to: end - 0.55 });
      if (t > end) ending(t, end, say('ما تؤجّله لا يختفي.', 'Nothing slips away.'));
      dark(t, 14.6);
    },
  },
};

await Promise.all(['800 40px Sora', '750 40px Figtree', '450 40px Figtree', '750 40px Vazirmatn', '450 40px Vazirmatn'].map((font) => document.fonts.load(font, 'Aخط')));
await Promise.all(['phone', ...HOURS.map(({ screen }) => screen)].map(async (name) => {
  const img = new Image();
  img.src = name === 'phone' ? 'photos/phone.webp' : `../presentation/assets/screens/${name}.webp`;
  await img.decode();
  photo[name] = img;
}));
globalThis.reel = {
  names: Object.keys(PICTURES),
  lengthOf: (film) => FILMS[film].length,
  picture(name) { PICTURES[name](); return canvas.toDataURL('image/png'); },
  shoot(film, t) { FILMS[film].frame(t); return canvas.toDataURL('image/jpeg', 0.97); },
};
