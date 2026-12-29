import '../models/json.dart';
import 'fact.dart';
import 'language.dart';
import 'report_facts.dart';
import 'stable_hash.dart';

/// What nearby reports already used, the nearest one first, so that a new one
/// does not sound like them.
class ReportMemory {
  /// Wraps the marks each nearby report left; see [ReportPlan.marks].
  const ReportMemory([this.nearby = const <Set<String>>[]]);

  /// The marks of each report, the nearest first.
  final List<Set<String>> nearby;

  /// How near the last use of [mark] is: 0 for the nearest report, or `null`
  /// when none of them used it.
  int? lastUse(String mark) {
    final index = nearby.indexWhere((marks) => marks.contains(mark));
    return index < 0 ? null : index;
  }
}

/// The words chosen for one fact in one language.
class SentenceChoice {
  /// Creates a choice.
  const SentenceChoice(this.phrase, [this.link]);

  /// Which of the phrases of its kind.
  final int phrase;

  /// The linking words before it, as `way.index`, or `null`.
  final String? link;
}

/// One sentence of a plan.
class PlannedSentence {
  /// Creates a sentence.
  const PlannedSentence(this.fact, this.choices);

  /// The key of the fact it tells.
  final String fact;

  /// Its words, by language code.
  final Map<String, SentenceChoice> choices;
}

/// A report before it is put into words: which facts, in what order, in how
/// many paragraphs, and which phrase for each in either language.
class ReportPlan {
  /// Creates a plan.
  const ReportPlan({
    required this.structure,
    required this.tone,
    required this.headline,
    required this.paragraphs,
  });

  /// Reads a stored plan.
  factory ReportPlan.fromJson(JsonReader json) {
    PlannedSentence sentence(JsonReader reader) =>
        PlannedSentence(reader.string('fact'), <String, SentenceChoice>{
          for (final language in ReportLanguage.all)
            language.code: SentenceChoice(
              reader.integer(language.code),
              reader.optString('${language.code}Link'),
            ),
        });
    return ReportPlan(
      structure: json.integer('structure'),
      tone: json.string('tone'),
      headline: sentence(json.object('headline')),
      paragraphs: json.objects('paragraphs', (paragraph) => paragraph.objects('s', sentence)),
    );
  }

  /// Which arrangement of the parts it follows.
  final int structure;

  /// `c` for calm, `d` for direct.
  final String tone;

  /// The title.
  final PlannedSentence headline;

  /// The sentences, by paragraph.
  final List<List<PlannedSentence>> paragraphs;

  /// What this report used, for the ones near it.
  Set<String> get marks => <String>{
    'structure $structure',
    'headline ${headline.fact}',
    for (final MapEntry(key: code, value: choice) in headline.choices.entries)
      headlineMark(code, _kindOf(headline.fact), choice.phrase),
    for (final sentence in paragraphs.expand((paragraph) => paragraph)) ...<String>{
      'fact ${sentence.fact}',
      for (final MapEntry(key: code, value: choice) in sentence.choices.entries) ...<String>{
        phraseMark(code, _kindOf(sentence.fact), choice.phrase),
        if (choice.link case final link?) 'link $code $link',
      },
    },
  };

  static String _kindOf(String fact) => fact.split(':').first;

  /// The mark of a phrase.
  static String phraseMark(String code, String kind, int index) => 'phrase $code $kind $index';

  /// The mark of a headline.
  static String headlineMark(String code, String kind, int index) => 'title $code $kind $index';

  /// JSON form.
  JsonMap toJson() {
    JsonMap sentence(PlannedSentence sentence) => <String, Object?>{
      'fact': sentence.fact,
      for (final MapEntry(key: code, value: choice)
          in sentence.choices.entries) ...<String, Object?>{
        code: choice.phrase,
        if (choice.link != null) '${code}Link': choice.link,
      },
    };
    return <String, Object?>{
      'structure': structure,
      'tone': tone,
      'headline': sentence(headline),
      'paragraphs': <Object?>[
        for (final paragraph in paragraphs)
          <String, Object?>{
            's': <Object?>[for (final s in paragraph) sentence(s)],
          },
      ],
    };
  }

