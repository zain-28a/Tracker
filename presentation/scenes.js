// The scenes: what the line becomes, how many steps each takes, and what to say.
// shape(t, step) gives the strands; over(ctx, alpha, t, step) draws what only that scene has.
const $ = (s, el = document) => el.querySelector(s);
const $$ = (s, el = document) => [...el.querySelectorAll(s)];
const W = () => Line.W, H = () => Line.H;
const narrow = () => W() < 760 || W() < H();
const stageOf = (id) => $(`#${id} .stage`).getBoundingClientRect();
const put = (el, x, y) => { el = typeof el === 'string' ? document.getElementById(el) : el; el.style.left = `${x}px`; el.style.top = `${y}px`; };
const EDGE = 60;
const thick = () => clamp(Math.min(W(), H()) / 90, 5, 10);
const disc = (ctx, x, y, r, color, a, hollow) => {
  ctx.globalAlpha = a; ctx.beginPath(); ctx.arc(x, y, r, 0, 7);
  if (hollow) { ctx.fillStyle = '#000'; ctx.fill(); ctx.lineWidth = hollow; ctx.strokeStyle = color; ctx.stroke(); } else { ctx.fillStyle = color; ctx.fill(); }
  ctx.globalAlpha = 1;
};
const rgb = (name, a = 1) => `rgba(${COLORS[name].join()},${a})`;
const diceOf = (seed) => () => (seed = (seed * 16807) % 2147483647) / 2147483647;

/* The past and the future of one thread, with now between them. */
const thread = (y, nx, w = thick()) => [
  flat(-EDGE, nx, y, { w, g: 1 }),
  flat(nx, W() + EDGE, y, { w: 2, c: 'dim', a: 0.6, g: 0 }),
];

/* ---- state the visitor can change ---- */
const zoom = { hours: 24, want: 24 };
const SPANS = [16, 24 * 9, 24 * 38, 24 * 420];
const goal = { kind: 0, x: 0.375 };
const GOALS = [
  { top: 4, unit: 'الدراسة', rule: 'الهدف: ساعتان على الأقل', marks: [2], score: (h) => Math.min(1, h / 2) },
  { top: 4, unit: 'الهاتف', rule: 'الهدف: ساعتان على الأكثر', marks: [2], score: (h) => (h <= 2 ? 1 : 2 / h) },
  { top: 12, unit: 'النوم', rule: 'الهدف: بين 7 و9 ساعات', marks: [7, 9], score: (h) => (h < 7 ? h / 7 : h <= 9 ? 1 : 9 / h) },
];
const hoursText = (h) => { const m = Math.round(h * 12) * 5; return `${Math.floor(m / 60)}:${String(m % 60).padStart(2, '0')}`; };
const goalScore = () => GOALS[goal.kind].score((Math.round(goal.x * GOALS[goal.kind].top * 12) * 5) / 60);

/* A made-up year of study, in hours before now: [start, length]. */
const YEAR = (() => {
  const dice = diceOf(41), out = [];
  for (let d = 0; d < 400; d++) {
    const base = d * 24, season = 0.75 + 0.35 * Math.sin(d / 38);
    if (d === 0) { out.push([7.5, 1.9, 'blue'], [2.8, 1, 'blue'], [9.7, 0.75, 'green']); continue; }
    if (dice() < 0.86) out.push([base + 7.5, (1 + dice() * 1.6) * season, 'blue']);
    if (dice() < 0.55) out.push([base + 2.8, (0.6 + dice()) * season, 'blue']);
    if (dice() < 0.4) out.push([base + 9.9, 0.75, 'green']);
  }
  return out;
})();
const bins = (size, count) => {
  const list = Array.from({ length: count }, () => [0, 0]);
  for (const [s, l, c] of YEAR) { const i = Math.floor(s / 24 / size); if (i < count) list[i][c === 'blue' ? 0 : 1] += l / size; }
  return list;
};
const DAYS = bins(1, 60), WEEKS = bins(7, 57);

/* The day's adherence: five goals of equal weight, as they were met. */
const DAY = [[5, 20], [7, 40], [8, 45], [8.6, 45], [9.6, 55.6], [12.2, 65.6], [13.4, 75], [14.2, 84.8], [16.2, 84.8]];
const dayAt = (h) => {
  let v = 0;
  for (const s of [-0.5, -0.25, 0, 0.25, 0.5]) {
    const x = clamp(h + s, 5, 16.2); let i = 1;
    while (i < DAY.length - 1 && DAY[i][0] < x) i++;
    const [a, b] = [DAY[i - 1], DAY[i]];
    v += mix(a[1], b[1], smooth(clamp((x - a[0]) / (b[0] - a[0])))) / 5;
  }
  return h >= 16.2 ? 84.8 : v;
};

