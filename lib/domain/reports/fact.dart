import '../../core/time/logical_day.dart';
import '../insights/insights.dart';

/// The part a sentence plays in a report.
enum ReportRole {
  /// How the period went as a whole.
  opening,

  /// Something that went well, or simply a lot of something.
  highlight,

  /// Something that did not.
  slip,

  /// Something that holds beyond this one period.
  pattern,

  /// The period beside the one before it.
  comparison,

  /// One concrete thing to try.
  suggestion,

  /// The last words.
  closing,
}

/// Everything a report can say. Each kind names its role and the values its
/// sentences may use, so that a sentence can never ask for one that is
/// missing.
enum FactKind {
  /// Every goal met on every day.
  openFull(ReportRole.opening, <String>{'days'}),

  /// Adherence of 85 percent and more.
  openHigh(ReportRole.opening, <String>{'percent', 'days'}),

  /// 65 to 84 percent.
  openGood(ReportRole.opening, <String>{'percent', 'days'}),

  /// 40 to 64 percent.
  openMixed(ReportRole.opening, <String>{'percent', 'days'}),

  /// Below 40 percent.
  openLow(ReportRole.opening, <String>{'percent', 'days'}),

  /// The first period there is.
  openFirst(ReportRole.opening, <String>{'percent', 'days'}),

  /// Entries, but no goal was due.
  openNoGoals(ReportRole.opening, <String>{'entries'}),

  /// Only tasks.
  openTasks(ReportRole.opening, <String>{'finished'}),

  /// Clearly more than the period before.
  openUp(ReportRole.opening, <String>{'percent', 'prev', 'points'}),

  /// Clearly less than the period before.
  openDown(ReportRole.opening, <String>{'percent', 'prev', 'points'}),

  /// About the same as the period before.
  openFlat(ReportRole.opening, <String>{'percent'}),

  /// More than the period before, when the opening did not say so.
  compareUp(ReportRole.comparison, <String>{'prev', 'points'}),

  /// Less than the period before, when the opening did not say so.
  compareDown(ReportRole.comparison, <String>{'prev', 'points'}),

  /// About the same, when the opening did not say so.
  compareFlat(ReportRole.comparison, <String>{'prev'}),

  /// The only goal met every day it was due.
  trackerFull(ReportRole.highlight, <String>{'name', 'met'}),

  /// Several goals met every day they were due.
  severalFull(ReportRole.highlight, <String>{'name', 'count'}),

  /// The goal with the highest adherence.
  trackerBest(ReportRole.highlight, <String>{'name', 'percent', 'met', 'scheduled'}),

  /// The goal that gained most.
  trackerUp(ReportRole.highlight, <String>{'name', 'points', 'met', 'scheduled'}),

  /// More time than the period before.
  timeMore(ReportRole.highlight, <String>{'name', 'gain', 'total'}),

  /// A larger amount than the period before.
  amountMore(ReportRole.highlight, <String>{'name', 'total', 'prev'}),

  /// Time spent on something without a goal.
  timeTotal(ReportRole.highlight, <String>{'name', 'total', 'days'}),

  /// An amount of something without a goal.
  amountTotal(ReportRole.highlight, <String>{'name', 'total', 'days'}),

  /// A limit kept on most days.
  limitKept(ReportRole.highlight, <String>{'name', 'met', 'scheduled'}),

  /// The largest day so far.
  recordDay(ReportRole.highlight, <String>{'name', 'value', 'date'}),

  /// The largest week so far.
  recordWeek(ReportRole.highlight, <String>{'name', 'value'}),

  /// The longest session so far.
  recordSession(ReportRole.highlight, <String>{'name', 'value', 'date'}),

  /// The longest run so far, still going.
  recordRun(ReportRole.highlight, <String>{'name', 'run'}),

  /// A run still going.
  runGoing(ReportRole.highlight, <String>{'name', 'run'}),

  /// Missed once and met again at the next chance.
  recovered(ReportRole.highlight, <String>{'name', 'date', 'back'}),

  /// Every planned task finished on its day.
  tasksAll(ReportRole.highlight, <String>{'planned'}),

  /// Most planned tasks finished on their day.
  tasksMost(ReportRole.highlight, <String>{'finished', 'planned'}),