  /// The finished words in [language]. [facts] must be the ones the plan was
  /// made from.
  ReportText write(ReportFacts facts, ReportLanguage language) {
    final byKey = <String, Fact>{for (final fact in facts.facts) fact.key: fact};
    Fact find(String key) => byKey[key] ?? (throw StateError('The report has no $key'));
    final lead = find(headline.fact);
    return ReportText(
      headline: language.fill(
        language.headlines[lead.kind]![headline.choices[language.code]!.phrase],
        lead,
        facts.kind,
      ),
      paragraphs: <List<ReportSentence>>[
        for (final paragraph in paragraphs)
          <ReportSentence>[
            for (final planned in paragraph)
              _sentence(find(planned.fact), planned.choices[language.code]!, facts.kind, language),
          ],
      ],
    );
  }

  static ReportSentence _sentence(
    Fact fact,
    SentenceChoice choice,
    ReportKind kind,
    ReportLanguage language,
  ) {
    final phrase = language.phrases[fact.kind]![choice.phrase];
    var text = language.fill(phrase, fact, kind);
    if (choice.link case final link?) {
      final [way, index] = link.split('.');
      text = language.join(
        language.links[way]![int.parse(index)],
        ReportLanguage.templateOf(phrase),
        text,
      );
    }
    return ReportSentence(text, fact);
  }
}

/// One finished sentence with the fact it tells.
class ReportSentence {
  /// Creates a sentence.
  const ReportSentence(this.text, this.fact);

  /// The words.
  final String text;

  /// What they rest on.
  final Fact fact;
}

/// A finished report in one language.
class ReportText {
  /// Creates a text.
  const ReportText({required this.headline, required this.paragraphs});

  /// The title.
  final String headline;

  /// The sentences, by paragraph.
  final List<List<ReportSentence>> paragraphs;

  /// Every sentence in order.
  Iterable<ReportSentence> get sentences => paragraphs.expand((paragraph) => paragraph);

  /// The whole of it as plain text.
  String get plain => <String>[
    headline,
    for (final paragraph in paragraphs) paragraph.map((sentence) => sentence.text).join(' '),
  ].join('\n\n');
}

/// Turns facts into a plan: ranks them, picks what to tell, arranges it, and
/// chooses the phrases. The same facts and memory always give the same plan.
class ReportPlanner {
  ReportPlanner._(this._facts, this._memory)
    : _seed = '${_facts.kind.name} ${_facts.span.first} ${_facts.fingerprint}';

  /// The plan for [facts], keeping clear of [memory].
  static ReportPlan plan(ReportFacts facts, [ReportMemory memory = const ReportMemory()]) =>
      ReportPlanner._(facts, memory)._plan();

  final ReportFacts _facts;
  final ReportMemory _memory;
  final String _seed;

  /// The arrangements: roles by their letter, `/` between paragraphs.
  /// O opening, H highlights, S slips, P patterns, C comparison,
  /// G suggestion, Z closing.
  static const List<String> structures = <String>[
    'OH/SP/CGZ',
    'OC/H/SG/PZ',
    'HO/CS/PGZ',
    'O/HS/P/GZ',
    'OS/H/PC/GZ',
    'PO/HS/CGZ',
    'OHS/PC/GZ',
    'H/SO/CP/GZ',
    'OCH/P/SGZ',
    'SO/CH/P/GZ',
    'O/H/SCP/GZ',
    'HS/OC/PG/Z',
    'OP/H/CS/GZ',
    'OCHS/PGZ',
  ];

  int _dice(String purpose, int sides) => stableHash('$_seed $purpose') % sides;

  double _chance(String purpose) => _dice(purpose, 1000) / 1000;

  /// Interest, less for what a nearby report already told, with a little
  /// chance so that close calls do not always fall the same way.
  double _worth(Fact fact) {
    final last = _memory.lastUse('fact ${fact.key}');
    final stale = switch (last) {
      0 => 0.55,
      1 => 0.75,
      _ => 1.0,
    };
    return fact.interest * stale + _chance('worth ${fact.key}') * 0.1;
  }

