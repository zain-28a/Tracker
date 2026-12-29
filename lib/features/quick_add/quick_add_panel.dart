import 'dart:async';

import 'package:flutter/services.dart' show TextCapitalization, TextInputAction;
import 'package:flutter/widgets.dart';

import '../../app/push_page.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/pressable.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../data/agenda/appointment_service.dart' show AppointmentValidationException;
import '../../domain/quick_add/quick_add_token.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import '../agenda/appointment_actions.dart';
import '../agenda/appointment_editor_screen.dart';
import '../agenda/appointment_text.dart';
import '../entry/entry_text.dart';
import '../planning/planning_text.dart';
import '../slots/notes_slot.dart';
import '../tasks/editor/task_editor_screen.dart';
import '../tasks/logic/task_text.dart';
import '../trackers/editor/widgets/reveal.dart';
import 'quick_add_draft.dart';
import 'quick_add_form.dart';

/// The field of the add sheet that understands days, hours and the rest, with
/// what it understood below. Each understood word can be handed back to the
/// title with a tap, and an hour typed without am or pm shows both.
class QuickAddPanel extends StatelessWidget {
  /// Creates the panel over [form]. [screen] is the context under the sheet,
  /// which outlives it.
  const QuickAddPanel({super.key, required this.form, required this.screen});

  /// The state.
  final QuickAddForm form;

  /// The context the sheet was opened from.
  final BuildContext screen;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: form,
    builder: (context, _) {
      final l10n = context.l10n;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextFieldWell(
            controller: form.text,
            focusNode: form.focus,
            semanticLabel: l10n.quickAddField,
            hint: l10n.quickAddHint,
            minLines: 1,
            maxLines: 4,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => unawaited(submitQuickAdd(context, form, screen)),
          ),
          Reveal(child: form.isActive ? _Understood(form: form) : null),
          Reveal(child: form.isActive ? null : _shortcuts(context)),
        ],
      );
    },
  );

  /// The way to a full form for each kind of thing.
  Widget _shortcuts(BuildContext context) {
    final l10n = context.l10n;
    final navigator = Navigator.of(context, rootNavigator: true);
    void open(WidgetBuilder page) {
      AppSheetController.of(context).close();
      unawaited(pushPage<void>(navigator, page));
    }

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: AppSpacing.sm,
        children: <Widget>[
          AppChip(label: l10n.quickAddTask, onPressed: () => open((_) => const TaskEditorScreen())),
          AppChip(
            label: l10n.quickAddAppointment,
            onPressed: () => open((_) => const AppointmentEditorScreen()),
          ),
          for (final (label, begin) in <(String, void Function(BuildContext)?)>[
            (l10n.quickAddNote, notesSlot.create),
            (l10n.quickAddDrawing, notesSlot.draw),
          ])
            if (begin != null)
              AppChip(
                label: label,
                onPressed: () {
                  AppSheetController.of(context).close();
                  if (screen.mounted) begin(screen);
                },
              ),
        ],
      ),
    );
  }
}

class _Understood extends StatelessWidget {
  const _Understood({required this.form});

  final QuickAddForm form;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = PlanningText.of(context);
    final draft = form.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const SizedBox(height: AppSpacing.sm),
        SegmentedControl<QuickAddKind>(
          segments: <Segment<QuickAddKind>>[
            Segment<QuickAddKind>(value: QuickAddKind.task, label: l10n.quickAddKindTask),
            Segment<QuickAddKind>(
              value: QuickAddKind.appointment,
              label: l10n.quickAddKindAppointment,
            ),
          ],
          selected: form.kind,
          onChanged: (kind) => form.kind = kind,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          draft.title.isEmpty ? l10n.quickAddNoTitle : draft.title,
          style: draft.title.isEmpty
              ? AppText.rowTitle.copyWith(color: AppColors.muted)
              : AppText.rowTitle,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Semantics(liveRegion: true, child: Text(_summary(text, draft), style: AppText.caption)),
        for (final half in QuickAddHalf.values)
          if (_moment(half) case final moment? when moment.isHalfOfDayAssumed)
            _half(context, text, half, moment.minuteOfDay!),
        if (draft.result.tokens.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            children: <Widget>[
              for (final token in draft.result.tokens)
                _TokenChip(
                  key: ValueKey<String>('${token.start} ${token.dismissalKey}'),
                  label: _token(text, token),
                  source: token.text,
                  onPressed: () => form.dismiss(token),
                ),
            ],
          ),
          Text(l10n.quickAddDismissHint, style: AppText.meta),
        ],
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }

  QuickAddMoment? _moment(QuickAddHalf half) => switch (half) {
    QuickAddHalf.start => form.draft.start,
    QuickAddHalf.deadline => form.draft.deadline,
  };

  /// Both readings of an hour typed without am or pm; the one in force is lit.
  Widget _half(BuildContext context, PlanningText text, QuickAddHalf half, int chosen) {
    final morning = chosen % (12 * 60);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      children: <Widget>[
        Text(
          half == QuickAddHalf.start
              ? context.l10n.quickAddWhichHalf
              : context.l10n.quickAddWhichHalfDeadline,
          style: AppText.caption,
        ),
        for (final minutes in <int>[morning, morning + 12 * 60])
          AppChip(
            label: text.time(minutes),
            selected: minutes == chosen,
            onPressed: () {
              if (minutes != chosen) form.switchHalf(half);
            },
          ),
      ],
    );
  }

  /// When the thing will be, in one line.
  static String _summary(PlanningText text, QuickAddDraft draft) {
    final l10n = text.l10n;
    if (draft.kind == QuickAddKind.appointment) {
      final time = draft.appointmentTime;
      return time == null ? l10n.quickAddNeedsDay : text.appointmentTime(time);
    }
    final start = draft.start;
    final deadline = draft.deadline;
    return <String>[
      if (start != null)
        l10n.quickAddPlanned(_when(text, start))
      else if (deadline == null)
        l10n.quickAddUnplanned,
      if (deadline != null) l10n.tasksDeadlineOn(_when(text, deadline)),
    ].join(' · ');
  }

  static String _when(PlanningText text, QuickAddMoment moment) =>
      moment.instant == null || moment.isApproximate
      ? text.day(moment.date, inSentence: true)
      : text.moment(moment.instant!, inSentence: true);

  String _token(PlanningText text, QuickAddToken token) {
    final l10n = text.l10n;
    return switch (token) {
      DateToken(:final date) => text.day(date),
      TimeToken(:final minuteOfDay, endMinuteOfDay: null) => text.time(
        form.draft.start?.minuteOfDay ?? minuteOfDay,
      ),
      TimeToken() => text.hours(form.draft.appointmentTime!),
      DurationToken(:final duration) => text.duration(duration),
      DeadlineToken(:final moment) => l10n.tasksDeadlineOn(
        _when(text, form.draft.deadline ?? moment),
      ),
      RecurrenceToken(:final recurrence) => text.recurrence(recurrence),
      RecurrenceEndToken(:final until) => l10n.quickAddUntil(text.day(until, inSentence: true)),
      TagToken(:final tag) => EntryText.isolate('#$tag'),
      PriorityToken(:final priority) => switch (priority) {
        QuickAddPriority.low => l10n.quickAddPriorityLow,
        QuickAddPriority.medium => l10n.quickAddPriorityMedium,
        QuickAddPriority.high => l10n.quickAddPriorityHigh,
      },
    };
  }
}

