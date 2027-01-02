// A line written the way it would be said. The thread is the underline of the field, the
// bead its caret. What the app's parser understands lights up; then the line lands in time.

import { tr } from '../core/lang.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { COLORS, diamond, label } from '../core/draw.js';
import { NOW, dayStart, details, meaning, occurrences, planned, tickText } from './quick-add/words.js';

const SAMPLES = 220;
const EXAMPLES = tr([
  'Gym tomorrow at 6pm for an hour',
  'بكرا 5 المسا مراجعة فيزياء #جامعة',
  'Finish essay by Thursday, high priority',
  'Water plants every 3 days',
  'Call mum',
], [
  'بكرا 5 المسا مراجعة فيزياء #جامعة',
  'موعد الأسنان بكرا 5 المسا',
  'تسليم المشروع قبل الأحد',
  'مراجعة فيزياء كل خميس #جامعة',
  'Gym tomorrow at 6pm for an hour',
]);
const HINT = tr('Physics review tomorrow 5 pm #uni', 'مراجعة فيزياء بكرا 5 المسا #جامعة');
const isArabic = (text) => /^[^A-Za-z\u0600-\u06ff]*[\u0600-\u06ff]/.test(text);
const wordsOf = (text) => [...text.matchAll(/\S+/g)].map((m) => ({ text: m[0], start: m.index, end: m.index + m[0].length }));

const s = {
  text: '', shown: 0, read: null, engine: null, typing: null, example: true,
  rows: [], size: 60, box: {}, words: [], tokens: new Map(), caret: { x: 0, y: 0, row: 0 },
  path: null, item: null, titleWords: [],
};

// Measuring

/** The rectangles of a stretch of the drawn text, one for each row it runs over. */
function stretches(start, end) {
  const range = document.createRange(), node = s.mirror.firstChild;
  if (!node || start >= end) return [];
  range.setStart(node, start);
  range.setEnd(node, end);
  const origin = s.mirror.getBoundingClientRect(), found = new Map();
  for (const r of range.getClientRects()) {
    if (!r.width) continue;
    const row = clamp(Math.floor((r.top + r.height / 2 - origin.top) / s.pitch), 0, s.rows.length - 1);
    const x0 = r.left - origin.left + s.box.x, x1 = x0 + r.width;
    const old = found.get(row);
    found.set(row, { row, x0: Math.min(x0, old?.x0 ?? x0), x1: Math.max(x1, old?.x1 ?? x1) });
  }
  return [...found.values()];
}

/** The narrowest width, at 100px, in which the words take `rows` rows at most. */
function narrowest(widths, space, rows) {
  let low = Math.max(...widths), high = widths.reduce((a, b) => a + b + space, 0);
  for (let i = 0; i < 18; i++) {
    const middle = (low + high) / 2;
    let count = 1, x = -space;
    for (const w of widths) {
      if (x + space + w > middle) { count++; x = w; } else x += space + w;
    }
    if (count <= rows) high = middle; else low = middle;
  }
  return high;
}

