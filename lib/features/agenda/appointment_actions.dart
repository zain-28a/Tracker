import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../data/agenda/appointment_service.dart';
import '../../data/services/services.dart';
import '../../domain/agenda/appointment_details.dart';
import '../../domain/agenda/occurrence.dart';
import '../../domain/agenda/series_editor.dart';
import '../../domain/recurrence/recurrence.dart';
import '../../ui/controls/controls.dart';
import '../entry/entry_text.dart';
import '../planning/planning_text.dart';
import '../planning/scope_sheet.dart';

/// Creating, changing and deleting appointments, each with the toast that
/// takes it back.
///
/// An undo puts back the records as they were before its change, so it would
/// also wipe out any change made after it. Only the latest one can be undone.
class AppointmentActions {
  /// Creates the actions for the screen at [context], which must outlive the
  /// sheets opened from it.
  const AppointmentActions(this.context);

  /// The screen.
  final BuildContext context;

  static final Expando<UndoToken> _latest = Expando<UndoToken>('latest appointment change');

  /// Stores a new appointment. A weekly rule without weekdays gets that of its
  /// first day. Throws [AppointmentValidationException].
  Future<void> create(AppointmentDetails details, {Recurrence? recurrence}) async {
    final (toasts, l10n, service) = _surroundings();
    final text = PlanningText.of(context);
    final series = await service.create(details, recurrence: withWeekdays(recurrence, details));
    final title = EntryText.isolate(series.details.title);
    final day = series.details.time.firstDate;
    _offer(
      toasts,
      l10n,
      service,
      // Today shows it at once; any other day has to be named.
      day == text.today
          ? l10n.agendaAddedToast(title)
          : l10n.agendaAddedOnToast(text.day(day, inSentence: true), title),
      UndoToken(() => service.deleteSeries(series.id)),
    );
  }

  /// Gives [occurrence] the details [edited], asking how far the change goes
  /// when it repeats. [rule] is how it repeats after the edit. Returns whether
  /// it was saved: `false` when the user went back on it.
  ///
  /// Throws [AppointmentValidationException] and [RecordNotFoundException].
  Future<bool> edit(
    AppointmentOccurrence occurrence,
    AppointmentDetails edited, {
    required Recurrence? rule,
  }) async {
    final (toasts, l10n, service) = _surroundings();
    final ruleChanged = rule != occurrence.series.recurrence;
    final scope = await showScopeSheet(
      context,
      title: l10n.agendaChangeRepeating,
      scopes: SeriesEditor.scopesFor(occurrence.series, recurrenceChanged: ruleChanged),
    );
    if (scope == null) return false;
    final undo = ruleChanged
        ? await service.edit(
            occurrence,
            edited,
            scope: scope,
            recurrence: withWeekdays(rule, edited),
          )
        : await service.edit(occurrence, edited, scope: scope);
    _offer(
      toasts,
      l10n,
      service,
      l10n.agendaSavedToast(EntryText.isolate(edited.title.trim())),
      undo,
    );
    return true;
  }

  /// Deletes [occurrence], asking how far when it repeats.
  Future<void> delete(AppointmentOccurrence occurrence) async {
    final (toasts, l10n, service) = _surroundings();
    final scope = await showScopeSheet(
      context,
      title: l10n.agendaDeleteRepeating,
      scopes: SeriesEditor.scopesFor(occurrence.series),
    );
    if (scope == null) return;
    try {
      final undo = await service.delete(occurrence, scope: scope);
      _offer(
        toasts,
        l10n,
        service,
        l10n.agendaDeletedToast(EntryText.isolate(occurrence.details.title)),
        undo,
      );
    } on RecordNotFoundException {
      // Gone already: what was asked for.
    }
  }

  /// [rule] with its weekdays spelled out, so that it does not depend on the
  /// day it is counted from.
  static Recurrence? withWeekdays(Recurrence? rule, AppointmentDetails details) =>
      rule != null && rule.unit == RecurrenceUnit.week && rule.weekdays.isEmpty
      ? rule.copyWith(weekdays: <int>{details.time.firstDate.weekday})
      : rule;

  (UndoToastHostState, AppLocalizations, AppointmentService) _surroundings() =>
      (UndoToastHost.of(context), context.l10n, AppScope.of(context).appointments);

  static void _offer(
    UndoToastHostState toasts,
    AppLocalizations l10n,
    AppointmentService service,
    String message,
    UndoToken undo,
  ) {
    _latest[service] = undo;
    toasts.show(
      UndoToastData(
        message: message,
        undoLabel: l10n.actionUndo,
        onUndo: () {
          if (identical(_latest[service], undo)) unawaited(undo.undo());
        },
      ),
    );
  }
}