  /// Deadlines, none of them missed.
  deadlinesKept(ReportRole.highlight, <String>{'kept'}),

  /// The day with the highest adherence.
  bestDay(ReportRole.highlight, <String>{'date', 'percent'}),

  /// Weeks of rising adherence.
  trendUp(ReportRole.comparison, <String>{'weeks', 'points'}),

  /// Weeks of falling adherence.
  trendDown(ReportRole.comparison, <String>{'weeks', 'points'}),

  /// The goal that lost most.
  trackerDown(ReportRole.slip, <String>{'name', 'points', 'met', 'scheduled'}),

  /// A goal short on at least half its days.
  trackerMissed(ReportRole.slip, <String>{'name', 'missed', 'scheduled'}),

  /// A goal without a single entry.
  trackerNone(ReportRole.slip, <String>{'name', 'scheduled'}),

  /// A limit passed on at least half the logged days.
  limitOver(ReportRole.slip, <String>{'name', 'over', 'days'}),

  /// Less time than the period before.
  timeLess(ReportRole.slip, <String>{'name', 'loss', 'total'}),

  /// Many planned tasks left over.
  tasksSlipped(ReportRole.slip, <String>{'left', 'finished', 'planned'}),

  /// Deadlines that passed.
  deadlinesMissed(ReportRole.slip, <String>{'missed'}),

  /// The day with by far the lowest adherence.
  worstDay(ReportRole.slip, <String>{'date', 'percent'}),

  /// A weekday that is better than the rest.
  weekdayStrong(ReportRole.pattern, <String>{'weekday', 'percent', 'rest'}),

  /// A weekday that is worse than the rest.
  weekdayWeak(ReportRole.pattern, <String>{'weekday', 'percent', 'rest'}),

  /// The hours that hold most of something.
  hourPeak(ReportRole.pattern, <String>{'name', 'from', 'to', 'share'}),

  /// Two trackers that move together on the same day.
  relationSame(ReportRole.pattern, <String>{'when', 'other', 'high', 'low', 'strength'}),

  /// Two trackers that move together from one day to the next.
  relationNext(ReportRole.pattern, <String>{'when', 'other', 'high', 'low', 'strength'}),

  /// Tasks that take longer than estimated.
  estimatesLong(ReportRole.pattern, <String>{'percent', 'count'}),

  /// Tasks that take less than estimated.
  estimatesShort(ReportRole.pattern, <String>{'percent', 'count'}),

  /// Returning at the next chance after a miss.
  recoveryHabit(ReportRole.pattern, <String>{'name', 'misses', 'returns'}),

  /// Put a slipping goal on the strongest weekday.
  tryWeekday(ReportRole.suggestion, <String>{'name', 'weekday'}),

  /// Put a slipping goal in the hours it usually happens.
  useHours(ReportRole.suggestion, <String>{'name', 'from', 'to'}),

  /// Lower a goal that is far from the usual day.
  smallerGoal(ReportRole.suggestion, <String>{'name', 'typical', 'goal', 'target'}),

  /// Give a slipping goal a fixed time.
  setTime(ReportRole.suggestion, <String>{'name'}),

  /// Plan as many tasks as get finished.
  fewerTasks(ReportRole.suggestion, <String>{'planned', 'finished'}),

  /// Set aside what tasks really take.
  padEstimates(ReportRole.suggestion, <String>{'time'}),

  /// Ask less of the weakest weekday.
  guardWeekday(ReportRole.suggestion, <String>{'weekday'}),

  /// Start earlier on what has a deadline.
  startEarlier(ReportRole.suggestion, <String>{}),

  /// Notice when a limit is passed.
  watchLimit(ReportRole.suggestion, <String>{'name'}),

  /// Too little was logged to read much into it.
  logMore(ReportRole.suggestion, <String>{'days'}),

  /// Change nothing.
  keep(ReportRole.suggestion, <String>{}),

  /// Deadlines in the next period.
  closeDeadlines(ReportRole.closing, <String>{'ahead'}),

  /// After the first period.
  closeFirst(ReportRole.closing, <String>{}),

  /// A plain ending.
  closePlain(ReportRole.closing, <String>{});

