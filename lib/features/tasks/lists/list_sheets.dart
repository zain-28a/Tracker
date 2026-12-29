import 'dart:async';

import 'package:flutter/services.dart' show TextCapitalization, TextInputAction;
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/tasks/tasks.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/sheets/app_sheet.dart';
import '../../entry/entry_text.dart';
import '../../planning/palette_row.dart';
import '../../trackers/editor/widgets/reorder_rows.dart';

/// Opens the user's lists: rename, recolour, put in order, delete, add.
Future<void> showTaskLists(BuildContext context) => showAppSheet<void>(
  context,
  title: context.l10n.tasksLists,
  barrierLabel: context.l10n.actionClose,
  builder: (_) => _Lists(screen: context),
  footer: (_) => GhostButton(
    label: context.l10n.tasksListNew,
    icon: const GlyphIcon(Glyph.plus, size: 14, stroke: 2.2),
    onPressed: () => unawaited(showTaskListForm(context, onDone: (_) => showTaskLists(context))),
  ),
);

class _Lists extends StatefulWidget {
  const _Lists({required this.screen});

  /// The screen under the sheet, which outlives it.
  final BuildContext screen;

  @override
  State<_Lists> createState() => _ListsState();
}

class _ListsState extends State<_Lists> {
  late final StreamSubscription<List<TaskList>> _subscription;
  List<TaskList>? _lists;

  @override
  void initState() {
    super.initState();
    _subscription = AppScope.of(context).repositories.tasks.lists
        .watchAll()
        .listen((lists) => setState(() => _lists = lists));
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }

