import '../../core/time/logical_day.dart';
import '../models/json.dart';
import 'language.dart';
import 'report_facts.dart';
import 'report_plan.dart';

/// A report as it is kept: which words were chosen, not the facts, which are
/// read again from the records. It can always be written anew, so it is
/// neither exported nor deleted by hand.
class WrittenReport {
  /// Creates one.
  const WrittenReport({
    required this.kind,
    required this.first,
    required this.fingerprint,
    required this.adherence,
    required this.titles,
    required this.plan,
  });

  /// Keeps [plan] of [facts].
  factory WrittenReport.of(ReportFacts facts, ReportPlan plan) => WrittenReport(
    kind: facts.kind,
    first: facts.span.first,
    fingerprint: facts.fingerprint,
    adherence: facts.adherence,
    titles: <String, String>{
      for (final language in ReportLanguage.all)
        language.code: plan.write(facts, language).headline,
    },
    plan: plan,
  );

  /// Reads the JSON form.
  factory WrittenReport.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    return WrittenReport(
      kind: json.enumValue('kind', ReportKind.values),
      first: json.date('first'),
      fingerprint: json.string('fingerprint'),
      adherence: json.optNumber('adherence'),
      titles: <String, String>{
        for (final MapEntry(:key, :value) in json.entries('titles').entries) key: '$value',
      },
      plan: ReportPlan.fromJson(json.object('plan')),
    );
  }

  /// The key of the report of [kind] that starts on [first].
  static String keyOf(ReportKind kind, LogicalDate first) => '${kind.name}-$first';

  /// A week or a month.
  final ReportKind kind;

  /// Its first day.
  final LogicalDate first;

  /// The state of the records it was written from.
  final String fingerprint;

  /// Overall adherence, or `null` when no goal was due.
  final double? adherence;

  /// The headline in each language, by code.
  final Map<String, String> titles;

  /// The facts and phrases chosen.
  final ReportPlan plan;

  /// Its key.
  String get key => keyOf(kind, first);

  /// JSON form.
  JsonMap toJson() => <String, Object?>{
    'kind': kind.name,
    'first': '$first',
    'fingerprint': fingerprint,
    'adherence': adherence,
    'titles': titles,
    'plan': plan.toJson(),
  };
}
