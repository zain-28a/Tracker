import { capsule, COLORS } from '../core/draw.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { arrowSteps, draggable } from '../core/parts.js';
import { Letters, Surface, stage } from './on-the-line.js';

const HUES = ['blue', 'green', 'amber', 'violet', 'cyan', 'pink', 'lime', 'coral'].map((name) => COLORS[name]);
const NARROW = 9; // px: shorter visits join their neighbours

const surface = new Surface();
let word, digits, wordX, digitsX, place, high;
let since = 0, picked = null, lifts = new Map(), hues, stops = [];

const two = (n) => String(n).padStart(2, '0');
const figure = (ms) => {
  const s = Math.min(359999, Math.floor(ms / 1000));
  return `${two(Math.floor(s / 3600))}:${two(Math.floor(s / 60) % 60)}:${two(s % 60)}`;
};
const duration = (ms) => {
  const s = Math.max(1, Math.round(ms / 1000)), m = Math.floor(s / 60);
  if (m >= 60) return `${Math.floor(m / 60)} h ${m % 60} min`;
  return m ? `${m} min ${s % 60} s` : `${s} s`;
};
// English words, but the clock the device uses.
const { hourCycle } = new Intl.DateTimeFormat(undefined, { hour: 'numeric' }).resolvedOptions();
const time = (date) => new Intl.DateTimeFormat('en', { hour: 'numeric', minute: '2-digit', hourCycle }).format(date);

/** How much time the screen spans: now stays between two thirds and nine tenths of it. */
const horizon = (ms) => 30000 * 1.4 ** Math.max(0, Math.ceil(Math.log(ms / 0.9 / 30000) / Math.log(1.4)));

const write = (element, text) => { if (element.textContent !== text) element.textContent = text; };

function measure({ view, $ }) {
  place = stage(view);
  high = clamp(place.size * 0.13, 18, 32);
  for (const letters of [word, digits]) letters.root.style.fontSize = `${place.size}px`;
  wordX = word.measure('Disciline');
  digitsX = digits.measure('00:00:00');
  $('.strip').style.top = `${place.y}px`;
  $('.ends').style.top = `${place.y + high / 2 + (view.short ? 8 : 18)}px`;
  $('.pick').style.top = `${place.y + high / 2 + (view.short ? 30 : 58)}px`;
  $('.under').style.top = `${place.y + place.bar / 2 + place.size * 0.26}px`;
}

/** The visits as stops on the line, very short neighbours in one. */
function gather(ctx, width) {
  const start = ctx.session.startedAt.getTime(), scale = width / horizon(ctx.session.elapsed);
  const list = [];
  ctx.session.spans.forEach((visit, i, all) => {
    const from = i ? visit.start - start : 0, to = visit.end - start;
    const live = i === all.length - 1, small = (to - from) * scale < NARROW && !live;
    const last = list.at(-1);
    if (small && last?.small) { last.to = to; last.visits.push(visit); }
    else list.push({ from, to, small, live, visits: [visit] });
  });
  for (const stop of list) {
    stop.key = stop.visits[0].start;
    stop.main = stop.visits.reduce((a, b) => (b.end - b.start > a.end - a.start ? b : a));
    stop.color = stop.visits.length > 1 ? COLORS.soft : hues.get(stop.main.id);
  }
  return list;
}

const chosen = () => stops.find((stop) => stop.visits.some((visit) => visit.start === picked)) ?? stops.at(-1);

/** The stop at a place on the screen, or the nearest one. */
function pickAt(ctx, x) {
  const at = (x - ctx.view.side) / (ctx.view.w - 2 * ctx.view.side) * ctx.spring('span').value;
  picked = (stops.find((stop) => at <= stop.to) ?? stops.at(-1)).key;
}

