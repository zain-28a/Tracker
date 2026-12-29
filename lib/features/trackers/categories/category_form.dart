import 'package:flutter/services.dart' show TextCapitalization, TextInputAction;
import 'package:flutter/widgets.dart';

import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../domain/models/category.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/sheets/app_sheet.dart';
import '../library/library_actions.dart';

/// Opens the sheet that names a new category, or renames and deletes
/// [category].
///
/// [onDone] runs after saving, with the category, or after deleting, with
/// `null`. The sheet is still open then: show the next content in it, or
/// close it.
Future<void> showCategoryForm(
  LibraryActions actions, {
  Category? category,
  required ValueChanged<Category?> onDone,
}) async {
  final l10n = actions.context.l10n;
  final form = _CategoryFormState(actions, category, onDone);
  await showAppSheet<void>(
    actions.context,
    title: category == null ? l10n.trackersCategoryNew : l10n.trackersCategoryRename,
    barrierLabel: l10n.actionClose,
    builder: (context) => _CategoryForm(form),
    footer: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        PrimaryButton(label: l10n.actionSave, onPressed: form.save),
        if (category != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          GhostButton(label: l10n.trackersCategoryDelete, onPressed: form.delete),
        ],
      ],
    ),
  );
}

/// Why a name was not accepted.
enum _NameIssue { empty, taken }

/// What the field and the pinned buttons of the form share.
class _CategoryFormState extends ChangeNotifier {
  _CategoryFormState(this.actions, this.category, this.onDone)
    : name = TextEditingController(text: category?.name);

  final LibraryActions actions;
  final Category? category;
  final ValueChanged<Category?> onDone;
  final TextEditingController name;
  final RejectSignal rejected = RejectSignal();
  _NameIssue? issue;
  bool _busy = false;

  void clearIssue() {
    if (issue == null) return;
    issue = null;
    notifyListeners();
  }

  Future<void> save() async {
    if (_busy) return;
    final controller = actions.controller;
    final text = name.text.trim();
    issue = text.isEmpty
        ? _NameIssue.empty
        : controller.isCategoryNameTaken(text, exceptId: category?.id)
        ? _NameIssue.taken
        : null;
    if (issue != null) {
      FeedbackScope.of(actions.context).play(FeedbackToken.error);
      rejected.reject();
      notifyListeners();
      return;
    }
    _busy = true;
    final feedback = FeedbackScope.of(actions.context);
    final existing = category;
    if (existing == null) {
      final created = await controller.createCategory(text);
      feedback.play(FeedbackToken.success);
      onDone(created);
    } else {
      if (text != existing.name) await controller.renameCategory(existing.id, text);
      feedback.play(FeedbackToken.success);
      onDone(existing.copyWith(name: text));
    }
  }

  Future<void> delete() async {
    if (_busy) return;
    _busy = true;
    await actions.deleteCategory(category!);
    onDone(null);
  }

  @override
  void dispose() {
    name.dispose();
    rejected.dispose();
    super.dispose();
  }
}

/// The body of the form. It owns [form] from here on.
class _CategoryForm extends StatefulWidget {
  const _CategoryForm(this.form);

  final _CategoryFormState form;

  @override
  State<_CategoryForm> createState() => _CategoryFormBodyState();
}

class _CategoryFormBodyState extends State<_CategoryForm> {
  static const int _maxNameLength = 40;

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
      builder: (context, _) => RejectShake(
        signal: form.rejected,
        child: TextFieldWell(
          controller: form.name,
          semanticLabel: l10n.trackersCategoryName,
          hint: l10n.trackersCategoryName,
          maxLength: _maxNameLength,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          errorText: switch (form.issue) {
            null => null,
            _NameIssue.empty => l10n.trackersCategoryNameEmpty,
            _NameIssue.taken => l10n.trackersCategoryNameTaken,
          },
          onChanged: (_) => form.clearIssue(),
          onSubmitted: (_) => form.save(),
        ),
      ),
    );
  }
}