  ReportPlan _plan() {
    final ranked = <ReportRole, List<Fact>>{};
    for (final fact in _facts.facts) {
      (ranked[fact.kind.role] ??= <Fact>[]).add(fact);
    }
    for (final list in ranked.values) {
      list.sort((a, b) {
        final byWorth = _worth(b).compareTo(_worth(a));
        return byWorth != 0 ? byWorth : a.key.compareTo(b.key);
      });
    }
    final chosen = _choose(ranked);
    final structure = _structure(chosen);
    final tone = _dice('tone', 2) == 0 ? 'c' : 'd';
    final used = <String>{};
    final paragraphs = <List<PlannedSentence>>[];
    for (final part in structures[structure].split('/')) {
      final facts = <Fact>[
        for (final letter in part.split('')) ...chosen[_roles[letter]!] ?? const <Fact>[],
      ];
      if (facts.isEmpty) continue;
      paragraphs.add(_paragraph(facts, tone, used));
    }
    return ReportPlan(
      structure: structure,
      tone: tone,
      headline: _headline(chosen, paragraphs),
      paragraphs: _joinShort(paragraphs),
    );
  }

  static const Map<String, ReportRole> _roles = <String, ReportRole>{
    'O': ReportRole.opening,
    'H': ReportRole.highlight,
    'S': ReportRole.slip,
    'P': ReportRole.pattern,
    'C': ReportRole.comparison,
    'G': ReportRole.suggestion,
    'Z': ReportRole.closing,
  };

  // What to tell

  Map<ReportRole, List<Fact>> _choose(Map<ReportRole, List<Fact>> ranked) {
    final isMonth = _facts.kind == ReportKind.month;
    final active = _facts.activeDays;
    final short = active <= (isMonth ? 6 : 2);
    final middling = active <= (isMonth ? 12 : 4);
    // Now and then a report is a sentence or two shorter than it could be.
    final brief = _dice('brief', 3) == 0 ? 1 : 0;
    int room(int full, int some, int few) => short
        ? few
        : middling
        ? some
        : full;
    final trackers = <String>{};
    final kinds = <FactKind>{};
    List<Fact> take(ReportRole role, int count, {bool Function(Fact fact)? where}) {
      final taken = <Fact>[];
      for (final fact in ranked[role] ?? const <Fact>[]) {
        if (taken.length >= count) break;
        if (kinds.contains(fact.kind) || (where != null && !where(fact))) continue;
        // One thing about each tracker, so that nothing is said twice or
        // seems to contradict itself.
        final id = fact.trackerId;
        if (id != null && trackers.contains(id)) continue;
        taken.add(fact);
        kinds.add(fact.kind);
        if (id != null) trackers.add(id);
      }
      return taken;
    }

    final opening = take(ReportRole.opening, 1);
    final openingKind = opening.single.kind;
    final toldChange = const <FactKind>{
      FactKind.openUp,
      FactKind.openDown,
      FactKind.openFlat,
    }.contains(openingKind);

    final highlights = take(ReportRole.highlight, room(isMonth ? 3 : 2, 1, 1));
    final slips = take(
      ReportRole.slip,
      room(2, 1, 0) - (highlights.length > 1 ? brief : 0),
      // The same thing in two ways: a thin day is mostly the goals it missed.
      where: (fact) => fact.kind != FactKind.timeLess || openingKind != FactKind.openUp,
    );
    final told = <Fact>[...highlights, ...slips];
    // Patterns and suggestions may return to a tracker already named.
    trackers.clear();
    final patterns = take(ReportRole.pattern, room(isMonth ? 2 : 1, 0, 0));
    final comparison = take(
      ReportRole.comparison,
      room(isMonth ? 2 : 1, 1, 0),
      where: (fact) => switch (fact.kind) {
        FactKind.compareUp || FactKind.compareDown || FactKind.compareFlat => !toldChange,
        _ => true,
      },
    );
    trackers.clear();
    final suggestion = take(
      ReportRole.suggestion,
      1,
      where: (fact) => switch (fact.kind) {
        FactKind.logMore => true,
        FactKind.keep => slips.isEmpty && !short,
        FactKind.padEstimates => patterns.any((p) => p.kind == FactKind.estimatesLong),
        FactKind.guardWeekday => patterns.any((p) => p.kind == FactKind.weekdayWeak),
        FactKind.fewerTasks => slips.any((s) => s.kind == FactKind.tasksSlipped),
        FactKind.startEarlier => slips.any((s) => s.kind == FactKind.deadlinesMissed),
        FactKind.watchLimit => slips.any(
          (s) => s.kind == FactKind.limitOver && s.trackerId == fact.trackerId,
        ),
        // Saying the hours once is enough.
        FactKind.useHours =>
          slips.any((s) => s.trackerId == fact.trackerId) &&
              !patterns.any((p) => p.kind == FactKind.hourPeak && p.trackerId == fact.trackerId),
        _ => slips.any((s) => s.trackerId == fact.trackerId),
      },
    );
    final wantsClosing =
        ranked[ReportRole.closing]!.any((fact) => fact.kind != FactKind.closePlain) ||
        told.length + patterns.length + suggestion.length < 2 ||
        _dice('closing', 5) < 2;
    return <ReportRole, List<Fact>>{
      ReportRole.opening: opening,
      ReportRole.highlight: highlights,
      ReportRole.slip: slips,
      ReportRole.pattern: patterns,
      ReportRole.comparison: comparison,
      ReportRole.suggestion: suggestion,
      ReportRole.closing: wantsClosing ? take(ReportRole.closing, 1) : const <Fact>[],
    };
  }

