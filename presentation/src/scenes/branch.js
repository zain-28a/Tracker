import { straight } from '../core/thread.js';

export default {
  id: 'branch',
  title: 'What slips',
  html: `<h2 class="title" data-in>What slips</h2>`,
  strands: ({ view }) => [straight(view, view.h * 0.4, { width: 4 })],
};
