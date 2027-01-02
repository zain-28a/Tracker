// The app's timeline over a made-up year, on the whole stage. One camera from hours to a year;
// what is drawn changes with the distance, in cross-fades that the zoom itself drives.

import { AR, LOCALE, tr } from '../core/lang.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { segmented, segmentedHtml } from '../core/parts.js';
import { COLORS, capsule, diamond, label, ring, rgb } from '../core/draw.js';
import { DAY, branches, dateAt, dayStart, days, hoursAt, items, logs } from './timeline-model.js';

const LEVELS = { day: 26, week: 8.5 * DAY, month: 34 * DAY, year: 400 * DAY };
const NEAREST = 10, FARTHEST = 420 * DAY;
// The camera shows itself once: out to the year and back.
const TOUR = [[1.6, 'week'], [3.1, 'month'], [4.6, 'year'], [7.4, 'day']];

let level, tour = null;
const fingers = new Map();
let grab = null;

const text = (options) => (date) => date.toLocaleString(LOCALE, options);
const midnight = (d) => new Date(d.getFullYear(), d.getMonth(), d.getDate());
const everyHours = (n) => ({
  size: n, name: text({ hour: 'numeric' }),
  first: (d) => new Date(d.getFullYear(), d.getMonth(), d.getDate(), Math.floor(d.getHours() / n) * n),
  next: (d) => new Date(d.getFullYear(), d.getMonth(), d.getDate(), d.getHours() + n),
});
const TICKS = [
  everyHours(1), everyHours(3), everyHours(6),
  { size: 24, name: (date) => `${text({ weekday: 'short' })(date)} ${date.getDate()}`, first: midnight, next: (d) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1) },
  {
    size: 168, name: text({ day: 'numeric', month: 'short' }),
    first: (d) => new Date(d.getFullYear(), d.getMonth(), d.getDate() - d.getDay()),
    next: (d) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + 7),
  },
  { size: 730, name: text({ month: 'short' }), first: (d) => new Date(d.getFullYear(), d.getMonth(), 1), next: (d) => new Date(d.getFullYear(), d.getMonth() + 1, 1) },
  { size: 2190, name: text({ month: 'short' }), first: (d) => new Date(d.getFullYear(), Math.floor(d.getMonth() / 3) * 3, 1), next: (d) => new Date(d.getFullYear(), d.getMonth() + 3, 1) },
];
const CONTEXT = [
  { ...TICKS[3], until: 3 * DAY, name: (d) => d.toLocaleDateString(AR ? LOCALE : 'en-GB', { weekday: 'long', day: 'numeric', month: 'long' }).replace(',', '') },
  { ...TICKS[5], until: 70 * DAY, name: text({ month: 'long', year: 'numeric' }) },
  { until: Infinity, name: text({ year: 'numeric' }), first: (d) => new Date(d.getFullYear(), 0, 1), next: (d) => new Date(d.getFullYear() + 1, 0, 1) },
];

function camera(ctx) {
  const { w, h, mobile, short } = ctx.view;
  const span = Math.exp(ctx.spring('zoom').value), centre = ctx.spring('centre').value;
  const anchor = w * 0.58, scale = w / span; // pixels an hour
  return {
    w, h, span, scale, anchor,
    short, small: mobile || short,
    y: Math.round(h * (short ? 0.58 : 0.56)),
    axis: h * (short ? 0.27 : mobile ? 0.27 : 0.29),
    lane: short ? 30 : clamp(h * 0.062, 36, 64),
    size: mobile || short ? 13 : clamp(Math.min(w, 1.7 * h) * 0.0115, 14, 20),
    x: (time) => anchor + (time - centre) * scale,
    time: (x) => centre + (x - anchor) / scale,
  };
}

function look(ctx, { centre, span }) {
  if (span !== undefined) ctx.spring('zoom').to(Math.log(clamp(span, NEAREST, FARTHEST)));
  if (centre !== undefined) ctx.spring('centre').to(clamp(centre, -365 * DAY, 60 * DAY));
}

/** Zooms so that what is at `x` stays there. */
function zoomAt(ctx, x, factor) {
  tour = null;
  const cam = camera(ctx), held = cam.time(x);
  const span = clamp(cam.span * factor, NEAREST, FARTHEST);
  const centre = held - (x - cam.anchor) / (cam.w / span);
  ctx.spring('zoom').jump(Math.log(span));
  ctx.spring('centre').jump(clamp(centre, -365 * DAY, 60 * DAY));
}

