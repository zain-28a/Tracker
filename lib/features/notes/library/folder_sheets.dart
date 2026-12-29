import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/services.dart' show TextCapitalization, TextInputAction;
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/notes/note_folder.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/sheets/app_sheet.dart';
import '../../entry/entry_text.dart';
import '../../trackers/editor/widgets/reorder_rows.dart';
import '../../trackers/library/tracker_row.dart' show actionIcon;

/// Opens the folders: rename, put in order, delete, add. [context] is that of
/// a screen, which outlives the sheet.
Future<void> showNoteFolders(BuildContext context) => showAppSheet<void>(
  context,
  title: context.l10n.notesFolders,
  barrierLabel: context.l10n.actionClose,
  builder: (_) => _Folders(screen: context),
  footer: (_) => GhostButton(
    label: context.l10n.notesFolderNew,
    icon: const GlyphIcon(Glyph.plus, size: 14, stroke: 2.2),
    onPressed: () =>
        unawaited(showNoteFolderForm(context, onDone: (_) => showNoteFolders(context))),
  ),
);

class _Folders extends StatefulWidget {
  const _Folders({required this.screen});

  final BuildContext screen;

  @override
  State<_Folders> createState() => _FoldersState();
}

class _FoldersState extends State<_Folders> {
  late final StreamSubscription<List<NoteFolder>> _subscription;
  List<NoteFolder>? _folders;

  @override
  void initState() {
    super.initState();
    _subscription = AppScope.of(context).noteFolders
        .watchAll()
        .listen((folders) => setState(() => _folders = folders));
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }

