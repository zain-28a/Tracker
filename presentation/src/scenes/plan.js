import { walk } from './walk.js';

export default walk({
  id: 'plan',
  title: 'What you put in',
  side: 'left',
  steps: [
    {
      screen: 'tasks', row: 0.5,
      says: 'A task has two dates.',
      more: 'The day you will work on it, and the day it is due. Give it steps, an estimate, a priority, tags and a list. It can repeat.',
    },
    {
      screen: 'day-0920', row: 0.488,
      says: 'Time it, and the hours log themselves.',
      more: 'Run several timers at once. A task’s time can count for its tracker, and what you estimated stands beside what it took.',
    },
    {
      screen: 'appointment', row: 0.5,
      says: 'Appointments on the same line.',
      more: 'With a place, a note and reminders before they start. When one repeats, change this one, this and the following, or all.',
    },
    {
      screen: 'tracker', row: 0.635,
      says: 'Track anything you can name.',
      more: 'Time, amounts, yes or no, ratings, choices, words. Nothing is set up for you: the fields, the goal and the days are yours.',
    },
  ],
});
