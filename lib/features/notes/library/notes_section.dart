import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/services/tracker_service.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_search.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/ink/ink.dart';
import '../../library/library_state.dart';
import '../../library/library_tabs.dart';
import '../../shell/shell_metrics.dart';
import '../../shell/shell_scope.dart';
import '../editor/tool_icons.dart';
import '../logic/note_actions.dart';
import '../logic/note_library_controller.dart';
import '../logic/note_text.dart';
import '../note_menu.dart';
import '../open_note.dart';
import '../pictures/note_pictures.dart';
import 'folder_sheets.dart';
import 'note_tile.dart';
import 'view_sheet.dart';

/// The Notes part of the Library: the notes as sheets of paper or as rows,
/// with folders, a search and a selection.
class NotesSection extends StatefulWidget {
  /// Creates the part.
  const NotesSection({super.key});

  @override
  State<NotesSection> createState() => _NotesSectionState();
}

class _NotesSectionState extends State<NotesSection> {
  /// The widest rows grow: longer ones are harder to read.
  static const double _maxRows = 680;

  /// The width a sheet is given at least.
  static const double _leastTile = 158;

  late final NoteLibraryController _library = NoteLibraryController(AppScope.of(context));
  late final NoteActions _actions = NoteActions(context);
  final TextEditingController _query = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() => setState(() {}));
    final app = AppScope.of(context);
    unawaited(NotePictures.of(app).sweep(() => app.repositories.notes.all(includeDeleted: true)));
  }

  @override
  void dispose() {
    _library.dispose();
    _query.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _create({bool draws = false}) {
    _searchFocus.unfocus();
    unawaited(createNote(context, folderId: _library.folderForNew, draws: draws));
  }

  void _open(Note note, Rect? Function() place) {
    if (_library.isSelecting) return _library.toggleSelected(note);
    _searchFocus.unfocus();
    unawaited(openNote(context, note, from: place));
  }

  void _menu(List<Note> notes) => unawaited(
    showNoteMenu(
      _actions,
      notes,
      onDone: _library.clearSelection,
      onSelect: _library.isSelecting ? null : () => _library.toggleSelected(notes.single),
    ),
  );

  void _clearSearch() {
    _query.clear();
    _library.query = '';
    _searchFocus.unfocus();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.black,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final padding = ShellMetrics.scrollPadding(context, constraints.maxWidth);
        final width = constraints.maxWidth - padding.horizontal;
        return ListenableBuilder(
          listenable: _library,
          builder: (context, _) => ShellPlace(
            name: LibrarySection.notes,
            onBack: _library.isSelecting
                ? _library.clearSelection
                : _library.isSearching
                ? _clearSearch
                : _library.shelf != NoteShelf.notes
                ? () => _library.shelf = NoteShelf.notes
                : null,
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: <Widget>[
                SliverPadding(
                  padding: padding.copyWith(bottom: 0),
                  sliver: SliverToBoxAdapter(child: _head(context)),
                ),
                if (_library.isReady) ..._body(context, padding, width),
                SliverPadding(padding: EdgeInsets.only(bottom: padding.bottom)),
              ],
            ),
          ),
        );
      },
    ),
  );

  Widget _head(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const LibraryTabs(only: LibrarySection.notes),
      const SizedBox(height: AppSpacing.sm),
      _library.isSelecting ? _selectionBar(context) : _bar(context),
      _chips(context),
      const SizedBox(height: AppSpacing.sm),
    ],
  );

  /// The search with the view and the two ways to begin a note.
  Widget _bar(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: <Widget>[
        Expanded(
          child: Stack(
            alignment: AlignmentDirectional.centerEnd,
            children: <Widget>[
              TextFieldWell(
                controller: _query,
                focusNode: _searchFocus,
                semanticLabel: l10n.notesSearch,
                hint: l10n.notesSearch,
                textInputAction: TextInputAction.search,
                onChanged: (query) => _library.query = query,
              ),
              if (_query.text.isNotEmpty)
                IconCircleButton(
                  tone: CircleTone.plain,
                  icon: const GlyphIcon(Glyph.close, size: 11, stroke: 2.2, color: AppColors.muted),
                  semanticLabel: l10n.notesSearchClear,
                  onPressed: _clearSearch,
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        IconCircleButton(
          icon: const Icon(Icons.tune_rounded, size: 18, color: AppColors.ink),
          semanticLabel: l10n.notesView,
          onPressed: () => unawaited(showNoteView(context, _library)),
        ),
        IconCircleButton(
          icon: const ToolIcon(InkTool.pen, size: 20),
          semanticLabel: l10n.notesNewDrawing,
          onPressed: () => _create(draws: true),
        ),
        IconCircleButton(
          tone: CircleTone.white,
          icon: const GlyphIcon(Glyph.plus, size: 13, color: AppColors.onWhite),
          semanticLabel: l10n.notesNew,
          onPressed: _create,
        ),
      ],
    );
  }

  Widget _selectionBar(BuildContext context) {
    final l10n = context.l10n;
    final selected = _library.selected;
    return SizedBox(
      height: 50,
      child: Row(
        children: <Widget>[
          IconCircleButton(
            icon: const GlyphIcon(Glyph.close, size: 13, stroke: 2.2),
            semanticLabel: l10n.notesSelectionClose,
            onPressed: _library.clearSelection,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(l10n.notesSelected(selected.length), style: AppText.rowTitle),
            ),
          ),
          GhostButton(compact: true, label: l10n.notesSelectAll, onPressed: _library.toggleAll),
          const SizedBox(width: AppSpacing.sm),
          PrimaryButton.compact(
            label: l10n.notesActions,
            onPressed: selected.isEmpty ? null : () => _menu(selected),
          ),
        ],
      ),
    );
  }

  /// The folders; while a search begins, the tags; away from the notes in use,
  /// the way back to them.
  Widget _chips(BuildContext context) {
    final l10n = context.l10n;
    final List<Widget> chips;
    final tags = _library.tags;
    if (_library.shelf != NoteShelf.notes) {
      chips = <Widget>[
        AppChip(label: l10n.libraryNotes, onPressed: () => _library.shelf = NoteShelf.notes),
        AppChip(
          label: _library.shelf == NoteShelf.archive
              ? l10n.notesShelfArchive
              : l10n.notesShelfDeleted,
          selected: true,
          onPressed: () {},
        ),
      ];
    } else if ((_searchFocus.hasFocus || _library.isSearching) && tags.isNotEmpty) {
      chips = <Widget>[
        for (final tag in tags)
          AppChip(
            label: '#$tag',
            selected: _library.query.trim() == '#$tag',
            onPressed: () {
              _query.text = '#$tag';
              _library.query = _query.text;
            },
          ),
      ];
    } else if (_library.folders.isEmpty) {
      chips = <Widget>[
        AppChip(
          label: l10n.notesFolderNew,
          onPressed: () => unawaited(
            showNoteFolderForm(
              context,
              onDone: (_) => Navigator.of(context, rootNavigator: true).pop(),
            ),
          ),
        ),
      ];
    } else {
      chips = <Widget>[
        AppChip(
          label: l10n.notesFolderAll,
          selected: _library.folderId == null,
          onPressed: () => _library.folderId = null,
        ),
        for (final folder in _library.folders)
          AppChip(
            key: ValueKey<String>(folder.id),
            label: folder.name,
            selected: _library.folderId == folder.id,
            semanticLabel: l10n.notesFolderCount(_library.countIn(folder.id), folder.name),
            onPressed: () => _library.folderId = folder.id,
          ),
        if (_library.countIn(NoteLibraryController.noFolder) > 0)
          AppChip(
            label: l10n.notesFolderNone,
            selected: _library.folderId == NoteLibraryController.noFolder,
            onPressed: () => _library.folderId = NoteLibraryController.noFolder,
          ),
      ];
    }
    return SizedBox(
      height: 52,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        primary: false,
        clipBehavior: Clip.none,
        child: Row(
          children: <Widget>[
            for (final chip in chips)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                child: chip,
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, EdgeInsets padding, double width) {
    final l10n = context.l10n;
    final notes = _library.notes;
    Widget empty(String message, {String? action, VoidCallback? onAction}) => SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xl),
        child: EmptyState(message: message, actionLabel: action, onAction: onAction),
      ),
    );
    if (notes.isEmpty) {
      if (_library.isSearching) return <Widget>[empty(l10n.notesEmptySearch)];
      return <Widget>[
        switch (_library.shelf) {
          NoteShelf.archive => empty(l10n.notesEmptyArchive),
          NoteShelf.deleted => empty(l10n.notesEmptyDeleted),
          NoteShelf.notes => empty(
            _library.folderId == null ? l10n.notesEmpty : l10n.notesEmptyFolder,
            action: l10n.notesNew,
            onAction: _create,
          ),
        },
      ];
    }
    // Everything beside the head keeps to the middle of a wide screen.
    final rows = math.max(0.0, (width - _maxRows) / 2);
    final sides = EdgeInsets.only(left: padding.left, right: padding.right);
    if (_library.shelf == NoteShelf.deleted) {
      return <Widget>[
        SliverPadding(
          padding: sides + EdgeInsets.symmetric(horizontal: rows),
          sliver: _deleted(context, notes),
        ),
      ];
    }
    if (_library.asList || _library.isSearching) {
      return <Widget>[
        SliverPadding(
          padding: sides + EdgeInsets.symmetric(horizontal: rows),
          sliver: _rows(notes, _library.isSearching ? _library.hits : null),
        ),
      ];
    }
    final columns = math.max(2, (width + AppSpacing.md) ~/ (_leastTile + AppSpacing.md));
    final tile = (width - (columns - 1) * AppSpacing.md) / columns;
    return <Widget>[
      SliverPadding(
        padding: sides,
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: AppSpacing.md,
            mainAxisSpacing: AppSpacing.md,
            mainAxisExtent: tile * NoteTile.proportion + NoteTile.captionHeight,
          ),
          itemCount: notes.length,
          findChildIndexCallback: (key) => _indexOf(notes, key),
          itemBuilder: (context, index) {
            final note = notes[index];
            return NoteTile(
              key: ValueKey<String>(note.id),
              note: note,
              selected: _library.isSelecting ? _library.isSelected(note) : null,
              onOpen: (place) => _open(note, place),
              onLongPress: _library.isSelecting ? null : () => _menu(<Note>[note]),
            );
          },
        ),
      ),
    ];
  }

  static int? _indexOf(List<Note> notes, Key key) {
    final index = notes.indexWhere((note) => ValueKey<String>(note.id) == key);
    return index < 0 ? null : index;
  }

  Widget _rows(List<Note> notes, List<NoteSearchHit>? hits) => SliverList.separated(
    itemCount: notes.length,
    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
    itemBuilder: (context, index) {
      final note = notes[index];
      final folder = _library.folderId != null
          ? null
          : _library.folders.where((folder) => folder.id == note.folderId).firstOrNull;
      return NoteRow(
        key: ValueKey<String>(note.id),
        note: note,
        hit: hits?[index],
        folderName: folder?.name,
        selected: _library.isSelecting ? _library.isSelected(note) : null,
        onOpen: (place) => _open(note, place),
        onLongPress: _library.isSelecting ? null : () => _menu(<Note>[note]),
      );
    },
  );

  Widget _deleted(BuildContext context, List<Note> notes) {
    final l10n = context.l10n;
    final text = NoteText.of(context);
    final now = AppScope.of(context).clock.now();
    int daysLeft(Note note) {
      final left = note.deletedAt!.add(TrackerService.retention).difference(now);
      return (left.inMinutes / Duration.minutesPerDay).ceil().clamp(
        1,
        TrackerService.retention.inDays,
      );
    }

    return SliverList.separated(
      itemCount: notes.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        if (index == notes.length) {
          return Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.tilePadding),
            child: Text(l10n.trackersDeletedFooter, style: AppText.meta),
          );
        }
        final note = notes[index];
        return DepthTile(
          key: ValueKey<String>(note.id),
          radius: 20,
          padding: EdgeInsets.zero,
          child: GroupedRow(
            title: text.heading(note),
            subtitle: l10n.settingsDeletedDaysLeft(daysLeft(note)),
            trailing: GhostButton(
              compact: true,
              label: l10n.settingsDeletedRestore,
              feedback: FeedbackToken.selection,
              onPressed: () => unawaited(_actions.restore(note)),
            ),
          ),
        );
      },
    );
  }
}
