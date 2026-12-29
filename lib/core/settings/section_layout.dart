import 'package:flutter/foundation.dart';

/// How the user arranged the sections of a screen: their order and which are
/// hidden. Sections are kept by name, so a layout written by another version
/// still reads: unknown names are passed over, and a section it does not know
/// takes its default place.
@immutable
class SectionLayout {
  /// Creates a layout; empty means the default.
  const SectionLayout({this.order = const <String>[], this.hidden = const <String>{}});

  /// Reads what [toMap] wrote. Damaged values give the default.
  factory SectionLayout.fromMap(Object? map) {
    if (map is! Map) return const SectionLayout();
    final order = map['order'];
    final hidden = map['hidden'];
    return SectionLayout(
      order: order is List ? order.whereType<String>().toSet().toList() : const <String>[],
      hidden: hidden is List ? hidden.whereType<String>().toSet() : const <String>{},
    );
  }

  /// The section names, first at the top.
  final List<String> order;

  /// The names of the sections not shown.
  final Set<String> hidden;

  /// All of [sections], in the user's order, hidden ones included.
  /// [sections] is given in its default order.
  List<T> arrange<T extends Enum>(List<T> sections) {
    final result = <T>[
      for (final name in order)
        for (final section in sections)
          if (section.name == name) section,
    ];
    for (final (i, section) in sections.indexed) {
      if (result.contains(section)) continue;
      // After the section that comes before it by default.
      result.insert(i == 0 ? 0 : result.indexOf(sections[i - 1]) + 1, section);
    }
    return result;
  }

  /// The sections of [sections] that are shown, in order.
  List<T> shown<T extends Enum>(List<T> sections) => <T>[
    for (final section in arrange(sections))
      if (!hidden.contains(section.name)) section,
  ];

  /// A JSON-safe map.
  Map<String, Object?> toMap() => <String, Object?>{'order': order, 'hidden': hidden.toList()};

  @override
  bool operator ==(Object other) =>
      other is SectionLayout && listEquals(other.order, order) && setEquals(other.hidden, hidden);

  @override
  int get hashCode => Object.hash(Object.hashAll(order), Object.hashAllUnordered(hidden));
}