/** As large as the screen allows, on as few rows as still look large. */
function fit({ view }) {
  const text = s.text || HINT;
  const { w, h, short, tall } = view;
  s.dir = isArabic(text) ? -1 : 1;
  s.say.dir = s.dir < 0 ? 'rtl' : 'ltr';
  const width = (value) => { s.ruler.textContent = value; return s.ruler.getBoundingClientRect().width; };
  const space = width('n n') - width('nn');
  const widths = wordsOf(text).map((word) => width(word.text));
  if (!widths.length) widths.push(1);
  const room = w - 2 * view.side, cap = tall ? w * 0.135 : Math.min(w * 0.088, h * 0.15);
  let best = null;
  for (let rows = 1; rows <= (short ? 1 : tall ? 3 : 2); rows++) {
    const wide = narrowest(widths, space, rows);
    const size = Math.min(cap, (room - 4) / wide * 100);
    if (!best || size > best.size * 1.05) best = { rows, wide, size };
    if (size >= cap * (tall ? 0.8 : 0.5)) break;
  }
  s.size = Math.max(16, best.size);
  s.meaningSize = clamp(s.size * 0.24, 14, 24);
  s.pitch = s.size * 1.2 + (best.rows > 1 ? s.meaningSize + 32 : 0);
  const boxWidth = Math.min(room, best.wide * s.size / 100 + 4);
  Object.assign(s.say.style, { fontSize: `${s.size}px`, lineHeight: `${s.pitch}px` });
  s.mirror.style.width = `${boxWidth}px`;
  s.mirror.textContent = text;
  const count = Math.max(1, Math.round(s.mirror.offsetHeight / s.pitch));
  const top = h * (short ? 0.37 : tall ? 0.36 : 0.44) - count * s.pitch / 2;
  s.box = { x: (w - boxWidth) / 2, y: top };
  for (const part of [s.mirror, s.field]) {
    Object.assign(part.style, { left: `${s.box.x}px`, top: `${top}px`, width: `${boxWidth}px` });
  }
  s.field.style.height = `${count * s.pitch}px`;
  s.rows = Array.from({ length: count }, (_, i) => {
    const middle = top + (i + 0.5) * s.pitch - (count > 1 ? (s.meaningSize + 20) / 2 : 0);
    return { middle, y: middle + s.size * (s.dir < 0 ? 0.76 : 0.64) };
  });
  // Rows leave room under them for what was understood.
  const lift = s.rows[0].middle - (top + s.pitch / 2);
  s.mirror.style.marginTop = s.field.style.marginTop = `${lift}px`;
}

function setCaret(ctx, instant) {
  const focused = document.activeElement === s.field && !s.typing;
  const at = focused ? s.field.selectionEnd : s.shown;
  const before = s.text ? wordsOf(s.text.slice(0, at)).at(-1) : null;
  let place = { row: 0, x: s.dir < 0 ? s.box.x + parseFloat(s.mirror.style.width) : s.box.x };
  if (before) {
    const r = stretches(before.start, before.end).at(-1);
    if (r) place = { row: r.row, x: s.dir < 0 ? r.x0 : r.x1 };
  } else if (s.text) {
    const r = stretches(0, wordsOf(s.text)[0]?.end ?? 0)[0];
    if (r) place = { row: 0, x: s.dir < 0 ? r.x1 : r.x0 };
  }
  s.caret = { ...place, x: place.x + s.dir * s.size * 0.16 };
  const x = ctx.spring('caretX', s.caret.x, { response: 0.3 }).to(s.caret.x);
  const y = ctx.spring('caretY', 0, { response: 0.3 }).to(s.rows[s.caret.row].y);
  if (instant) { x.jump(x.target); y.jump(y.target); }
}

// Understanding

function understand(ctx, { instant = false } = {}) {
  const text = s.text.slice(0, s.shown);
  s.read = s.engine && text.trim() ? s.engine.parse(text, NOW) : null;
  const live = new Set(), count = {};
  for (const token of s.read?.tokens ?? []) {
    const n = count[token.kind] = (count[token.kind] ?? -1) + 1;
    const parts = stretches(token.start, token.end);
    const widest = parts.reduce((a, b) => (b.x1 - b.x0 > a.x1 - a.x0 ? b : a), parts[0]);
    parts.forEach((part, i) => {
      const id = `${token.kind}${n}-${i}`;
      const on = ctx.spring(id, 0, { response: 0.5 }).to(1);
      const old = s.tokens.get(id);
      const element = old?.element ?? s.meanings.appendChild(Object.assign(document.createElement('span'), { className: 'meaning' }));
      const words = part === widest ? meaning(token, n, s.read, s.dir < 0) : null;
      s.tokens.set(id, { ...part, y: s.rows[part.row].y, dir: s.dir, on, element, words });
      if (instant) on.jump(1);
      live.add(id);
    });
  }
  for (const [id, token] of s.tokens) if (!live.has(id)) token.on.to(0);
  placeMeanings(ctx, live);
  clearTimeout(s.telling);
  if (!s.typing) s.telling = setTimeout(() => { s.status.textContent = s.read ? details(s.read, s.dir < 0) : ''; }, 700);
}

