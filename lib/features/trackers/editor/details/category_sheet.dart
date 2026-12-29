import 'package:flutter/services.dart' show TextCapitalization, TextInputAction;
import 'package:flutter/widgets.dart';

import '../../../../app/app_scope.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../domain/models/models.dart';
import '../../../../ui/controls/controls.dart';
import '../../../../ui/sheets/app_sheet.dart';
import '../editor_controller.dart';

/// Opens the user's categories: choose one, none, or write a new one.
Future<void> showCategorySheet(
  BuildContext context,
  EditorController controller,
  ValueNotifier<List<Category>> categories,
) => showAppSheet<void>(
  context,
  title: context.l10n.editorCategory,
  barrierLabel: context.l10n.actionClose,
  builder: (context) => _CategoryList(controller: controller, categories: categories),
);

class _CategoryList extends StatefulWidget {
  const _CategoryList({required this.controller, required this.categories});

  final EditorController controller;
  final ValueNotifier<List<Category>> categories;

  @override
  State<_CategoryList> createState() => _CategoryListState();
}

class _CategoryListState extends State<_CategoryList> {
  final TextEditingController _name = TextEditingController();
  bool _creating = false;

  void _choose(String? id) {
    widget.controller.edit((t) => t.copyWith(categoryId: id));
    AppSheetController.of(context).close();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty || _creating) return;
    // The same name again means the category that is already there.
    final existing = widget.categories.value
        .where((c) => c.name.toLowerCase() == name.toLowerCase())
        .firstOrNull;
    if (existing != null) return _choose(existing.id);
    setState(() => _creating = true);
    try {
      final created = await AppScope.of(context).categoryService.create(name);
      if (mounted) _choose(created.id);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<List<Category>>(
      valueListenable: widget.categories,
      builder: (context, categories, _) {
        final current = widget.controller.tracker.categoryId;
        final known = categories.any((c) => c.id == current);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (categories.isNotEmpty) ...<Widget>[
              Wrap(
                spacing: AppSpacing.sm,
                children: <Widget>[
                  AppChip(
                    label: l10n.editorCategoryNone,
                    selected: !known,
                    onPressed: () => _choose(null),
                  ),
                  for (final category in categories)
                    AppChip(
                      key: ValueKey<String>(category.id),
                      label: category.name,
                      selected: category.id == current,
                      onPressed: () => _choose(category.id),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFieldWell(
                    semanticLabel: l10n.editorCategoryNew,
                    hint: l10n.editorCategoryNew,
                    controller: _name,
                    maxLength: 40,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _create(),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                PrimaryButton.compact(
                  label: l10n.actionAdd,
                  onPressed: _name.text.trim().isEmpty || _creating ? null : _create,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
