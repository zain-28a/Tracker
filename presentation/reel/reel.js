// The reel: one shot of 28.6 s. Everything on screen is a pure function of the time, so any frame can be
// drawn on its own. The line engine and the made-up data are the presentation's; the springs are the app's
// own tokens (lib/core/motion/app_springs.dart).
const LENGTH = 28.6, LY = 480, CX = 270;
const el = (id) => document.getElementById(id);

/* The app's springs: a duration in seconds and a bounce, as Flutter's withDurationAndBounce. */
const spring = (s, dur, bounce = 0) => {
  if (s <= 0) return 0;
  const w = (2 * Math.PI) / dur, z = 1 - bounce;
  if (z >= 0.999) return 1 - (1 + w * s) * Math.exp(-w * s);
  const d = w * Math.sqrt(1 - z * z);
  return 1 - Math.exp(-z * w * s) * (Math.cos(d * s) + ((z * w) / d) * Math.sin(d * s));
};
const S = {
  press: (s) => spring(s, 0.2), snappy: (s) => spring(s, 0.35), smooth: (s) => spring(s, 0.5), travel: (s) => spring(s, 0.36, 0.08),
  gesture: (s) => spring(s, 0.5, 0.15), playful: (s) => spring(s, 0.45, 0.25), slow: (s) => spring(s, 0.7),
};
const part = (t, a, b) => clamp((t - a) / (b - a));
const io = (t, a, b) => ease(part(t, a, b));
const during = (t, a, b, out = 0.18) => S.smooth(t - a) * (1 - part(t, b - out, b));

/* ---- the strands, scene by scene ---- */
const far = 420;
const thin = (x, y) => flat(x, 540 + far, y, { w: 2, c: 'dim', a: 0.6, g: 0 });
const BITS = [[128, 208, 9, 'المهام'], [410, 262, -12, 'العادات'], [112, 640, -8, 'المواعيد'], [424, 608, 11, 'المؤقت'], [150, 800, 6, 'الملاحظات'], [396, 772, -7, 'وقت الشاشة']];
const bit = (t, i) => {
  const [x, y, deg] = BITS[i], shake = 1 + 2.2 * part(t, 1.2, 2.3);
  return { x: x + 7 * Math.sin(t * 1.3 + i * 2), y: y + 9 * Math.sin(t * 1.7 + i * 1.7), a: ((deg + 3 * shake * Math.sin(t * 2.1 + i * 2.4)) * Math.PI) / 180 };
};

const hourAt = (t) => mix(6.1, 16.17, io(t, 4.25, 7.25));
const PX = 132;
const ITEMS = [[6.5, 7.25, 'green', 'الجري', '6:30'], [8.6, 11, 'blue', 'الدراسة', '8:36'], [11.9, 12.5, 'rose', 'غداء مع لينا', '11:54'], [13.4, 14.7, 'blue', 'الدراسة', '1:24']];

/* The branch: `x` is where the finger has pulled its end to, `drop` how far it is back on the line. */
const B = { y: 610, up: 440, from: 104, now: 212, to: 396, due: 478 };
const pull = (t) => ({ x: mix(B.from, B.to, io(t, 8.35, 9.5)), lift: S.smooth(t - 8.25), drop: S.gesture(t - 9.62) });
const branchAt = (t, k) => {
  const p = pull(t), x = mix(B.from, p.x, k), wide = Math.max(1, p.x - B.from), bend = Math.min(74, wide * 0.45), up = mix(B.y, B.up, p.lift);
  const rise = mix(B.y, up, smooth(clamp((x - B.from) / bend)));
  return [x, mix(rise, B.y, smooth(clamp((x - p.x + bend) / bend)) * p.drop)];
};

