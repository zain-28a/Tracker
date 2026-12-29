import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../app/app_scope.dart';
import '../../../core/settings/app_settings.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_filter.dart';
import '../../../domain/notes/note_folder.dart';
import '../../../domain/notes/note_search.dart';
import '../../../domain/notes/text_folding.dart';

/// Which notes the library shows.
enum NoteShelf {
  /// Those in use.
  notes,

  /// Those put away.
  archive,

  /// Those deleted in the last 30 days.
  deleted,
}

/// The state of the notes in the library: the notes of the chosen shelf and
/// folder in the chosen order, a search over them, and a selection.
class NoteLibraryController extends ChangeNotifier {
  /// Starts following the notes behind [app].
  NoteLibraryController(this.app) {
    app.settings.addListener(_onSettings);
    _look = app.settings.value.notes;
    _subscriptions = <StreamSubscription<void>>[
      app.repositories.notes.watchAll().listen((all) => _store(() => _all = _keeping(_all, all))),
      app.notes.watchDeleted().listen((all) => _store(() => _deleted = all)),
      app.noteFolders.watchAll().listen((all) => _store(() => _folders = all)),
    ];
  }

  /// The app's services.
  final AppServices app;

  /// Stands for the notes in no folder.
  static const String noFolder = '';

  late final List<StreamSubscription<void>> _subscriptions;
  late NoteSettings _look;
  List<Note>? _all;
  List<Note>? _deleted;
  List<NoteFolder>? _folders;
  final NoteSearch _search = NoteSearch();

  /// Whether everything has been read once.
  bool get isReady => _all != null && _deleted != null && _folders != null;

  /// The folders, in the user's order.
  List<NoteFolder> get folders => _folders ?? const <NoteFolder>[];

  /// Whether rows are shown rather than sheets.
  bool get asList => _look.asList;

  /// The order.
  NoteSort get sort => _look.sort;

  /// Changes the look, and remembers it.
  void setLook({bool? asList, NoteSort? sort}) => unawaited(
    app.settings.update(
      (s) => s.copyWith(
        notes: s.notes.withLibrary(asList: asList, sort: sort),
      ),
    ),
  );

  void _onSettings() {
    final look = app.settings.value.notes;
    if (look == _look) return;
    _look = look;
    _update();
  }

  NoteShelf _shelf = NoteShelf.notes;

  /// The chosen shelf. Changing it lets go of the selection.
  NoteShelf get shelf => _shelf;
  set shelf(NoteShelf value) {
    if (value == _shelf) return;
    _shelf = value;
    _folderId = null;
    _selection.clear();
    _isSelecting = false;
    _update();
  }

  String? _folderId;

  /// The chosen folder: `null` for all, [noFolder] for the notes in none.
  String? get folderId => _folderId;
  set folderId(String? value) {
    if (value == _folderId) return;
    _folderId = value;
    _update();
  }

  /// The folder a new note goes to.
  String? get folderForNew => _folderId == noFolder ? null : _folderId;

  String _query = '';

  /// What is searched for.
  String get query => _query;
  set query(String value) {
    if (value == _query) return;
    _query = value;
    _update();
  }

  /// Whether a search narrows the notes down.
  bool get isSearching => _query.trim().isNotEmpty;

  List<Note> _notes = const <Note>[];

  /// The notes to show, in order.
  List<Note> get notes => _notes;

  List<NoteSearchHit> _hits = const <NoteSearchHit>[];

  /// What the search found, the best first.
  List<NoteSearchHit> get hits => _hits;

  /// The tags in use, the most used first.
  List<String> get tags => <String>[
    for (final TagCount(:tag) in TagCount.of(_onShelf(NoteShelf.notes))) tag,
  ];

  /// How many notes are in use, in the folder [id].
  int countIn(String id) => _onShelf(NoteShelf.notes).where((note) => _isIn(note, id)).length;

  /// How many notes stand on [shelf].
  int countOn(NoteShelf shelf) => _onShelf(shelf).length;

