// The order of the story. Each scene is a module in scenes/ with a style sheet of the same name.

import { Director } from './core/director.js';

const names = [
  'open', 'two-lines', 'one-line', 'timeline', 'branch', 'day', 'quick-add', 'plan', 'notes',
  'score', 'letter', 'insights', 'languages', 'glass', 'yours', 'ahead', 'close',
];

const style = (name) => new Promise((resolve) => {
  const link = document.createElement('link');
  link.rel = 'stylesheet';
  link.href = new URL(`../styles/scenes/${name}.css`, import.meta.url).href;
  link.onload = link.onerror = resolve;
  document.head.append(link);
});

const [scenes] = await Promise.all([
  Promise.all(names.map((name) => import(`./scenes/${name}.js`))),
  ...names.map(style),
  document.fonts.load('700 40px Figtree'),
  document.fonts.load('800 40px Sora', 'Disciline'),
  document.fonts.load('600 20px Vazirmatn', 'خط'),
]);
globalThis.director = new Director(scenes.map((module) => module.default));