/** Each meaning under its own words, pushed apart where they would touch. */
function placeMeanings({ view }, live) {
  s.rows.forEach((_, row) => {
    const all = [...live].map((id) => s.tokens.get(id)).filter((t) => t.row === row && t.words).sort((a, b) => a.x0 - b.x0);
    const gap = 16, room = view.w - 2 * view.side;
    for (const form of ['long', 'short']) {
      for (const t of all) {
        t.element.textContent = t.words[form];
        t.width = t.element.offsetWidth;
      }
      if (all.reduce((sum, t) => sum + t.width + gap, -gap) <= room) break;
    }
    let edge = view.side;
    for (const t of all) { t.left = Math.max(edge, (t.x0 + t.x1 - t.width) / 2); edge = t.left + t.width + gap; }
    edge = view.w - view.side;
    for (const t of all.reverse()) { t.left = Math.min(t.left, edge - t.width); edge = t.left - gap; }
  });
  for (const id of live) if (!s.tokens.get(id).words) s.tokens.get(id).element.textContent = '';
}

/** Everything that depends on the text or the screen. */
function refresh(ctx, options = {}) {
  fit(ctx);
  s.say.classList.toggle('empty', !s.text);
  setCaret(ctx, options.instant);
  understand(ctx, options);
  prepareLanding(ctx);
}

// Writing by itself

function write(ctx, text) {
  s.field.value = '';
  Object.assign(s, { text, shown: 0, example: true, typing: { wait: 0.35 } });
  refresh(ctx);
  if (ctx.reduced) finishTyping(ctx);
}

function finishTyping(ctx, instant = false) {
  s.typing = null;
  s.shown = s.text.length;
  s.field.value = s.text;
  refresh(ctx, { instant });
}

/** English letter by letter; Arabic in whole words, so that its letters stay joined. */
function typeOn(ctx, dt) {
  s.typing.wait -= dt;
  if (s.typing.wait > 0) return;
  const word = wordsOf(s.text).find((w) => w.end > s.shown);
  if (!word) { finishTyping(ctx); return; }
  s.shown = s.dir < 0 ? word.end : Math.max(word.start, s.shown) + 1;
  const ended = s.shown === word.end;
  s.typing.wait = s.dir < 0 ? 0.32 : ended ? 0.13 : 0.045 + 0.03 * ((s.shown * 7) % 3) / 2;
  setCaret(ctx);
  if (ended) understand(ctx);
}

/** What is still to be typed is there, so that nothing moves, but out of sight. */
function hideUnwritten() {
  const node = s.mirror.firstChild;
  if (!globalThis.Highlight || !node) return;
  if (!s.typing) { CSS.highlights.delete('unwritten'); return; }
  const range = new Range();
  range.setStart(node, Math.min(s.shown, node.length));
  range.setEnd(node, node.length);
  CSS.highlights.set('unwritten', new Highlight(range));
}

// Landing