const spanAt = (t) => 16 * Math.pow((24 * 420) / 16, io(t, 11.15, 12.75));
const curve = (k) => [mix(44, 484, k), mix(712, 520, dayAt(mix(5, 16.2, k)) / 100)];
const tokenAt = [16.95, 17.25, 17.6, 17.9];
let tokens = [];
const ringTime = (t) => 2048 * (1 - Math.pow(1 - part(t, 19.3, 21.2), 3)) + Math.max(0, t - 21.2);
const arc = (r, share) => (k) => { const q = -Math.PI / 2 + k * share * 2 * Math.PI; return [CX + r * Math.cos(q), 505 + r * Math.sin(q)]; };
const frameLine = (x, y, w, h, r) => (k) => {
  const quarter = (Math.PI / 2) * r; let d = k * (2 * (w + h) - 8 * r + 4 * quarter);
  for (const [len, ox, oy, dx, dy, cx, cy, q] of [[w - 2 * r, r, 0, 1, 0, w - r, r, -90], [h - 2 * r, w, r, 0, 1, w - r, h - r, 0], [w - 2 * r, w - r, h, -1, 0, r, h - r, 90], [h - 2 * r, 0, h - r, 0, -1, r, r, 180]]) {
    if (d <= len) return [x + ox + dx * d, y + oy + dy * d]; d -= len;
    if (d <= quarter) { const z = ((q + (d / quarter) * 90) * Math.PI) / 180; return [x + cx + r * Math.cos(z), y + cy + r * Math.sin(z)]; } d -= quarter;
  }
  return [x + r, y];
};

const SHOTS = [
  { at: -9, go: 0.1, of: (t) => ({ s: BITS.map((_, i) => { const b = bit(t, i), l = 128; return strand((k) => [b.x + (k - 0.5) * l * Math.cos(b.a), b.y + (k - 0.5) * l * Math.sin(b.a)], { w: 5, a: 0.92, g: 0.6 }); }) }) },
  { at: 2.3, go: 0.62, of: (t) => ({ s: [flat(-far, 540 + far, LY, { w: 13 + 9 * Math.exp(-Math.max(0, t - 2.75) * 5), g: 1.1 + 1.6 * Math.exp(-Math.max(0, t - 2.75) * 4) })] }) },
  { at: 4.05, go: 0.6, of: () => ({ s: [flat(-far, CX, LY, { w: 9, g: 1 }), thin(CX, LY)], b: [CX, LY, 15] }) },
  { at: 7.45, go: 0.7, of: (t) => ({ s: [flat(-far, B.now, B.y, { w: 7, g: 1 }), thin(B.now, B.y), strand((k) => branchAt(t, k), { c: 'violet', w: 5, a: clamp((t - 8.25) * 9), g: 1 })], b: [B.now, B.y, 12] }) },
  { at: 10.75, go: 0.7, of: () => ({ s: [flat(-far, 452, 500, { w: 6, g: 0.9 }), thin(452, 500)], b: [452, 500, 12] }) },
  { at: 13.55, go: 0.75, of: () => ({ s: [strand(curve, { w: 8, g: 1 })], b: [...curve(1), 14] }) },
  { at: 16.3, go: 0.5, of: (t) => ({ s: tokens.map((r, i) => { const p = S.snappy(t - tokenAt[i]); return flat(r.right - (r.right - r.left) * p, r.right, r.y, { c: r.c || 'white', w: 6, a: (r.c ? 1 : 0.4) * clamp(p * 5), g: r.c ? 0.9 : 0 }); }) }) },
  { at: 18.95, go: 0.7, of: (t) => { const v = ringTime(t); return { s: [['violet', v / 3600, 178], ['blue', ((v * 1.25) % 3600) / 3600, 150], ['green', (v * 0.42) / 3600, 122]].map(([c, p, r]) => strand(arc(r, Math.max(p, 0.004)), { c, w: 17, g: 0.5 })), b: [...arc(178, v / 3600)(1), 11] }; } },
  { at: 21.35, go: 0.7, of: () => ({ s: [strand(frameLine(133, 219, 274, 586, 43), { w: 5, g: 1 })] }) },
  { at: 25.05, go: 0.75, of: (t) => ({ s: [flat(-far, 540 + far, LY, { w: 22, g: 1.2 + 0.9 * Math.exp(-Math.max(0, t - 25.6) * 3.5) })] }) },
];
const full = (shot, t) => {
  const { s, b } = shot.of(t), list = s.slice();
  while (list.length < STRANDS) list.push({ ...list[list.length % s.length], a: 0 });
  return { s: list, b: b || [CX, LY, 0], real: !!b };
};
const strandsAt = (t) => {
  let i = SHOTS.length - 1; while (SHOTS[i].at > t) i--;
  const to = full(SHOTS[i], t), since = t - SHOTS[i].at;
  if (i === 0 || since > SHOTS[i].go * 2.6) return to;
  const from = full(SHOTS[i - 1], t), go = SHOTS[i].go, q = spring(since, go);
  const lead = Array.from({ length: N }, (_, j) => spring(since - (j / N) * 0.13, go));
  const s = to.s.map((z, n) => {
    const o = from.s[n], p = new Float32Array(N * 2);
    for (let j = 0; j < N; j++) { p[j * 2] = mix(o.p[j * 2], z.p[j * 2], lead[j]); p[j * 2 + 1] = mix(o.p[j * 2 + 1], z.p[j * 2 + 1], lead[j]); }
    return { p, c: o.c.map((v, k) => mix(v, z.c[k], q)), w: mix(o.w, z.w, q), a: mix(o.a, z.a, q), g: mix(o.g, z.g, q) };
  });
  const a = from.real ? from.b : [to.b[0], to.b[1], 0], z = to.real ? to.b : [from.b[0], from.b[1], 0];
  return { s, b: a.map((v, k) => mix(v, z[k], q)) };
};

