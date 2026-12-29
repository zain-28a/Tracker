import 'dart:async';

import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/timer/timer_state.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import '../quick_add/quick_add_form.dart';
import '../quick_add/quick_add_panel.dart';
import '../tasks/timer/live_timer.dart';
import '../tasks/timer/task_timer_flow.dart';
import '../tasks/timer/task_timer_sheet.dart';
import '../trackers/editor/widgets/reveal.dart';
import '../trackers/tracker_editor_screen.dart';
import 'add_choices.dart';
import 'add_targets.dart';
import 'entry_sheet.dart';
import 'sheet_flow.dart';
import 'timer/timer_flow.dart';
import 'timer/timer_sheet.dart';

/// Opens the quick-add sheet behind the round add button: write a task or an
/// appointment, pick a tracker to log, or create a new one. The future completes when the sheet has closed.
Future<void> showAddSheet(BuildContext context) async {
  final services = AppScope.of(context);
  final repositories = services.repositories;
  final today = services.today;
  final trackers = await repositories.trackers.watchActive().first;
  final entries = await repositories.entries.inRange(today.addDays(-13), today);
  final timer = await repositories.timer.get();
  final taskTimer = await readLiveTaskTimer(repositories);
  if (!context.mounted) return;
  final form = QuickAddForm(services);
  final choices = AddChoices(trackers: trackers, entries: entries, today: today);
  await openFlowPage(
    context,
    title: context.l10n.entryAddTitle,
    builder: (_) => PageOwner(
      onDispose: form.dispose,
      child: _AddBody(
        form: form,
        screen: context,
        choices: choices,
        timer: timer,
        taskTimer: taskTimer,
      ),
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
  unawaited(navigator.push(MaterialPageRoute<void>(builder: (_) => const TrackerEditorScreen())));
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
    required this.timer,
    required this.taskTimer,
  });

  final QuickAddForm form;

  /// The context under the sheet.
  final BuildContext screen;
  final AddChoices choices;
  final TimerState? timer;
  final LiveTaskTimer? taskTimer;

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
    final timer = widget.timer;
    final timed = timer == null ? null : choices.byId(timer.trackerId);
    final shown = choices.matching(_query.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (timer != null && timed != null) ...<Widget>[
          GroupedList(
            children: <Widget>[
              LiveTimerRow(
                tracker: timed,
                state: timer,
                onPressed: () => _go(() => showTimerSheet(context)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (widget.taskTimer case final live?) ...<Widget>[
          GroupedList(
            children: <Widget>[
              LiveTaskTimerRow(live: live, onPressed: () => _go(() => showTaskTimerSheet(context))),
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
            stateOf: (tracker) => tracker.id == timed?.id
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