  void _reorder(int from, int to) {
    final folders = List<NoteFolder>.of(_folders!);
    folders.insert(to, folders.removeAt(from));
    setState(() => _folders = folders);
    unawaited(
      AppScope.of(context).noteFolders.reorder(<String>[for (final folder in folders) folder.id]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final folders = _folders;
    if (folders == null) return const SizedBox(height: 80, width: double.infinity);
    if (folders.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Text(l10n.notesFoldersEmpty, style: AppText.body),
      );
    }
    return DepthTile(
      padding: EdgeInsets.zero,
      clipContent: true,
      child: ReorderRows(
        itemCount: folders.length,
        itemKey: (index) => ValueKey<String>(folders[index].id),
        onReorder: _reorder,
        itemBuilder: (context, index, handle) => GroupPosition(
          isFirst: index == 0,
          child: GroupedRow(
            leading: actionIcon(Icons.folder_outlined),
            title: folders[index].name,
            trailing: handle,
            semanticLabel: l10n.notesFolderEditNamed(folders[index].name),
            onPressed: () => unawaited(
              showNoteFolderForm(
                widget.screen,
                folder: folders[index],
                onDone: (_) => showNoteFolders(widget.screen),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the sheet that makes a folder, or renames and deletes [folder].
///
/// [onDone] runs with the saved folder, or with `null` after a delete, while
/// the sheet is still open: show the next content in it, or close it.
Future<void> showNoteFolderForm(
  BuildContext context, {
  NoteFolder? folder,
  required void Function(NoteFolder? folder) onDone,
}) async {
  UndoToastHost.maybeOf(context)?.dismiss();
  final l10n = context.l10n;
  final form = _FolderForm(context, folder, onDone);
  await showAppSheet<void>(
    context,
    title: folder == null ? l10n.notesFolderNew : l10n.notesFolderRename,
    barrierLabel: l10n.actionClose,
    builder: (_) => _FolderFormBody(form),
    footer: (_) => Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        PrimaryButton(label: l10n.actionSave, onPressed: form.save),
        if (folder != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          GhostButton(label: l10n.notesFolderDelete, onPressed: form.delete),
        ],
      ],
    ),
  );
}

class _FolderForm extends ChangeNotifier {
  _FolderForm(this.context, this.folder, this.onDone)
    : name = TextEditingController(text: folder?.name);

  final BuildContext context;
  final NoteFolder? folder;
  final void Function(NoteFolder? folder) onDone;
  final TextEditingController name;
  final RejectSignal rejected = RejectSignal();
  bool isNameMissing = false;
  bool _busy = false;

  void clearIssue() {
    if (!isNameMissing) return;
    isNameMissing = false;
    notifyListeners();
  }

  Future<void> save() async {
    if (_busy) return;
    final app = AppScope.of(context);
    final text = name.text.trim();
    if (text.isEmpty) {
      app.feedback.play(FeedbackToken.error);
      rejected.reject();
      isNameMissing = true;
      return notifyListeners();
    }
    _busy = true;
    final folder = this.folder;
    final NoteFolder saved;
    if (folder == null) {
      saved = await app.noteFolders.create(text);
    } else {
      await app.noteFolders.rename(folder.id, text);
      saved = folder.copyWith(name: text);
    }
    app.feedback.play(FeedbackToken.success);
    onDone(saved);
  }

  Future<void> delete() async {
    if (_busy) return;
    _busy = true;
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n;
    final undo = await AppScope.of(context).noteFolders.delete(folder!.id);
    onDone(null);
    toasts.show(
      UndoToastData(
        message: l10n.notesFolderDeletedToast(EntryText.isolate(folder!.name)),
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
class _FolderFormBody extends StatefulWidget {
  const _FolderFormBody(this.form);

  final _FolderForm form;

  @override
  State<_FolderFormBody> createState() => _FolderFormBodyState();
}

class _FolderFormBodyState extends State<_FolderFormBody> {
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
      builder: (context, _) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: RejectShake(
          signal: form.rejected,
          child: TextFieldWell(
            controller: form.name,
            semanticLabel: l10n.notesFolderName,
            hint: l10n.notesFolderName,
            maxLength: 40,
            autofocus: form.folder == null,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            errorText: form.isNameMissing ? l10n.notesFolderNameMissing : null,
            onChanged: (_) => form.clearIssue(),
            onSubmitted: (_) => form.save(),
          ),
        ),
      ),
    );
  }
}

/// Asks for one of the folders, none, or a new one. [onChosen] runs once with
/// the answer; the sheet closes itself.
Future<void> showNoteFolderPicker(
  BuildContext context, {
  required String? current,
  required ValueChanged<NoteFolder?> onChosen,
}) async {
  final folders = await AppScope.of(context).noteFolders.watchAll().first;
  if (!context.mounted) return;
  final l10n = context.l10n;
  final known = folders.any((folder) => folder.id == current);
  final navigator = Navigator.of(context, rootNavigator: true);
  await showAppSheet<void>(
    context,
    title: l10n.notesMoveToFolder,
    barrierLabel: l10n.actionClose,
    builder: (sheet) {
      Widget row(NoteFolder? folder, {required bool chosen}) => GroupedRow(
        leading: actionIcon(folder == null ? Icons.folder_off_outlined : Icons.folder_outlined),
        title: folder?.name ?? l10n.notesFolderNone,
        trailing: SizedBox.square(
          dimension: 20,
          child: chosen ? const Center(child: GlyphIcon(Glyph.check, size: 13)) : null,
        ),
        onPressed: () {
          AppSheetController.of(sheet).close();
          onChosen(folder);
        },
      );
      return GroupedList(
        children: <Widget>[
          row(null, chosen: !known),
          for (final folder in folders) row(folder, chosen: folder.id == current),
        ],
      );
    },
    footer: (_) => GhostButton(
      label: l10n.notesFolderNew,
      icon: const GlyphIcon(Glyph.plus, size: 14, stroke: 2.2),
      onPressed: () => unawaited(
        showNoteFolderForm(
          context,
          onDone: (folder) {
            // Only the form's sheet lies above the screen now.
            navigator.pop();
            onChosen(folder);
          },
        ),
      ),
    ),
  );
}