/* ---- what is drawn with the line ---- */
function extras(ctx, t) {
  // The day passing under the bead.
  const day = during(t, 4.3, 7.6, 0.25);
  if (day > 0.01) {
    const h = hourAt(t), X = (v) => CX + (v - h) * PX;
    for (let v = 4; v < 26; v++) { const x = X(v); if (x < -200 || x > 740) continue; ctx.globalAlpha = day * 0.7; ctx.fillStyle = '#5a5a62'; ctx.fillRect(x, LY + 26, 1.5, 11); }
    for (const [a, b, c, name, clock] of ITEMS) {
      const x0 = X(a), x1 = Math.min(X(b), CX); if (x1 <= x0) continue;
      ctx.globalAlpha = day; ctx.fillStyle = '#000'; ctx.beginPath(); ctx.roundRect(x0 - 5, LY - 22, x1 - x0 + 10, 44, 22); ctx.fill();
      const g = ctx.createLinearGradient(0, LY - 17, 0, LY + 17); g.addColorStop(0, rgb(c)); g.addColorStop(0.5, `rgb(${COLORS[c].map((v) => mix(v, 255, 0.45)).join()})`); g.addColorStop(1, rgb(c));
      ctx.fillStyle = g; ctx.beginPath(); ctx.roundRect(x0, LY - 17, x1 - x0, 34, 17); ctx.fill();
      const p = clamp((h - a) / 0.55), q = 1 - (1 - p) ** 3, lx = x0 + 18, ly = LY + 22 + 74 * q;
      ctx.strokeStyle = rgb(c, 0.8); ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(lx, LY + 22); ctx.lineTo(lx, ly - 14); ctx.quadraticCurveTo(lx, ly, lx + 14, ly); ctx.stroke();
      ctx.globalAlpha = day * q; disc(ctx, lx + 16, ly, 4.5, rgb(c), day * q);
      ctx.globalAlpha = day * q; ctx.textAlign = 'left'; ctx.direction = 'rtl'; ctx.fillStyle = '#fff'; ctx.font = '700 27px Vazirmatn'; ctx.fillText(name, lx + 30, ly + 9); ctx.fillStyle = '#9a9aa2'; ctx.font = '500 20px Figtree'; ctx.fillText(clock, lx + 30, ly + 38);
    }
  }
  // The task that is put off, and its deadline.
  const br = during(t, 7.75, 10.95, 0.2);
  if (br > 0.01) {
    const p = pull(t), end = branchAt(t, 1), pop = S.playful(t - 7.8);
    disc(ctx, B.from, B.y, 11 * pop, rgb('violet', t > 8.4 ? 0.65 : 1), br, 4.5);
    if (t > 8.35) disc(ctx, end[0], end[1], 11 + 3 * (1 - p.drop) , rgb('violet'), br, 4.5);
    const d = S.smooth(t - 9.95);
    if (d > 0.01) {
      const y = B.y - 78 * d; ctx.globalAlpha = br * d; ctx.strokeStyle = rgb('violet', 0.8); ctx.lineWidth = 2;
      ctx.beginPath(); ctx.moveTo(B.due, B.y); ctx.lineTo(B.due, y + 13); ctx.stroke();
      ctx.save(); ctx.translate(B.due, y); ctx.rotate(Math.PI / 4 + (1 - d) * 2); ctx.fillStyle = '#000'; ctx.lineWidth = 3.5; ctx.beginPath(); ctx.rect(-10, -10, 20, 20); ctx.fill(); ctx.stroke(); ctx.fillStyle = '#fff'; ctx.fillRect(-3, -3, 6, 6); ctx.restore();
    }
  }
  // A day, a week, a month, a year.
  const zo = during(t, 10.95, 13.85, 0.3);
  if (zo > 0.01) {
    const h = spanAt(t), px = 540 / h, nx = 452, y = 500, flatten = 1 - io(t, 13.45, 13.85);
    const sleeves = clamp((24 * 20 - h) / (24 * 9)), weekly = clamp((h - 24 * 70) / (24 * 160)), daily = (1 - sleeves) * (1 - weekly);
    const bar = (x, w, top, c, al) => { top *= flatten; if (al < 0.01 || top < 1 || x + w < -200) return; ctx.globalAlpha = zo * al; ctx.fillStyle = rgb(c); ctx.beginPath(); ctx.roundRect(x, y - top, w, top * 2, Math.min(w / 2, 8)); ctx.fill(); };
    if (sleeves > 0) for (const [b, l, c] of YEAR) { const x = nx - b * px, w = Math.max(l * px, 3); if (x < -300) break; ctx.globalAlpha = zo * sleeves; ctx.fillStyle = '#000'; ctx.beginPath(); ctx.roundRect(x - 4, y - 20, w + 8, 40, 20); ctx.fill(); bar(x, w, 16, c, sleeves); }
    const hist = (list, days, al) => list.forEach(([a, b], i) => { const w = days * 24 * px, x = nx - (i + 1) * w; bar(x + w * 0.14, w * 0.72, (a + b) * 37, 'green', al); bar(x + w * 0.14, w * 0.72, a * 37, 'blue', al); });
    hist(DAYS, 1, daily); hist(WEEKS, 7, weekly);
    ctx.globalAlpha = zo * (1 - sleeves); ctx.fillStyle = '#fff'; ctx.fillRect(-200, y - 2.5, nx + 200, 5);
  }
  // The light under the day's curve.
  const cu = during(t, 14.1, 16.5, 0.25);
  if (cu > 0.01) {
    const g = ctx.createLinearGradient(0, 540, 0, 725); g.addColorStop(0, 'rgba(255,255,255,.28)'); g.addColorStop(1, 'rgba(255,255,255,0)');
    ctx.globalAlpha = cu; ctx.fillStyle = g; ctx.beginPath(); ctx.moveTo(44, 725); for (let i = 0; i < N; i++) ctx.lineTo(...curve(i / (N - 1))); ctx.lineTo(484, 725); ctx.fill();
  }
  const rg = during(t, 19.2, 21.6, 0.25);
  if (rg > 0.01) { ctx.globalCompositeOperation = 'destination-over'; ctx.globalAlpha = rg; ctx.lineWidth = 17; ctx.strokeStyle = '#17171a'; for (const r of [178, 150, 122]) { ctx.beginPath(); ctx.arc(CX, 505, r, 0, 7); ctx.stroke(); } ctx.globalCompositeOperation = 'source-over'; }
  // The bloom when the pieces become one, and again at the end.
  for (const at of [2.72, 25.55]) { const s = t - at; if (s < 0 || s > 1.2) continue; const g = ctx.createLinearGradient(0, LY - 330, 0, LY + 330), a = 0.34 * Math.exp(-s * 5) * clamp(s * 30); g.addColorStop(0, 'rgba(255,255,255,0)'); g.addColorStop(0.5, `rgba(255,255,255,${a})`); g.addColorStop(1, 'rgba(255,255,255,0)'); ctx.globalAlpha = 1; ctx.fillStyle = g; ctx.fillRect(-216, LY - 330, 972, 660); }
  ctx.globalAlpha = 1;
}

