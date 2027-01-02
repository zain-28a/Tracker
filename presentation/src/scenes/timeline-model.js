// A made-up year around Monday 28 December 2026, 4:10 PM. Times are hours from that moment.

import { tr } from '../core/lang.js';
import { COLORS } from '../core/draw.js';

const NOW = new Date(2026, 11, 28, 16, 10);
export const DAY = 24;

/** The moment `hours` from now, and back. By the calendar, so that ticks keep to midnight. */
export const dateAt = (hours) => new Date(NOW.getTime() + hours * 3600e3);
export const hoursAt = (date) => (date - NOW) / 3600e3;

/** `day` days from today at `hour`. */
const at = (day, hour) => hoursAt(new Date(2026, 11, 28 + day, 0, Math.round(hour * 60)));

/** Logged stretches, oldest first. */
export const logs = [];
let seed = 11;
const dice = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const log = (name, color, day, hour, length) => logs.push({ name, color, from: at(day, hour), to: at(day, hour + length), day });
for (let day = -364; day < 0; day++) {
  // Good weeks and thin ones.
  const spirit = 0.62 + 0.3 * Math.sin(day / 17) + 0.12 * Math.sin(day / 5);
  if (dice() < 0.45) log(tr('Run', 'الجري'), COLORS.green, day, 6.5, 0.6 + dice() * 0.5);
  if (dice() < spirit + 0.25) log(tr('Study', 'الدراسة'), COLORS.blue, day, 9 + dice(), 1 + spirit * 2.4 * dice());
  if (dice() < spirit) log(tr('Study', 'الدراسة'), COLORS.blue, day, 14.4 + dice(), 0.7 + dice() * 1.4);
}
log(tr('Run', 'الجري'), COLORS.green, 0, 6.5, 0.75);
log(tr('Study', 'الدراسة'), COLORS.blue, 0, 8.6, 2.4);
log(tr('Study', 'الدراسة'), COLORS.blue, 0, 13.4, 1.2);

/** Hours logged a day: [day, study, run]. */
export const days = Array.from({ length: 365 }, (_, i) => [i - 364, 0, 0]);
for (const { name, day, from, to } of logs) days[day + 364][name === tr('Run', 'الجري') ? 2 : 1] += to - from;
export const dayStart = (day) => at(day, 0);

/** Appointments, tasks and deadlines, in order of time. */
export const items = [
  { kind: 'event', name: tr('Breakfast with Lina', 'فطور مع لينا'), color: COLORS.pink, from: at(0, 7.4), to: at(0, 8.25) },
  { kind: 'event', name: tr('Chemistry lecture', 'محاضرة الكيمياء'), color: COLORS.coral, from: at(0, 17.5), to: at(0, 19) },
  { kind: 'task', name: tr('Physics review', 'مراجعة الفيزياء'), color: COLORS.violet, from: at(0, 20), to: at(0, 21.5) },
  { kind: 'task', name: tr('Water the plants', 'سقاية النباتات'), color: COLORS.amber, from: at(1, 9), to: at(1, 9) },
  { kind: 'event', name: tr('Dentist', 'طبيب الأسنان'), color: COLORS.pink, from: at(2, 10), to: at(2, 10.75) },
  { kind: 'deadline', name: tr('Due: Seminar slides', 'موعد نهائي: عرض الندوة'), color: COLORS.violet, from: at(2, 15), to: at(2, 15) },
  { kind: 'event', name: tr('Chemistry lecture', 'محاضرة الكيمياء'), color: COLORS.coral, from: at(2, 17.5), to: at(2, 19) },
  { kind: 'task', name: tr('Book the train', 'حجز القطار'), color: COLORS.amber, from: at(4, 11), to: at(4, 11) },
  { kind: 'deadline', name: tr('Due: Renew the passport', 'موعد نهائي: تجديد الجواز'), color: COLORS.amber, from: at(6, 14), to: at(6, 14) },
  ...[7, 9, 14, 16, 21, 23, 28, 30, 35, 37].map((day) => (
    { kind: 'event', name: tr('Chemistry lecture', 'محاضرة الكيمياء'), color: COLORS.coral, from: at(day, 17.5), to: at(day, 19) })),
  { kind: 'event', name: tr('Birthday', 'عيد ميلاد'), color: COLORS.pink, from: at(11, 19), to: at(11, 22) },
  { kind: 'deadline', name: tr('Due: Physics exam', 'موعد نهائي: امتحان الفيزياء'), color: COLORS.violet, from: at(25, 9), to: at(25, 9) },
].sort((a, b) => a.from - b.from);

/** Tasks that left the line. `to: null` runs on beside now. */
export const branches = [
  { id: 'landlord', name: tr('Call the landlord', 'الاتصال بصاحب البيت'), count: tr('Postponed once', 'تأجلت مرة'), color: COLORS.amber, lane: 1, from: at(-3, 12), to: null },
  { id: 'slides', name: tr('Seminar slides', 'عرض الندوة'), count: tr('Postponed twice', 'تأجلت مرتين'), color: COLORS.violet, lane: 2, from: at(-3, 9), to: at(1, 15) },
];