  void _reorder(int from, int to) {
    final lists = List<TaskList>.of(_lists!);
    lists.insert(to, lists.removeAt(from));
    setState(() => _lists = lists);
    unawaited(
      AppScope.of(context).tasks.lists.reorder(<String>[for (final list in lists) list.id]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lists = _lists;
    if (lists == null) return const SizedBox(height: 80, width: double.infinity);
    if (lists.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Text(l10n.tasksListsEmpty, style: AppText.body),
      );
    }
    return DepthTile(
      padding: EdgeInsets.zero,
      clipContent: true,
      child: ReorderRows(
        itemCount: lists.length,
        itemKey: (index) => ValueKey<String>(lists[index].id),
        onReorder: _reorder,
        itemBuilder: (context, index, handle) => GroupPosition(
          isFirst: index == 0,
          child: GroupedRow(
            leading: ColorDot(color: Color(lists[index].color)),
            title: lists[index].name,
            trailing: handle,
            semanticLabel: l10n.tasksListEditNamed(lists[index].name),
            onPressed: () => unawaited(
              showTaskListForm(
                widget.screen,
                list: lists[index],
                onDone: (_) => showTaskLists(widget.screen),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the sheet that makes a list, or changes and deletes [list].
///
/// [onDone] runs with the saved list, or with `null` after a delete, while
/// the sheet is still open: show the next content in it, or close it. [context]
/// is that of a screen, which outlives the sheet.
Future<void> showTaskListForm(
  BuildContext context, {
  TaskList? list,
  required void Function(TaskList? list) onDone,
}) async {
  UndoToastHost.maybeOf(context)?.dismiss();
  final l10n = context.l10n;
  final form = _ListForm(context, list, onDone);
  await showAppSheet<void>(
    context,
    title: list == null ? l10n.tasksListNew : l10n.tasksListEdit,
    barrierLabel: l10n.actionClose,
    builder: (_) => _ListFormBody(form),
    footer: (_) => Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        PrimaryButton(label: l10n.actionSave, onPressed: form.save),
        if (list != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          GhostButton(label: l10n.tasksListDelete, onPressed: form.delete),
        ],
      ],
    ),
  );
}

class _ListForm extends ChangeNotifier {
  _ListForm(this.context, this.list, this.onDone)
    : name = TextEditingController(text: list?.name),
      color = Color(list?.color ?? 0) {
    if (list == null) color = const Color(0xFF7FA2FF);
  }

  final BuildContext context;
  final TaskList? list;
  final void Function(TaskList? list) onDone;
  final TextEditingController name;
  final RejectSignal rejected = RejectSignal();
  Color color;
  bool isNameMissing = false;
  bool _busy = false;

  void setColor(Color value) {
    color = value;
    notifyListeners();
  }

  void clearIssue() {
    if (!isNameMissing) return;
    isNameMissing = false;
    notifyListeners();
  }

  Future<void> save() async {
    if (_busy) return;
    final app = AppScope.of(context);
    if (name.text.trim().isEmpty) {
      app.feedback.play(FeedbackToken.error);
      rejected.reject();
      isNameMissing = true;
      return notifyListeners();
    }
    _busy = true;
    final service = app.tasks.lists;
    final saved = list == null
        ? await service.create(name: name.text, color: color.toARGB32())
        : await service.update(list!.id, name: name.text, color: color.toARGB32());
    app.feedback.play(FeedbackToken.success);
    onDone(saved);
  }

  Future<void> delete() async {
    if (_busy) return;
    _busy = true;
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n;
    final undo = await AppScope.of(context).tasks.lists.delete(list!.id);
    onDone(null);
    toasts.show(
      UndoToastData(
        message: l10n.tasksListDeletedToast(EntryText.isolate(list!.name)),
        undoLabel: l10n.actionUndo,
        onUndo: () => unawaited(undo.undo()),
      ),
    );
  }

  @override
  void dispose() {
    name.dispose();
    rejected.dispose();
    super.dispose();
  }
}

/// The body of the form. It owns [form] from here on.
class _ListFormBody extends StatefulWidget {
  const _ListFormBody(this.form);

  final _ListForm form;

  @override
  State<_ListFormBody> createState() => _ListFormBodyState();
}

class _ListFormBodyState extends State<_ListFormBody> {
  @override
  void dispose() {
    widget.form.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final form = widget.form;
    return ListenableBuilder(
      listenable: form,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          RejectShake(
            signal: form.rejected,
            child: TextFieldWell(
              controller: form.name,
              semanticLabel: l10n.tasksListName,
              hint: l10n.tasksListName,
              maxLength: 40,
              autofocus: form.list == null,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              errorText: form.isNameMissing ? l10n.tasksListNameMissing : null,
              onChanged: (_) => form.clearIssue(),
              onSubmitted: (_) => form.save(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PaletteRow(color: form.color, onChanged: form.setColor),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

/// Asks for one of the lists, none, or a new one. [context] is that of a
/// screen. [onChosen] runs once with the answer; the sheet closes itself.
Future<void> showTaskListPicker(
  BuildContext context, {
  required String? current,
  required ValueChanged<TaskList?> onChosen,
}) async {
  final lists = await AppScope.of(context).repositories.tasks.lists.watchAll().first;
  if (!context.mounted) return;
  final l10n = context.l10n;
  final known = lists.any((list) => list.id == current);
  final navigator = Navigator.of(context, rootNavigator: true);
  await showAppSheet<void>(
    context,
    title: l10n.tasksListChoose,
    barrierLabel: l10n.actionClose,
    builder: (sheet) {
      Widget row(TaskList? list, {required bool chosen}) => GroupedRow(
        leading: ColorDot(color: list == null ? const Color(0xFF55555B) : Color(list.color)),
        title: list?.name ?? l10n.tasksListNone,
        trailing: SizedBox.square(
          dimension: 20,
          child: chosen ? const Center(child: GlyphIcon(Glyph.check, size: 13)) : null,
        ),
        onPressed: () {
          AppSheetController.of(sheet).close();
          onChosen(list);
        },
      );
      return GroupedList(
        children: <Widget>[
          row(null, chosen: !known),
          for (final list in lists) row(list, chosen: list.id == current),
        ],
      );
    },
    footer: (_) => GhostButton(
      label: l10n.tasksListNew,
      icon: const GlyphIcon(Glyph.plus, size: 14, stroke: 2.2),
      onPressed: () => unawaited(
        showTaskListForm(
          context,
          onDone: (list) {
            // Only the form's sheet lies above the screen now.
            navigator.pop();
            onChosen(list);
          },
        ),
      ),
    ),
  );
}
