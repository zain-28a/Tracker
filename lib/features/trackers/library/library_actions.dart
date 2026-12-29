import 'dart:async';

import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../domain/models/category.dart';
import '../../../domain/models/tracker.dart';
import '../../../ui/controls/controls.dart';
import '../../analytics/tracker_detail_screen.dart';
import '../editor/editor_templates.dart';
import '../tracker_editor_screen.dart';
import 'library_controller.dart';

/// What the rows, menus and sheets of the library do, with the toast that
/// takes it back.
///
/// It keeps the [context] of the screen, which outlives the sheets opened
/// from it.
class LibraryActions {
  /// Creates the actions for the screen at [context].
  const LibraryActions(this.context, this.controller);

  /// The Trackers screen.
  final BuildContext context;

  /// The state the actions work on.
  final LibraryController controller;

  /// Opens the editor for a new tracker, filled in with [template] if given.
  void create([EditorTemplate? template]) => _open(TrackerEditorScreen(template: template));

  /// Opens the editor for [tracker].
  void edit(Tracker tracker) => _open(TrackerEditorScreen(trackerId: tracker.id));

  /// Opens the statistics of [tracker].
  void showStatistics(Tracker tracker) => _open(TrackerDetailScreen(trackerId: tracker.id));

  /// Archives [tracker].
  Future<void> archive(Tracker tracker) => _withUndo(
    () => controller.archive(tracker.id),
    (l10n) => l10n.trackersArchivedToast(tracker.name),
  );

  /// Brings the archived [tracker] back into use.
  Future<void> unarchive(Tracker tracker) => _withUndo(
    () => controller.unarchive(tracker.id),
    (l10n) => l10n.trackersUnarchivedToast(tracker.name),
  );

  /// Deletes [tracker].
  Future<void> delete(Tracker tracker) => _withUndo(
    () => controller.delete(tracker.id),
    (l10n) => l10n.trackersDeletedToast(tracker.name),
  );

  /// Copies [tracker] and shows the copy, which is always in use.
  Future<void> duplicate(Tracker tracker) async {
    final l10n = context.l10n;
    final feedback = AppScope.of(context).feedback;
    await controller.duplicate(
      tracker.id,
      nameOf: (number) => number == 1
          ? l10n.trackersCopyName(tracker.name)
          : l10n.trackersCopyNameNumbered(tracker.name, number),
    );
    controller.filter = LibraryFilter.active;
    feedback.play(FeedbackToken.success);
  }

  /// Deletes [category]; its trackers are then shown without one.
  Future<void> deleteCategory(Category category) {
    final count = controller.countIn(category.id);
    return _withUndo(
      () => controller.deleteCategory(category.id),
      (l10n) => l10n.trackersCategoryDeletedToast(category.name, count),
    );
  }

  Future<void> _withUndo(
    Future<UndoAction> Function() action,
    String Function(AppLocalizations l10n) message,
  ) async {
    // Looked up first: the row or sheet that asked may be gone afterwards.
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n;
    final undo = await action();
    toasts.show(
      UndoToastData(
        message: message(l10n),
        undoLabel: l10n.actionUndo,
        onUndo: () => unawaited(undo()),
      ),
    );
  }

  void _open(Widget screen) => unawaited(
    Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (context) => screen)),
  );
}
