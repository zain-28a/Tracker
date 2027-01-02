// One day of the real app. The phone stands at now and the line of the day runs through it, at the
// height of the day strip on its Today screen. Drag, and the hours pass: the phone shows the moment.

import { tr, screen } from '../core/lang.js';
import { clamp, lerp, smooth } from '../core/motion.js';
import { arrowSteps, draggable, phoneHtml } from '../core/parts.js';
import { capsule, COLORS, label } from '../core/draw.js';

// Hours after midnight of Monday; the day goes on past 24 (docs/decisions.md, 9).
const DAY_START = 5, DAY_END = 29;
const STOPS = [
  { at: 5.1, screen: 'day-0506', says: tr('A new day, and nothing in it yet.', 'يوم جديد، وليس فيه شيء بعد.') },
  { at: 9 + 1 / 3, screen: 'day-0920', says: tr('Studying, with a second timer on the physics review.', 'دراسة، ومؤقّت ثانٍ لمراجعة الفيزياء.') },
  { at: 12 + 1 / 6, screen: 'day-1210', says: tr('A plan comes to mind. One line puts it on tomorrow.', 'خطرت خطة. سطر واحد يضعها في الغد.') },
  { at: 16 + 1 / 6, screen: 'day-1610', says: tr('Everything so far, on the line where it happened.', 'كل ما مضى، على الخط حيث حدث.') },
  { at: 19.5, screen: 'day-1930', says: tr('Notes from biology, with the drawing in the text.', 'ملاحظات الأحياء، والرسم داخل النص.') },
  { at: 22.25, screen: 'day-2215', says: tr('How the day went, hour by hour.', 'كيف مضى اليوم، ساعة بساعة.') },
  { at: 25.5, screen: 'day-0130', says: tr('Past midnight, and still Monday. You set the hour a day ends.', 'بعد منتصف الليل، وما زال الاثنين. أنت تحدد متى ينتهي اليوم.') },
];
const BEATS = [0, 1, 3, 6]; // the stop of each beat
const FIRST = STOPS[0].at, LAST = STOPS.at(-1).at;
// What the pictures show as logged.
const LOGGED = [
  { from: 6.5, to: 7.25, name: tr('Run', 'الجري'), color: COLORS.green },
  { from: 8.6, to: 11, name: tr('Study', 'الدراسة'), color: COLORS.blue },
  { from: 13.4, to: 14.6, name: tr('Study', 'الدراسة'), color: COLORS.blue },
];
const STRIP = 208 / 1688; // height of the day strip in the pictures

/** Where one screen gives way to the next. */
const change = (i) => (STOPS[i - 1].at + STOPS[i].at) / 2;
const stopNear = (hour) => STOPS.findLastIndex((_, i) => i === 0 || hour >= change(i));

function clock(hour) {
  const minutes = Math.round(hour * 60), h = Math.floor(minutes / 60) % 24;
  return [`${h % 12 || 12}:${String(minutes % 60).padStart(2, '0')}`, h < 12 ? tr('AM', 'ص') : tr('PM', 'م')];
}

const place = { x: 0, y: 0, w: 0, line: 0, scale: 100 }; // the phone, the line, pixels an hour
let shown = null, stop = -1, own = false;

const now = (ctx) => ctx.spring('now', FIRST);

function goTo(ctx, i, { speed = 0 } = {}) {
  const spring = now(ctx).to(STOPS[i].at);
  // A longer way takes longer, so that the screens in between can be seen.
  spring.response = clamp(0.5 + Math.abs(spring.target - spring.value) * 0.11, 0.5, 1.5);
  if (speed) spring.velocity = speed;
}

/** After the audience moved it: Next goes on from here. */
function choose(ctx, i, options) {
  own = true;
  ctx.setBeat(BEATS.findLastIndex((s) => s <= i));
  own = false;
  goTo(ctx, i, options);
}

/** A stop holds on a little: around it the day moves slower than the hand. */
function magnetic(hour) {
  const { at } = STOPS[stopNear(hour)], d = hour - at, reach = 0.5;
  return Math.abs(d) < reach ? at + Math.sign(d) * d * d / reach : hour;
}

