import 'dart:async';

import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import '../quick_add/quick_add_form.dart';
import '../quick_add/quick_add_panel.dart';
import '../tasks/timer/live_timer.dart';
import '../tasks/timer/live_timer_actions.dart';
import '../trackers/editor/widgets/reveal.dart';
import '../trackers/tracker_editor_screen.dart';
import 'add_choices.dart';
import 'add_targets.dart';
import 'entry_sheet.dart';
import 'sheet_flow.dart';

/// Opens the quick-add sheet behind the round add button: write a task or an
/// appointment, pick a tracker to log, or create a new one. The future completes when the sheet has closed.
Future<void> showAddSheet(BuildContext context) async {
  final services = AppScope.of(context);
  final repositories = services.repositories;
  final today = services.today;
  final trackers = await repositories.trackers.watchActive().first;
  final entries = await repositories.entries.inRange(today.addDays(-13), today);
  final timers = await readLiveTimers(repositories);
  if (!context.mounted) return;
  final form = QuickAddForm(services);
  final choices = AddChoices(trackers: trackers, entries: entries, today: today);
  await openFlowPage(
    context,
    title: context.l10n.entryAddTitle,
    builder: (_) => PageOwner(
      onDispose: form.dispose,
      child: _AddBody(form: form, screen: context, choices: choices, timers: timers),
    ),
    footer: (_) => ListenableBuilder(
      listenable: form,
      builder: (_, _) => form.isActive
          ? QuickAddFooter(form: form, screen: context)
          : trackers.isEmpty
          ? const SizedBox(width: double.infinity)
          : const _NewTracker(),
    ),
  );
}

void _createTracker(BuildContext context) {
  final navigator = Navigator.of(context, rootNavigator: true);
  AppSheetController.of(context).close();
  unawaited(pushPage<void>(navigator, (_) => const TrackerEditorScreen()));
}

class _NewTracker extends StatelessWidget {
  const _NewTracker();

  @override
  Widget build(BuildContext context) => GhostButton(
    label: context.l10n.entryAddNewTracker,
    icon: const GlyphIcon(Glyph.plus, size: 14, stroke: 2.2),
    onPressed: () => _createTracker(context),
  );
}

class _AddBody extends StatefulWidget {
  const _AddBody({
    required this.form,
    required this.screen,
    required this.choices,
    required this.timers,
  });

  final QuickAddForm form;

  /// The context under the sheet.
  final BuildContext screen;
  final AddChoices choices;
  final List<LiveTimer> timers;

  @override
  State<_AddBody> createState() => _AddBodyState();
}

class _AddBodyState extends State<_AddBody> {
  final TextEditingController _query = TextEditingController();
  bool _leaving = false;

  /// Runs [open] once: a second tap must not open a second sheet.
  void _go(Future<void> Function() open) {
    if (_leaving) return;
    _leaving = true;
    unawaited(open());
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      QuickAddPanel(form: widget.form, screen: widget.screen),
      // Writing a line needs the room; the trackers return with an empty one.
      ListenableBuilder(
        listenable: widget.form,
        builder: (context, _) => Reveal(
          child: widget.form.isActive
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: _trackers(context),
                ),
        ),
      ),
    ],
  );

  Widget _trackers(BuildContext context) {
    final l10n = context.l10n;
    final choices = widget.choices;
    if (choices.isEmpty) {
      return EmptyState(
        message: l10n.entryAddEmpty,
        actionLabel: l10n.entryAddNewTracker,
        onAction: () => _createTracker(context),
      );
    }
    final timed = <String>{
      for (final timer in widget.timers)
        if (timer is LiveTrackerTimer) timer.tracker.id,
    };
    final shown = choices.matching(_query.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (widget.timers.isNotEmpty) ...<Widget>[
          GroupedList(
            children: <Widget>[
              for (final timer in widget.timers)
                LiveTimerRow(timer: timer, onPressed: () => _go(() => timer.open(context))),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (choices.needsSearch) ...<Widget>[
          TextFieldWell(
            controller: _query,
            semanticLabel: l10n.entryAddSearch,
            hint: l10n.entryAddSearch,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(l10n.entryAddCaption, style: AppText.caption),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Semantics(
              liveRegion: true,
              child: Text(l10n.entryAddNoMatch, style: AppText.body, textAlign: TextAlign.center),
            ),
          )
        else
          AddTargets(
            trackers: shown,
            stateOf: (tracker) => timed.contains(tracker.id)
                ? AddTargetState.timing
                : choices.isMet(tracker)
                ? AddTargetState.done
                : AddTargetState.open,
            onPressed: (tracker) => _go(() => showEntrySheet(context, trackerId: tracker.id)),
          ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