const SAY = [
  { parts: [['بكرا', 'gold'], ['5 المسا', 'cyan'], ['مراجعة فيزياء'], ['#جامعة', 'violet']], got: [['المهمة', 'مراجعة فيزياء'], ['اليوم', 'غدًا', 'gold'], ['الوقت', '5:00 م', 'cyan'], ['الوسم', 'جامعة', 'violet']] },
  { parts: [['تمرين'], ['كل يوم', 'green'], ['الساعة 7 الصبح', 'cyan'], ['لمدة ساعة', 'blue']], got: [['المهمة', 'تمرين'], ['التكرار', 'يوميًا', 'green'], ['الوقت', '7:00 ص', 'cyan'], ['المدة', 'ساعة', 'blue']] },
  { parts: [['gym'], ['tomorrow', 'gold'], ['6pm', 'cyan'], ['for 1h', 'blue'], ['!high', 'rose']], ltr: true, got: [['المهمة', 'gym'], ['اليوم', 'غدًا', 'gold'], ['الوقت', '6:00 م', 'cyan'], ['المدة', 'ساعة', 'blue'], ['الأولوية', 'عالية', 'rose']] },
];
const TIMERS = [['violet', 34 * 60 + 8], ['blue', 72 * 60 + 40], ['green', 8 * 60 + 25]];
const clockText = (s) => { const p = (v) => String(Math.floor(v)).padStart(2, '0'); return `${p(s / 3600)}:${p((s / 60) % 60)}:${p(s % 60)}`; };

const branchGeo = () => {
  const s = stageOf('branch'), n = narrow();
  const y = s.top + s.height * (n ? 0.62 : 0.66), rise = Math.min(s.height * 0.34, 190);
  const g = { y, up: y - rise, from: W() * (n ? 0.17 : 0.2), now: W() * (n ? 0.4 : 0.44), to: W() * (n ? 0.62 : 0.68), due: W() * (n ? 0.86 : 0.87) };
  g.bend = Math.min(W() * 0.08, 110);
  return g;
};
const branchY = (g, x) => (x < g.from + g.bend ? mix(g.y, g.up, smooth(clamp((x - g.from) / g.bend))) : mix(g.up, g.y, smooth(clamp((x - g.to + g.bend) / g.bend))));

