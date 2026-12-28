import '../models/stored_record.dart';
import 'task.dart';

/// Tags are plain words. Two that differ only in letter case are the same.
abstract final class TaskTags {
  /// Cleans tags as typed: trims, drops a leading `#`, and removes empty and
  /// repeated ones, keeping the first spelling and the order.
  static List<String> normalise(Iterable<String> tags) {
    final seen = <String>{};
    return List<String>.unmodifiable(<String>[
      for (final raw in tags)
        if (_clean(raw) case final tag when tag.isNotEmpty && seen.add(tag.toLowerCase())) tag,
    ]);
  }

  /// [tags] with [removed] taken out, whatever their letter case.
  static List<String> without(Iterable<String> tags, Iterable<String> removed) {
    final gone = <String>{for (final tag in removed) _clean(tag).toLowerCase()};
    return List<String>.unmodifiable(tags.where((tag) => !gone.contains(tag.toLowerCase())));
  }

  /// Every tag in use on live tasks, the most used first: suggestions and
  /// filters.
  static List<String> inUse(Iterable<Task> tasks) {
    final names = <String, String>{};
    final counts = <String, int>{};
    for (final task in tasks) {
      if (task.isDeleted) continue;
      for (final tag in task.tags) {
        final key = tag.toLowerCase();
        names.putIfAbsent(key, () => tag);
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    final keys = counts.keys.toList()
      ..sort((a, b) {
        final byUse = counts[b]!.compareTo(counts[a]!);
        return byUse != 0 ? byUse : a.compareTo(b);
      });
    return <String>[for (final key in keys) names[key]!];
  }

  static String _clean(String tag) => tag.trim().replaceFirst(RegExp(r'^#+'), '').trim();
}
