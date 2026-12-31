import { straight } from '../core/thread.js';

export default {
  id: 'timeline',
  title: 'The timeline',
  html: `<h2 class="title" data-in>The timeline</h2>`,
  strands: ({ view }) => [straight(view, view.h * 0.52, { width: 4 })],
};
