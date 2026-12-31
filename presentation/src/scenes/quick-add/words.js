// What the parser understood, said in words and measured in hours from now.

export const NOW = '2026-12-28T16:10:00';
const HOUR = 3600e3, now = new Date(NOW), today = '2026-12-28';

/** Hours until the next logical day begins, at five in the morning. */
export const dayStart = (new Date('2026-12-29T05:00:00') - now) / HOUR;

const locale = (arabic) => (arabic ? 'ar-u-nu-latn' : 'en-US');
const at = (date, minutes = 720) => new Date(new Date(`${date}T00:00:00`).getTime() + minutes * 60e3);
const daysTo = (date) => Math.round((at(date) - at(today)) / 24 / HOUR);

const clock = (moment, arabic) =>
  new Date(moment.instant ?? at(moment.date, moment.minutes))
    .toLocaleTimeString(locale(arabic), { hour: 'numeric', minute: '2-digit' });

function day(date, arabic) {
  const away = daysTo(date);
  const long = at(date).toLocaleDateString(arabic ? locale(true) : 'en-GB', arabic || away > 1
    ? { weekday: 'long', day: 'numeric', month: 'long' } : { day: 'numeric', month: 'long' }).replace(',', '');
  const name = (arabic ? ['اليوم', 'غدًا'] : ['Today', 'Tomorrow'])[away];
  return {
    long: name && !arabic ? `${name}, ${long}` : long,
    short: name ?? at(date).toLocaleDateString(locale(arabic), { weekday: 'short', day: 'numeric' }),
  };
}

function length(minutes, arabic) {
  const h = Math.floor(minutes / 60), m = minutes % 60;
  const units = arabic ? ['س', 'د'] : ['h', 'min'];
  return [h && `${h} ${units[0]}`, m && `${m} ${units[1]}`].filter(Boolean).join(' ');
}

function repeats({ unit, interval = 1, weekdays = [] }, arabic) {
  if (weekdays.length && interval === 1) {
    // 4 January 2027 is a Monday, the first of the app's weekdays.
    const names = weekdays.map((d) => new Date(2027, 0, 3 + d).toLocaleDateString(locale(arabic), { weekday: 'long' }));
    return arabic ? `كل ${names.join(' و')}` : `Every ${names.join(', ')}`;
  }
  if (arabic) {
    const one = { day: 'يوم', week: 'أسبوع', month: 'شهر', year: 'سنة' }[unit];
    const many = { day: 'أيام', week: 'أسابيع', month: 'أشهر', year: 'سنوات' }[unit];
    return interval === 1 ? `كل ${one}` : `كل ${interval} ${interval < 11 ? many : one}`;
  }
  return interval === 1 ? `Every ${unit}` : `Every ${interval} ${unit}s`;
}

const same = (text) => ({ long: text, short: text });

/** What the token says, in a long and a short form. `n`: which of its kind it is. */
export function meaning(token, n, read, arabic) {
  switch (token.kind) {
    case 'date': return read.start && day(read.start.date, arabic);
    case 'time': return read.start?.minutes != null ? same(clock(read.start, arabic)) : null;
    case 'duration': return read.duration ? same(length(read.duration, arabic)) : null;
    case 'deadline': {
      if (!read.deadline) return null;
      const { long, short } = day(read.deadline.date, arabic), due = arabic ? 'موعد نهائي' : 'Due';
      return { long: `${due} ${long}`, short: `${due} ${short}` };
    }
    case 'recurrence': return read.recurrence && n === 0 ? same(repeats(read.recurrence, arabic)) : null;
    case 'tag': return read.tags[n] ? { long: arabic ? 'وسم' : 'Tag', short: arabic ? 'وسم' : 'Tag' } : null;
    default: {
      const names = arabic
        ? { low: 'أولوية منخفضة', medium: 'أولوية متوسطة', high: 'أولوية عالية' }
        : { low: 'Low priority', medium: 'Medium priority', high: 'High priority' };
      return read.priority ? same(names[read.priority]) : null;
    }
  }
}

/** All of it in one line. */
export function details(read, arabic) {
  const { start, deadline, duration, recurrence, tags } = read;
  return [
    recurrence ? repeats(recurrence, arabic) : start && day(start.date, arabic).long,
    start?.minutes != null && clock(start, arabic),
    duration && length(duration, arabic),
    deadline && meaning({ kind: 'deadline' }, 0, read, arabic).long,
    read.priority && meaning({ kind: 'priority' }, 0, read, arabic).long,
    ...tags.map((tag) => `#${tag}`),
  ].filter(Boolean).join(' · ');
}

/** Where it belongs, in hours from now: its start, else its deadline. `null`: nowhere yet. */
export function planned({ start, deadline }) {
  const moment = start ?? deadline;
  if (!moment) return null;
  const when = moment.instant ? new Date(moment.instant) : at(moment.date);
  // A day without an hour stands at its noon; today's is over, so a little ahead.
  return { hours: Math.max(3, (when - now) / HOUR), deadline: !start };
}

/** The hours at which it comes, the first at `first`. */
export function occurrences({ recurrence }, first) {
  if (!recurrence) return [first];
  const { interval = 1, weekdays = [] } = recurrence;
  const step = { day: 24, week: 168, month: 730, year: 8766 }[recurrence.unit] * interval;
  if (weekdays.length < 2) return Array.from({ length: 8 }, (_, i) => first + i * step);
  const found = [];
  for (let d = 0; found.length < 8; d++) {
    const date = new Date(now.getTime() + (first + d * 24) * HOUR);
    if (weekdays.includes(date.getDay() || 7) && Math.floor(d / 7) % interval === 0) found.push(first + d * 24);
  }
  return found;
}

/** The label of a tick `hours` from now on an axis with a tick every `step` hours. */
export function tickText(hours, step, arabic) {
  const date = new Date(now.getTime() + hours * HOUR);
  const form = step < 24 ? { hour: 'numeric' }
    : step < 168 ? { weekday: 'short', day: 'numeric' }
      : step < 2160 ? { day: 'numeric', month: 'short' } : { month: 'short', year: 'numeric' };
  return date.toLocaleString(locale(arabic), form);
}