/* ---- words ---- */
const TITLES = [
  [-1, 2.42, 398, 'أين ذهب يومك؟', 68], [2.85, 4.3, 300, 'يومك على خط واحد', 56], [4.75, 7.35, 226, 'كل ما فعلته، في وقته', 47],
  [7.95, 10.65, 226, 'ما تؤجّله لا يضيع', 50], [10.95, 13.45, 226, 'سنتك كلها في لحظة', 49], [13.85, 16.15, 226, 'ونتيجة يومك في رقم', 46],
  [16.5, 18.85, 226, 'اكتبها كما تقولها', 50], [19.2, 21.25, 214, 'يعدّ، ولو أغلقت التطبيق', 44], [21.75, 24.95, 140, 'وكل هذا في تطبيق واحد', 45],
].map(([a, b, y, text, size]) => {
  const d = document.createElement('div'); d.className = 'title'; d.style.top = `${y}px`; d.style.fontSize = `${size}px`;
  d.innerHTML = text.split(' ').map((w) => `<span>${w}</span>`).join(' '); el('titles').append(d);
  return { a, b, d, w: [...d.children] };
});
const words = (t) => TITLES.forEach(({ a, b, d, w }) => {
  const on = t >= a && t < b + 0.02; d.style.display = on ? '' : 'none'; if (!on) return;
  w.forEach((s, i) => { const p = spring(t - a - i * 0.075, 0.42), out = part(t, b - 0.2 + i * 0.012, b), q = out * out; s.style.opacity = clamp(p * 1.3) * (1 - q); s.style.transform = `translateY(${(1 - p) * 26 - q * 22}px)`; s.style.filter = p < 0.98 || q > 0.02 ? `blur(${(1 - clamp(p)) * 9 + q * 7}px)` : ''; });
});
const label = (html) => { const d = document.createElement('div'); d.className = 'lab'; d.innerHTML = html; el('labs').append(d); return d; };
const show = (d, x, y, a, dy = 0) => { d.style.display = a > 0.005 ? '' : 'none'; d.style.left = `${x}px`; d.style.top = `${y + dy}px`; d.style.opacity = clamp(a); };
const pop = (d, p, a = 1) => { d.style.display = p > 0.005 && a > 0.005 ? '' : 'none'; d.style.opacity = clamp(p * 1.4) * a; d.style.transform = `translateY(${(1 - p) * 22}px) scale(${0.9 + 0.1 * p})`; };
const bits = BITS.map(([, , , n]) => label(n));
const L = { task: label('عرض الندوة<small>الأحد 11 ص</small>'), moved: label('عرض الندوة<small>تأجّل مرة</small>'), date: label('موعده الجديد<small>الثلاثاء 9 ص</small>'), due: label('الموعد<br>النهائي') };

