import '../models/stored_record.dart';
import 'note.dart';
import 'text_folding.dart';

/// Which notes a list shows. Every condition given must hold.
class NoteFilter {
  /// Creates a filter: by default every note that is not archived.
  const NoteFilter({this.folderId, this.tag, this.link, this.archived = false})
    : knownFolders = null;

  /// The notes in no folder, or in one that is not among [folderIds], the
  /// folders that exist.
  const NoteFilter.unfiled(Set<String> folderIds)
    : knownFolders = folderIds,
      folderId = null,
      tag = null,
      link = null,
      archived = false;

  /// Only notes in this folder.
  final String? folderId;

  /// Only notes with this tag, however it is spelled.
  final String? tag;

  /// Only notes linked to this.
  final NoteLink? link;

  /// Archived notes only, instead of the ones in use.
  final bool archived;

  /// The folders that exist, when looking for notes outside them.
  final Set<String>? knownFolders;

  /// Whether [note] is to be shown. Deleted notes never are.
  bool matches(Note note) =>
      !note.isDeleted &&
      note.isArchived == archived &&
      (folderId == null || note.folderId == folderId) &&
      (tag == null || note.hasTag(tag!)) &&
      (link == null || note.links.contains(link)) &&
      !(knownFolders?.contains(note.folderId) ?? false);

  /// The notes among [notes] to show, in list order.
  List<Note> apply(Iterable<Note> notes) => notes.where(matches).toList()..sort(Note.compare);
}

/// A tag in use and how many notes have it.
class TagCount {
  /// Creates a count.
  const TagCount(this.tag, this.count);

  /// The tag, as it is spelled most recently.
  final String tag;

  /// How many notes have it.
  final int count;

  /// The tags on [notes], the most used first.
  static List<TagCount> of(Iterable<Note> notes) {
    final spelling = <String, String>{};
    final counts = <String, int>{};
    for (final note in notes.toList()..sort((a, b) => b.editedAt.compareTo(a.editedAt))) {
      for (final tag in note.tags) {
        final key = TextFolding.fold(tag);
        spelling.putIfAbsent(key, () => tag);
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    return <TagCount>[for (final key in counts.keys) TagCount(spelling[key]!, counts[key]!)]
      ..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.tag.compareTo(b.tag);
      });
  }

  @override
  bool operator ==(Object other) => other is TagCount && other.tag == tag && other.count == count;

  @override
  int get hashCode => Object.hash(tag, count);

  @override
  String toString() => '#$tag ($count)';
}
