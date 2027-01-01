// Keys, wheel and touch, turned into steps. Controls that use the arrows or a drag
// themselves keep them (parts.js).

const typing = (target) => target.closest?.('input, textarea, [contenteditable]');

export function listen({ step, jump, fullscreen }) {
  addEventListener('keydown', (event) => {
    if (event.defaultPrevented || event.altKey || event.ctrlKey || event.metaKey) return;
    const { key, target } = event;
    if (typing(target)) {
      if (key === 'Escape') target.blur();
      if (key !== 'PageDown' && key !== 'PageUp') return;
    }
    // A focused button answers Space and Enter itself.
    if ((key === ' ' || key === 'Enter') && target.closest?.('button, a')) return;
    const act = {
      ArrowRight: () => step(1), ArrowDown: () => step(1), PageDown: () => step(1), Enter: () => step(1),
      ' ': () => step(event.shiftKey ? -1 : 1),
      ArrowLeft: () => step(-1), ArrowUp: () => step(-1), PageUp: () => step(-1), Backspace: () => step(-1),
      Home: () => jump(0), End: () => jump(-1),
      f: fullscreen, F: fullscreen,
    }[key];
    if (!act) return;
    event.preventDefault();
    if (event.repeat && key !== 'ArrowRight' && key !== 'ArrowLeft') return;
    act();
  });

  // One push of the wheel or the trackpad is one step, however long it coasts.
  let sum = 0, last = 0, spent = false, peak = 0;
  addEventListener('wheel', (event) => {
    if (event.ctrlKey || event.target.closest?.('[data-wheel]')) return;
    event.preventDefault();
    const now = performance.now();
    const delta = Math.abs(event.deltaX) > Math.abs(event.deltaY) ? event.deltaX : event.deltaY;
    const size = Math.abs(delta);
    if (now - last > 180) { sum = 0; spent = false; peak = 0; }
    // A new push while the last one still coasts: it grows again.
    else if (spent && size > 24 && size > peak * 1.8 && now - spent > 500) { sum = 0; spent = false; }
    peak = Math.max(size, peak * 0.9);
    last = now;
    if (spent) return;
    sum += delta;
    if (Math.abs(sum) < 40) return;
    spent = now;
    step(Math.sign(sum));
  }, { passive: false });

  let start = null;
  addEventListener('touchstart', (event) => {
    const free = event.touches.length === 1 && !event.target.closest('[data-drag], input, textarea');
    start = free ? { x: event.touches[0].clientX, y: event.touches[0].clientY, t: event.timeStamp } : null;
  }, { passive: true });
  addEventListener('touchend', (event) => {
    if (!start) return;
    const dx = event.changedTouches[0].clientX - start.x, dy = event.changedTouches[0].clientY - start.y;
    const far = Math.max(Math.abs(dx), Math.abs(dy));
    if (far > 44 && event.timeStamp - start.t < 900) step((Math.abs(dx) > Math.abs(dy) ? dx : dy) < 0 ? 1 : -1);
    start = null;
  }, { passive: true });
}
