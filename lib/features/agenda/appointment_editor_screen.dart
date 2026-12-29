import 'dart:async';

import 'package:flutter/services.dart' show TextCapitalization, TextInputAction;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/time/logical_day.dart';
import '../../data/agenda/appointment_service.dart';
import '../../data/services/services.dart';
import '../../domain/agenda/appointment_details.dart';
import '../../domain/agenda/appointment_time.dart';
import '../../domain/agenda/occurrence.dart';
import '../../domain/agenda/wall_date_time.dart';
import '../../domain/recurrence/recurrence.dart';
import '../../domain/reminders/reminder_times.dart';
import '../../domain/tasks/task_date.dart';
import '../../ui/controls/controls.dart';
import '../planning/date_sheet.dart';
import '../planning/form_page.dart';
import '../planning/palette_row.dart';
import '../planning/planning_text.dart';
import '../planning/recurrence_sheet.dart';
import '../reminders/reminder_row.dart';
import '../trackers/editor/widgets/editor_section.dart';
import 'appointment_actions.dart';
import 'appointment_text.dart';

/// What the form holds.
typedef AppointmentDraft = ({AppointmentDetails details, Recurrence? rule});

/// Creates an appointment, or edits [occurrence]. Push it with `pushPage`.
///
/// Leaving with unsaved changes never asks and never blocks the way back: the
/// changes go, and a toast brings the whole form back.
class AppointmentEditorScreen extends StatefulWidget {
  /// Creates the editor. [draft] is what the form opens with; by default the
  /// occurrence, or an hour from the next full one.
  const AppointmentEditorScreen({super.key, this.occurrence, this.draft});

  /// The appointment to edit, or `null` for a new one.
  final AppointmentOccurrence? occurrence;

  /// Values already filled in.
  final AppointmentDraft? draft;

  @override
  State<AppointmentEditorScreen> createState() => _AppointmentEditorScreenState();
}

class _AppointmentEditorScreenState extends State<AppointmentEditorScreen> {
  late final AppServices _app = AppScope.of(context);
  late final AppointmentDraft _baseline = _blank();
  late AppointmentDetails _details = (widget.draft ?? _baseline).details;
  late Recurrence? _rule = (widget.draft ?? _baseline).rule;

  /// The hours to return to when "All day" is turned off again.
  TimedSpan? _hours;

  late final TextEditingController _title = TextEditingController(text: _details.title);
  late final TextEditingController _place = TextEditingController(text: _details.place);
  late final TextEditingController _note = TextEditingController(text: _details.note);
  final RejectSignal _rejected = RejectSignal();
  Set<AppointmentIssue> _issues = const <AppointmentIssue>{};
  String? _failure;
  bool _saving = false;

  static const int _usualLength = 60;

  AppointmentDraft _blank() {
    if (widget.occurrence case final occurrence?) {
      return (details: occurrence.details, rule: occurrence.series.recurrence);
    }
    final now = _app.clock.now().toLocal();
    final next = DateTime(now.year, now.month, now.day, now.hour + 1);
    return (
      details: AppointmentDetails(
        title: '',
        time: TimedSpan.lasting(WallDateTime.of(next), _usualLength),
        color: AppColors.trackerPalette.first.toARGB32(),
      ),
      rule: null,
    );
  }

  bool get _isNew => widget.occurrence == null;

  bool get _isDirty => _details != _baseline.details || _rule != _baseline.rule;

