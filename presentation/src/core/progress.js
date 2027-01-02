// The way through the presentation, drawn by the app's own rule: what was is a bright
// line, what is to come a thin one, and now is the bead between them.

import { tr, switchLanguage } from './lang.js';
import { clamp } from './motion.js';

export class Progress {
  constructor(root, scenes, { onPick, onStep, onFullscreen }) {
    this.root = root;
    this.count = scenes.length;
    root.innerHTML = `
      <button type="button" class="step" data-step="-1" aria-label="${tr('Back', 'السابق')}"><svg viewBox="0 0 24 24"><path d="M14.5 6 8.5 12l6 6"/></svg></button>
      <div class="rail">
        <div class="rail-line"></div><div class="rail-past"></div><div class="rail-bead"></div>
        <ol>${scenes.map((scene, i) => `<li><button type="button" data-index="${i}" aria-label="${i + 1} ${tr('of', 'من')} ${scenes.length}: ${scene.title}"><span>${scene.title}</span></button></li>`).join('')}</ol>
      </div>
      <button type="button" class="step" data-step="1" aria-label="${tr('Next', 'التالي')}"><svg viewBox="0 0 24 24"><path d="m9.5 6 6 6-6 6"/></svg></button>
      <button type="button" class="step language" lang="${tr('ar', 'en')}">${tr('عربي', 'EN')}</button>
      <button type="button" class="step fullscreen" aria-label="${tr('Full screen', 'ملء الشاشة')}"><svg viewBox="0 0 24 24"><path d="M8 4H4v4M16 4h4v4M8 20H4v-4M16 20h4v-4"/></svg></button>`;
    this.items = [...root.querySelectorAll('li button')];
    root.addEventListener('click', (event) => {
      const button = event.target.closest('button');
      if (!button) return;
      if (button.dataset.index) onPick(Number(button.dataset.index));
      else if (button.classList.contains('language')) switchLanguage();
      else if (button.dataset.step) onStep(Number(button.dataset.step));
      else onFullscreen();
      // Space and the arrows go on moving the scenes after a click.
      if (event.detail > 0) button.blur();
    });
    if (!document.fullscreenEnabled) root.querySelector('.fullscreen').remove();
  }

  show(index, beat, beats) {
    const within = beats > 1 ? (beat / beats) * 0.8 : 0;
    const place = clamp((index + within) / (this.count - 1));
    this.root.style.setProperty('--at', place);
    this.items.forEach((item, i) => {
      item.classList.toggle('past', i < index);
      if (i === index) item.setAttribute('aria-current', 'step');
      else item.removeAttribute('aria-current');
    });
    const [back, next] = this.root.querySelectorAll('[data-step]');
    back.disabled = index === 0 && beat === 0;
    next.disabled = index === this.count - 1 && beat === beats - 1;
  }
}