function prepareLanding(ctx) {
  const { view } = ctx, arabic = s.dir < 0, { read } = s;
  const y = view.h * (view.short ? 0.56 : 0.58), left = view.w * (view.mobile ? 0.1 : 0.12);
  const at = read ? planned(read) : null;
  const dates = read && at ? occurrences(read, at.hours) : [];
  const far = Math.max(4, dates.length > 1 ? dates[Math.min(3, dates.length - 1)] : at?.hours ?? 26);
  const perHour = (view.w * (dates.length > 1 ? 0.88 : view.mobile ? 0.76 : 0.74) - left) / far;
  s.item = { y, left, perHour, dates, deadline: at?.deadline, length: (read?.duration ?? 0) / 60, x: at ? left + at.hours * perHour : null };

  const title = read ? read.title : s.text;
  s.landed.textContent = title || (arabic ? 'اكتب عنوانًا' : 'Write what it is about');
  s.landed.classList.toggle('missing', !title);
  s.details.textContent = read ? details(read, arabic) : '';
  s.verdict.textContent = !read || at ? tr('It takes its place on the line.', 'تأخذ مكانها على الخط.') : tr('No day yet. It goes to the tasks not planned.', 'بلا يوم بعد. تذهب إلى المهام غير المخطّطة.');

  const room = view.w - 2 * view.side;
  s.landing.style.maxWidth = `${room}px`;
  s.landed.style.fontSize = `${s.landedSize = Math.min(s.size, clamp(Math.min(view.w * 0.055, view.h * 0.085), 26, 76), title.length > 40 ? 30 : 99)}px`;
  const { offsetWidth: w, offsetHeight: h } = s.landing;
  const x = at ? clamp(s.item.x + s.item.length * perHour / 2 - w / 2, view.side, view.w - view.side - w) : (view.w - w) / 2;
  const top = at ? y - h - (view.short ? 24 : 44) : y + (view.short ? 34 : 70);
  Object.assign(s.landing.style, { left: `${x}px`, top: `${top}px` });

  // Every word flies by itself: those of the title to their place in it, the others into the line.
  const range = document.createRange(), node = s.landed.firstChild, origin = s.landing.getBoundingClientRect();
  const goals = title ? wordsOf(title) : [];
  s.flight.replaceChildren();
  s.words = wordsOf(s.text).map((word) => {
    const from = stretches(word.start, word.end)[0];
    const token = read?.tokens.some((t) => t.start < word.end && t.end > word.start);
    const goal = !token && goals[0] && word.text.startsWith(goals[0].text) ? goals.shift() : null;
    let to = null;
    if (goal) {
      range.setStart(node, goal.start);
      range.setEnd(node, goal.end);
      const r = range.getBoundingClientRect();
      to = { x: x + r.left - origin.left, y: top + r.top + r.height / 2 - origin.top };
    }
    const element = s.flight.appendChild(document.createElement('span'));
    element.textContent = goal ? goal.text : word.text;
    return { element, to, x: from?.x0 ?? 0, y: s.rows[from?.row ?? 0].middle };
  });
}

function fly(ctx) {
  const p = ctx.spring('land').value, flying = p > 0.001, { item } = s;
  s.say.classList.toggle('flying', flying);
  s.landing.style.opacity = smooth(0.8, 1, p);
  if (!flying) return;
  for (const { element, to, x, y } of s.words) {
    const goal = to ?? { x: item.x ?? x, y: item.y };
    const scale = lerp(1, to ? s.landedSize / s.size : 0.08, p);
    element.style.transform = `translate(${lerp(x, goal.x, p)}px, ${lerp(y, goal.y, p) - s.size * scale / 2}px) scale(${scale})`;
    element.style.opacity = to ? 1 : 1 - smooth(0.25, 0.8, p);
  }
}

// The line

/** Where the thread runs: under each row, turning round out of sight between them. */
function route(view, land, i) {
  const u = i / (SAMPLES - 1), n = s.rows.length;
  const row = Math.min(n - 1, Math.floor(u * n)), part = u * n - row;
  const straightX = lerp(-40, view.w + 40, u);
  return {
    row,
    x: lerp(lerp(-40, view.w + 40, row % 2 ? 1 - part : part), straightX, land),
    y: lerp(s.rows[row].y, s.item.y, land),
  };
}

function drawTime(ctx, g, p) {
  const { view } = ctx, { item } = s, { y, left, perHour } = item, arabic = s.dir < 0;
  const size = view.mobile || view.short ? 13 : 16;
  const step = [3, 6, 24, 48, 168, 720, 2160, 8760].find((hours) => hours * perHour >= size * 5) ?? 17520;
  g.save();
  g.globalAlpha *= smooth(0.4, 1, p);
  label(g, arabic ? 'الآن' : 'Now', left, y + 32, { size, align: 'center' });
  g.fillStyle = COLORS.faint;
  for (let hours = dayStart; left + hours * perHour < view.w - 24; hours += step) {
    const x = left + hours * perHour;
    if (x < left + size * 3.4) continue;
    g.fillRect(x - 0.5, y + 9, 1, 7);
    label(g, tickText(hours, step, arabic), x, y + 32, { size, weight: 450, color: COLORS.muted, align: 'center' });
  }
  const height = view.mobile || view.short ? 16 : 24;
  item.dates.forEach((hours, i) => {
    const x = left + hours * perHour, alpha = i ? 0.5 : 1;
    if (x > view.w + 40) return;
    if (item.deadline) { diamond(g, x, y, height * 0.38, COLORS.ink, alpha); return; }
    const width = Math.max(height, item.length * perHour);
    g.save();
    g.globalAlpha *= alpha;
    g.fillStyle = '#000';
    g.strokeStyle = COLORS.ink;
    g.lineWidth = 3;
    g.beginPath();
    g.roundRect(item.length ? x : x - height / 2, y - height / 2, width, height, height / 2);
    g.fill();
    g.stroke();
    g.restore();
  });
  g.restore();
}

