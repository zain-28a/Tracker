import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/agenda/appointment_details.dart';
import '../../domain/quick_add/quick_add_token.dart';
import '../../domain/tasks/tasks.dart';
import 'quick_add_draft.dart';
import 'token_text_controller.dart';

/// The state of the line in the add sheet, shared by its body and footer.
class QuickAddForm extends ChangeNotifier {
  /// Creates an empty form over [app].
  QuickAddForm(this.app) {
    text.addListener(_handleText);
  }

  /// The app's services.
  final AppServices app;

  /// The text field.
  final TokenTextController text = TokenTextController();

  /// The focus of the text field.
  final FocusNode focus = FocusNode();

  String _read = '';
  QuickAddKind _kind = QuickAddKind.task;
  Set<String> _dismissed = const <String>{};
  Set<QuickAddHalf> _otherHalf = const <QuickAddHalf>{};
  late QuickAddDraft _draft = _parse();

  /// Whether anything was typed: the rest of the sheet makes room then.
  bool get isActive => text.text.trim().isNotEmpty;

  /// What was understood.
  QuickAddDraft get draft => _draft;

  /// What the line is added as.
  QuickAddKind get kind => _kind;
  set kind(QuickAddKind value) {
    _kind = value;
    _update();
  }

  /// Leaves the words of [token] in the title.
  void dismiss(QuickAddToken token) {
    _dismissed = <String>{..._dismissed, token.dismissalKey};
    _update();
  }

  /// Switches the assumed half of the day of [moment], or back.
  void switchHalf(QuickAddHalf moment) {
    _otherHalf = _otherHalf.contains(moment)
        ? _otherHalf.difference(<QuickAddHalf>{moment})
        : <QuickAddHalf>{..._otherHalf, moment};
    _update();
  }

  /// The task to add, not stored yet.
  Task toTask() => _draft.toTask(app.tasks.tasks.draft(), today: app.today);

  /// The appointment to add, not stored yet. Without a day it is given the
  /// next full hour, for the editor to show.
  ({AppointmentDetails details, Recurrence? rule}) toAppointment() {
    final now = app.clock.now().toLocal();
    return (
      details: _draft.toAppointment(
        color: AppColors.trackerPalette.first.toARGB32(),
        fallback: DateTime(now.year, now.month, now.day, now.hour + 1),
      ),
      rule: _draft.calendarRule,
    );
  }

  QuickAddDraft _parse() => QuickAddDraft.read(
    text.text,
    kind: _kind,
    now: app.clock.now().toLocal(),
    rule: app.logicalDay,
    dismissed: _dismissed,
    otherHalf: _otherHalf,
  );

  void _handleText() {
    // Also called when only the cursor moves or the lights change.
    if (text.text == _read) return;
    _read = text.text;
    if (_read.trim().isEmpty) _dismissed = const <String>{};
    final (start, deadline) = (
      _draft.result.start?.minuteOfDay,
      _draft.result.deadline?.minuteOfDay,
    );
    _draft = _parse();
    // Another hour is another guess: the switch was about the old one.
    final now = _draft.result;
    _otherHalf = _otherHalf.difference(<QuickAddHalf>{
      if (now.start?.minuteOfDay != start) QuickAddHalf.start,
      if (now.deadline?.minuteOfDay != deadline) QuickAddHalf.deadline,
    });
    _update();
  }

  void _update() {
    _draft = _parse();
    text.tokens = _draft.result.tokens;
    notifyListeners();
  }

  @override
  void dispose() {
    text.dispose();
    focus.dispose();
    super.dispose();
  }
}
