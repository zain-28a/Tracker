import { tr } from '../core/lang.js';
import { walk } from './walk.js';

export default walk({
  id: 'insights',
  title: tr('What you get back', 'ما يعود إليك'),
  side: 'right',
  steps: [
    {
      screen: 'records', row: 0.44,
      says: tr('Your best, on record.', 'أفضل ما لديك، محفوظ.'),
      more: tr('The best day and week, the longest run, the longest session. Touch one to open the entries behind it.', 'أفضل يوم وأسبوع، وأطول سلسلة، وأطول جلسة. المس أيًّا منها لتفتح سجلّاته.'),
    },
    {
      screen: 'relations', row: 0.21,
      says: tr('What moves together.', 'ما يتحرك معًا.'),
      more: tr('It looks for links between your trackers, on the same day and the day after. It speaks only with enough days, and never of a cause.', 'يبحث عن روابط بين متتبّعاتك، في اليوم نفسه واليوم التالي. ولا يتكلم إلا بأيام كافية، ولا يدّعي سببًا أبدًا.'),
    },
    {
      screen: 'review', row: 0.5,
      says: tr('Close the week in six steps.', 'أغلِق الأسبوع في ست خطوات.'),
      more: tr('Read how it went, note what went well, decide on what is left, adjust the goals, and plan the next one.', 'اقرأ كيف مضى، ودوّن ما سار جيدًا، وقرّر بشأن ما بقي، وعدّل الأهداف، وخطّط للقادم.'),
    },
  ],
});