  // In what order

  int _structure(Map<ReportRole, List<Fact>> chosen) {
    bool has(ReportRole role) => chosen[role]!.isNotEmpty;
    final fitting = <int>[
      for (final (i, structure) in structures.indexed)
        // A report opens with something it has.
        if (has(_roles[structure[0]]!)) i,
    ];
    return _pick(fitting, 'structure', (i) => 'structure $i');
  }

  /// One of [options]: by chance among those no nearby report used, else the
  /// one whose last use is furthest away.
  T _pick<T>(List<T> options, String purpose, String Function(T option) markOf) {
    final fresh = options.where((option) => _memory.lastUse(markOf(option)) == null).toList();
    if (fresh.isNotEmpty) return fresh[_dice(purpose, fresh.length)];
    final furthest = options
        .map((option) => _memory.lastUse(markOf(option))!)
        .reduce((a, b) => a > b ? a : b);
    final oldest = options.where((option) => _memory.lastUse(markOf(option)) == furthest).toList();
    return oldest[_dice(purpose, oldest.length)];
  }

  /// A paragraph of one short sentence now and then is a pause; three in a
  /// row are a list. So neighbours of one sentence join.
  static List<List<PlannedSentence>> _joinShort(List<List<PlannedSentence>> paragraphs) {
    final joined = <List<PlannedSentence>>[];
    for (final paragraph in paragraphs) {
      if (joined.isNotEmpty && joined.last.length == 1 && paragraph.length == 1) {
        joined.last.addAll(paragraph);
      } else {
        joined.add(paragraph.toList());
      }
    }
    return joined;
  }

  // In which words

  List<PlannedSentence> _paragraph(List<Fact> facts, String tone, Set<String> used) {
    final sentences = <PlannedSentence>[];
    var linked = false;
    for (final (i, fact) in facts.indexed) {
      final way = i == 0 || linked ? null : _way(facts[i - 1], fact);
      linked = way != null;
      final choices = <String, SentenceChoice>{};
      for (final language in ReportLanguage.all) {
        final phrase = _phrase(fact, language, tone);
        choices[language.code] = SentenceChoice(
          phrase,
          way != null && language.takesLink(language.phrases[fact.kind]![phrase])
              ? _link(way, language, used)
              : null,
        );
      }
      sentences.add(PlannedSentence(fact.key, choices));
    }
    return sentences;
  }