/* Figures that roll like an odometer, as the app's do. */
const reel = (box, shape) => { box.innerHTML = [...shape].map((c) => (c === '0' ? `<i>${'0123456789'.split('').join('\n')}\n0</i>` : c === '%' ? '<b style="font-size:.42em;color:#9a9aa2;align-self:end;width:auto;padding-left:.12em;line-height:1.35">%</b>' : `<b>${c}</b>`)).join(''); return [...box.querySelectorAll('i')]; };
const turn = (col, v) => { col.style.transform = `translateY(${-(v % 10)}em)`; };
const carry = (v, unit) => { const w = v / unit, low = (v / (unit / 10)) % 10; return Math.floor(w) + Math.max(0, low - 9); };
const rest = (v) => Math.floor(v) + ease(clamp((v % 1) * 4 - 3)); // a second stands still, then turns
const scoreCols = reel(el('score').firstElementChild, '00%'), clockCols = reel(el('clock').firstElementChild, '00:00:00');

el('goals').innerHTML = [['الدراسة', 'blue', 75], ['الماء', 'cyan', 75], ['الهاتف', 'gold', 100], ['البروتين', 'rose', 74], ['النوم', 'violet', 100]].map(([n, c, v]) => `<span class="chip"><em style="background:rgb(${COLORS[c]})"></em>${n} <span class="num">${v}%</span></span>`).join('');
el('say').innerHTML = '<span>بكرا</span> <span>5 المسا</span><br><span>مراجعة فيزياء</span> <span>#جامعة</span>';
el('got').innerHTML = [['غدًا', 'gold'], ['5:00 م', 'cyan'], ['جامعة', 'violet']].map(([n, c]) => `<span class="chip" style="font-size:23px;padding:9px 24px;color:rgb(${COLORS[c]})">${n}</span>`).join('');