export default {
  id: 'day',
  title: tr('A day', 'يوم واحد'),
  beats: BEATS.length,
  html: `
    <h2 class="unseen">${tr('One day in the app', 'يوم في التطبيق')}</h2>
    <div class="day-words" data-in="1">
      <p class="figure day-time" aria-hidden="true"><span></span><small></small></p>
      <div class="day-says" aria-hidden="true">${STOPS.map(({ says }) => `<p class="lede">${says}</p>`).join('')}</div>
      <p class="note day-hint">${tr('Drag the day through the phone.', 'اسحب اليوم عبر الهاتف.')}</p>
    </div>
    <div class="day-slider" data-in="0" role="slider" tabindex="0" aria-label="${tr('Time of day', 'وقت اليوم')}" aria-valuemin="0" aria-valuemax="${STOPS.length - 1}">
      ${phoneHtml(`${STOPS.map(({ screen: file }) => `<img src="${screen(file)}" alt="" draggable="false">`).join('')}<i class="day-edge"></i>`)}
    </div>`,

  mount(ctx) {
    ctx.time = ctx.$('.day-time span');
    ctx.half = ctx.$('.day-time small');
    ctx.says = ctx.$$('.day-says p');
    ctx.screens = ctx.$$('.phone img');
    ctx.edge = ctx.$('.day-edge');
    const slider = ctx.slider = ctx.$('.day-slider');

    let grab = null;
    draggable(slider, {
      onStart({ x }) { grab = { x, hour: now(ctx).value, last: x, time: performance.now(), speed: 0 }; },
      onMove({ x }) {
        const time = performance.now(), dt = (time - grab.time) / 1000;
        if (dt > 0.004) {
          grab.speed = lerp(grab.speed, (grab.last - x) / place.scale / dt, 0.5);
          Object.assign(grab, { last: x, time });
        }
        if (x === grab.x) return;
        ctx.element.classList.add('touched');
        let hour = magnetic(grab.hour + (grab.x - x) / place.scale);
        const end = clamp(hour, FIRST, LAST);
        hour = end + (hour - end) * 0.25;
        now(ctx).jump(hour);
      },
      onEnd() {
        const speed = performance.now() - grab.time > 90 ? 0 : clamp(grab.speed, -14, 14);
        const from = stopNear(grab.hour), hour = now(ctx).value;
        let to = stopNear(clamp(hour + speed * 0.22, FIRST, LAST));
        // A flick always gets to the next screen.
        if (to === from && Math.abs(speed) > 1.5) to = clamp(from + Math.sign(speed), 0, STOPS.length - 1);
        choose(ctx, to, { speed });
      },
    });
    const pick = (i) => {
      ctx.element.classList.add('touched');
      choose(ctx, clamp(i, 0, STOPS.length - 1));
    };
    arrowSteps(slider, (step) => pick(stopNear(now(ctx).target) + step));
    slider.addEventListener('keydown', (event) => {
      if (event.key !== 'Home' && event.key !== 'End') return;
      event.preventDefault();
      event.stopPropagation();
      pick(event.key === 'Home' ? 0 : STOPS.length - 1);
    });
    this.resize(ctx);
  },

  resize({ view, element }) {
    const { w, h, foot, side, tall, short } = view;
    let top, height;
    if (tall) {
      top = Math.round(h * 0.245);
      height = h - foot - 14 - top;
    } else {
      top = Math.round(short ? 24 : h * 0.045);
      // On its side a phone has no room for another: the picture runs out at the bottom.
      height = short ? h * 1.32 : h - foot - 18 - top;
    }
    const width = height * 390 / 844;
    place.w = width;
    place.x = tall ? w / 2 : Math.min(w * 0.68, w - side - width / 2 - w * 0.06);
    place.line = top + height * STRIP;
    // Never more than one change of screen inside the phone at a time.
    place.scale = Math.max(96, width / 2.6);
    shown = null;
    for (const [name, value] of Object.entries({ h: height, x: place.x - width / 2, y: top })) {
      element.style.setProperty(`--phone-${name}`, `${value}px`);
    }
    element.classList.toggle('tall', tall);
    element.classList.toggle('cropped', short && !tall);
  },

  enter(ctx, { beat }) {
    ctx.element.classList.remove('touched');
    ctx.screens.forEach((img) => img.decode?.().catch(() => {}));
    // Going forward the night runs out first: it shows that the line moves.
    now(ctx).jump(beat === 0 && !ctx.reduced ? FIRST - 3 : STOPS[BEATS[beat]].at);
  },

  beat(ctx, n) { if (!own) goTo(ctx, BEATS[n]); },

  strands(ctx) {
    const hour = now(ctx).value, { w } = ctx.view;
    return [{
      at(u, out) {
        out.x = lerp(-40, w + 40, u);
        out.y = place.line;
        const at = hour + (out.x - place.x) / place.scale;
        const past = out.x < place.x;
        // The days before and after are there, but this one is lit.
        const today = smooth(DAY_START - 0.1, DAY_START + 0.1, at) * (1 - smooth(DAY_END - 0.1, DAY_END + 0.1, at));
        out.w = past ? lerp(2.5, 5, today) : 2;
        out.l = past ? lerp(0.3, 1, today) : lerp(0.16, 0.42, today);
      },
    }];
  },

  bead: () => ({ x: place.x, y: place.line, r: 9, glow: 1 }),

  draw(ctx, g) {
    const hour = now(ctx).value, { w, mobile } = ctx.view, y = place.line;
    const x = (at) => place.x + (at - hour) * place.scale;
    const small = mobile ? 13 : clamp(w * 0.0105, 13, 20);
    const thick = clamp(place.w * 0.05, 12, 22);
    for (let at = Math.ceil(hour - place.x / place.scale) - 1; x(at) < w + 60; at++) {
      const turn = at === DAY_START || at === DAY_END;
      const inside = at >= DAY_START && at <= DAY_END;
      g.fillStyle = turn ? '#fff' : '#6d6d75';
      const up = turn ? thick * 2.2 : 0;
      g.fillRect(x(at) - 0.75, y + (turn ? -up : 9), 1.5, turn ? up + 15 : 6);
      label(g, `${((at % 12) + 12) % 12 || 12} ${(at + 24) % 24 < 12 ? tr('AM', 'ص') : tr('PM', 'م')}`, x(at), y + 15 + small, {
        size: small, weight: turn ? 650 : 500, align: 'center', color: turn ? COLORS.ink : COLORS.muted, alpha: inside ? 1 : 0.6,
      });
      if (turn) label(g, at === DAY_START ? tr('Monday', 'الاثنين') : tr('Tuesday', 'الثلاثاء'), x(at) + 9, y - up + small * 0.4, { size: small });
    }
    // What happened comes out of now, and grows as long as it lasts.
    for (const { from, to, name, color } of LOGGED) {
      const until = Math.min(to, hour);
      if (until <= from || x(until) < -20) continue;
      capsule(g, x(from), x(until), y, thick, color);
      label(g, name, x(from) + 2, y - thick / 2 - small, { size: small, color });
    }
  },

  frame(ctx) {
    const hour = now(ctx).value;
    if (hour === shown) return;
    shown = hour;
    const [time, half] = clock(clamp(hour, FIRST - 3, DAY_END));
    ctx.time.textContent = time;
    ctx.half.textContent = half;

    // A change of screen has its place on the line and passes through the phone with it.
    let edge = -1;
    ctx.screens.forEach((img, i) => {
      const cut = i ? place.w / 2 + (change(i) - hour) * place.scale : 0;
      img.style.visibility = cut < place.w ? 'visible' : 'hidden';
      img.style.clipPath = cut > 0 ? `inset(0 0 0 ${cut}px)` : 'none';
      if (cut > 0 && cut < place.w) edge = cut;
    });
    ctx.edge.style.transform = `translateX(${edge}px)`;
    ctx.edge.style.opacity = edge < 0 ? 0 : smooth(0, 0.12, Math.min(edge, place.w - edge) / place.w);

    const near = stopNear(hour);
    if (near === stop) return;
    stop = near;
    ctx.says.forEach((line, i) => line.classList.toggle('on', i === near));
    ctx.slider.setAttribute('aria-valuenow', near);
    ctx.slider.setAttribute('aria-valuetext', `${clock(STOPS[near].at).join(' ')}. ${STOPS[near].says}`);
  },
};