  @override
  void initState() {
    super.initState();
    dismissToastOnOpen(context);
  }

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _note.dispose();
    _rejected.dispose();
    super.dispose();
  }

  void _edit(AppointmentDetails details) => setState(() {
    _details = details;
    if (_issues.isNotEmpty) _issues = details.validate();
  });

  /// Sets when it is. A new one that repeats weekly on its own day takes the
  /// rule along; for a stored one the service moves the pattern as far as the
  /// user then says.
  void _setTime(AppointmentTime time) {
    final from = _details.time.firstDate.weekday;
    final to = time.firstDate.weekday;
    final days = _rule?.weekdays;
    if (_isNew && from != to && days != null && days.length == 1 && days.single == from) {
      _rule = _rule!.copyWith(weekdays: <int>{to});
    }
    final losesHours = time.isAllDay && !_details.time.isAllDay;
    _edit(
      _details.copyWith(
        time: time,
        reminders: losesHours ? ReminderTimes.forWholeDay(_details.reminders) : null,
      ),
    );
  }

  void _setAllDay(bool allDay) {
    final time = _details.time;
    if (allDay) {
      if (time is TimedSpan) _hours = time;
      _setTime(AllDaySpan(time.firstDate, time.lastDate));
    } else {
      _setTime((_hours ?? _defaultHours()).startingOn(time.firstDate));
    }
  }

  TimedSpan _defaultHours() =>
      TimedSpan.lasting(WallDateTime.at(_details.time.firstDate, 9), _usualLength);

  /// Moves the start; the length stays as it is.
  Future<void> _askStart() async {
    final time = _details.time;
    final choice = await _askDate(
      context.l10n.agendaStarts,
      time.firstDate,
      time is TimedSpan ? time.start.minute : null,
    );
    if (choice == null || !mounted) return;
    final minutes = choice.minutes;
    if (minutes == null) {
      if (time is TimedSpan) _hours = time;
      _setTime(AllDaySpan(choice.date, choice.date.addDays(time.spanDays)));
      return;
    }
    final length = time is TimedSpan ? time.minutes : (_hours ?? _defaultHours()).minutes;
    _setTime(TimedSpan.lasting(WallDateTime(choice.date, minutes), length < 0 ? 0 : length));
  }

  Future<void> _askEnd() async {
    final time = _details.time;
    final choice = await _askDate(
      context.l10n.agendaEnds,
      time.lastDate,
      time is TimedSpan ? time.end.minute : null,
      first: time.firstDate,
      allowsTime: time is TimedSpan,
    );
    if (choice == null || !mounted) return;
    _setTime(switch (time) {
      TimedSpan(:final start) => TimedSpan(
        start,
        WallDateTime(choice.date, choice.minutes ?? start.minute),
      ),
      AllDaySpan(:final firstDate) => AllDaySpan(firstDate, choice.date),
    });
  }

  Future<TaskDate?> _askDate(
    String title,
    LogicalDate date,
    int? minutes, {
    LogicalDate? first,
    bool allowsTime = true,
  }) async => (await showDateSheet(
    context,
    title: title,
    value: TaskDate(date, minutes: minutes),
    allowsNone: false,
    allowsTime: allowsTime,
    calendarDays: true,
    first: first,
  ))?.date;

  Future<void> _askRecurrence() async {
    final choice = await showRecurrenceSheet(context, value: _rule, start: _details.time.firstDate);
    if (choice == null || !mounted) return;
    setState(() {
      _rule = choice.recurrence;
      _issues = _issues.difference(<AppointmentIssue>{AppointmentIssue.neverHappens});
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final navigator = Navigator.of(context);
    if (!_isNew && !_isDirty) return navigator.pop();
    final issues = _details.validate();
    if (issues.isNotEmpty) return _refuse(issues: issues);
    _saving = true;
    FocusScope.of(context).unfocus();
    final l10n = context.l10n;
    final actions = AppointmentActions(context);
    try {
      if (widget.occurrence case final occurrence?) {
        if (!await actions.edit(occurrence, _details, rule: _rule)) return;
      } else {
        await actions.create(_details, recurrence: _rule);
      }
      _app.feedback.play(FeedbackToken.success);
      if (mounted) navigator.pop();
    } on AppointmentValidationException catch (error) {
      _refuse(issues: error.issues);
    } on RecordNotFoundException {
      _refuse(failure: l10n.agendaGone);
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack, library: 'disciline agenda'),
      );
      _refuse(failure: l10n.agendaSaveFailed);
    } finally {
      _saving = false;
    }
  }

  void _refuse({Set<AppointmentIssue> issues = const <AppointmentIssue>{}, String? failure}) {
    if (!mounted) return;
    _app.feedback.play(FeedbackToken.error);
    setState(() {
      _issues = issues;
      _failure = failure;
    });
    _rejected.reject();
  }

  Future<void> _delete() async {
    if (_saving) return;
    _saving = true;
    final navigator = Navigator.of(context);
    navigator.pop();
    // The navigator's overlay outlives this page and sees every scope.
    await AppointmentActions(navigator.overlay!.context).delete(widget.occurrence!);
  }

  void _handlePop(bool didPop, Object? result) {
    if (!didPop || _saving || !_isDirty) return;
    final navigator = Navigator.of(context);
    final occurrence = widget.occurrence;
    final draft = (details: _details, rule: _rule);
    UndoToastHost.of(context).show(
      UndoToastData(
        message: context.l10n.editorDiscarded,
        undoLabel: context.l10n.actionUndo,
        onUndo: () {
          if (!navigator.mounted) return;
          unawaited(
            pushPage<void>(
              navigator,
              (_) => AppointmentEditorScreen(occurrence: occurrence, draft: draft),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope<Object?>(
      onPopInvokedWithResult: _handlePop,
      child: FormPage(
        title: _isNew ? l10n.agendaNew : l10n.agendaEdit,
        onSave: _save,
        rejected: _rejected,
        error: _failure,
        main: <Widget>[_what(context), _when(context)],
        side: <Widget>[
          _more(context),
          if (!_isNew) GhostButton(label: l10n.agendaDelete, onPressed: _delete),
        ],
      ),
    );
  }

  Widget _what(BuildContext context) {
    final l10n = context.l10n;
    return EditorSection(
      hero: true,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.tilePadding),
        child: Column(
          children: <Widget>[
            TextFieldWell(
              controller: _title,
              semanticLabel: l10n.agendaTitle,
              hint: l10n.agendaTitleHint,
              autofocus: _isNew && _details.title.isEmpty,
              maxLength: 300,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              errorText: _issues.contains(AppointmentIssue.missingTitle)
                  ? l10n.agendaTitleMissing
                  : null,
              onChanged: (title) => _edit(_details.copyWith(title: title)),
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
            ),
            const SizedBox(height: AppSpacing.sm),
            PaletteRow(
              color: Color(_details.color),
              onChanged: (color) => _edit(_details.copyWith(color: color.toARGB32())),
            ),
          ],
        ),
      ),
    );
  }

  /// Says when a repetition does not fall on the chosen day, so that its first
  /// appointment is a later one.
  String? _firstNote(PlanningText text) {
    final rule = _rule;
    if (rule == null || !_isNew) return null;
    final start = _details.time.firstDate;
    final first = rule.next(start, start.previous);
    return first == null || first == start ? null : text.l10n.agendaFirstOn(text.fullDay(first));
  }

  Widget _when(BuildContext context) {
    final l10n = context.l10n;
    final text = PlanningText.of(context);
    final time = _details.time;
    final issue = _issues.difference(const <AppointmentIssue>{
      AppointmentIssue.missingTitle,
    }).firstOrNull;
    String moment(LogicalDate date, int? minutes) => minutes == null
        ? text.day(date)
        : l10n.planningDayAndTime(text.day(date), text.time(minutes));
    return EditorSection(
      title: l10n.agendaWhen,
      error: issue == null ? _firstNote(text) : text.appointmentIssue(issue),
      child: FormRows(
        children: <Widget>[
          GroupedRow(
            title: l10n.agendaAllDay,
            trailing: AppToggle(
              value: time.isAllDay,
              semanticLabel: l10n.agendaAllDay,
              onChanged: _setAllDay,
            ),
          ),
          GroupedRow(
            title: l10n.agendaStarts,
            value: moment(time.firstDate, time is TimedSpan ? time.start.minute : null),
            showChevron: true,
            onPressed: () => unawaited(_askStart()),
          ),
          GroupedRow(
            title: l10n.agendaEnds,
            value: moment(time.lastDate, time is TimedSpan ? time.end.minute : null),
            showChevron: true,
            onPressed: () => unawaited(_askEnd()),
          ),
          GroupedRow(
            title: l10n.planningRepeat,
            subtitle: _rule == null ? null : text.recurrence(_rule!),
            value: _rule == null ? l10n.planningRepeatNever : null,
            showChevron: true,
            onPressed: () => unawaited(_askRecurrence()),
          ),
          if (_app.reminders.isSupported)
            ReminderRow(
              reminders: _details.reminders,
              when: moment(time.firstDate, time is TimedSpan ? time.start.minute : null),
              wholeDay: time.isAllDay,
              onChanged: (reminders) => _edit(_details.copyWith(reminders: reminders)),
            ),
        ],
      ),
    );
  }

  Widget _more(BuildContext context) {
    final l10n = context.l10n;
    return EditorSection(
      title: l10n.agendaDetails,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.tilePadding),
        child: Column(
          children: <Widget>[
            TextFieldWell(
              controller: _place,
              semanticLabel: l10n.agendaPlace,
              hint: l10n.agendaPlace,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onChanged: (place) => _edit(_details.copyWith(place: place)),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFieldWell(
              controller: _note,
              semanticLabel: l10n.agendaNote,
              hint: l10n.agendaNote,
              minLines: 2,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (note) => _edit(_details.copyWith(note: note)),
            ),
          ],
        ),
      ),
    );
  }
}