  int _phrase(Fact fact, ReportLanguage language, String tone) {
    final phrases = language.phrases[fact.kind]!;
    final other = tone == 'c' ? 'd|' : 'c|';
    final fitting = <int>[
      for (final (i, phrase) in phrases.indexed)
        if (ReportLanguage.marksOf(phrase) case final marks
            when !marks.contains(other) &&
                (fact.isUnique || !marks.contains('u|')) &&
                !(fact.isWhole && marks.contains('p|')))
          i,
    ];
    return _pick(
      fitting,
      'phrase ${language.code} ${fact.key}',
      (i) => ReportPlan.phraseMark(language.code, fact.kind.name, i),
    );
  }

  String _link(String way, ReportLanguage language, Set<String> used) {
    final options = <String>[
      for (var i = 0; i < language.links[way]!.length; i++)
        if (!used.contains('${language.code} $way.$i')) '$way.$i',
    ];
    final link = _pick(
      options.isEmpty ? <String>['$way.0'] : options,
      'link ${language.code} $way ${used.length}',
      (link) => 'link ${language.code} $link',
    );
    used.add('${language.code} $link');
    return link;
  }

  static final RegExp _words = RegExp(r'(?<![{\w])[\p{L}]{4,}', unicode: true);

  /// The headlines that do not say in the same words what [sentence] says, or
  /// all of them when only stale ones are left.
  static List<int> _unlike(
    List<String> headlines,
    String sentence, {
    required bool Function(int index) isStale,
  }) {
    Set<String> wordsOf(String text) => <String>{
      for (final match in _words.allMatches(text.toLowerCase())) match[0]!,
    };
    final said = wordsOf(sentence);
    final all = List<int>.generate(headlines.length, (i) => i);
    final fresh = <int>[
      for (final i in all)
        if (wordsOf(headlines[i]) case final words
            when words.isEmpty || words.where(said.contains).length * 2 < words.length)
          i,
    ];
    return fresh.every(isStale) ? all : fresh;
  }

  /// How [next] follows [last], or `null` to let it stand on its own.
  String? _way(Fact last, Fact next) {
    final from = _mood(last);
    final to = _mood(next);
    if (from == null || to == null || next.kind.role == ReportRole.opening) return null;
    final chance = _chance('way ${next.key}');
    if (from > 0 && to < 0) return chance < 0.6 ? 'but' : null;
    if (from < 0 && to > 0) return chance < 0.6 ? 'yet' : null;
    return from == to && last.kind.role == next.kind.role && chance < 0.35 ? 'and' : null;
  }

  /// 1 for good, -1 for the opposite, `null` for neither.
  static int? _mood(Fact fact) => switch (fact.kind) {
    FactKind.openFull || FactKind.openHigh || FactKind.openGood || FactKind.openUp => 1,
    FactKind.openLow || FactKind.openDown => -1,
    FactKind.timeTotal || FactKind.amountTotal => null,
    _ => switch (fact.kind.role) {
      ReportRole.highlight => 1,
      ReportRole.slip => -1,
      _ => null,
    },
  };

  PlannedSentence _headline(
    Map<ReportRole, List<Fact>> chosen,
    List<List<PlannedSentence>> paragraphs,
  ) {
    final candidates = <Fact>[
      for (final role in const <ReportRole>[
        ReportRole.opening,
        ReportRole.highlight,
        ReportRole.slip,
        ReportRole.pattern,
      ])
        for (final fact in chosen[role]!)
          if (ReportLanguage.en.headlines.containsKey(fact.kind)) fact,
    ]..sort((a, b) => _worth(b).compareTo(_worth(a)));
    final lead = _pick(candidates.take(3).toList(), 'headline', (fact) => 'headline ${fact.key}');
    final told = paragraphs.expand((p) => p).firstWhere((s) => s.fact == lead.key);
    return PlannedSentence(lead.key, <String, SentenceChoice>{
      for (final language in ReportLanguage.all)
        language.code: SentenceChoice(
          _pick(
            _unlike(
              language.headlines[lead.kind]!,
              language.phrases[lead.kind]![told.choices[language.code]!.phrase],
              isStale: (i) =>
                  _memory.lastUse(ReportPlan.headlineMark(language.code, lead.kind.name, i)) !=
                  null,
            ),
            'title ${language.code}',
            (i) => ReportPlan.headlineMark(language.code, lead.kind.name, i),
          ),
        ),
    });
  }
}
