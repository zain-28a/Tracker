import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/models/models.dart';
import '../../ui/controls/controls.dart';
import 'editor/editor_controller.dart';
import 'editor/editor_page.dart';
import 'editor/editor_templates.dart';
import 'icons/tracker_mark.dart';

/// Creates a tracker, or edits the one with [trackerId].
///
/// Push it as a page. It pops with the id of the saved tracker, or with
/// nothing when the user leaves without saving.
class TrackerEditorScreen extends StatefulWidget {
  /// Creates the editor. With no [trackerId] it starts a new tracker.
  const TrackerEditorScreen({super.key, this.trackerId, this.template})
    : assert(trackerId == null || template == null, 'An example only fills a new tracker.');

  /// The tracker to edit, or `null` to create one.
  final String? trackerId;

  /// The example a new tracker starts from, or `null` for an empty form.
  final EditorTemplate? template;

  @override
  State<TrackerEditorScreen> createState() => _TrackerEditorScreenState();
}

class _TrackerEditorScreenState extends State<TrackerEditorScreen> {
  late final Future<(Tracker?, Set<String>)> _loaded = _load(widget.trackerId!);

  /// The tracker, and the fields that its entries hold values for.
  Future<(Tracker?, Set<String>)> _load(String id) async {
    final repositories = AppScope.of(context).repositories;
    final tracker = await repositories.trackers.get(id);
    if (tracker == null || tracker.isDeleted) return (null, const <String>{});
    final entries = await repositories.entries.watchTracker(id).first;
    return (tracker, <String>{for (final entry in entries) ...entry.values.keys});
  }

  EditorController _create({Tracker? original, Set<String> fixed = const <String>{}}) {
    final app = AppScope.of(context);
    return EditorController(
      service: app.trackerService,
      ids: app.ids,
      today: app.today,
      original: original,
      fixedFieldIds: fixed,
      blank: app.trackerService.draft(
        icon: TrackerMark.fallbackKey,
        color: AppColors.trackerPalette.first.toARGB32(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.trackerId == null) {
      return EditorPage(create: _create, template: widget.template);
    }
    return FutureBuilder<(Tracker?, Set<String>)>(
      future: _loaded,
      builder: (context, snapshot) {
        final loaded = snapshot.data;
        if (loaded == null && !snapshot.hasError) {
          // One read from the device: gone before an indicator would help.
          return const ColoredBox(color: AppColors.black, child: SizedBox.expand());
        }
        final tracker = loaded?.$1;
        if (tracker == null) return const _Missing();
        return EditorPage(
          create: () => _create(original: tracker, fixed: loaded!.$2),
        );
      },
    );
  }
}

/// The tracker was deleted in the meantime.
class _Missing extends StatelessWidget {
  const _Missing();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.black,
    body: Center(
      child: EmptyState(
        message: context.l10n.editorMissing,
        actionLabel: context.l10n.actionBack,
        onAction: () => Navigator.of(context).maybePop(),
      ),
    ),
  );
}
