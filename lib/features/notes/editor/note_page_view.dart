import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart' show Icons, Scaffold;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/app_curves.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_block.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/glass/glass.dart';
import '../../../ui/ink/ink.dart';
import '../../../ui/ink/ink_outline.dart' show InkStrokeGeometry;
import '../../../ui/sheets/app_sheet.dart';
import '../../entry/entry_text.dart';
import '../../planning/form_page.dart' show dismissToastOnOpen;
import '../../trackers/editor/widgets/reveal.dart';
import '../../trackers/library/tracker_row.dart' show actionIcon;
import '../images/image_intake.dart';
import '../images/image_source.dart';
import '../logic/ink_pad.dart';
import '../logic/line_controller.dart';
import '../logic/note_actions.dart';
import '../logic/note_editor_controller.dart';
import '../logic/sheet_lines.dart';
import '../note_menu.dart';
import '../paper/paper_look.dart';
import '../paper/sheet_paint.dart';
import '../pictures/note_pictures.dart';
import 'ink_area.dart';
import 'line_field.dart';
import 'note_facts.dart';
import 'page_sheet.dart';
import 'picture_area.dart';
import 'span_layer.dart';
import 'tool_bar.dart';

/// What stands on the sheet, from the top.
sealed class _Item {
  const _Item(this.id);

  final String id;
}

class _Title extends _Item {
  const _Title() : super(NoteLine.title);
}

class _Facts extends _Item {
  const _Facts() : super(NoteEditorController.factsId);
}

class _Line extends _Item {
  const _Line(super.id, this.block, [this.item]);

  final NoteBlock block;
  final ChecklistItem? item;
}

class _Ink extends _Item {
  const _Ink(super.id, this.block);

  final InkBlock block;
}

class _Image extends _Item {
  const _Image(super.id, this.block);

  final ImageBlock block;
}

/// The page of an open note: one sheet of paper that text and drawings share,
/// under a glass bar at the top and one with the tools at the foot.
class NotePageView extends StatefulWidget {
  /// Shows [note].
  const NotePageView({super.key, required this.note, required this.isStored, this.draws = false});

  /// The note as it was when opened.
  final Note note;

  /// Whether it is in the store.
  final bool isStored;

  /// Whether the pen is in hand from the start.
  final bool draws;

  @override
  State<NotePageView> createState() => _NotePageViewState();
}

class _NotePageViewState extends State<NotePageView> with WidgetsBindingObserver {
  /// The widest the sheet grows on a laptop when it holds only text, which then
  /// has the size it has everywhere in the app.
  static const double _maxSheet = 720;

  /// The widest a sheet grows whose content keeps its proportions, and the
  /// width up to which every sheet does.
  static const double _maxFixedSheet = 560;

  /// The widest the tool bar grows.
  static const double _maxBar = 500;

  late final AppServices _app = AppScope.of(context);
  late final NotePictures _pictures = NotePictures.of(_app);
  late final NoteEditorController _note = NoteEditorController(
    _app,
    widget.note,
    isStored: widget.isStored,
    readPicture: (blockId, drawing) => _pictures.whole(blockId, drawing, _tone),
  );
  late final NoteActions _actions = NoteActions(context);
  final ScrollController _scroll = ScrollController();

  /// How far the top of the print is below the top of the screen.
  final ValueNotifier<double> _top = ValueNotifier<double>(0);
  final ValueNotifier<bool> _scrolled = ValueNotifier<bool>(false);
  double _topPadding = 0;
  InkController? _zoomed;
  final GlobalKey _overKey = GlobalKey();
  final FocusNode _keys = FocusNode(debugLabel: 'note pen', skipTraversal: true);
  bool _isSettled = false;
  bool _isClosed = false;
  Animation<double>? _entrance;

