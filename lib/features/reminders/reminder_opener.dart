import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../domain/reminders/reminder.dart';
import '../agenda/appointment_editor_screen.dart';
import '../tasks/editor/task_editor_screen.dart';
import 'reminder_gateway.dart';

/// Opens the task or appointment of a tapped reminder over whatever is on the
/// screen, so that a form that is being filled in is still there on the way
/// back. It stands below the app's navigator.
class ReminderOpener extends StatefulWidget {
  /// Wraps [child], the first screen.
  const ReminderOpener({super.key, required this.child});

  /// The first screen.
  final Widget child;

  @override
  State<ReminderOpener> createState() => _ReminderOpenerState();
}

class _ReminderOpenerState extends State<ReminderOpener> {
  late final AppServices _services = AppScope.of(context);

  ReminderGateway get _reminders => _services.reminders;

  @override
  void initState() {
    super.initState();
    _reminders.tapped.addListener(_open);
    // The one that started the app was tapped before there was a screen.
    if (_reminders.tapped.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _open());
    }
  }

  @override
  void dispose() {
    _reminders.tapped.removeListener(_open);
    super.dispose();
  }

  Future<void> _open() async {
    final payload = _reminders.tapped.value;
    if (payload == null || !mounted) return;
    _reminders.tapped.value = null;
    final navigator = Navigator.of(context);
    final Widget page;
    switch (ReminderSubject.decode(payload)) {
      case TaskSubject(:final id):
        page = TaskEditorScreen(taskId: id);
      case AppointmentSubject(:final seriesId, :final date):
        final agenda = await _services.appointments.watchAgenda().first;
        final occurrence = agenda.occurrence(seriesId, date);
        // Deleted since: there is nothing to open.
        if (occurrence == null) return;
        page = AppointmentEditorScreen(occurrence: occurrence);
      case null:
        return;
    }
    if (navigator.mounted) unawaited(pushPage<void>(navigator, (_) => page));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