function touch(ctx) {
  const surface = ctx.$('.surface');
  const spread = () => {
    const [a, b] = [...fingers.values()];
    return { x: (a + (b ?? a)) / 2, width: b === undefined ? 0 : Math.max(20, Math.abs(a - b)) };
  };
  surface.dataset.drag = '';
  surface.addEventListener('pointerdown', (event) => {
    if (event.button !== 0) return;
    surface.setPointerCapture(event.pointerId);
    fingers.set(event.pointerId, event.clientX);
    tour = null;
    ctx.spring('zoom').jump(ctx.spring('zoom').value);
    ctx.spring('centre').jump(ctx.spring('centre').value);
    grab = { ...spread(), speed: 0, t: event.timeStamp };
  });
  surface.addEventListener('pointermove', (event) => {
    if (!fingers.has(event.pointerId)) return;
    fingers.set(event.pointerId, event.clientX);
    const now = spread(), dx = now.x - grab.x, dt = Math.max(1, event.timeStamp - grab.t);
    if (now.width && grab.width) zoomAt(ctx, now.x, grab.width / now.width);
    const centre = ctx.spring('centre');
    centre.jump(clamp(centre.value - dx / camera(ctx).scale, -365 * DAY, 60 * DAY));
    grab = { ...now, speed: lerp(grab.speed, dx / dt, 0.4), t: event.timeStamp };
  });
  const lift = (event) => {
    if (!fingers.delete(event.pointerId)) return;
    if (fingers.size) { grab = { ...spread(), speed: 0, t: event.timeStamp }; return; }
    // It runs on as far as the hand threw it.
    if (event.timeStamp - grab.t < 60) look(ctx, { centre: ctx.spring('centre').value - (grab.speed * 260) / camera(ctx).scale });
  };
  surface.addEventListener('pointerup', lift);
  surface.addEventListener('pointercancel', lift);
  surface.addEventListener('wheel', (event) => {
    if (!event.ctrlKey && !event.metaKey) return;
    event.preventDefault();
    zoomAt(ctx, event.clientX, Math.exp(clamp(event.deltaY, -60, 60) * 0.01));
  }, { passive: false });
  surface.addEventListener('keydown', (event) => {
    const { span } = camera(ctx), centre = ctx.spring('centre').target;
    const act = {
      ArrowLeft: () => look(ctx, { centre: centre - span / 6 }), ArrowRight: () => look(ctx, { centre: centre + span / 6 }),
      '+': () => look(ctx, { span: span / 1.6 }), '=': () => look(ctx, { span: span / 1.6 }), '-': () => look(ctx, { span: span * 1.6 }),
      0: () => look(ctx, { centre: 0 }),
    }[event.key];
    if (!act) return;
    event.preventDefault();
    event.stopPropagation();
    tour = null;
    act();
  });
}

/** Leaves the line, runs in its lane, and comes back if it has a new date. */
function branchStrand(ctx, cam, { id, color, lane, from, to }) {
  const start = cam.x(from), now = cam.x(0), end = to === null ? now + cam.lane : cam.x(to);
  const bend = Math.min(cam.lane * 1.5, Math.max(1, (end - start) / 2.4));
  const a = Math.max(-40, start), b = Math.max(a, Math.min(cam.w + 40, end));
  const height = cam.lane * (lane + 0.35);
  return {
    id, color: rgb(color), width: 3, glow: 0.8, alpha: smooth(-40, 40, end),
    at(u, out) {
      out.x = lerp(a, b, u);
      const up = smooth(start, start + bend, out.x);
      out.y = cam.y - height * (to === null ? up : up * (1 - smooth(end - bend, end, out.x)));
      if (to === null) out.l = 1 - smooth(now, end, out.x);
    },
  };
}

