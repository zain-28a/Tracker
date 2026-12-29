import '../../core/time/logical_day.dart';
import '../models/json.dart';
import '../models/stored_record.dart';
import 'note_block.dart';
import 'note_document.dart';
import 'note_page.dart';
import 'text_folding.dart';

/// What a [NoteLink] points at.
enum NoteLinkKind {
  /// A task, by id.
  task,

  /// A tracker, by id.
  tracker,

  /// A logical day.
  day,
}

/// A link from a note to something else in the app. What it points at may
/// have been deleted since; show only links that still lead somewhere.
class NoteLink {
  const NoteLink._(this.kind, this.target);

  /// A link to the task [id].
  const NoteLink.task(String id) : this._(NoteLinkKind.task, id);

  /// A link to the tracker [id].
  const NoteLink.tracker(String id) : this._(NoteLinkKind.tracker, id);

  /// A link to the logical day [date].
  NoteLink.day(LogicalDate date) : this._(NoteLinkKind.day, date.toString());

  /// Reads a link written by [toJson].
  factory NoteLink.read(JsonReader json) => switch (json.enumValue('kind', NoteLinkKind.values)) {
    NoteLinkKind.day => NoteLink.day(json.date('target')),
    final kind => NoteLink._(kind, json.string('target')),
  };

  /// What it points at.
  final NoteLinkKind kind;

  /// The id, or for a day its `yyyy-MM-dd`.
  final String target;

  /// The day, when [kind] is [NoteLinkKind.day].
  LogicalDate? get day => kind == NoteLinkKind.day ? LogicalDate.parse(target) : null;

  /// The link as JSON.
  JsonMap toJson() => <String, Object?>{'kind': kind.name, 'target': target};

  @override
  bool operator ==(Object other) =>
      other is NoteLink && other.kind == kind && other.target == target;

  @override
  int get hashCode => Object.hash(kind, target);

  @override
  String toString() => 'NoteLink(${kind.name}, $target)';
}

/// The spelling of tags: written as the user likes, without the `#`, and the
/// same tag when only accents, hamzas or case differ.
abstract final class NoteTags {
  /// [tag] as it is stored, or `null` when nothing is left of it.
  static String? clean(String tag) {
    final text = tag.trim().replaceFirst(RegExp('^#+'), '').trim();
    return TextFolding.fold(text).isEmpty ? null : text.replaceAll(RegExp(r'\s+'), '_');
  }

  /// [tags] cleaned, in order, each once.
  static List<String> cleanAll(Iterable<String> tags) {
    final seen = <String>{};
    return List<String>.unmodifiable(
      tags.map(clean).nonNulls.where((tag) => seen.add(TextFolding.fold(tag))),
    );
  }

  /// Whether [a] and [b] are the same tag.
  static bool same(String a, String b) => TextFolding.fold(a) == TextFolding.fold(b);
}

/// A note: a title, a body of blocks, and how it is filed.
class Note implements StoredRecord {
  /// Creates a note. [tags] are cleaned and each kept once.
  Note({
    required this.id,
    required this.document,
    required this.createdAt,
    required this.updatedAt,
    required this.editedAt,
    this.title = '',
    this.page = const NotePage(),
    this.inkOver = const <String, Object?>{},
    this.folderId,
    Iterable<String> tags = const <String>[],
    Iterable<NoteLink> links = const <NoteLink>[],
    this.color,
    this.isPinned = false,
    this.archivedAt,
    this.deletedAt,
  }) : tags = NoteTags.cleanAll(tags),
       links = List<NoteLink>.unmodifiable(links.toSet());