  InkTone get _tone => PaperLook.of(_note.page).tone;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    dismissToastOnOpen(context);
    _scroll.addListener(_follow);
    _note.lines.canvas = _overBox;
    _note.tools.addListener(_followTools);
    _note.chosenPicture.addListener(_followPicture);
    if (widget.draws) _note.startDrawing();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final entrance = ModalRoute.of(context)?.animation;
    if (entrance == _entrance) return;
    _entrance?.removeStatusListener(_onEntrance);
    _entrance = entrance?..addStatusListener(_onEntrance);
    _isSettled = entrance == null || entrance.isCompleted;
  }

  void _onEntrance(AnimationStatus status) {
    // Glass reads what is behind it where it stands; a page that is still
    // growing out of its tile has it elsewhere.
    final settled = status == AnimationStatus.completed;
    if (settled != _isSettled && mounted) setState(() => _isSettled = settled);
  }

  void _follow() {
    if (!_scroll.hasClients) return;
    _top.value = _topPadding - _scroll.offset * _scale;
    _scrolled.value = _scroll.offset > 0.5;
    _note.lines.beat();
  }

  // The sheet and its proportions.

  /// The width of the sheet as it is laid out, before it is scaled.
  double _layoutWidth = PaperLook.sheetUnits;

  /// How much larger the sheet is shown than it is laid out.
  double _scale = 1;

  /// The width of the sheet on screen, within [available].
  ///
  /// A sheet with ink on it is laid out in its own units and scaled as a whole:
  /// its lines then break alike on every screen, under the ink that was drawn on
  /// them. On a phone that is so for every note. Only a note of nothing but
  /// text spreads out on a laptop.
  double _measure(double available) {
    final isFixed =
        available <= _maxFixedSheet ||
        _note.hasInk ||
        _note.tools.isDrawing ||
        _note.tools.stylusSeen;
    final sheet = math.min(available, isFixed ? _maxFixedSheet : _maxSheet);
    _layoutWidth = isFixed ? PaperLook.sheetUnits : sheet;
    _scale = sheet / _layoutWidth;
    _note.lines.unit = _layoutWidth / PaperLook.sheetUnits;
    return sheet;
  }

  RenderBox? _overBox() => _overKey.currentContext?.findRenderObject() as RenderBox?;

  /// Whether [global] is on a drawing in the note that can be drawn on.
  bool _isOnDrawing(Offset global) {
    final box = _overBox();
    if (box == null) return false;
    final at = _note.over.ink.viewport.toPage(box.globalToLocal(global));
    final item = _note.lines.itemAt(at.dy);
    if (item == null || at.dy > _note.lines.topOf(item.id)! + _note.lines.heightOf(item.id)) {
      return false;
    }
    return switch (_note.document.block(item.id)) {
      final InkBlock block => _note.pad(block).ink != null,
      _ => false,
    };
  }

  /// Whether a pointer at [global] is meant for the ink over the page although
  /// there is a drawing below: it takes hold of what was chosen there, or
  /// rubs or circles ink that reaches onto the drawing.
  bool _isMeantForOver(Offset global) {
    final box = _overBox();
    if (box == null) return false;
    final ink = _note.over.ink;
    final position = box.globalToLocal(global);
    if (ink.grabsSelection(position)) return true;
    if (ink.tool != InkTool.eraser && ink.tool != InkTool.lasso) return false;
    final at = ink.viewport.toPage(position);
    return _note.over.strokes.any((stroke) => stroke.paintBounds.inflate(8).contains(at));
  }

  bool _overSkips(PointerDownEvent event) {
    final isStylus =
        event.kind == PointerDeviceKind.stylus || event.kind == PointerDeviceKind.invertedStylus;
    if (!isStylus && !_note.tools.isDrawing) {
      // A palm beside the pen is looked at; anything else is for the text.
      if (event.kind == PointerDeviceKind.mouse || !_note.tools.stylusSeen) return true;
    }
    return _isOnDrawing(event.position) && !_isMeantForOver(event.position);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system may end the app at any time from here on.
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.hidden) {
      unawaited(_note.flush());
    }
  }

  void _close() {
    if (_isClosed) return;
    _isClosed = true;
    final pictures = _pictures;
    unawaited(
      _note.close().then((note) async {
        if (note != null) await pictures.prepare(note);
      }),
    );
  }

  @override
  void dispose() {
    _close();
    WidgetsBinding.instance.removeObserver(this);
    _entrance?.removeStatusListener(_onEntrance);
    _note.dispose();
    _keys.dispose();
    _scroll.dispose();
    _top.dispose();
    _scrolled.dispose();
    super.dispose();
  }

  // Doing.

  void _draw(double sheetWidth) {
    FocusManager.instance.primaryFocus?.unfocus();
    final sheet = math.min(sheetWidth, _maxFixedSheet);
    final units = MediaQuery.sizeOf(context).height * PaperLook.sheetUnits / sheet;
    // Room for most of a screen below what is there, and the bars.
    _note.startDrawing(room: math.max(InkPad.leastHeight, units * 0.9));
    WidgetsBinding.instance.addPostFrameCallback((_) => _showDrawing());
  }

  /// Scrolls until there is paper to draw on in the upper half of the screen.
  void _showDrawing() {
    if (!mounted || !_scroll.hasClients) return;
    final block = _note.document.blocks.last;
    if (block is! InkBlock) return;
    final position = _scroll.position;
    final inked = _note.pad(block).ink?.document.value.strokes.isNotEmpty ?? false;
    // A drawing with something in it is where the user was looking already.
    if (inked && position.pixels > 0) return;
    final height = _note.pad(block).size.height * _layoutWidth / PaperLook.sheetUnits;
    final foot = (MediaQuery.viewPaddingOf(context).bottom + 150) / _scale;
    final startsAt = position.maxScrollExtent + position.viewportDimension - foot - height;
    final target = (startsAt - position.viewportDimension * 0.35).clamp(
      0.0,
      position.maxScrollExtent,
    );
    if (inked || target <= position.pixels) return;
    if (MotionPolicy.of(context).allowsSpatial) {
      unawaited(
        _scroll.animateTo(target, duration: AppDurations.medium, curve: AppCurves.standard),
      );
    } else {
      _scroll.jumpTo(target);
    }
  }

  void _type() {
    _zoomed?.viewport.glideTo(1);
    _note.stopDrawing();
    if (_note.document.blocks.last is InkBlock && _note.lineIds.length > 1) return;
    _note.currentLine == null ? _note.focusEnd() : _note.focus(_note.currentLine!);
  }

  void _scrollBy(double delta) {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    _scroll.jumpTo(
      (position.pixels - delta / _scale).clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }

  /// Pastes copied ink in the middle of what is in view.
  void _pasteInk() {
    final box = _overBox();
    if (box == null) return;
    _note.pasteInk(_note.over.ink.viewport.toPage(box.size.center(Offset.zero)));
  }

  /// The keys while the pen is in hand, when no line has the focus.
  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (!_note.tools.isDrawing) return _handlePictureKey(event);
    final keys = HardwareKeyboard.instance;
    final chosen = _note.chosenInk.value;
    final act = keys.isControlPressed || keys.isMetaPressed
        ? switch (event.logicalKey) {
            LogicalKeyboardKey.keyZ => keys.isShiftPressed ? _note.redo : _note.undo,
            LogicalKeyboardKey.keyY => _note.redo,
            LogicalKeyboardKey.keyC when chosen != null => _note.copyInk,
            LogicalKeyboardKey.keyX when chosen != null => _note.cutInk,
            LogicalKeyboardKey.keyV => _pasteInk,
            _ => null,
          }
        : switch (event.logicalKey) {
            LogicalKeyboardKey.delete ||
            LogicalKeyboardKey.backspace when chosen != null => _note.deleteInk,
            LogicalKeyboardKey.escape when chosen != null => chosen.clearSelection,
            _ => null,
          };
    if (act == null) return KeyEventResult.ignored;
    act();
    return KeyEventResult.handled;
  }

  /// The keys while a picture is chosen.
  KeyEventResult _handlePictureKey(KeyEvent event) {
    final picture = _note.chosenPicture.value;
    if (picture == null) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.keyZ when keys.isControlPressed || keys.isMetaPressed:
        keys.isShiftPressed ? _note.redo() : _note.undo();
      case LogicalKeyboardKey.delete || LogicalKeyboardKey.backspace:
        _note.removePicture(picture);
      case LogicalKeyboardKey.escape:
        _note.choosePicture(null);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _followPicture() {
    if (_note.chosenPicture.value != null) _keys.requestFocus();
  }

  /// Lets the user choose pictures, keeps them and puts them into the note.
  Future<void> _addPictures() async {
    final l10n = context.l10n;
    final toasts = UndoToastHost.of(context);
    final images = <ImageBlock>[];
    var failed = 0;
    List<Uint8List> files;
    try {
      files = await NoteImageSource.current.pick();
    } on Exception {
      files = const <Uint8List>[];
      failed++;
    }
    for (final file in files) {
      final taken = await ImageIntake.take(file);
      if (taken == null) {
        failed++;
        continue;
      }
      final id = _app.ids.newId();
      try {
        await _app.noteImages.write(id, taken.bytes);
      } on Object {
        // No room left on the device.
        failed++;
        continue;
      }
      images.add(
        ImageBlock(
          _app.ids.newId(),
          imageId: id,
          width: taken.width,
          height: taken.height,
          share: _shareFor(taken),
        ),
      );
    }
    if (!mounted) return;
    _note.insertPictures(images);
    if (images.isNotEmpty) _app.feedback.play(FeedbackToken.success);
    if (failed > 0) {
      _app.feedback.play(FeedbackToken.error);
      toasts.show(
        UndoToastData(
          message: l10n.notesPictureFailed(failed),
          undoLabel: l10n.notesPictureRetry,
          onUndo: () => mounted ? unawaited(_addPictures()) : null,
        ),
      );
    }
  }

  /// The part of the width a new picture takes: all of it, unless it would then
  /// be taller than about half a page, or larger than it is.
  static double _shareFor(TakenImage image) {
    const room = PaperLook.sheetUnits - NoteLineField.margin * 2, tallest = 400;
    return math.min(math.min(1, tallest * image.width / image.height / room), image.width / room);
  }

  bool _wasDrawing = false;

  void _followTools() {
    if (_note.tools.isDrawing == _wasDrawing) return;
    _wasDrawing = _note.tools.isDrawing;
    if (_wasDrawing) _keys.requestFocus();
  }

  Future<void> _makeTask() async {
    final l10n = context.l10n;
    final toasts = UndoToastHost.of(context);
    final title = _note.textForTask;
    if (title.isEmpty) {
      _app.feedback.play(FeedbackToken.error);
      return;
    }
    final short = title.length > 200 ? title.substring(0, 200) : title;
    final note = await _note.flush();
    final task = await _app.tasks.tasks.save(_app.tasks.tasks.draft(title: short));
    final link = NoteLink.task(task.id);
    await _app.notes.changeLinks(<String>[note.id], add: <NoteLink>[link]);
    _app.feedback.play(FeedbackToken.success);
    toasts.show(
      UndoToastData(
        message: l10n.notesTaskMade(EntryText.isolate(short)),
        undoLabel: l10n.actionUndo,
        onUndo: () => unawaited(() async {
          await _app.tasks.tasks.delete(<String>[task.id]);
          await _app.notes.changeLinks(<String>[note.id], remove: <NoteLink>[link]);
        }()),
      ),
    );
  }

  Future<void> _more() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final note = await _note.flush();
    if (!mounted) return;
    final l10n = context.l10n;
    List<Widget> first(BuildContext sheet) => <Widget>[
      GroupedRow(
        leading: actionIcon(Icons.sticky_note_2_outlined),
        title: l10n.notesPaper,
        showChevron: true,
        onPressed: () => unawaited(showPageSheet(context, _note)),
      ),
      if (_note.tools.isDrawing && _note.hasInk)
        GroupedRow(
          leading: actionIcon(Icons.layers_clear_outlined),
          title: l10n.notesClearDrawing,
          onPressed: () {
            AppSheetController.of(sheet).close();
            _note.clearDrawings();
          },
        ),
    ];
    // Nothing to file yet.
    if (!_note.isStored) return showPageSheet(context, _note);
    // What the note is filed under is newer in the store than in the editor's
    // copy; its content is the same after the flush.
    await showNoteMenu(
      _actions,
      <Note>[
        _note.note.copyWith(
          title: note.title,
          document: note.document,
          page: note.page,
          inkOver: note.inkOver,
        ),
      ],
      first: first,
      onRemoved: () => unawaited(Navigator.of(context).maybePop()),
    );
  }

  // Showing.

  List<_Item> _items() => <_Item>[
    const _Title(),
    const _Facts(),
    for (final block in _note.document.blocks)
      ...switch (block) {
        TextBlock() => <_Item>[_Line(block.id, block)],
        ChecklistBlock() => <_Item>[for (final item in block.items) _Line(item.id, block, item)],
        InkBlock() => <_Item>[_Ink(block.id, block)],
        ImageBlock() => <_Item>[_Image(block.id, block)],
      },
  ];

  @override
  Widget build(BuildContext context) => PopScope(
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) _close();
    },
    child: Focus(
      focusNode: _keys,
      onKeyEvent: _handleKey,
      child: ListenableBuilder(
        listenable: _note,
        builder: (context, _) {
          final look = PaperLook.of(_note.page);
          return Scaffold(
            backgroundColor: AppColors.black,
            body: LayoutBuilder(
              builder: (context, constraints) {
                final sheet = _measure(constraints.maxWidth);
                _topPadding = GlassTopBar.heightOf(context) + AppSpacing.md;
                WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _follow() : null);
                final safe = MediaQuery.viewPaddingOf(context).bottom;
                final keyboard = MediaQuery.viewInsetsOf(context).bottom;
                return Stack(
                  children: <Widget>[
                    Center(
                      child: SizedBox(
                        width: sheet,
                        height: double.infinity,
                        child: RepaintBoundary(
                          child: CustomPaint(painter: SheetPainter(_note.page, top: _top)),
                        ),
                      ),
                    ),
                    Positioned.fill(child: _scaled(context, constraints.biggest, sheet)),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: ValueListenableBuilder<bool>(
                        valueListenable: _scrolled,
                        builder: (context, scrolled, _) => _topBar(
                          context,
                          contentUnderneath: _isSettled && (scrolled || look == PaperLook.light),
                        ),
                      ),
                    ),
                    Positioned(
                      left: AppSizes.bottomBarInset,
                      right: AppSizes.bottomBarInset,
                      bottom: keyboard > 0 ? AppSpacing.sm : safe + AppSizes.bottomBarFloat - 4,
                      child: Center(
                        heightFactor: 1,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: _maxBar),
                          child: _tools(context, sheet),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    ),
  );

  Widget _topBar(BuildContext context, {required bool contentUnderneath}) {
    final l10n = context.l10n;
    Widget button(Widget icon, String label, VoidCallback? onPressed) =>
        IconCircleButton(icon: icon, semanticLabel: label, onPressed: onPressed);
    Widget sign(IconData icon) => Icon(icon, size: 18, color: AppColors.ink);
    return GlassTopBar(
      density: _note.page.isLight ? 0.72 : 0,
      contentUnderneath: contentUnderneath,
      leading: Transform.translate(
        offset: const Offset(-AppSpacing.sm, 0),
        child: button(
          sign(Icons.arrow_back_rounded),
          l10n.actionBack,
          () => Navigator.of(context).maybePop(),
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextFieldTapRegion(
            child: Row(
              children: <Widget>[
                button(
                  sign(Icons.undo_rounded),
                  l10n.actionUndo,
                  _note.canUndo ? _note.undo : null,
                ),
                button(sign(Icons.redo_rounded), l10n.notesRedo, _note.canRedo ? _note.redo : null),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          button(sign(Icons.more_horiz_rounded), l10n.notesMore, () => unawaited(_more())),
        ],
      ),
    );
  }

  Widget _tools(BuildContext context, double sheet) => TextFieldTapRegion(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Reveal(
          child: _zoomed == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Center(
                    child: AppChip(
                      label: context.l10n.notesWholePage,
                      onPressed: () => _zoomed?.viewport.glideTo(1),
                    ),
                  ),
                ),
        ),
        NoteToolBar(
          note: _note,
          contentUnderneath: _isSettled,
          onDraw: () => _draw(sheet),
          onType: _type,
          onMakeTask: () => unawaited(_makeTask()),
          onPasteInk: _pasteInk,
          onAddPictures: () => unawaited(_addPictures()),
        ),
      ],
    ),
  );

  /// The sheet, laid out [_layoutWidth] wide and shown [sheet] wide, with the
  /// ink over it.
  Widget _scaled(BuildContext context, Size view, double sheet) {
    final media = MediaQuery.of(context);
    final size = view / _scale;
    final present = media.textScaler.scale(16) / 16;
    _note.over.presentTextScale = present;
    final kept = _note.over.textScale;
    final side = (size.width - _layoutWidth) / 2;
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.fromSize(
        size: size,
        child: MediaQuery(
          data: media.copyWith(
            devicePixelRatio: media.devicePixelRatio * _scale,
            textScaler: kept == null ? null : TextScaler.linear(kept),
          ),
          child: Builder(
            builder: (context) => Stack(
              children: <Widget>[
                Positioned.fill(
                  child: SpanLayer(
                    note: _note,
                    look: PaperLook.of(_note.page),
                    scroll: _scroll,
                    inset: EdgeInsets.only(top: _topPadding, bottom: 110) / _scale,
                    child: _sheet(context, size.width, _layoutWidth),
                  ),
                ),
                if (!_note.over.isUnreadable)
                  Positioned(
                    key: _overKey,
                    left: side,
                    width: _layoutWidth,
                    top: 0,
                    bottom: 0,
                    child: InkCanvas.over(
                      controller: _note.over.ink,
                      moves: _note.lines,
                      tone: _tone,
                      onScrollAround: _scrollBy,
                      skips: _overSkips,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheet(BuildContext context, double width, double sheet) {
    final items = _items();
    final side = (width - sheet) / 2;
    final units = PaperLook.stepOf(_note.page.template);
    final step = units == null ? null : units * sheet / PaperLook.sheetUnits;
    final foot =
        (MediaQuery.viewPaddingOf(context).bottom + (_note.tools.isDrawing ? 150 : 110)) / _scale;
    return CustomScrollView(
      controller: _scroll,
      slivers: <Widget>[
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, _topPadding / _scale, side, 0),
          sliver: SliverList.builder(
            itemCount: items.length,
            findChildIndexCallback: (key) {
              final index = items.indexWhere((item) => ValueKey<String>(item.id) == key);
              return index < 0 ? null : index;
            },
            itemBuilder: (context, index) => KeyedSubtree(
              key: ValueKey<String>(items[index].id),
              child: Measured(
                lines: _note.lines,
                id: items[index].id,
                child: _item(context, items[index], sheet, step),
              ),
            ),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: _note.tools.isDrawing ? null : _note.focusEnd,
            child: SizedBox(height: foot),
          ),
        ),
      ],
    );
  }

  /// Whether the note has only its first, empty line: there the hint stands.
  bool get _isEmptyBody => switch (_note.document.blocks) {
    [final TextBlock only] => only.style == TextBlockStyle.paragraph,
    _ => false,
  };

  Widget _item(BuildContext context, _Item item, double sheet, double? step) {
    final l10n = context.l10n;
    switch (item) {
      case _Title():
        return NoteLineField(note: _note, id: item.id, step: step, hint: l10n.notesTitle);
      case _Facts():
        return WholeLines(
          step: step,
          child: NoteFacts(note: _note, margin: NoteLineField.margin),
        );
      case _Line(:final block, item: final entry):
        return NoteLineField(
          note: _note,
          id: item.id,
          step: step,
          block: block,
          item: entry,
          hint: _isEmptyBody ? l10n.notesTextHint : null,
          autofocus: !widget.isStored && !widget.draws && _isEmptyBody,
        );
      case _Ink(:final block):
        return InkArea(
          note: _note,
          block: block,
          width: sheet,
          onScroll: _scrollBy,
          skips: (event) => _isMeantForOver(event.position),
          onZoomed: (ink, zoomed) => setState(() => _zoomed = zoomed ? ink : null),
        );
      case _Image(:final block):
        return WholeLines(
          step: step,
          child: PictureArea(note: _note, block: block, width: sheet),
        );
    }
  }
}