function drawAxis(g, cam) {
  const { w, axis, size, small } = cam, now = cam.x(0);
  const pill = size * 2.9, room = small ? 46 : size * 4.6;
  g.fillStyle = COLORS.faint;
  let finer = 0;
  for (const tick of TICKS) {
    const shown = smooth(room, room * 1.5, tick.size * cam.scale) * (1 - finer);
    finer = Math.max(finer, smooth(room, room * 1.5, tick.size * cam.scale));
    if (shown < 0.02) continue;
    for (let d = tick.first(dateAt(cam.time(0))); ; d = tick.next(d)) {
      const x = cam.x(hoursAt(d));
      if (x > w + 60) break;
      g.save();
      g.globalAlpha *= shown;
      g.fillRect(x - 0.5, axis + size * 1.1, 1, 6);
      g.restore();
      label(g, tick.name(d), x, axis, { size: size * 0.92, weight: 450, color: COLORS.muted, align: 'center', alpha: shown * smooth(pill + size * 1.6, pill + size * 2.8, Math.abs(x - now)) });
    }
  }
  // Which day, month or year this is. It waits at the left edge until the next one pushes it out.
  let before = 0;
  for (const context of CONTEXT) {
    const reach = Math.min(context.until, 1e9);
    const passed = smooth(reach * 0.75, reach * 1.25, cam.span);
    const shown = (1 - passed) * (before || context === CONTEXT[0] ? 1 : 0);
    const alpha = context === CONTEXT[0] ? shown : before * (1 - passed);
    before = passed;
    if (alpha < 0.02) continue;
    for (let d = context.first(dateAt(cam.time(0))); ;) {
      const x = cam.x(hoursAt(d)), next = context.next(d), end = cam.x(hoursAt(next));
      if (x > w) break;
      g.font = `650 ${size}px Figtree, Vazirmatn`;
      const name = context.name(d), width = g.measureText(name).width, edge = small ? 20 : w * 0.06;
      const left = Math.min(Math.max(x + 12, edge), end - width - 16);
      if (left > 4) label(g, name, left, axis - size * 2.1, { size, weight: 650, alpha });
      if (x > edge) g.fillRect(x, axis - size * 2.8, 1, size * 1.4);
      d = next;
    }
  }
  g.fillStyle = '#fff';
  g.beginPath();
  g.roundRect(now - pill, axis - size, pill * 2, size * 2, size);
  g.fill();
  label(g, tr('4:10 PM', '4:10 م'), now, axis, { size: size * 0.92, weight: 650, color: '#000', align: 'center' });
}

/** Far away, a day or a week is one bar: hours of study, with those of running on its ends. */
function drawBars(g, cam, alpha) {
  const perDay = cam.scale * DAY, weekly = 1 - smooth(4, 7, perDay);
  const bars = (list, pitch, unit, share) => {
    if (share < 0.02) return;
    const width = Math.max(1.5, Math.min(pitch * 0.62, 16)), scale = cam.lane * 0.17 / unit;
    g.save();
    g.globalAlpha *= alpha * share;
    for (const [day, study, run] of list) {
      const x = cam.x(dayStart(day)) + pitch / 2;
      if (x < -20 || x > cam.w + 20) continue;
      const inner = study * scale, outer = (study + run) * scale;
      const bar = (reach, color) => {
        g.fillStyle = color;
        g.beginPath();
        g.roundRect(x - width / 2, cam.y - reach, width, reach * 2, width / 2);
        g.fill();
      };
      if (run) bar(Math.max(outer, 3), COLORS.green);
      if (study) bar(Math.max(inner, 3), COLORS.blue);
    }
    g.restore();
  };
  bars(days, perDay, 1, 1 - weekly);
  bars(weeks, perDay * 7, 7, weekly);
}
const weeks = Array.from({ length: Math.ceil(days.length / 7) }, (_, i) => {
  const part = days.slice(i * 7, i * 7 + 7);
  return [part[0][0], part.reduce((sum, d) => sum + d[1], 0), part.reduce((sum, d) => sum + d[2], 0)];
});

function drawLogs(g, cam, alpha) {
  const height = cam.small ? 11 : 15;
  for (const { name, color, from, to } of logs) {
    const a = cam.x(from), b = cam.x(to);
    if (b < -20 || a > cam.w + 20) continue;
    capsule(g, a, b, cam.y, height, color, alpha);
    label(g, name, (a + b) / 2, cam.y + cam.size * 1.75, { size: cam.size * 0.92, color, align: 'center', alpha: alpha * smooth(cam.size * 2.6, cam.size * 3.6, b - a) });
  }
}