  /// Reads a note written by [toJson].
  factory Note.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    final updatedAt = json.instant('updatedAt');
    return Note(
      id: json.string('id'),
      title: json.optString('title') ?? '',
      document: NoteDocument(json.objects('blocks', NoteBlock.read)),
      page: NotePage.read(value is Map ? value['page'] : null),
      inkOver: json.optObject('inkOver') == null
          ? const <String, Object?>{}
          : json.entries('inkOver'),
      folderId: json.optString('folderId'),
      tags: json.strings('tags'),
      links: json.objects('links', NoteLink.read),
      color: json.optInteger('color'),
      isPinned: json.optBoolean('pinned') ?? false,
      archivedAt: json.optInstant('archivedAt'),
      createdAt: json.instant('createdAt'),
      updatedAt: updatedAt,
      editedAt: json.optInstant('editedAt') ?? updatedAt,
      deletedAt: json.optInstant('deletedAt'),
    );
  }

  @override
  final String id;

  /// The title; may be empty.
  final String title;

  /// The body.
  final NoteDocument document;

  /// The look of its paper.
  final NotePage page;

  /// What was drawn over the text and the pictures. As with the drawing of an
  /// `InkBlock`, notes store it and hand it back without looking inside, and
  /// it is empty as long as there is nothing.
  final JsonMap inkOver;

  /// The folder it is in, or `null`. The folder may have been deleted; the
  /// note then counts as being in none.
  final String? folderId;

  /// The tags, in the order they were added, without `#`.
  final List<String> tags;

  /// What the note is linked to.
  final List<NoteLink> links;

  /// The note's colour as an ARGB integer, or `null` for none.
  final int? color;

  /// Whether it is kept at the top.
  final bool isPinned;

  /// When it was archived, or `null`.
  final DateTime? archivedAt;

  /// When the title or body last changed. Lists are ordered by this, so that
  /// pinning or filing a note does not make it look freshly written.
  final DateTime editedAt;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final DateTime? deletedAt;

  /// Whether it is archived.
  bool get isArchived => archivedAt != null;

  /// Whether nothing has been written in it.
  bool get isBlank => title.trim().isEmpty && document.isBlank && inkOver.isEmpty;

  /// The title, or the first line of the body when there is none; empty when
  /// the note has no words at all.
  String get heading {
    if (title.trim().isNotEmpty) return title.trim();
    for (final line in document.plainText.split('\n')) {
      if (line.trim().isNotEmpty) return line.trim();
    }
    return '';
  }

  /// Whether it carries [tag], however that is spelled.
  bool hasTag(String tag) => tags.any((other) => NoteTags.same(other, tag));

  /// The order of a list of notes: pinned first, then the latest edited.
  static int compare(Note a, Note b) {
    if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
    final byEdit = b.editedAt.compareTo(a.editedAt);
    return byEdit != 0 ? byEdit : a.id.compareTo(b.id);
  }

  /// A copy with some values replaced. Pass `null` to clear an optional one.
  Note copyWith({
    String? title,
    NoteDocument? document,
    NotePage? page,
    JsonMap? inkOver,
    Object? folderId = unset,
    Iterable<String>? tags,
    Iterable<NoteLink>? links,
    Object? color = unset,
    bool? isPinned,
    Object? archivedAt = unset,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? editedAt,
    Object? deletedAt = unset,
  }) => Note(
    id: id,
    title: title ?? this.title,
    document: document ?? this.document,
    page: page ?? this.page,
    inkOver: inkOver ?? this.inkOver,
    folderId: identical(folderId, unset) ? this.folderId : folderId as String?,
    tags: tags ?? this.tags,
    links: links ?? this.links,
    color: identical(color, unset) ? this.color : color as int?,
    isPinned: isPinned ?? this.isPinned,
    archivedAt: identical(archivedAt, unset) ? this.archivedAt : archivedAt as DateTime?,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    editedAt: editedAt ?? this.editedAt,
    deletedAt: identical(deletedAt, unset) ? this.deletedAt : deletedAt as DateTime?,
  );

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'title': title,
    'blocks': document.toJson(),
    if (page != const NotePage()) 'page': page.toJson(),
    if (inkOver.isNotEmpty) 'inkOver': inkOver,
    'folderId': folderId,
    'tags': tags,
    'links': <JsonMap>[for (final link in links) link.toJson()],
    'color': color,
    'pinned': isPinned,
    'archivedAt': instantToJson(archivedAt),
    'createdAt': instantToJson(createdAt),
    'updatedAt': instantToJson(updatedAt),
    'editedAt': instantToJson(editedAt),
    'deletedAt': instantToJson(deletedAt),
  };

  @override
  bool operator ==(Object other) =>
      other is Note &&
      other.id == id &&
      other.title == title &&
      other.document == document &&
      other.page == page &&
      sameJson(other.inkOver, inkOver) &&
      other.folderId == folderId &&
      sameItems(other.tags, tags) &&
      sameItems(other.links, links) &&
      other.color == color &&
      other.isPinned == isPinned &&
      sameInstant(other.archivedAt, archivedAt) &&
      sameInstant(other.createdAt, createdAt) &&
      sameInstant(other.updatedAt, updatedAt) &&
      sameInstant(other.editedAt, editedAt) &&
      sameInstant(other.deletedAt, deletedAt);

  @override
  int get hashCode => Object.hash(id, title, folderId, isPinned, instantHash(updatedAt));
}
