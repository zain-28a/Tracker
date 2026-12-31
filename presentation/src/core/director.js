// Moves through the scenes and their beats, and draws each frame.

import { Spring } from './motion.js';
import { Thread } from './thread.js';
import { Progress } from './progress.js';
import { Session } from './session.js';
import { listen } from './input.js';
import { loadEngine } from './engine.js';

/** `data-beat="1"` shows from beat 1 on, `"0-1"` from 0 to 1, `"2-2"` on 2 only. */
function shownAt(range, beat) {
  const [from, to = Infinity] = range.split('-').map(Number);
  return beat >= from && beat <= to;
}

export class Director {
  constructor(scenes) {
    this.scenes = scenes;
    this.index = -1;
    this.beat = 0;
    this.leaving = null;
    this.reduced = matchMedia('(prefers-reduced-motion: reduce)');
    this.session = new Session();
    this.thread = new Thread(document.getElementById('thread'));
    this.view = {};
    this._measure();

    const root = document.getElementById('scenes');
    for (const scene of scenes) {
      const element = document.createElement('section');
      element.className = `scene scene-${scene.id}`;
      element.dataset.state = 'after';
      element.inert = true;
      element.setAttribute('aria-label', scene.title);
      element.innerHTML = scene.html ?? '';
      root.append(element);
      scene.element = element;
      scene.springs = new Map();
      scene.ctx = this._context(scene);
      scene.presence = 0;
      scene.mount?.(scene.ctx);
    }
    this.progress = new Progress(document.getElementById('progress'), scenes, {
      onPick: (index) => this.go(index),
      onStep: (by) => this.step(by),
      onFullscreen: () => this.fullscreen(),
    });
    listen({
      step: (by) => this.step(by),
      jump: (index) => this.go(index < 0 ? scenes.length + index : index),
      fullscreen: () => this.fullscreen(),
    });
    addEventListener('resize', () => this._measure());
    addEventListener('hashchange', () => this.go(this._fromHash(), { fromHash: true }));
    this.go(this._fromHash(), { instant: true });
    this.time = performance.now();
    requestAnimationFrame((now) => this._frame(now));
  }

  get scene() { return this.scenes[this.index]; }

  step(by) {
    const beat = this.beat + by;
    if (beat >= 0 && beat < (this.scene.beats ?? 1)) this._setBeat(beat);
    else if (this.scenes[this.index + by]) this.go(this.index + by, { beat: by < 0 ? -1 : 0 });
  }

  /** To another scene. `beat: -1` is its last one, for walking back. */
  go(index, { beat = 0, instant = false } = {}) {
    if (index === this.index || !this.scenes[index]) return;
    const old = this.scene, forward = index > this.index;
    this.index = index;
    const scene = this.scene;
    document.body.dataset.direction = forward ? 'forward' : 'back';
    this.scenes.forEach((s, i) => {
      s.element.dataset.state = i < index ? 'before' : i > index ? 'after' : 'current';
      s.element.inert = i !== index;
    });
    if (old) {
      if (document.activeElement && old.element.contains(document.activeElement)) document.activeElement.blur();
      old.leave?.(old.ctx);
    }
    this.leaving = old ?? null;
    this.thread.depart({ forward, instant: instant || this.reduced.matches });
    this.session.enter(scene.id, scene.title);
    // Parts that belong to a beat also wait until the old scene is out of the way.
    scene.element.classList.add('arriving');
    setTimeout(() => scene.element.classList.remove('arriving'), 600);
    this.beat = beat < 0 ? (scene.beats ?? 1) - 1 : beat;
    scene.enter?.(scene.ctx, { forward, from: old?.id ?? null, beat: this.beat });
    this._setBeat(this.beat);
    if (location.hash.slice(1) !== scene.id) history.replaceState(null, '', `#${scene.id}`);
    document.getElementById('announcer').textContent = scene.title;
  }

  fullscreen() {
    const done = document.fullscreenElement
      ? document.exitFullscreen() : document.documentElement.requestFullscreen?.();
    done?.catch(() => {});
  }

  _setBeat(beat) {
    this.beat = beat;
    const scene = this.scene;
    scene.element.dataset.beatNow = beat;
    for (const part of scene.element.querySelectorAll('[data-beat]')) {
      const on = shownAt(part.dataset.beat, beat);
      part.classList.toggle('on', on);
      part.inert = !on;
    }
    scene.beat?.(scene.ctx, beat);
    this.progress.show(this.index, beat, scene.beats ?? 1);
  }

  _fromHash() {
    return Math.max(0, this.scenes.findIndex((scene) => scene.id === location.hash.slice(1)));
  }

  _measure() {
    const w = innerWidth, h = innerHeight;
    // In place: scenes hold on to the object.
    Object.assign(this.view, {
      w, h,
      cx: w / 2, cy: h / 2,
      mobile: w < 720,
      short: h < 600,
      tall: h > w,
      foot: 76, // the progress takes this much at the bottom
      side: Math.max(20, w * 0.06),
    });
    this.thread.resize(w, h, Math.min(devicePixelRatio || 1, 2));
    for (const scene of this.scenes) scene.ctx && scene.resize?.(scene.ctx);
  }

  _context(scene) {
    const director = this;
    return {
      view: this.view,
      element: scene.element,
      $: (selector) => scene.element.querySelector(selector),
      $$: (selector) => [...scene.element.querySelectorAll(selector)],
      session: this.session,
      loadEngine,
      get reduced() { return director.reduced.matches; },
      get beat() { return director.beat; },
      get current() { return director.scene === scene; },
      get presence() { return scene.presence; },
      get canvas() { return director.thread.canvas; },
      next: () => this.step(1),
      setBeat: (beat) => this._setBeat(beat),
      go: (id) => this.go(this.scenes.findIndex((s) => s.id === id)),
      /** A spring by name, stepped every frame while the scene is on screen. */
      spring(name, start = 0, options) {
        let spring = scene.springs.get(name);
        if (!spring) scene.springs.set(name, spring = new Spring(start, options));
        return spring;
      },
    };
  }

  _frame(now) {
    const dt = Math.min(0.05, Math.max(0, (now - this.time) / 1000));
    this.time = now;
    const t = now / 1000, scene = this.scene;
    for (const s of [scene, this.leaving]) {
      if (!s) continue;
      for (const spring of s.springs.values()) {
        if (this.reduced.matches) spring.jump(spring.target);
        else if (!spring.resting) spring.step(dt);
      }
    }
    this.thread.step(dt, scene.strands(scene.ctx, t), scene.bead?.(scene.ctx, t));
    const p = this.thread.progress;
    scene.presence = p;
    this.thread.paint();
    const { g } = this.thread;
    const overlay = (s, presence) => {
      if (!s?.draw || presence <= 0.004) return;
      s.presence = presence;
      g.save();
      g.globalAlpha = presence;
      s.draw(s.ctx, g, t);
      g.restore();
    };
    overlay(this.leaving, Math.max(0, 1 - p * 2.2));
    overlay(scene, Math.max(0, (p - 0.35) / 0.65));
    scene.presence = p;
    if (p >= 1) this.leaving = null;
    scene.frame?.(scene.ctx, t, dt);
    requestAnimationFrame((next) => this._frame(next));
  }
}
