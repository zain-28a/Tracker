// Controls the scenes share, in the app's look (styles/parts.css).

/** Markup of a segmented control. `options`: [[value, label], ...]. Wire it with `segmented`. */
export const segmentedHtml = (name, label, options, selected) => `
  <div class="segmented" role="radiogroup" aria-label="${label}" data-name="${name}">
    <span class="segmented-thumb" aria-hidden="true"></span>
    ${options.map(([value, text]) => `<button type="button" role="radio" data-value="${value}"
      aria-checked="${value === selected}" tabindex="${value === selected ? 0 : -1}">${text}</button>`).join('')}
  </div>`;

/** Makes it work. Returns `{ value, set(value, { silent }) }`. Its arrow keys stay its own. */
export function segmented(root, onChange) {
  const buttons = [...root.querySelectorAll('button')];
  const thumb = root.querySelector('.segmented-thumb');
  const control = {
    value: buttons.find((b) => b.ariaChecked === 'true')?.dataset.value,
    set(value, { silent = false } = {}) {
      control.value = value;
      for (const button of buttons) {
        const on = button.dataset.value === value;
        button.ariaChecked = String(on);
        button.tabIndex = on ? 0 : -1;
      }
      place();
      if (!silent) onChange(value);
    },
  };
  const place = () => {
    const on = buttons.find((b) => b.ariaChecked === 'true');
    if (!on || !on.offsetWidth) return;
    thumb.style.width = `${on.offsetWidth}px`;
    thumb.style.transform = `translateX(${on.offsetLeft}px)`;
  };
  root.addEventListener('click', (event) => {
    const button = event.target.closest('button');
    if (button) control.set(button.dataset.value);
  });
  root.addEventListener('keydown', (event) => {
    const step = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[event.key];
    if (!step) return;
    event.preventDefault();
    event.stopPropagation();
    const i = buttons.findIndex((b) => b.dataset.value === control.value);
    const next = buttons[(i + step + buttons.length) % buttons.length];
    control.set(next.dataset.value);
    next.focus();
  });
  new ResizeObserver(place).observe(root);
  return control;
}

/**
 * Follows a finger or the mouse from `element`. `onMove({ x, y, event })` in screen pixels, from
 * the first touch on; `onStart` may return false to let it go. Swipes of the stage do not start here.
 */
export function draggable(element, { onStart, onMove, onEnd }) {
  element.dataset.drag = '';
  element.addEventListener('pointerdown', (event) => {
    if (event.button !== 0 || onStart?.({ x: event.clientX, y: event.clientY, event }) === false) return;
    event.preventDefault();
    element.focus?.({ preventScroll: true });
    element.setPointerCapture(event.pointerId);
    element.classList.add('dragging');
    const move = (e) => onMove({ x: e.clientX, y: e.clientY, event: e });
    const end = (e) => {
      element.classList.remove('dragging');
      element.removeEventListener('pointermove', move);
      element.removeEventListener('pointerup', end);
      element.removeEventListener('pointercancel', end);
      onEnd?.({ x: e.clientX, y: e.clientY, event: e });
    };
    element.addEventListener('pointermove', move);
    element.addEventListener('pointerup', end);
    element.addEventListener('pointercancel', end);
    move(event);
  });
}

/** Lets the arrow keys of a focused slider change it instead of the scene. `onStep(-1 | 1)`. */
export function arrowSteps(element, onStep) {
  element.addEventListener('keydown', (event) => {
    const step = { ArrowRight: 1, ArrowUp: 1, ArrowLeft: -1, ArrowDown: -1 }[event.key];
    if (!step) return;
    event.preventDefault();
    event.stopPropagation();
    onStep(step, event);
  });
}

/** The frame of a phone round pictures of the app. `inner` is the markup of its screen. */
export const phoneHtml = (inner) => `<div class="phone"><div class="phone-screen">${inner}</div></div>`;