/// Something understood, with a cross that hands its words back to the title.
class _TokenChip extends StatelessWidget {
  const _TokenChip({super.key, required this.label, required this.source, required this.onPressed});

  final String label;
  final String source;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    pressedScale: 0.95,
    semanticLabel: context.l10n.quickAddDismiss(label, source),
    excludeSemantics: true,
    borderRadius: AppRadii.pillBorder,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: RaisedSurface(
          style: RaisedStyle.dark,
          radius: AppRadii.pill,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(13, 6, 11, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(
                  child: Text(
                    label,
                    style: AppText.chip,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const GlyphIcon(Glyph.close, size: 8, stroke: 1.8, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The buttons under an active line: add it, or go on in the full form.
class QuickAddFooter extends StatelessWidget {
  /// Creates the buttons over [form]; [screen] as in [QuickAddPanel].
  const QuickAddFooter({super.key, required this.form, required this.screen});

  /// The state.
  final QuickAddForm form;

  /// The context the sheet was opened from.
  final BuildContext screen;

  void _details(BuildContext context) {
    final navigator = Navigator.of(context, rootNavigator: true);
    final task = form.kind == QuickAddKind.task ? form.toTask() : null;
    final appointment = task == null ? form.toAppointment() : null;
    AppSheetController.of(context).close();
    unawaited(
      pushPage<void>(
        navigator,
        (_) => task != null
            ? TaskEditorScreen(draft: task)
            : AppointmentEditorScreen(draft: appointment),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: form,
    builder: (context, _) => Row(
      children: <Widget>[
        Expanded(
          child: GhostButton(
            label: context.l10n.quickAddDetails,
            onPressed: () => _details(context),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: PrimaryButton(
            label: context.l10n.actionAdd,
            onPressed: form.draft.isComplete
                ? () => unawaited(submitQuickAdd(context, form, screen))
                : null,
          ),
        ),
      ],
    ),
  );
}

/// Adds the line of [form], closes the sheet around [context] and offers to
/// take it back. Plays an error when something is missing.
Future<void> submitQuickAdd(BuildContext context, QuickAddForm form, BuildContext screen) async {
  final app = form.app;
  if (!form.draft.isComplete || !screen.mounted) {
    app.feedback.play(FeedbackToken.error);
    return;
  }
  final toasts = UndoToastHost.of(screen);
  final l10n = context.l10n;
  final sheet = AppSheetController.of(context);
  if (form.kind == QuickAddKind.task) {
    final service = app.tasks.tasks;
    final text = TaskText.of(context);
    final task = form.toTask();
    sheet.close();
    final saved = await service.save(task);
    toasts.show(
      UndoToastData(
        message: text.added(saved),
        undoLabel: l10n.actionUndo,
        onUndo: () => unawaited(service.delete(<String>[saved.id], endSeries: true)),
      ),
    );
  } else {
    final appointment = form.toAppointment();
    sheet.close();
    final navigator = Navigator.of(screen, rootNavigator: true);
    try {
      await AppointmentActions(screen).create(appointment.details, recurrence: appointment.rule);
    } on AppointmentValidationException {
      // Its repetition never falls on a day. The form says so and keeps what
      // was typed.
      app.feedback.play(FeedbackToken.error);
      unawaited(pushPage<void>(navigator, (_) => AppointmentEditorScreen(draft: appointment)));
      return;
    }
  }
  app.feedback.play(FeedbackToken.success);
}
