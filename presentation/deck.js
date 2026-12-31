// Moves through the scenes: keys, wheel, swipes, the timeline below and the address.
{
  const track = $('#track'), els = SCENES.map((s) => document.getElementById(s.id));
  let at = -1, step = 0, wheelAt = 0, started = performance.now();
  const names = els.map((el) => el.getAttribute('aria-label'));
  const steps = (i) => SCENES[i].steps || 1;

  track.insertAdjacentHTML('beforeend', SCENES.map((_, i) => `<button aria-label="${names[i]}"><span dir="rtl">${names[i]}</span></button>`).join(''));
  const dots = $$('button', track);
  els.forEach((el) => $$('.r', el).forEach((r, i) => r.style.setProperty('--d', i)));

  const sync = () => {
    const scene = SCENES[at], el = els[at];
    scene.onStep?.(step);
    $$('.r,.row,.lab', el).forEach((x) => x.classList.toggle('go', Number(x.dataset.s || 0) <= step));
    $$('.seg button', el).forEach((b, i) => b.setAttribute('aria-pressed', i === step));
    dots.forEach((d, i) => { d.classList.toggle('was', i < at); i === at ? d.setAttribute('aria-current', 'step') : d.removeAttribute('aria-current'); });
    $('i', track).style.width = `${((at + 0.5) / SCENES.length) * 100}%`;
    $('#prev').disabled = at === 0 && step === 0;
    $('#next').disabled = at === SCENES.length - 1 && step === steps(at) - 1;
    const say = scene.say;
    $('#nname').textContent = `${names[at]} · نحو ${scene.secs} ثانية`;
    $('#ntext').textContent = Array.isArray(say) ? say[step] : say;
  };

  function go(i, s = 0) {
    i = clamp(i, 0, SCENES.length - 1); s = clamp(s, 0, steps(i) - 1);
    if (i === at && s === step) return;
    const same = i === at;
    if (Line.now) Line.depart(performance.now(), same ? 900 : 1300);
    if (!same) {
      els[at]?.classList.remove('on'); $$('.go', els[at] || document.createElement('i')).forEach((x) => x.classList.remove('go'));
      SCENES[i].enter?.(); els[i].classList.add('on'); els[i].getBoundingClientRect();
      els.forEach((el, j) => { el.inert = j !== i; });
      try { history.replaceState(null, '', `#${SCENES[i].id}`); } catch { /* the address is a convenience */ }
    }
    at = i; step = s; sync();
  }
  const next = () => (step < steps(at) - 1 ? go(at, step + 1) : go(at + 1));
  const back = () => (step > 0 ? go(at, step - 1) : go(at - 1, at > 0 ? steps(at - 1) - 1 : 0));
  const notes = () => { const n = $('#notes'); n.hidden = !n.hidden; $('#talk').setAttribute('aria-pressed', !n.hidden); };

  $('#next').onclick = next; $('#prev').onclick = back; $('#talk').onclick = notes;
  dots.forEach((d, i) => { d.onclick = () => go(i); });
  $$('#spans button').forEach((b, i) => { b.onclick = () => go(at, i); });
  $$('#goals button').forEach((b, i) => { b.onclick = () => go(at, i); });

  addEventListener('keydown', (e) => {
    if (e.ctrlKey || e.metaKey || e.altKey) return;
    const k = e.key, onButton = e.target.closest?.('button');
    if (e.target.id === 'drag' && k.startsWith('Arrow')) return;
    if (k === 'ArrowRight' || k === 'ArrowDown' || k === 'PageDown' || ((k === ' ' || k === 'Enter') && !onButton)) next();
    else if (k === 'ArrowLeft' || k === 'ArrowUp' || k === 'PageUp' || k === 'Backspace') back();
    else if (k === 'Home') go(0);
    else if (k === 'End') go(SCENES.length - 1);
    else if (e.code === 'KeyN') notes();
    else if (e.code === 'KeyF') { if (document.fullscreenElement) document.exitFullscreen(); else document.documentElement.requestFullscreen?.().catch(() => {}); } else return;
    e.preventDefault();
  });
  addEventListener('wheel', (e) => {
    if (e.target.closest?.('#notes') || Math.abs(e.deltaY) < 12 || e.timeStamp - wheelAt < 850) return;
    wheelAt = e.timeStamp; e.deltaY > 0 ? next() : back();
  }, { passive: true });

  // A swipe pulls time along, as on the app's timeline: to the left or up goes on.
  let down = null;
  addEventListener('pointerdown', (e) => { down = e.target.closest?.('#nav,#notes,#fair .stage,.seg,#phones') && !(e.target.closest('#phones') && !narrow()) ? null : [e.clientX, e.clientY]; });
  addEventListener('pointerup', (e) => {
    if (!down) return;
    const dx = e.clientX - down[0], dy = e.clientY - down[1]; down = null;
    if (Math.max(Math.abs(dx), Math.abs(dy)) < 45) return;
    (Math.abs(dx) > Math.abs(dy) ? dx : dy) < 0 ? next() : back();
  });

  const stage = $('#fair .stage'), slider = $('#drag');
  const pull = (e) => { const r = stage.getBoundingClientRect(); goal.x = clamp((e.clientX - r.left) / r.width); slider.value = goal.x * 1000; };
  stage.addEventListener('pointerdown', (e) => { stage.setPointerCapture(e.pointerId); pull(e); });
  stage.addEventListener('pointermove', (e) => { if (stage.hasPointerCapture(e.pointerId)) pull(e); });
  slider.oninput = () => { goal.x = slider.value / 1000; };

  addEventListener('hashchange', () => { const i = SCENES.findIndex((s) => `#${s.id}` === location.hash); if (i >= 0) go(i); });
  addEventListener('resize', () => Line.resize());

  const frame = (t) => {
    const scene = SCENES[at], a = Line.draw(scene.shape(t, step), t);
    if (scene.over && a > 0) scene.over(Line.ctx, a, t, step);
    if (!['fair', 'day', 'zoom'].includes(scene.id) || a === 0) Line.drawBead();
    if (!$('#notes').hidden) { const s = Math.floor((t - started) / 1000); $('#ntime').textContent = `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`; }
    requestAnimationFrame(frame);
  };
  const start = () => {
    Line.resize();
    const i = Math.max(0, SCENES.findIndex((s) => `#${s.id}` === location.hash));
    // The line is drawn from the left edge, once, before anything is said.
    Line.now = { strands: Array.from({ length: STRANDS }, () => flat(-EDGE * 2, -EDGE, H() / 2, { w: 4, a: 1 })), bead: { x: 0, y: H() / 2, r: 0 } };
    go(i); started = performance.now(); requestAnimationFrame(frame);
  };
  Promise.race([Promise.all(['800 40px Vazirmatn', '800 40px Figtree', '800 40px Sora'].map((f) => document.fonts.load(f, 'ا5D'))), new Promise((r) => setTimeout(r, 2500))]).then(start, start);
}