const SCENES = [
  {
    id: 'open', secs: 25,
    say: 'خلوني إسألكن سؤال: مبارح، وين راح يومكن؟ إذا ما عندكن جواب واضح، هالتطبيق إلكن. اسمه Disciline، وفكرته إنه يومك كله يصير على خط واحد قدام عينك. (خلّي الشاشة ثانيتين بلا حكي قبل ما تبلش.)',
    shape: () => ({ strands: [flat(-EDGE, W() + EDGE, H() / 2, { w: clamp(H() / 34, 14, 34), g: 1.25 })], bead: { x: W() / 2, y: H() / 2, r: 0 } }),
  },
  {
    id: 'scatter', secs: 40,
    say: 'كلنا منعرف هالشعور: نهار كامل شغل وركض، وآخر الليل ما منعرف شو عملنا. مو لأنك مقصّر، لأنه يومك مشتت: المهام بمكان، والعادات بمكان، والمواعيد والملاحظات ووقت الشاشة كل واحد بمكان. وما حدا شايف الصورة كاملة، ولا حتى إنت.',
    shape(t) {
      const s = stageOf('scatter'), n = narrow();
      const at = n ? [[0.26, 0.14, 8], [0.74, 0.27, -12], [0.28, 0.45, -7], [0.72, 0.6, 10], [0.3, 0.77, 5], [0.72, 0.93, -6]]
        : [[0.14, 0.34, 9], [0.33, 0.82, -13], [0.46, 0.28, -6], [0.63, 0.76, 11], [0.78, 0.24, 5], [0.9, 0.7, -10]];
      const len = W() * (n ? 0.3 : 0.13);
      return {
        strands: at.map(([x, y, deg], i) => {
          const drift = still.matches ? 0 : 1, a = ((deg + drift * 2.5 * Math.sin(t / 1900 + i * 2)) * Math.PI) / 180;
          const cx = s.left + s.width * x, cy = s.top + s.height * y + drift * 7 * Math.sin(t / 1500 + i * 1.7);
          put(`f${i}`, cx, cy - 16 - (Math.abs(Math.sin(a)) * len) / 4);
          return strand((k) => [cx + (k - 0.5) * len * Math.cos(a), cy + (k - 0.5) * len * Math.sin(a)], { w: 4, a: 0.85, g: 0.45 });
        }),
      };
    },
  },
  {
    id: 'idea', secs: 40,
    say: 'هلق تخيلوا كل هالقطع صارت خط واحد. يلي عملته مضوّي وراك، ويلي خططتله قدامك، وإنت النقطة البيضا بالنص. بنظرة وحدة، بلا ما تفتح ست تطبيقات، بتعرف وين كنت ولوين رايح.',
    shape() {
      const s = stageOf('idea'), y = s.top + s.height * 0.45, x = W() * 0.56, gap = thick() + 22;
      put('i0', x * 0.5, y + gap); put('i1', x, y - 40); put('i2', (x + W()) / 2, y + gap);
      return { strands: thread(y, x, thick() * 1.3), bead: { x, y, r: thick() * 1.7 } };
    },
    over(ctx, a) {
      const { x, y } = Line.now.bead, w = thick() * 1.3;
      ctx.lineCap = 'round';
      for (const [k, l, c] of [[0.16, 0.11, 'green'], [0.34, 0.24, 'blue'], [0.74, 0.12, 'blue']]) {
        ctx.globalAlpha = a; ctx.lineWidth = w * 2.2; ctx.strokeStyle = '#000';
        ctx.beginPath(); ctx.moveTo(x * k, y); ctx.lineTo(x * (k + l), y); ctx.stroke();
        ctx.lineWidth = w * 1.6; ctx.strokeStyle = rgb(c); ctx.stroke();
      }
      ctx.globalAlpha = 1;
      for (const [k, c] of [[0.38, 'violet'], [0.72, 'orange']]) disc(ctx, mix(x, W(), k), y, w * 1.1, rgb(c), a, 3);
    },
  },
  {
    id: 'branch', steps: 3, secs: 60,
    say: [
      'هاد عنصر التوقيع بالتطبيق. عندي مهمة، عرض الندوة، كانت محطوطة يوم الأحد الساعة 11، وما لحقت أعملها. (كبسة)',
      'لما أجلها ما بتختفي وما بتنط لبكرا بالسكت. بتطلع فرع من الخط وبترجع بموعدها الجديد، ومكتوب عليها إنها تأجلت مرة. (كبسة)',
      'أما الموعد النهائي فنقطة ثابتة ما بتتحرك، وفي خيط بيربطها بالمهمة. يعني دايمًا شايف قديش ضل معك.',
    ],
    shape(t, step) {
      const g = branchGeo();
      put('b0', g.from, g.y + 26); put('b1', (g.from + g.to) / 2, g.up - 18); put('b2', g.to, g.y + 26); put('b3', narrow() ? W() * 0.76 : g.due, g.y - Math.min(110, (g.y - g.up) * 0.62) - 26);
      const path = strand((k) => { const x = mix(g.from, g.to, k); return [x, branchY(g, x)]; }, { c: 'violet', w: 4, g: 0.9 });
      return { strands: [...thread(g.y, g.now), step > 0 ? path : { ...flat(g.from, g.from + 1, g.y, { c: 'violet', w: 4 }), a: 0 }], bead: { x: g.now, y: g.y, r: thick() * 1.5 } };
    },
    over(ctx, a, t, step) {
      const g = branchGeo(), r = thick() * 1.15;
      disc(ctx, g.from, g.y, r, rgb('violet', step ? 0.6 : 1), a, 4);
      if (step > 0) disc(ctx, g.to, g.y, r, rgb('violet'), a, 4);
      if (step > 1) {
        const y = g.y - Math.min(110, (g.y - g.up) * 0.62);
        ctx.globalAlpha = a; ctx.strokeStyle = rgb('violet', 0.75); ctx.lineWidth = 1.5; ctx.setLineDash([3, 6]);
        ctx.beginPath(); ctx.moveTo(g.to + r, g.y - r); ctx.quadraticCurveTo((g.to + g.due) / 2, y, g.due - 12, y); ctx.stroke(); ctx.setLineDash([]);
        ctx.beginPath(); ctx.moveTo(g.due, y + 12); ctx.lineTo(g.due, g.y); ctx.stroke();
        ctx.save(); ctx.translate(g.due, y); ctx.rotate(Math.PI / 4); ctx.fillStyle = '#000'; ctx.lineWidth = 3; ctx.strokeStyle = rgb('violet');
        ctx.beginPath(); ctx.rect(-9, -9, 18, 18); ctx.fill(); ctx.stroke(); ctx.fillStyle = '#fff'; ctx.fillRect(-2.5, -2.5, 5, 5); ctx.restore(); ctx.globalAlpha = 1;
      }
    },
  },
  {
    id: 'zoom', steps: 4, secs: 45,
    say: [
      'ونفس الخط بيتقرّب وبيبعد. هاد يوم: كل جلسة بوقتها. (كبسة)', 'هاد أسبوع. (كبسة)', 'هاد شهر، وصار كل عمود يوم. (كبسة)',
      'وهي سنة كاملة. بنظرة وحدة بتشوف وين كنت شادد ووين رخيت.',
    ],
    enter() { zoom.hours = SPANS[0]; },
    shape(t, step) {
      zoom.want = SPANS[step];
      zoom.hours *= still.matches ? zoom.want / zoom.hours : Math.pow(zoom.want / zoom.hours, 0.075);
      const s = stageOf('zoom'), x = W() * 0.8, y = s.top + s.height * 0.52;
      return { strands: thread(y, x, 5), bead: { x, y, r: 11 } };
    },
    over(ctx, a) {
      const { x: nx, y } = Line.now.bead, s = stageOf('zoom'), px = W() / zoom.hours, h = zoom.hours;
      const sleeves = clamp((24 * 20 - h) / (24 * 9)), weekly = clamp((h - 24 * 70) / (24 * 160)), daily = (1 - sleeves) * (1 - weekly);
      const bar = (x, w, top, c, al) => { if (al < 0.01 || top < 1 || x + w < 0) return; ctx.globalAlpha = a * al; ctx.fillStyle = rgb(c); ctx.beginPath(); ctx.roundRect(x, y - top, w, top * 2, Math.min(w / 2, 9)); ctx.fill(); };
      if (sleeves > 0) for (const [b, l, c] of YEAR) {
        const x = nx - b * px, w = Math.max(l * px, 3); if (x > nx) continue; if (x < -400) break;
        ctx.globalAlpha = a * sleeves; ctx.fillStyle = '#000'; ctx.beginPath(); ctx.roundRect(x - 4, y - 20, w + 8, 40, 20); ctx.fill(); bar(x, w, 16, c, sleeves);
        const near = clamp((40 - h) / 20);
        if (near > 0) { ctx.globalAlpha = a * near; ctx.textAlign = 'center'; ctx.direction = 'rtl'; ctx.fillStyle = '#fff'; ctx.font = `600 ${clamp(W() / 85, 14, 20)}px Vazirmatn`; ctx.fillText(c === 'blue' ? 'الدراسة' : 'الجري', x + w / 2, y + 54); ctx.fillStyle = rgb('dim'); ctx.font = `400 ${clamp(W() / 95, 13, 18)}px Vazirmatn`; ctx.fillText(hoursText(l), x + w / 2, y + 80); }
      }
      const unit = Math.min(s.height * 0.085, 42);
      const hist = (list, days, al) => list.forEach(([st, run], i) => { const w = days * 24 * px, x = nx - (i + 1) * w; bar(x + w * 0.14, w * 0.72, (st + run) * unit, 'green', al); bar(x + w * 0.14, w * 0.72, st * unit, 'blue', al); });
      hist(DAYS, 1, daily); hist(WEEKS, 7, weekly);
      ctx.globalAlpha = a * (1 - sleeves); ctx.fillStyle = '#fff'; ctx.fillRect(0, y - 2, nx, 4);
      // The axis: the same three kinds of tick the app has.
      ctx.textAlign = 'center'; ctx.direction = 'rtl'; ctx.font = `400 ${clamp(W() / 95, 13, 18)}px Vazirmatn`;
      const ay = y + Math.min(s.height * 0.46, 215);
      const ticks = (al, every, first, name, many) => { if (al < 0.02) return; ctx.globalAlpha = a * al; for (let i = 0; i < many; i++) { const x = nx - (first + i * every) * px; if (x < -40) break; ctx.fillStyle = rgb('dim', 0.6); ctx.fillRect(x, ay - 34, 1, 9); ctx.fillStyle = rgb('dim'); ctx.fillText(name(i), x, ay); } };
      const DN = ['الأحد', 'السبت', 'الجمعة', 'الخميس', 'الأربعاء', 'الثلاثاء', 'الاثنين'];
      const MN = ['ديسمبر', 'نوفمبر', 'أكتوبر', 'سبتمبر', 'أغسطس', 'يوليو', 'يونيو', 'مايو', 'أبريل', 'مارس', 'فبراير', 'يناير'];
      ticks(clamp((70 - h) / 30), 3, 1.17, (i) => { const v = (((15 - i * 3) % 24) + 24) % 24; return `${v % 12 || 12} ${v < 12 ? 'ص' : 'م'}`; }, 12);
      ticks(clamp((h - 60) / 60) * clamp((420 - h) / 150), narrow() ? 48 : 24, 11.2, (i) => DN[(i * (narrow() ? 2 : 1)) % 7], 12);
      ticks(clamp((h - 400) / 200) * clamp((2200 - h) / 900), 168, 11.2, (i) => ['27 ديسمبر', '20', '13', '6', '29 نوفمبر'][i] || '', 5);
      ticks(clamp((h - 2600) / 3000), narrow() ? 1461 : 730.5, 480, (i) => MN[(i * (narrow() ? 2 : 1)) % 12], 12);
      ctx.globalAlpha = a; ctx.fillStyle = '#fff'; ctx.font = `700 ${clamp(W() / 90, 14, 19)}px Vazirmatn`; ctx.fillText('الآن', nx, y - Math.min(s.height * 0.4, 210)); ctx.globalAlpha = 1;
      Line.drawBead();
    },
  },
  {
    id: 'track5', secs: 45,
    say: 'شو بتتابع؟ إنت بتقرر. ما في عادات جاهزة ولا حدا بيقلك كيف تعيش. بدك وقت دراسة، مي، بروتين، نوم، أو أي شي بيخطر ببالك. وبتختار كيف ينقاس: بالوقت، برقم، بنعم أو لا، بتقييم. والهدف ممكن يكون على الأقل، أو على الأكتر متل وقت الموبايل، أو بين حدّين متل النوم.',
    shape() {
      const s = stageOf('track5'), w = clamp(H() / 70, 8, 15), rows = $$('#track5 .row'), step = s.height / 5;
      const bars = [['blue', 0.75], ['cyan', 0.75], ['gold', 0.59], ['rose', 0.74], ['violet', 1]].map(([c, v], i) => {
        const y = s.top + step * (i + 0.72), el = rows[i];
        el.style.width = `${s.width}px`; put(el, s.left, y - el.offsetHeight - w - 2);
        return flat(s.left + w / 2, s.left + (s.width - w / 2) * v, y, { c, w, g: 0.35 });
      });
      return { strands: bars };
    },
    over(ctx, a) {
      const s = stageOf('track5'), w = clamp(H() / 70, 8, 15); ctx.globalAlpha = a * 0.75; ctx.lineCap = 'round'; ctx.globalCompositeOperation = 'destination-over'; ctx.strokeStyle = '#1b1b1e'; ctx.lineWidth = w;
      for (let i = 0; i < 5; i++) { const y = s.top + (s.height / 5) * (i + 0.72); ctx.beginPath(); ctx.moveTo(s.left + w / 2, y); ctx.lineTo(s.right - w / 2, y); ctx.stroke(); }
      ctx.globalCompositeOperation = 'source-over'; ctx.globalAlpha = 1;
    },
  },
  {
    id: 'fair', steps: 3, secs: 60,
    say: [
      'وهون برأيي أهم فكرة. إذا هدفك ساعتين ودرست ساعة ونص، بتطبيقات كتير هاد يوم فاشل. هون هاد 75 بالمية. (اسحب النقطة قدام الناس، وبعدين كبسة)',
      'وبالعكس، إذا الهدف حد أعلى، متل ساعتين موبايل: ضمن الحد كامل، وكل ما زدت بتنزل شوي شوي، مو دغري لصفر. (كبسة)',
      'والنوم بين حدّين: أقل من اللازم بينقص، وأكتر من اللازم كمان.',
    ],
    enter() { goal.x = 0.375; },
    shape(t, step) {
      if (goal.kind !== step) { goal.kind = step; goal.x = [0.375, 0.625, 0.5][step]; $('#drag').value = goal.x * 1000; }
      const G = GOALS[step], s = stageOf('fair'), n = narrow();
      const x0 = s.left, x1 = s.right, y0 = s.bottom - 44, tall = Math.max(40, y0 - s.top - (n ? 150 : Math.min(190, s.height * 0.42)));
      const at = (k) => [mix(x0, x1, k), y0 - G.score(k * G.top) * tall];
      const [bx, by] = at(goal.x);
      $('#score').innerHTML = `${Math.round(goalScore() * 100)}<i>%</i>`;
      $('#rule').innerHTML = `${G.unit} <b class="num" style="display:inline;color:#fff">${hoursText(goal.x * G.top)}</b> · ${G.rule}`;
      const half = $('#q0>div').offsetWidth / 2;
      put('q0', clamp(bx, half + 14, W() - half - 14), y0 - tall - 30);
      G.marks.forEach((m, i) => { put(`q${i + 1}`, mix(x0, x1, m / G.top), y0 + 10); $(`#q${i + 1} span`).textContent = `${m} ${m === 2 ? 'س' : 'س'}`; });
      $('#q2').style.visibility = G.marks[1] ? '' : 'hidden';
      return { strands: [strand(at, { w: thick(), g: 0.9 })], bead: { x: bx, y: by, r: thick() * 1.9 } };
    },
    over(ctx, a, t, step) {
      const G = GOALS[step], s = stageOf('fair'), y0 = s.bottom - 44;
      ctx.globalAlpha = a; ctx.fillStyle = '#ffffff26'; ctx.fillRect(s.left, y0, s.width, 1);
      const { x, y } = Line.now.bead, p = Line.now.strands[0].p;
      const fill = ctx.createLinearGradient(0, y, 0, y0); fill.addColorStop(0, 'rgba(255,255,255,.24)'); fill.addColorStop(1, 'rgba(255,255,255,0)');
      ctx.fillStyle = fill; ctx.beginPath(); ctx.moveTo(p[0], y0); for (let i = 0; i < N && p[i * 2] <= x; i++) ctx.lineTo(p[i * 2], p[i * 2 + 1]); ctx.lineTo(x, y); ctx.lineTo(x, y0); ctx.fill();
      ctx.strokeStyle = '#ffffff70'; ctx.setLineDash([2, 6]); ctx.lineWidth = 1.5;
      for (const m of G.marks) { const mx = mix(s.left, s.right, m / G.top); ctx.beginPath(); ctx.moveTo(mx, y0); ctx.lineTo(mx, y0 - Math.max(40, p[N] ? y0 - Math.min(...[...p].filter((_, i) => i % 2)) : 40)); ctx.stroke(); }
      ctx.setLineDash([]); ctx.globalAlpha = 1; Line.drawBead();
    },
  },
  {
    id: 'day', secs: 40,
    say: 'وآخر النهار ما بتحتاج تحلل شي. رقم واحد: 85 بالمية. خمس أهداف، نفس الوزن، وهاد متوسطهم. والخط بيفرجيك كيف طلع ساعة بساعة. وبكرا هدفك بسيط: ارفعه شوي.',
    enter() { countUp($('#pct'), 85); },
    shape() {
      const s = stageOf('day'), top = s.top + s.height * 0.12, base = s.bottom - 46, x1 = s.right - 24;
      put('d0', s.left + 18, base + 8); put('d1', x1, base + 8);
      const at = (k) => [mix(s.left, x1, k), mix(base, top, dayAt(mix(5, 16.2, k)) / 100)];
      const [x, y] = at(1);
      return { strands: [strand(at, { w: thick(), g: 0.9 })], bead: { x, y, r: thick() * 1.7 } };
    },
    over(ctx, a) {
      const s = stageOf('day'), base = s.bottom - 46, p = Line.now.strands[0].p, top = s.top + s.height * 0.12;
      const fill = ctx.createLinearGradient(0, top, 0, base); fill.addColorStop(0, 'rgba(255,255,255,.26)'); fill.addColorStop(1, 'rgba(255,255,255,0)');
      ctx.globalAlpha = a; ctx.fillStyle = fill; ctx.beginPath(); ctx.moveTo(p[0], base); for (let i = 0; i < N; i++) ctx.lineTo(p[i * 2], p[i * 2 + 1]); ctx.lineTo(p[N * 2 - 2], base); ctx.fill(); ctx.globalAlpha = 1; Line.drawBead();
    },
  },
  {
    id: 'type', steps: 3, secs: 45,
    say: [
      'التسجيل لازم يكون أسرع من التفكير فيه. بتكتب متل ما بتحكي: بكرا 5 المسا مراجعة فيزياء. وهو لحاله بيفهم شو اليوم وشو الوقت وشو الوسم. (كبسة)',
      'وكمان بيفهم التكرار والمدة. (كبسة)', 'وبالإنكليزي كمان. وكل هاد على الموبايل نفسه، بلا نت.',
    ],
    onStep(step) {
      const { parts, got, ltr } = SAY[step], say = $('#say');
      say.dir = ltr ? 'ltr' : 'rtl';
      say.innerHTML = parts.map(([w]) => `<span>${w}</span>`).join(' ');
      $('#got').innerHTML = got.map(([k, v, c]) => `<li${c ? ` style="color:rgb(${COLORS[c]})"` : ''}><small>${k}</small>${v}</li>`).join('');
    },
    shape(t, step) {
      const spans = $$('#say span'), size = parseFloat(getComputedStyle($('#say')).fontSize);
      return {
        strands: SAY[step].parts.map(([, c], i) => {
          const r = spans[i].getBoundingClientRect(), y = r.top + r.height / 2 + size * 0.78;
          return flat(r.left + 4, r.right - 4, y, { c: c || 'white', w: clamp(size / 11, 3, 7), a: c ? 1 : 0.35, g: c ? 0.8 : 0 });
        }),
      };
    },
  },
  {
    id: 'timers', secs: 40,
    say: 'قديش مرة قلت رح إحسب وقتي ونسيت؟ هون بتكبس مرة وبتنسى. سكّر التطبيق، العد ماشي. شغّل تلاتة سوا إذا بدك: عم تدرس والغسالة شغالة. وعلى أندرويد بتشوفه بالإشعارات بلا ما تفتح شي.',
    shape(t) {
      const s = stageOf('timers'), cx = s.left + s.width / 2, cy = s.top + s.height / 2, R = Math.min(s.width, s.height) / 2 - 22, w = clamp(R / 13, 9, 22);
      const run = performance.now() / 1000;
      TIMERS.forEach(([, from], i) => { $$('#timers .live .num')[i].textContent = clockText(from + run); });
      put('clock', cx, cy); $('#clock .num').textContent = clockText(TIMERS[0][1] + run);
      const arcs = TIMERS.map(([c, from], i) => { const part = ((from + run) % 3600) / 3600, r = R - i * w * 1.75; return strand((k) => { const q = -Math.PI / 2 + k * part * 2 * Math.PI; return [cx + r * Math.cos(q), cy + r * Math.sin(q)]; }, { c, w, g: 0.4 }); });
      return { strands: arcs, bead: { x: arcs[0].p[N * 2 - 2], y: arcs[0].p[N * 2 - 1], r: w * 0.62 } };
    },
    over(ctx, a) {
      const s = stageOf('timers'), R = Math.min(s.width, s.height) / 2 - 22, w = clamp(R / 13, 9, 22);
      ctx.globalCompositeOperation = 'destination-over'; ctx.globalAlpha = a; ctx.lineWidth = w; ctx.strokeStyle = '#151517';
      for (let i = 0; i < 3; i++) { ctx.beginPath(); ctx.arc(s.left + s.width / 2, s.top + s.height / 2, R - i * w * 1.75, 0, 7); ctx.stroke(); }
      ctx.globalCompositeOperation = 'source-over'; ctx.globalAlpha = 1;
    },
  },
  {
    id: 'read', secs: 50,
    say: 'لما تتجمع الأيام، التطبيق بيبلش يقرأها. هون لقى إنه بالأيام يلي وقت الموبايل فيها كتير، الدراسة حوالي 56 دقيقة، وبغيرها ساعتين و6 دقايق. (هي بيانات تجريبية للعرض.) وما بيقلك إنه هاد سبب هاد، بيقلك إنهم بيتحركوا سوا، والقرار إلك. وكل أسبوع بيكتبلك تقرير بلغة بشر.',
    shape() {
      const s = stageOf('read'), mid = s.top + s.height * 0.5, amp = s.height * 0.17;
      const wave = (k) => Math.sin(k * 9.2) * 0.62 + Math.sin(k * 21 + 1) * 0.3 + Math.sin(k * 37) * 0.12;
      const up = strand((k) => [mix(s.left, s.right, k), mid - s.height * 0.17 - wave(k) * amp], { c: 'gold', w: thick() * 0.8, g: 0.7 });
      const down = strand((k) => [mix(s.left, s.right, k), mid + s.height * 0.17 + wave(k) * amp], { c: 'blue', w: thick() * 0.8, g: 0.7 });
      const i = 28; put('r0', up.p[i * 2], up.p[i * 2 + 1] - 22); put('r1', down.p[i * 2], down.p[i * 2 + 1] + 20);
      return { strands: [up, down] };
    },
    over(ctx, a) {
      const [u, d] = Line.now.strands; ctx.lineWidth = 1; ctx.globalAlpha = a; ctx.strokeStyle = '#ffffff2e';
      for (let i = 2; i < N; i += 6) { ctx.beginPath(); ctx.moveTo(u.p[i * 2], u.p[i * 2 + 1] + 8); ctx.lineTo(d.p[i * 2], d.p[i * 2 + 1] - 8); ctx.stroke(); }
      ctx.globalAlpha = 1;
    },
  },
  {
    id: 'all', secs: 45,
    say: 'بتتذكروا القطع الستة من أول العرض؟ صاروا بتطبيق واحد: مهام، مواعيد، ملاحظات مع رسم بالقلم، وقت الشاشة، نوم ونبض من الساعة، سلاسل، وتقارير. وعربي وإنكليزي. (اختار تنتين تلاتة بيهمّوا الجمهور يلي قدامك، لا تقرأ الكل.)',
    shape() {
      const s = stageOf('all'), n = narrow(), pins = $$('#all .pin'), cols = n ? 2 : 4, rows = 8 / cols;
      const ys = Array.from({ length: rows }, (_, i) => s.top + s.height * ((i + (n ? 0.16 : 0.26)) / rows));
      pins.forEach((el, i) => put(el, W() * (((i % cols) + 0.5) / cols), ys[Math.floor(i / cols)] + 26));
      return { strands: ys.map((y) => flat(-EDGE, W() + EDGE, y, { w: thick() * 0.8, g: 0.8 })) };
    },
    over(ctx, a) {
      const cols = narrow() ? 2 : 4, color = ['violet', 'orange', 'white', 'gold', 'rose', 'green', 'blue', 'cyan'];
      color.forEach((c, i) => disc(ctx, W() * (((i % cols) + 0.5) / cols), Line.now.strands[Math.floor(i / cols)].p[1], thick() * 1.5, rgb(c), a, 5));
    },
  },
  {
    id: 'app', secs: 40,
    say: 'وهي شاشات حقيقية من التطبيق، والبيانات يلي فيها تجريبية. اليوم: كل شي بيهمك بصفحة وحدة. الخط الزمني يلي حكينا عنه. التحليلات. تقرير الأسبوع مكتوب. والملاحظات مع الرسم بالقلم. (إذا التطبيق معك، افتحه هون وجرّبه قدامهن.)',
    shape: () => { const s = $('#phones').getBoundingClientRect(); return { strands: [flat(-EDGE, W() + EDGE, s.top + s.height * 0.47, { w: thick(), g: 1 })] }; },
  },
  {
    id: 'yours', secs: 35,
    say: 'وهالمعلومات شخصية كتير، فلازم تكون إلك. كل شي محفوظ على جهازك وبيشتغل بلا نت وبلا حساب. إذا بدك مزامنة بين أجهزتك بتسجل دخول، وهاد قرارك. والنوم والنبض بينقروا من الساعة وبينعرضوا بس، ما بينحفظوا أبدًا. (إذا حدا سأل: النسخة المتزامنة مشفّرة بالطريق وعلى الخادم، بس مو تشفير من طرف لطرف.)',
    shape() {
      const b = $('#box').getBoundingClientRect(), r = Math.min(44, b.height / 5), w = b.width, h = b.height, total = 2 * (w + h) - 8 * r + 2 * Math.PI * r;
      const at = (k) => {
        let d = k * total; const arc = (Math.PI / 2) * r;
        for (const [len, ox, oy, dx, dy, cx, cy, q] of [[w - 2 * r, r, 0, 1, 0, w - r, r, -90], [h - 2 * r, w, r, 0, 1, w - r, h - r, 0], [w - 2 * r, w - r, h, -1, 0, r, h - r, 90], [h - 2 * r, 0, h - r, 0, -1, r, r, 180]]) {
          if (d <= len) return [b.left + ox + dx * d, b.top + oy + dy * d]; d -= len;
          if (d <= arc) { const z = ((q + (d / arc) * 90) * Math.PI) / 180; return [b.left + cx + r * Math.cos(z), b.top + cy + r * Math.sin(z)]; } d -= arc;
        }
        return [b.left + r, b.top];
      };
      return { strands: [strand(at, { w: 4, g: 0.9 })] };
    },
  },
  {
    id: 'origin', secs: 30,
    say: 'وليش بتوثق فيه؟ لأنه ما انعمل لحتى يبيعك شي، انعمل لأنه صاحبه كان محتاجه. بده يشوف يومه كله بمكان واحد وعلى طريقته، فعمله لنفسه أول شي. وإذا عندك نفس الحاجة، فهو جاهز إلك.',
    shape: () => ({ strands: [flat(W() / 2 - Math.min(W() * 0.16, 170), W() / 2 + Math.min(W() * 0.16, 170), H() / 2, { w: thick() * 1.5, g: 1.2 })] }),
  },
  {
    id: 'gain', secs: 40,
    say: 'خلينا نختصر شو رح تكسب. بدل ما تسأل كل ليلة وين راح يومي، بتعرف. بدل ما تنسى يلي أجلته، بتشوفه. بدل ما تترك العادة من أول يوم ناقص، بتكمّل. وبدل ما تخمّن شو بينفعك، بيصير عندك أرقامك إنت.',
    shape: () => ({ strands: $$('#gain li').map((el, i) => { const r = el.getBoundingClientRect(); return flat(-EDGE, r.right, r.bottom, { c: ['blue', 'violet', 'green', 'gold'][i], w: thick() * 0.6, g: 0.7 }); }) }),
  },
  {
    id: 'vision', secs: 40,
    say: 'والرؤية بجملة: تشوف أيامك متل ما هي، مو متل ما بتتذكرها. الانضباط عادةً شعور، يوم بتحسه موجود ويوم لأ. الهدف إنه يصير شي بتشوفه: كل يوم خط، والخطوط بتصير طريق. (وقّف ثانيتين هون.)',
    shape(t) {
      const n = STRANDS, hz = H() * (narrow() ? 0.56 : 0.58), move = still.matches ? 0 : (t / 5200) % 1;
      return {
        strands: Array.from({ length: n }, (_, i) => {
          const d = (i + 1 - move) / n, z = Math.pow(1 - d, 2.4), y = mix(hz, H() * 0.88, z), half = mix(W() * 0.07, W() * 0.62, z);
          const edge = clamp((1 - d) * 6) * clamp(i === 0 ? 1 : 1);
          return flat(W() / 2 - half, W() / 2 + half, y, { w: mix(1, 9, z), a: mix(0.25, 0.95, z) * edge * (i === 0 ? 1 - move : 1), g: mix(0.4, 0.9, z) });
        }),
      };
    },
  },
  {
    id: 'end', secs: 25,
    say: 'هاد خط اليوم، والنقطة هي الساعة هلق عنجد. يعني يومك ماشي سوا بدك ولا لأ، والفرق إنك تشوفه. وجّهوا الكاميرا عالرمز ونزّلوه هلق، وجربوا شي واحد بس: تابعوا شغلة وحدة بتهمكن لأسبوع. (اترك الرمز عالشاشة وقت الأسئلة.)',
    shape() {
      const now = new Date(), part = (((now.getHours() * 60 + now.getMinutes() - 300 + 1440) % 1440) + now.getSeconds() / 60) / 1440;
      const m = Math.max(W() * 0.06, 24), x = mix(m, W() - m, part), y = H() / 2;
      const h = now.getHours();
      $('#nowtxt').textContent = `الآن ${h % 12 || 12}:${String(now.getMinutes()).padStart(2, '0')} ${h < 12 ? 'ص' : 'م'}`;
      put('e1', clamp(x, 62, W() - 62), y - 28); put('e0', m + 8, y + 22); put('e2', W() - m - 8, y + 22);
      return { strands: [flat(m, x, y, { w: thick() * 1.3, g: 1.1 }), flat(x, W() - m, y, { w: 2, c: 'dim', a: 0.6, g: 0 })], bead: { x, y, r: thick() * 1.8 } };
    },
  },
];

function countUp(el, to) {
  if (still.matches) { el.textContent = to; return; }
  const t0 = performance.now() + 350;
  const tick = (t) => { const k = clamp((t - t0) / 1300); el.textContent = Math.round(to * (1 - Math.pow(1 - k, 4))); if (k < 1) requestAnimationFrame(tick); };
  tick(t0);
}