  const FactKind(this.role, this.slots);

  /// The part it plays.
  final ReportRole role;

  /// The values its sentences may use.
  final Set<String> slots;
}

/// Something true about a period, with the records it was read from.
class Fact {
  /// Creates a fact.
  Fact(
    this.kind, {
    this.values = const <String, FactValue>{},
    this.interest = 0.5,
    this.trackerId,
    this.otherId,
    this.days = const <LogicalDate>[],
    this.taskIds = const <String>[],
    this.isUnique = true,
    this.isWhole = false,
  }) : assert(
         values.length == kind.slots.length && values.keys.every(kind.slots.contains),
         '$kind needs ${kind.slots}, not ${values.keys}',
       );

  /// What it says.
  final FactKind kind;

  /// The values of its slots.
  final Map<String, FactValue> values;

  /// How much it deserves to be told, 0 to 1: how unusual it is and how well
  /// supported.
  final double interest;

  /// The tracker it is about, if any.
  final String? trackerId;

  /// The second tracker of a relation.
  final String? otherId;

  /// The days behind it. Empty for the whole period.
  final List<LogicalDate> days;

  /// The tasks behind it.
  final List<String> taskIds;

  /// Whether nothing else in the period matches it, so that a sentence may
  /// call it the only one or the most.
  final bool isUnique;

  /// Whether it holds for all of what it counts, "5 of 5".
  final bool isWhole;

  /// Names it within a report: its kind and tracker.
  String get key => trackerId == null ? kind.name : '${kind.name}:$trackerId';

  /// Changes whenever anything a sentence could show does.
  String get signature =>
      '$key $isUnique $isWhole ${<String>[for (final e in values.entries) '${e.key}=${e.value.signature}'].join(' ')}';
}

/// A value inside a sentence, before it is put into words.
sealed class FactValue {
  const FactValue();

  /// The value in a form that changes when it does.
  String get signature;
}

/// A count, a percentage or points.
class CountValue extends FactValue {
  /// Wraps [count].
  const CountValue(this.count);

  /// The whole number.
  final int count;

  @override
  String get signature => '$count';
}

/// The name of a tracker, as the user wrote it.
class NameValue extends FactValue {
  /// Wraps [name].
  const NameValue(this.name);

  /// The name.
  final String name;

  @override
  String get signature => name;
}

/// The unit an [AmountValue] is told in.
enum AmountKind {
  /// Seconds, told in hours and minutes.
  time,

  /// A number with the user's own unit.
  number,

  /// A number of days.
  days,

  /// A mean rating.
  rating,

  /// Minutes from midnight, told as a clock time.
  clock,

  /// The same for a whole hour, told without its minutes.
  hour,

  /// A share of days, 0 to 1.
  share,
}

/// An amount of what a tracker measures.
class AmountValue extends FactValue {
  /// Creates an amount.
  const AmountValue(this.amount, this.kind, {this.unit});

  /// How much.
  final double amount;

  /// What it counts.
  final AmountKind kind;

  /// The user's unit, for [AmountKind.number].
  final String? unit;

  @override
  String get signature => '${kind.name}${amount.toStringAsFixed(3)}$unit';
}

/// A day of the period.
class DateValue extends FactValue {
  /// Wraps [date].
  const DateValue(this.date);

  /// The day.
  final LogicalDate date;

  @override
  String get signature => '$date';
}

/// A day of the week, 1 for Monday.
class WeekdayValue extends FactValue {
  /// Wraps [weekday].
  const WeekdayValue(this.weekday);

  /// The weekday.
  final int weekday;

  @override
  String get signature => 'w$weekday';
}

/// Which days a relation looks at: those with more of a tracker, with it
/// done, or with it later.
class DaysWithValue extends FactValue {
  /// Creates one for the tracker [name] of [measure].
  const DaysWithValue(this.name, this.measure);

  /// The tracker's name.
  final String name;

  /// What it measures.
  final MeasureKind measure;

  @override
  String get signature => '${measure.name} $name';
}

/// How close a relation is.
class StrengthValue extends FactValue {
  /// Wraps [strength].
  const StrengthValue(this.strength);

  /// The strength.
  final RelationStrength strength;

  @override
  String get signature => strength.name;
}