export default {
  id: 'quick-add',
  title: tr('Say it', 'قلها'),
  beats: 2,
  html: `
    <h2 class="lede ask" data-beat="0-0">${tr('Write it the way you would say it.', 'اكتبها كما تقولها.')}</h2>
    <p class="lede ask verdict" data-beat="1"></p>
    <div class="say" data-in="1">
      <span class="ruler" aria-hidden="true"></span>
      <div class="mirror" aria-hidden="true"></div>
      <div class="meanings" aria-hidden="true"></div>
      <div class="flight" aria-hidden="true"></div>
      <div class="landing"><p class="landed"></p><p class="note details"></p></div>
      <div class="writing" data-beat="0-0"><textarea rows="1" maxlength="90" aria-label="${tr('Write a task or an appointment', 'اكتب مهمة أو موعدًا')}"
        placeholder="${HINT}" spellcheck="false" autocomplete="off" enterkeyhint="done"></textarea></div>
    </div>
    <div class="unseen" role="status"></div>
    <div class="under">
      <div class="examples" data-beat="0-0">${EXAMPLES.map((text) => `<button type="button"${isArabic(text) ? ' lang="ar" dir="rtl"' : ''}>${text}</button>`).join('')}</div>
      <p class="note" data-beat="0-0">${tr('Type your own, then press Enter. The app’s own parser reads it, compiled for this page.', 'اكتب جملتك ثم اضغط Enter. يقرؤها محلّل التطبيق نفسه، مُترجمًا لهذه الصفحة.')}</p>
      <div class="examples again" data-beat="1"><button type="button">${tr('Write another', 'اكتب أخرى')}</button></div>
    </div>`,

  mount(ctx) {
    for (const [key, selector] of Object.entries({
      say: '.say', ruler: '.ruler', mirror: '.mirror', meanings: '.meanings', flight: '.flight', landing: '.landing',
      landed: '.landed', details: '.details', field: 'textarea', status: '[role=status]', verdict: '.verdict',
    })) s[key] = ctx.$(selector);
    const { field } = s;
    // Touching the field stops the example, which the first key then replaces.
    field.addEventListener('focus', () => {
      if (s.typing) { s.text = s.text.slice(0, s.shown); finishTyping(ctx); }
      if (s.example) field.select();
    });
    field.addEventListener('click', () => { if (s.example) field.select(); });
    field.addEventListener('input', () => {
      field.value = field.value.replace(/\n/g, ' ');
      Object.assign(s, { text: field.value, shown: field.value.length, example: false });
      refresh(ctx);
    });
    field.addEventListener('keydown', (event) => {
      if (event.key !== 'Enter' || event.isComposing) return;
      event.preventDefault();
      if (s.text.trim()) { field.blur(); ctx.setBeat(1); }
    });
    document.addEventListener('selectionchange', () => {
      if (ctx.current && document.activeElement === field && !s.typing) setCaret(ctx);
    });
    ctx.$('.under .examples').addEventListener('click', (event) => {
      const button = event.target.closest('button');
      if (button) write(ctx, button.textContent);
    });
    ctx.$('.again button').addEventListener('click', () => {
      ctx.setBeat(0);
      field.focus();
      field.select();
    });
    s.text = EXAMPLES[0];
    refresh(ctx, { instant: true });
    document.fonts.ready.then(() => refresh(ctx, { instant: true }));
  },

  resize(ctx) {
    s.path = null;
    refresh(ctx, { instant: true });
  },

  enter(ctx, { beat }) {
    s.path = null;
    ctx.loadEngine().then((engine) => {
      s.engine = engine;
      refresh(ctx, { instant: ctx.beat === 1 });
    }, () => {});
    for (const token of s.tokens.values()) token.on.jump(0);
    ctx.spring('land', 0, { response: 0.95 }).jump(beat);
    write(ctx, EXAMPLES[0]);
    if (beat) finishTyping(ctx, true);
    else if (s.typing) s.typing.wait = 1.3;
    setCaret(ctx, true);
  },

  beat(ctx, n) {
    if (n && !s.text.trim()) s.text = EXAMPLES[0];
    if (n && (s.typing || s.shown < s.text.length)) finishTyping(ctx);
    ctx.spring('land').to(n);
  },

  leave() { s.typing = null; clearTimeout(s.telling); },

  strands(ctx) {
    const { view } = ctx, land = ctx.spring('land').value;
    const caretX = ctx.spring('caretX').value, { item } = s;
    const main = {
      at(u, out) {
        const i = Math.round(u * (SAMPLES - 1)), goal = route(view, land, i);
        out.x = s.path?.x[i] ?? goal.x;
        out.y = s.path?.y[i] ?? goal.y;
        // Behind the caret is written, whichever way the words run. Ahead is still open.
        const ahead = goal.row - s.caret.row || (out.x - caretX) * s.dir;
        const written = goal.row === s.caret.row ? 1 - smooth(-4, 30, ahead) : ahead < 0 ? 1 : 0;
        const past = 1 - smooth(-4, 14, out.x - item.left);
        out.w = lerp(lerp(1.5, 2.5, written), lerp(2, 6, past), land);
        out.l = lerp(lerp(0.2, 0.45, written), lerp(0.34, 1, past), land);
      },
    };
    const lit = [];
    for (const [id, token] of s.tokens) {
      const on = token.on.value;
      if (on < 0.004) continue;
      const start = token.dir < 0 ? token.x1 : token.x0, end = lerp(start, token.dir < 0 ? token.x0 : token.x1, on);
      lit.push({
        id, width: Math.max(4, s.size * 0.075), alpha: on * (1 - smooth(0.5, 0.95, land)),
        at(u, out) {
          const x = lerp(start, end, u);
          out.x = lerp(x, item.x ?? x, land);
          out.y = lerp(token.y, item.y, land);
        },
      });
    }
    return [main, ...lit];
  },

  bead(ctx) {
    const land = ctx.spring('land').value;
    return {
      x: lerp(ctx.spring('caretX').value, s.item.left, land),
      y: lerp(ctx.spring('caretY').value, s.item.y, land),
      r: ctx.view.mobile ? 7 : 9,
    };
  },

  draw(ctx, g) {
    const land = ctx.spring('land').value;
    if (land > 0.4) drawTime(ctx, g, land);
  },

  frame(ctx, t, dt) {
    if (s.typing && ctx.beat === 0) typeOn(ctx, dt);
    // A change of rows bends the line there instead of cutting to it.
    const land = ctx.spring('land').value, fresh = !s.path;
    s.path ??= { x: new Float32Array(SAMPLES), y: new Float32Array(SAMPLES) };
    const share = fresh || ctx.reduced || land > 0 ? 1 : 1 - Math.exp(-dt * 13);
    for (let i = 0; i < SAMPLES; i++) {
      const goal = route(ctx.view, land, i);
      s.path.x[i] = lerp(s.path.x[i], goal.x, share);
      s.path.y[i] = lerp(s.path.y[i], goal.y, share);
    }
    hideUnwritten();
    for (const [id, token] of s.tokens) {
      const on = token.on.value;
      if (on < 0.004 && token.on.target === 0) { token.element.remove(); s.tokens.delete(id); continue; }
      const drop = lerp(0, s.size * 0.1 + 12, on);
      token.element.style.transform = `translate(${token.left ?? 0}px, ${token.y + drop}px)`;
      token.element.style.opacity = smooth(0.3, 1, on) * (1 - smooth(0, 0.25, land));
    }
    fly(ctx);
  },
};