  Iterable<Note> _onShelf(NoteShelf shelf) => switch (shelf) {
    NoteShelf.notes => (_all ?? const <Note>[]).where((note) => !note.isArchived),
    NoteShelf.archive => (_all ?? const <Note>[]).where((note) => note.isArchived),
    // A note that was emptied and so removed itself is no loss to list.
    NoteShelf.deleted => (_deleted ?? const <Note>[]).where((note) => !note.isBlank),
  };

  bool _isIn(Note note, String folderId) => folderId == noFolder
      ? !folders.any((folder) => folder.id == note.folderId)
      : note.folderId == folderId;

  // Choosing several.

  final Set<String> _selection = <String>{};
  bool _isSelecting = false;

  /// Whether notes are being chosen.
  bool get isSelecting => _isSelecting;

  /// The chosen notes, in the order shown.
  List<Note> get selected => <Note>[
    for (final note in _all ?? const <Note>[])
      if (_selection.contains(note.id)) note,
  ];

  /// Whether [note] is chosen.
  bool isSelected(Note note) => _selection.contains(note.id);

  /// Begins to choose, with nothing chosen yet.
  void beginSelection() {
    _isSelecting = true;
    notifyListeners();
  }

  /// Chooses [note] or lets it go.
  void toggleSelected(Note note) {
    _isSelecting = true;
    if (!_selection.remove(note.id)) _selection.add(note.id);
    if (_selection.isEmpty) _isSelecting = false;
    notifyListeners();
  }

  /// Chooses every note shown, or none when all are chosen.
  void toggleAll() {
    final shown = <String>{for (final note in _notes) note.id};
    _selection.containsAll(shown) ? _selection.removeAll(shown) : _selection.addAll(shown);
    notifyListeners();
  }

  /// Ends the choosing.
  void clearSelection() {
    _selection.clear();
    _isSelecting = false;
    notifyListeners();
  }

  /// [next] with the notes that did not change as they were in [before]. Every
  /// save reads all notes anew, and what was worked out for a note, such as the
  /// layout of its small sheet, hangs on the note itself.
  static List<Note> _keeping(List<Note>? before, List<Note> next) {
    if (before == null) return next;
    final known = <String, Note>{for (final note in before) note.id: note};
    return <Note>[
      for (final note in next)
        if (known[note.id] case final old? when old == note) old else note,
    ];
  }

  void _store(VoidCallback put) {
    put();
    _update();
  }

  void _update() {
    if (!isReady) return;
    if (_folderId != null &&
        _folderId != noFolder &&
        !folders.any((folder) => folder.id == _folderId)) {
      _folderId = null;
    }
    final shelf = _onShelf(_shelf);
    if (isSearching) {
      _hits = _search.search(shelf, _query);
      _notes = <Note>[for (final hit in _hits) hit.note];
    } else {
      _hits = const <NoteSearchHit>[];
      _notes = <Note>[
        for (final note in shelf)
          if (_folderId == null || _isIn(note, _folderId!)) note,
      ];
      if (_shelf != NoteShelf.deleted) _notes.sort(comparatorOf(_look.sort));
    }
    final live = <String>{for (final note in _all!) note.id};
    if (_selection.isNotEmpty) {
      _selection.removeWhere((id) => !live.contains(id));
      if (_selection.isEmpty) _isSelecting = false;
    }
    notifyListeners();
  }

  /// The order of a list sorted by [sort].
  static Comparator<Note> comparatorOf(NoteSort sort) => switch (sort) {
    NoteSort.edited => Note.compare,
    NoteSort.created => (a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.createdAt.compareTo(a.createdAt);
    },
    NoteSort.title => (a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      final one = TextFolding.fold(a.heading), other = TextFolding.fold(b.heading);
      // Notes without words come last.
      if (one.isEmpty != other.isEmpty) return one.isEmpty ? 1 : -1;
      final byTitle = one.compareTo(other);
      return byTitle != 0 ? byTitle : Note.compare(a, b);
    },
  };

  @override
  void dispose() {
    app.settings.removeListener(_onSettings);
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }
}