/** Things at a moment. Those that would touch are drawn as one, with their number. */
function drawItems(ctx, g, cam) {
  const height = cam.small ? 15 : 21, groups = [];
  for (const item of items) {
    const a = cam.x(item.from), b = cam.x(item.to), last = groups.at(-1);
    if (last && a - last.end < height * 0.55 && (last.many || b - a < height * 1.4 || last.end - last.start < height * 1.4)) {
      last.items.push(item);
      last.many = true;
      last.end = Math.max(last.end, last.middle + height / 2);
    } else groups.push({ items: [item], start: a, end: Math.max(b, a + height), middle: (a + Math.max(a, b)) / 2, a, b });
  }
  const wanted = new Set(), placed = [], rows = cam.short ? 1 : cam.small ? 2 : 3;
  for (const group of groups.reverse()) {
    const { items: [item], a, b, many } = group, x = many ? group.middle : a;
    if (b < -60 || a > cam.w + 60) continue;
    if (many) {
      const near = Math.abs(x - cam.x(0));
      g.save();
      g.globalAlpha *= smooth(height * 0.9, height * 1.6, near);
      ring(g, x, cam.y, height * 0.52, COLORS.ink, { width: 2 });
      label(g, String(group.items.length), x, cam.y + 1, { size: height * 0.58, weight: 700, align: 'center' });
      g.restore();
      continue;
    }
    const wide = b - a > height * 0.8;
    if (wide) {
      g.save();
      g.fillStyle = '#000';
      g.strokeStyle = item.color;
      g.lineWidth = 2;
      g.beginPath();
      g.roundRect(a, cam.y - height / 2, b - a, height, height / 2);
      g.fill();
      g.globalAlpha *= 0.22;
      g.fillStyle = item.color;
      g.fill();
      g.restore();
      g.save();
      g.strokeStyle = item.color;
      g.lineWidth = 2;
      g.stroke();
      g.restore();
    } else if (item.kind === 'deadline') diamond(g, x, cam.y, height * 0.26, item.color);
    else if (item.kind === 'event') capsule(g, x - height * 0.28, x + height * 0.28, cam.y, height * 0.56, item.color);
    if (item.kind === 'task') ring(g, wide ? a + height / 2 : x, cam.y, height * 0.27, item.color, { width: 2 });

    // Its name hangs from it, below those of all the later ones it would reach, so that no
    // thread crosses a name. Without room it has none.
    g.font = `600 ${cam.size}px Figtree, Vazirmatn`;
    const width = Math.max(g.measureText(item.name).width, cam.size * 8) + 40, foot = x + (wide ? height * 0.55 : 0);
    const row = 1 + Math.max(-1, ...placed.filter((other) => other.foot < foot + width).map((other) => other.row));
    if (row >= rows || foot < 10 || foot + width - 20 > cam.w) continue;
    placed.push({ foot, row });
    wanted.add(item);
    const drop = ctx.spring(`row${items.indexOf(item)}`, row, { response: 0.4 }).to(row);
    if (ctx.spring(`name${items.indexOf(item)}`, 0, { response: 0.35 }).value < 0.02) drop.jump(row);
  }
  items.forEach((item, i) => {
    const shown = ctx.spring(`name${i}`, 0, { response: 0.35 }).to(wanted.has(item) ? 1 : 0).value;
    if (shown < 0.02) return;
    const wide = cam.x(item.to) - cam.x(item.from) > height * 0.8;
    const x = cam.x(item.from) + (wide ? height * 0.55 : 0);
    const y = cam.y + cam.size * 3.9 + ctx.spring(`row${i}`).value * cam.size * 3.1;
    g.save();
    g.globalAlpha *= shown;
    g.strokeStyle = item.color;
    g.lineWidth = 1.25;
    g.beginPath();
    g.moveTo(x, cam.y + height / 2 + 1);
    g.lineTo(x, y - 8);
    g.quadraticCurveTo(x, y, x + 8, y);
    g.stroke();
    label(g, item.name, x + 16, y, { size: cam.size });
    const time = (hours) => dateAt(hours).toLocaleTimeString(LOCALE, { hour: 'numeric', minute: '2-digit' });
    label(g, item.to > item.from ? `${time(item.from)} – ${time(item.to)}` : time(item.from), x + 16, y + cam.size * 1.35, { size: Math.max(13, cam.size * 0.84), weight: 450, color: COLORS.muted });
    g.restore();
  });
}

function drawBranches(g, cam) {
  for (const { name, count, color, lane, from, to } of branches) {
    const y = cam.y - cam.lane * (lane + 0.35), now = cam.x(0);
    if (to === null) ring(g, now, y, cam.small ? 6 : 8, color, { width: 2.5 });
    const a = Math.max(20, cam.x(from) + cam.lane), b = Math.min(cam.w - 20, to === null ? now - 16 : cam.x(to) - cam.lane);
    g.font = `650 ${cam.size}px Figtree, Vazirmatn`;
    const main = g.measureText(name).width;
    g.font = `450 ${cam.size * 0.92}px Figtree, Vazirmatn`;
    const width = main + 8 + g.measureText(count).width;
    const alpha = smooth(width, width * 1.2, b - a);
    const left = clamp(now - width - 40, a, Math.max(a, b - width));
    label(g, name, left, y - cam.size * 1.15, { size: cam.size, weight: 650, alpha });
    label(g, count, left + main + 8, y - cam.size * 1.15, { size: cam.size * 0.92, weight: 450, color: COLORS.muted, alpha });
  }
}

