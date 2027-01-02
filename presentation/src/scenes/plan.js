import { tr } from '../core/lang.js';
import { walk } from './walk.js';

export default walk({
  id: 'plan',
  title: tr('What you put in', 'ما تُدخله'),
  side: 'left',
  steps: [
    {
      screen: 'tasks', row: 0.5,
      says: tr('A task has two dates.', 'للمهمة تاريخان.'),
      more: tr('The day you will work on it, and the day it is due. Give it steps, an estimate, a priority, tags and a list. It can repeat.', 'يوم العمل عليها، وموعدها النهائي. أضف لها خطوات وتقديرًا وأولوية ووسومًا وقائمة. ويمكن أن تتكرر.'),
    },
    {
      screen: 'day-0920', row: 0.488,
      says: tr('Time it, and the hours log themselves.', 'شغّل المؤقّت، والساعات تُسجَّل وحدها.'),
      more: tr('Run several timers at once. A task’s time can count for its tracker, and what you estimated stands beside what it took.', 'شغّل عدة مؤقّتات معًا. وقت المهمة يُحتسب لمتتبّعها، وتقديرك يقف بجانب ما استغرقته فعلًا.'),
    },
    {
      screen: 'appointment', row: 0.5,
      says: tr('Appointments on the same line.', 'المواعيد على الخط نفسه.'),
      more: tr('With a place, a note and reminders before they start. When one repeats, change this one, this and the following, or all.', 'بمكان وملاحظة وتذكير قبل أن تبدأ. وإن تكرر الموعد، غيّر هذا فقط، أو هذا وما بعده، أو الكل.'),
    },
    {
      screen: 'tracker', row: 0.635,
      says: tr('Track anything you can name.', 'تتبّع أي شيء تسمّيه.'),
      more: tr('Time, amounts, yes or no, ratings, choices, words. Nothing is set up for you: the fields, the goal and the days are yours.', 'وقت، وكميات، ونعم أو لا، وتقييم، وخيارات، ونصوص. لا شيء مُعدّ مسبقًا: الحقول والهدف والأيام لك.'),
    },
  ],
});