/* ---- the camera ---- */
const camera = (t) => {
  const fly = io(t, 4.1, 5.0) * (1 - io(t, 6.6, 7.5)), ph = 1 - S.slow(t - 21.55), hold = part(t, 21.55, 25.05);
  const open = 1 + 0.05 * part(t, 0, 2.3), end = 1 + 0.035 * smooth(part(t, 25.6, LENGTH));
  let ry = -36 * fly, rz = 5 * fly, rx = 9 * fly, z = 1 + 0.3 * fly;
  if (t > 21.35 && t < 25.6) { const back = 1 - io(t, 24.85, 25.35); ry += (-34 * ph + 15 * Math.sin(hold * Math.PI * 1.15)) * back * clamp((t - 21.35) * 4); rz += 5 * ph * back * clamp((t - 21.35) * 4); rx += 5 * back * Math.sin(hold * Math.PI); }
  if (t < 2.4) z *= open; if (t > 25.6) z *= end;
  return `scale(${z}) rotateX(${rx}deg) rotateY(${ry}deg) rotateZ(${rz}deg)`;
};

/* ---- the finger: [press, release, path(t)] ---- */
const TOUCH = [
  [8.12, 9.62, (t) => (t < 8.35 ? [B.from, B.y] : branchAt(t, 1))],
  [11.05, 12.85, (t) => [60 + 52 + 105 * thumb(t), 772]],
  [22.62, 22.9, (t) => [mix(350, 190, io(t, 22.62, 22.9)), 620]],
  [23.45, 23.73, (t) => [mix(350, 190, io(t, 23.45, 23.73)), 620]],
  [24.2, 24.48, (t) => [mix(350, 190, io(t, 24.2, 24.48)), 620]],
  [26.95, 27.12, () => [270, 670]],
];
const thumb = (t) => 3 * io(t, 11.15, 12.75);
const swipe = (t) => [22.68, 23.51, 24.26].reduce((v, a) => v + S.travel(t - a), 0);

