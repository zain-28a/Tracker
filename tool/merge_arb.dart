// Merges the ARB fragments that live beside the code into the two files
// gen-l10n reads. Run it from the project root:
//
//   dart run tool/merge_arb.dart && flutter gen-l10n
//
// Fragments are every lib/**/l10n/*_en.arb and *_ar.arb except the merged
// outputs themselves (lib/l10n/app_en.arb and lib/l10n/app_ar.arb).

import 'dart:convert';
import 'dart:io';

/// The languages the app ships, template language first.
const List<String> arbLocales = <String>['en', 'ar'];

/// Thrown when the fragments cannot be merged into a consistent pair of files.
class ArbMergeException implements Exception {
  /// Creates an exception listing every [problems] line found.
  ArbMergeException(this.problems);

  /// One human-readable line per problem.
  final List<String> problems;

  @override
  String toString() => 'ARB merge failed:\n${problems.map((p) => '  - $p').join('\n')}';
}

/// Merges the fragments of one language.
///
/// [fragments] maps a fragment's path to its JSON text. Paths are merged in
/// sorted order, so the output never depends on directory listing order.
/// Throws [ArbMergeException] when a fragment is not a JSON object, a key
/// appears twice, or an `@key` description has no matching key.
Map<String, Object?> mergeFragments(String locale, Map<String, String> fragments) {
  final problems = <String>[];
  final merged = <String, Object?>{};
  final owner = <String, String>{};
  final paths = fragments.keys.toList()..sort();
  for (final path in paths) {
    final Object? decoded;
    try {
      decoded = jsonDecode(fragments[path]!);
    } on FormatException catch (e) {
      problems.add('$path is not valid JSON: ${e.message}');
      continue;
    }
    if (decoded is! Map<String, Object?>) {
      problems.add('$path must contain one JSON object');
      continue;
    }
    for (final entry in decoded.entries) {
      final key = entry.key;
      if (key.startsWith('@@')) continue; // The tool writes @@locale itself.
      if (owner.containsKey(key)) {
        problems.add('"$key" is defined in both ${owner[key]} and $path');
        continue;
      }
      if (!key.startsWith('@') && entry.value is! String) {
        problems.add('"$key" in $path must be a string');
        continue;
      }
      owner[key] = path;
      merged[key] = entry.value;
    }
  }
  for (final key in merged.keys) {
    if (key.startsWith('@') && !merged.containsKey(key.substring(1))) {
      problems.add('"$key" in ${owner[key]} describes a key that does not exist');
    }
  }
  if (problems.isNotEmpty) throw ArbMergeException(problems);
  return <String, Object?>{'@@locale': locale, ...merged};
}

/// Checks that every message exists in every language.
///
/// Throws [ArbMergeException] naming each key that one language lacks.
void checkParity(Map<String, Map<String, Object?>> byLocale) {
  Set<String> messages(Map<String, Object?> arb) =>
      arb.keys.where((k) => !k.startsWith('@')).toSet();
  final all = <String>{for (final arb in byLocale.values) ...messages(arb)};
  final problems = <String>[];
  for (final entry in byLocale.entries) {
    final missing = all.difference(messages(entry.value)).toList()..sort();
    for (final key in missing) {
      problems.add('"$key" has no "${entry.key}" translation');
    }
  }
  if (problems.isNotEmpty) throw ArbMergeException(problems);
}

/// Finds the fragment files of [locale] under [libDir], as path to content.
Map<String, String> readFragments(Directory libDir, String locale) {
  final outputDir = '${libDir.path}${Platform.pathSeparator}l10n';
  final result = <String, String>{};
  if (!libDir.existsSync()) return result;
  for (final entity in libDir.listSync(recursive: true)) {
    if (entity is! File) continue;
    final path = entity.path;
    if (!path.endsWith('_$locale.arb')) continue;
    final parent = entity.parent;
    if (parent.uri.pathSegments.lastWhere((s) => s.isNotEmpty) != 'l10n') continue;
    if (parent.path == outputDir) continue;
    result[path.replaceAll(r'\', '/')] = entity.readAsStringSync();
  }
  return result;
}

/// Merges every fragment under `<root>/lib` and writes
/// `<root>/lib/l10n/app_<locale>.arb` for each language.
///
/// Nothing is written when any check fails. Returns the merged maps by locale.
Map<String, Map<String, Object?>> mergeProject(Directory root) {
  final sep = Platform.pathSeparator;
  final libDir = Directory('${root.path}${sep}lib');
  final byLocale = <String, Map<String, Object?>>{};
  final problems = <String>[];
  for (final locale in arbLocales) {
    try {
      byLocale[locale] = mergeFragments(locale, readFragments(libDir, locale));
    } on ArbMergeException catch (e) {
      problems.addAll(e.problems);
    }
  }
  if (problems.isNotEmpty) throw ArbMergeException(problems);
  checkParity(byLocale);

  final outDir = Directory('${libDir.path}${sep}l10n')..createSync(recursive: true);
  const encoder = JsonEncoder.withIndent('  ');
  for (final entry in byLocale.entries) {
    File('${outDir.path}${sep}app_${entry.key}.arb')
        .writeAsStringSync('${encoder.convert(entry.value)}\n');
  }
  return byLocale;
}

void main(List<String> args) {
  final root = Directory(args.isEmpty ? Directory.current.path : args.first);
  try {
    final merged = mergeProject(root);
    final count = merged[arbLocales.first]!.keys.where((k) => !k.startsWith('@')).length;
    stdout.writeln('Merged $count messages into lib/l10n/app_{${arbLocales.join(',')}}.arb');
  } on ArbMergeException catch (e) {
    stderr.writeln(e);
    exitCode = 1;
  }
}
