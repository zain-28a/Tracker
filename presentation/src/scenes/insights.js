import { walk } from './walk.js';

export default walk({
  id: 'insights',
  title: 'What you get back',
  side: 'right',
  steps: [
    {
      screen: 'records', row: 0.44,
      says: 'Your best, on record.',
      more: 'The best day and week, the longest run, the longest session. Touch one to open the entries behind it.',
    },
    {
      screen: 'relations', row: 0.21,
      says: 'What moves together.',
      more: 'It looks for links between your trackers, on the same day and the day after. It speaks only with enough days, and never of a cause.',
    },
    {
      screen: 'review', row: 0.5,
      says: 'Close the week in six steps.',
      more: 'Read how it went, note what went well, decide on what is left, adjust the goals, and plan the next one.',
    },
  ],
});