function draw(t) {
  const { ctx } = Line; ctx.clearRect(-216, -192, 972, 1344); ctx.lineCap = ctx.lineJoin = 'round';
  const { s, b } = strandsAt(t); for (let i = STRANDS - 1; i >= 0; i--) Line.stroke(s[i]);
  extras(ctx, t);
  Line.now = { bead: { x: b[0], y: b[1], r: b[2] } }; Line.drawBead();
  el('world').style.transform = camera(t); words(t);

  bits.forEach((d, i) => { const p = bit(t, i); show(d, p.x, p.y - 26, 1 - part(t, 2.2, 2.42)); });
  const br = during(t, 7.8, 10.85); show(L.task, B.from, B.y + 44, br * (1 - 0.45 * S.smooth(t - 9)));
  const p = pull(t), m = during(t, 8.95, 10.85); show(L.moved, (B.from + p.x) / 2, B.up - 38, m, 14 * (1 - S.smooth(t - 8.95)));
  show(L.date, B.to - 12, B.y + 44, during(t, 9.75, 10.85)); show(L.due, B.due - 2, B.y - 126, during(t, 10.05, 10.85));

  const pill = during(t, 4.45, 7.45), h = hourAt(t), mm = Math.floor((h % 1) * 60); el('pill').style.display = pill > 0.01 ? '' : 'none';
  Object.assign(el('pill').style, { left: `${CX}px`, top: `${LY - 74}px`, opacity: clamp(pill) }); el('pilltxt').innerHTML = `<bdi class="num">${Math.floor(h) % 12 || 12}:${String(mm).padStart(2, '0')}</bdi> ${h < 12 ? 'ص' : 'م'}`;

  const sg = during(t, 10.9, 13.55); pop(el('seg'), sg); el('seg').firstElementChild.style.transform = `translateX(${thumb(t) * 105}px)`;
  [...el('seg').querySelectorAll('span')].forEach((q, i) => { const n = clamp(1 - Math.abs(thumb(t) - i)); q.style.color = `rgb(${mix(154, 255, n)},${mix(154, 255, n)},${mix(162, 255, n)})`; q.style.fontWeight = n > 0.5 ? 700 : 400; });

  const sc = during(t, 13.95, 16.3), v = 85 * (1 - (1 - part(t, 14.05, 15.35)) ** 4); pop(el('score'), sc); turn(scoreCols[0], carry(v, 10)); turn(scoreCols[1], v);
  el('goals').style.display = t > 14.4 && t < 16.4 ? '' : 'none'; [...el('goals').children].forEach((c, i) => pop(c, S.playful(t - 14.55 - i * 0.09), 1 - part(t, 16.1, 16.3)));

  const sy = t > 16.8 && t < 19.15; el('say').style.display = sy ? '' : 'none'; const gone = 1 - part(t, 18.9, 19.12);
  [...el('say').querySelectorAll('span')].forEach((q, i) => { const e = spring(t - tokenAt[i], 0.3); q.style.opacity = clamp(e * 1.5) * gone; q.style.transform = `translateX(${(1 - e) * -18}px)`; });
  el('got').style.display = sy ? '' : 'none'; [...el('got').children].forEach((c, i) => pop(c, S.playful(t - 18.12 - i * 0.1), gone));

  const cl = during(t, 19.35, 21.5), n = ringTime(t); pop(el('clock'), cl);
  [n / 36000, carry(n, 3600), carry(n, 600) % 6, carry(n, 60), carry(n, 10) % 6, t > 21 ? rest(n) : n].forEach((q, i) => turn(clockCols[i], i === 0 ? 0 : q));

  const ph = S.smooth(t - 21.8) * (1 - part(t, 24.9, 25.1)); el('phone').style.display = ph > 0.005 ? '' : 'none'; el('phone').style.opacity = ph; el('pages').style.transform = `translateX(${-268 * swipe(t)}px)`;

  const w = S.smooth(t - 25.45), wm = el('wm'); wm.style.display = w > 0.005 ? '' : 'none'; wm.style.top = '318px'; wm.style.opacity = clamp(w * 1.3); wm.style.transform = `translateY(${(1 - w) * 46}px) scaleY(1.12)`; wm.style.filter = w < 0.98 ? `blur(${(1 - w) * 10}px)` : '';
  pop(el('tag'), S.smooth(t - 25.95)); pop(el('ctaw'), S.playful(t - 26.3)); pop(el('by'), S.smooth(t - 26.6));
  const push = S.press(t - 26.97) - S.playful(t - 27.12); el('cta').style.transform = `scale(${1 - 0.06 * push})`; el('cta').style.boxShadow = `0 0 ${46 + 50 * clamp(t - 27.1)}px rgba(255,255,255,${0.2 + 0.2 * clamp((t - 27.1) * 3)})`;

  const f = el('finger'); f.style.display = 'none';
  for (const [a, z, at] of TOUCH) { if (t < a - 0.18 || t > z + 0.22) continue; const [x, y] = at(clamp(t, a, z)), o = part(t, a - 0.18, a) * (1 - part(t, z, z + 0.2)); Object.assign(f.style, { display: '', left: `${x}px`, top: `${y}px`, opacity: o, transform: `scale(${1.35 - 0.35 * S.press(t - a + 0.1) + 0.4 * part(t, z, z + 0.2)})` }); }
}

const ready = Promise.all([...['800 40px Vazirmatn', '400 40px Vazirmatn', '800 40px Figtree', '800 40px Sora'].map((q) => document.fonts.load(q, 'ا5D')), ...[...document.images].map((i) => i.decode())]).then(() => {
  const d = devicePixelRatio, c = Line.canvas; c.width = 972 * d; c.height = 1344 * d; Line.W = 540; Line.H = 960;
  Line.ctx = c.getContext('2d'); Line.ctx.setTransform(d, 0, 0, d, 216 * d, 192 * d);
  const top = el('frame').getBoundingClientRect(); tokens = [...el('say').querySelectorAll('span')].map((q, i) => { const r = q.getBoundingClientRect(); return { left: r.left - top.left + 2, right: r.right - top.left - 2, y: r.top - top.top + r.height / 2 + 34, c: ['gold', 'cyan', null, 'violet'][i] }; });
  window.seek = draw;
  if (!location.search.includes('render')) { const t0 = performance.now(), loop = (n) => { draw(((n - t0) / 1000) % LENGTH); requestAnimationFrame(loop); }; requestAnimationFrame(loop); }
  return LENGTH;
});
