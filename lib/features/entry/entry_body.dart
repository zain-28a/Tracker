import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import 'day_picker.dart';
import 'entry_form.dart';
import 'entry_list.dart';
import 'entry_total.dart';
import 'fields/field_section.dart';
import '../tasks/timer/live_timer.dart';
import '../tasks/timer/live_timer_actions.dart';
import 'timer/timer_flow.dart';
import 'timer/timer_sheet.dart';

/// The scrolling part of the entry sheet: the day and its total, the fields,
/// and what is already logged.
class EntryBody extends StatelessWidget {
  /// Shows [form].
  const EntryBody({super.key, required this.form});

  /// The sheet's state.
  final EntryForm form;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: form,
    builder: (context, _) {
      final timer = form.timer;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DayStepper(form: form),
          const SizedBox(height: AppSpacing.md),
          if (form.isPicking)
            DayCalendar(form: form)
          else ...<Widget>[
            EntryTotal(form: form),
            const SizedBox(height: AppSpacing.lg),
            if (form.isSkipped) ...<Widget>[
              _SkippedNote(form: form),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (timer != null) ...<Widget>[
              GroupedList(
                children: <Widget>[
                  LiveTimerRow(
                    timer: LiveTrackerTimer(timer, form.tracker),
                    onPressed: () => unawaited(showTimerSheet(context, form.tracker.id)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (form.editing != null && !form.isOnce) ...<Widget>[
              _EditingNote(form: form),
              const SizedBox(height: AppSpacing.sm),
            ],
            for (final field in form.fields) ...<Widget>[
              FieldSection(key: ValueKey<String>(field.id), form: form, field: field),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (!form.isOnce && form.logs.isNotEmpty) ...<Widget>[
              EntryList(form: form),
              const SizedBox(height: AppSpacing.sm),
            ],
            _QuietActions(form: form),
          ],
        ],
      );
    },
  );
}

/// Says that the day is skipped, with the way back.
class _SkippedNote extends StatelessWidget {
  const _SkippedNote({required this.form});

  final EntryForm form;

  @override
  Widget build(BuildContext context) => _Note(
    text: context.l10n.entrySkippedNote,
    action: context.l10n.entryUndoSkip,
    onAction: () => unawaited(form.setSkipped(false)),
  );
}

/// Says that the form holds a stored entry, with the way out.
class _EditingNote extends StatelessWidget {
  const _EditingNote({required this.form});

  final EntryForm form;

  @override
  Widget build(BuildContext context) => _Note(
    text: context.l10n.entryEditing,
    action: context.l10n.actionCancel,
    onAction: form.cancelEdit,
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.text, required this.action, required this.onAction});

  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Row(
      children: <Widget>[
        Expanded(
          child: Text(text, style: AppText.caption.copyWith(color: AppColors.soft)),
        ),
        const SizedBox(width: AppSpacing.md),
        GhostButton(compact: true, label: action, onPressed: onAction),
      ],
    ),
  );
}

/// The rarely needed actions, at the end where they are not in the way.
class _QuietActions extends StatelessWidget {
  const _QuietActions({required this.form});

  final EntryForm form;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = form.editing;
    if (editing == null && !form.canSkip) return const SizedBox.shrink();
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.tileGap,
      children: <Widget>[
        if (editing != null)
          GhostButton(
            compact: true,
            label: l10n.actionDelete,
            onPressed: () => unawaited(deleteEntry(context, form, editing)),
          ),
        if (form.canSkip && (editing == null || form.isOnce))
          GhostButton(
            compact: true,
            label: l10n.entrySkipDay,
            onPressed: () => unawaited(form.setSkipped(true)),
          ),
      ],
    );
  }
}

/// The pinned part of the entry sheet: the number pad when a number is being
/// typed, the timer and the main button.
///
/// After a save the total above rolls to its new value and the button turns
/// into "Done". The sheet then leaves by itself, unless it is touched first.
class EntryFooter extends StatefulWidget {
  /// Acts on [form].
  const EntryFooter({super.key, required this.form});

  /// The sheet's state.
  final EntryForm form;

  /// How long the sheet stays after a save: the roll of the total and a
  /// moment to read it.
  static const Duration lingers = Duration(milliseconds: 1500);

  @override
  State<EntryFooter> createState() => _EntryFooterState();
}

class _EntryFooterState extends State<EntryFooter> {
  EntryForm get _form => widget.form;
  Timer? _leaving;
  bool _closed = false;

  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    AppSheetController.of(context).close();
  }

  Future<void> _save() async {
    final services = AppScope.of(context);
    final staysOpen = MediaQuery.accessibleNavigationOf(context);
    if (!_form.canSave) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final saved = await _form.save();
    services.feedback.play(saved ? FeedbackToken.success : FeedbackToken.error);
    if (!mounted) return;
    if (!saved) {
      // The tracker was deleted meanwhile: there is nothing left to log to.
      _close();
    } else if (!staysOpen) {
      _leaving = Timer(EntryFooter.lingers, _close);
    }
  }

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_handlePointer);
  }

  /// Any touch means that the user is not done yet.
  void _handlePointer(PointerEvent event) {
    if (event is PointerDownEvent) _leaving?.cancel();
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_handlePointer);
    _leaving?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _form,
    builder: (context, _) {
      final l10n = context.l10n;
      if (_form.isPicking) {
        return GhostButton(label: l10n.actionCancel, onPressed: _form.togglePicking);
      }
      final padField = _form.padField;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (padField != null) ...<Widget>[
            NumberPad(
              key: ValueKey<String>(padField.id),
              controller: _form.inputs.padOf(padField),
              deleteLabel: l10n.entryPadDelete,
              pointLabel: l10n.entryPadPoint,
              onSubmitted: () => unawaited(_save()),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Row(
            children: <Widget>[
              if (_form.canStartTimer && !_form.justSaved) ...<Widget>[
                Expanded(
                  child: GhostButton(
                    label: l10n.entryTimerStart,
                    icon: const GlyphIcon(Glyph.play, size: 15),
                    feedback: null,
                    onPressed: () => unawaited(
                      startTrackerTimer(context, trackerId: _form.tracker.id, openView: true),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.tileGap),
              ],
              Expanded(
                child: _form.justSaved
                    ? PrimaryButton(
                        label: l10n.actionDone,
                        icon: const GlyphIcon(Glyph.check, size: 16, color: AppColors.onWhite),
                        onPressed: _close,
                      )
                    : PrimaryButton(
                        label: _form.editing == null ? l10n.actionSave : l10n.entrySaveChanges,
                        onPressed: _form.canSave ? () => unawaited(_save()) : null,
                      ),
              ),
            ],
          ),
        ],
      );
    },
  );
}