export default {
  id: 'close',
  title: 'Your line',
  beats: 2,
  html: `
    <div class="words" data-beat="0-0">
      <h2 class="title" data-in="0">You have been on the line, too.</h2>
      <p class="lede" data-in="1">Slide along it to see each scene. None of this leaves the page.</p>
    </div>
    <div class="mark figure" role="timer"></div>
    <h2 class="mark wordmark" role="img" aria-label="Disciline"></h2>
    <div data-beat="0-0" class="day">
      <div class="strip" role="slider" tabindex="0" aria-label="Your visit, scene by scene" aria-valuemin="1"></div>
      <div class="ends note"><span class="start"></span><span class="now">now</span></div>
      <div class="pick"><span class="dot"></span><b></b><span class="long"></span><button type="button">Go back there</button></div>
    </div>
    <p class="lede under" data-beat="1">Tomorrow starts at five.</p>
    <button type="button" class="again note" data-beat="1">Back to the beginning</button>`,

  mount(ctx) {
    const { $, $$ } = ctx;
    const [figures, name] = $$('.mark');
    digits = new Letters(figures, '00:00:00');
    word = new Letters(name, 'Disciline');
    ctx.spring('seen', 0, { response: 1.7 });
    ctx.spring('span', 30000, { response: 0.9 });
    ctx.spring('sink', 0, { response: 0.6 });
    ctx.spring('whole', 0, { response: 0.9 });
    ctx.spring('pick', 0, { response: 0.4 });
    measure(ctx);
    const strip = $('.strip');
    draggable(strip, { onMove: ({ x }) => pickAt(ctx, x) });
    strip.addEventListener('pointermove', (event) => { if (event.pointerType === 'mouse') pickAt(ctx, event.clientX); });
    arrowSteps(strip, (by) => {
      picked = stops[clamp(stops.indexOf(chosen()) + by, 0, stops.length - 1)].key;
    });
    $('.pick button').addEventListener('click', () => ctx.go(chosen().main.id));
    $('.again').addEventListener('click', () => ctx.go('open'));
  },
  resize: measure,

  enter(ctx) {
    since = 0;
    surface.still();
    digits.put(false);
    word.put(false);
    lifts.clear();
    // A colour for each scene, in the order they were first seen.
    hues = new Map([...new Set(ctx.session.visits.map((visit) => visit.id))].map((id, i) => [id, HUES[i % HUES.length]]));
    ctx.spring('seen').jump(0);
    ctx.spring('span').jump(horizon(ctx.session.elapsed));
    ctx.spring('sink').jump(0);
    ctx.spring('whole').jump(0);
    // Where they stayed longest is what they are told first.
    const before = ctx.session.spans.slice(0, -1);
    const longest = before.reduce((a, b) => (a && a.end - a.start >= b.end - b.start ? a : b), null);
    picked = (longest ?? ctx.session.visits.at(-1)).start;
    ctx.spring('pick').jump(ctx.view.cx);
    write(ctx.$('.start'), `Started at ${time(ctx.session.startedAt)}`);
  },

  beat(ctx, n) {
    since = 0;
    ctx.spring('sink').to(n);
    digits.send(n === 0, 0.05, n === 0 ? 0.55 : 0);
    word.send(n === 1, 0.045, n === 1 ? 0.95 : 0);
    if (ctx.reduced) { digits.put(n === 0); word.put(n === 1); }
  },

  strands(ctx) {
    const { view } = ctx, whole = ctx.spring('whole').value, now = this.nowX(ctx);
    return [{
      at(u, out) {
        out.x = lerp(-40, view.w + 40, u);
        out.y = place.y;
        const past = smooth(view.side - 6, view.side, out.x) * (1 - smooth(now - 4, now + 4, out.x));
        out.w = lerp(lerp(2, 6, past), place.bar, whole) + surface.at(u);
        out.l = lerp(lerp(0.36, 1, past), 1, whole);
      },
    }];
  },

  nowX({ view, session, spring }) {
    return view.side + (view.w - 2 * view.side) * clamp(session.elapsed * spring('seen').value / spring('span').value);
  },

  bead(ctx) {
    const sink = ctx.spring('sink').value;
    return { x: this.nowX(ctx), y: place.y, r: high * lerp(0.62, 0.2, sink), glow: 1, alpha: 1 - sink };
  },

  draw(ctx, g) {
    const { view } = ctx, sink = ctx.spring('sink').value;
    if (sink > 0.97) return;
    const now = this.nowX(ctx), scale = (view.w - 2 * view.side) / ctx.spring('span').value;
    for (const stop of stops) {
      const x0 = view.side + stop.from * scale, x1 = Math.min(now, view.side + stop.to * scale) - 3;
      if (x1 - x0 < 1) continue;
      const height = (high + 10 * (lifts.get(stop.key) ?? 0)) * (1 - sink);
      // A short visit keeps its true length: it is a dot, no wider than it was long.
      capsule(g, x0, x1, place.y, Math.min(height, Math.max(x1 - x0, 7 * (1 - sink))), stop.color);
    }
  },

  frame(ctx, t, dt) {
    const { view, session, $ } = ctx, last = ctx.beat === 1, { elapsed } = session;
    const seen = ctx.spring('seen'), width = view.w - 2 * view.side;
    since += dt;
    if (since > 0.45) seen.to(1);
    ctx.spring('whole').to(last && since > 0.45 ? 1 : 0);
    ctx.spring('span').to(horizon(elapsed));
    stops = gather(ctx, width);

    const pour = (xs) => (i, share) => surface.pour(
      (view.cx + xs[i] + place.size * 0.25 + 40) / (view.w + 80), share * (share > 0 ? 0.3 : 0.1), place.bar);
    digits.step(dt, pour(digitsX));
    word.step(dt, pour(wordX));
    surface.step(dt);
    const whole = ctx.spring('whole').value, thick = lerp(high, place.bar, whole) / 2;
    const text = figure(elapsed * seen.value), wave = (x) => surface.at((x + 40) / (view.w + 80)) / 2;
    digits.root.style.height = word.root.style.height = `${place.y}px`;
    digits.items.forEach(({ element }, i) => {
      write(element, text[i]);
      digits.show(i, view.cx + digitsX[i], place.y - thick - place.gap * 1.6, place.size * 1.3);
    });
    word.items.forEach((_, i) => {
      const x = view.cx + wordX[i];
      word.show(i, x, place.y - place.bar / 2 - place.gap - wave(x), place.size * 1.35, 1.12);
    });
    digits.root.setAttribute('aria-label', duration(elapsed));
    digits.root.setAttribute('aria-hidden', last);
    word.root.setAttribute('aria-hidden', !last);
    if (last) return;

    const stop = chosen(), strip = $('.strip'), pick = $('.pick');
    for (const { key } of stops) {
      const lift = lifts.get(key) ?? 0;
      lifts.set(key, ctx.reduced ? Number(key === stop.key) : lift + (Number(key === stop.key) - lift) * (1 - Math.exp(-12 * dt)));
    }
    const many = stop.visits.length, name = many > 1 ? `${many} short stops` : stop.main.title;
    const long = duration(stop.to - stop.from);
    write($('.pick b'), name);
    write($('.long'), long);
    $('.pick .dot').style.background = stop.color;
    $('.pick button').hidden = stop.main.id === 'close';
    strip.setAttribute('aria-valuemax', stops.length);
    strip.setAttribute('aria-valuenow', stops.indexOf(stop) + 1);
    strip.setAttribute('aria-valuetext', `${name}, ${long}`);
    const half = pick.offsetWidth / 2;
    const middle = view.side + (stop.from + stop.to) / 2 / ctx.spring('span').value * width;
    const x = ctx.spring('pick').to(clamp(middle, view.side + half, view.w - view.side - half)).value;
    pick.style.transform = `translateX(${x - half}px)`;
    const room = view.side + $('.start').offsetWidth + 40;
    $('.now').style.transform = `translateX(${clamp(this.nowX(ctx), room, view.w - 24)}px) translateX(-50%)`;
  },
};