export default {
  id: 'timeline',
  title: tr('The timeline', 'الخط الزمني'),
  html: `
    <h2 class="title" data-in="0">${tr('A day or a year. <br>The same line.', 'يوم أو سنة. <br>الخط نفسه.')}</h2>
    <div class="surface" tabindex="0" role="application" aria-label="${tr('Timeline. Arrow keys move, plus and minus zoom, zero returns to now.', 'الخط الزمني. الأسهم للتنقل، وزائد وناقص للتكبير، وصفر للعودة إلى الآن.')}"></div>
    <button type="button" class="chip back">${tr('Now', 'الآن')}</button>
    <div class="levels" data-in="4">
      ${segmentedHtml('level', tr('Zoom', 'التكبير'), [['day', tr('Day', 'يوم')], ['week', tr('Week', 'أسبوع')], ['month', tr('Month', 'شهر')], ['year', tr('Year', 'سنة')]], 'day')}
      <p class="note">${tr('Drag to travel. Pinch, or Ctrl and scroll, to zoom.', 'اسحب للتنقل. قرّب بإصبعين، أو Ctrl مع التمرير.')}</p>
    </div>`,

  mount(ctx) {
    ctx.spring('zoom', Math.log(LEVELS.day), { response: 1.15 });
    ctx.spring('centre', 0, { response: 0.8 });
    level = segmented(ctx.$('.segmented'), (value) => { tour = null; look(ctx, { centre: 0, span: LEVELS[value] }); });
    ctx.$('.back').addEventListener('click', () => { tour = null; look(ctx, { centre: 0 }); });
    touch(ctx);
  },

  enter(ctx, { forward }) {
    fingers.clear();
    ctx.spring('zoom').jump(Math.log(LEVELS.day));
    ctx.spring('centre').jump(0);
    level.set('day', { silent: true });
    tour = forward && !ctx.reduced ? 0 : null;
  },

  strands(ctx) {
    const cam = camera(ctx), now = cam.x(0), thick = cam.small ? 4.5 : 6;
    return [
      {
        at(u, out) {
          out.x = lerp(-40, cam.w + 40, u);
          out.y = cam.y;
          const ahead = smooth(now - 6, now + 6, out.x);
          out.w = lerp(thick, 1.5, ahead);
          out.l = lerp(1, 0.42, ahead);
        },
      },
      ...branches.map((branch) => branchStrand(ctx, cam, branch)),
    ];
  },

  bead(ctx) {
    const cam = camera(ctx);
    return { x: cam.x(0), y: cam.y, r: cam.small ? 8 : 11 };
  },

  draw(ctx, g) {
    const cam = camera(ctx), far = 1 - smooth(48, 90, cam.scale * DAY);
    drawAxis(g, cam);
    if (far > 0.01) drawBars(g, cam, far);
    if (far < 0.99) drawLogs(g, cam, 1 - far);
    drawItems(ctx, g, cam);
    drawBranches(g, cam);
    // Now lies over all of it.
    g.fillStyle = '#fff';
    g.beginPath();
    g.arc(cam.x(0), cam.y, cam.small ? 8 : 11, 0, Math.PI * 2);
    g.fill();
  },

  frame(ctx, t, dt) {
    if (tour !== null && ctx.presence > 0.95) {
      const before = tour;
      tour += dt;
      for (const [at, name] of TOUR) if (before < at && tour >= at) look(ctx, { span: LEVELS[name] });
      if (tour > 9) tour = null;
    }
    const cam = camera(ctx), now = cam.x(0);
    ctx.$('.back').classList.toggle('on', now < 0 || now > cam.w);
    const target = ctx.spring('zoom').target;
    const nearest = Object.keys(LEVELS).reduce((a, b) => (Math.abs(Math.log(LEVELS[b]) - target) < Math.abs(Math.log(LEVELS[a]) - target) ? b : a));
    if (nearest !== level.value) level.set(nearest, { silent: true });
  },
};
