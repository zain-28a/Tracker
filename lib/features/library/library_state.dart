import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../slots/notes_slot.dart';

/// The parts of the Library, left to right.
enum LibrarySection {
  /// The user's trackers.
  trackers,

  /// The tasks and their lists.
  tasks,

  /// The notes.
  notes;

  /// The parts that have a screen.
  static List<LibrarySection> available({NotesSlot notes = notesSlot}) => <LibrarySection>[
    LibrarySection.trackers,
    LibrarySection.tasks,
    if (notes.library != null) LibrarySection.notes,
  ];

  /// The name shown.
  String label(AppLocalizations l10n) => switch (this) {
    LibrarySection.trackers => l10n.tabTrackers,
    LibrarySection.tasks => l10n.libraryTasks,
    LibrarySection.notes => l10n.libraryNotes,
  };
}

/// Which part of the Library is open, and where each is scrolled to.
class LibraryState extends ChangeNotifier {
  /// Creates the state, open on the trackers.
  LibraryState();

  LibrarySection _section = LibrarySection.trackers;

  /// The part on screen.
  LibrarySection get section => _section;
  set section(LibrarySection value) {
    if (value == _section) return;
    _section = value;
    notifyListeners();
  }

  final Map<LibrarySection, ScrollController> _scroll = <LibrarySection, ScrollController>{
    for (final section in LibrarySection.values)
      section: ScrollController(debugLabel: 'library ${section.name}'),
  };

  /// The scrolling of [section].
  ScrollController scrollOf(LibrarySection section) => _scroll[section]!;

  @override
  void dispose() {
    for (final controller in _scroll.values) {
      controller.dispose();
    }
    super.dispose();
  }
}

/// Carries the [LibraryState] to the parts.
class LibraryScope extends InheritedNotifier<LibraryState> {
  /// Provides [state] to [child].
  const LibraryScope({super.key, required LibraryState state, required super.child})
    : super(notifier: state);

  /// The state, or `null` outside the Library. The caller rebuilds when the
  /// open part changes.
  static LibraryState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LibraryScope>()?.notifier;
}
