import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/reminders/reminder_times.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import '../entry/entry_text.dart';
import 'reminder_text.dart';

/// The row of a form that shows the chosen reminders and opens the choice.
///
/// Permission to show notifications is asked for when the first reminder is
/// chosen, and only then. Leave the row out where `ReminderGateway.isSupported`
/// says no.
class ReminderRow extends StatefulWidget {
  /// Creates the row.
  const ReminderRow({
    super.key,
    required this.reminders,
    required this.when,
    required this.wholeDay,
    required this.onChanged,
  });

  /// The chosen reminders, in minutes before.
  final List<int> reminders;

  /// What they count back from, in words.
  final String when;

  /// Whether that has no time of day.
  final bool wholeDay;

  /// Called with the new choice.
  final ValueChanged<List<int>> onChanged;

  @override
  State<ReminderRow> createState() => _ReminderRowState();
}

class _ReminderRowState extends State<ReminderRow> {
  late final AppServices _app = AppScope.of(context);
  late final AppLifecycleListener _lifecycle;

  /// Whether the device shows them; not known at first.
  bool _allowed = true;

  @override
  void initState() {
    super.initState();
    // The user may come back from the settings of the device.
    _lifecycle = AppLifecycleListener(onResume: _readPermission);
    unawaited(_readPermission());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _readPermission() async => _setAllowed(await _app.reminders.isAllowed());

  void _setAllowed(bool allowed) {
    if (mounted && allowed != _allowed) setState(() => _allowed = allowed);
  }

  Future<void> _choose() async {
    final chosen = await showReminderSheet(
      context,
      value: widget.reminders,
      when: widget.when,
      wholeDay: widget.wholeDay,
    );
    if (chosen == null || !mounted) return;
    widget.onChanged(chosen);
    if (chosen.isEmpty) return;
    final gateway = _app.reminders;
    _setAllowed(await gateway.isAllowed() || await gateway.askPermission());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reminders = widget.reminders;
    final text = ReminderText(EntryText.of(context));
    final chosen = <String>[
      for (final minutes in reminders) text.choice(minutes, wholeDay: widget.wholeDay),
    ].join(l10n.localeName == 'ar' ? '، ' : ', ');
    return GroupedRow(
      title: l10n.remindersTitle,
      subtitle: reminders.isEmpty
          ? null
          : _allowed
          ? chosen
          : '$chosen\n${l10n.remindersOff}',
      value: reminders.isEmpty ? l10n.remindersNone : null,
      showChevron: true,
      onPressed: () => unawaited(_choose()),
    );
  }
}

/// Asks when to be reminded of something at [when]. Several answers may be
/// chosen. Completes with `null` when the sheet is closed without "Done".
Future<List<int>?> showReminderSheet(
  BuildContext context, {
  required List<int> value,
  required String when,
  required bool wholeDay,
}) {
  final l10n = context.l10n;
  final choice = ValueNotifier<Set<int>>(value.toSet());
  // Also what is set but not on the list, such as from before the time went.
  final offered = ReminderTimes.normalise(<int>[
    ...wholeDay ? ReminderTimes.wholeDayChoices : ReminderTimes.timedChoices,
    ...value,
  ]);
  return showAppSheet<List<int>>(
    context,
    title: l10n.remindersTitle,
    barrierLabel: l10n.actionClose,
    builder: (_) => ValueListenableBuilder<Set<int>>(
      valueListenable: choice,
      builder: (context, chosen, _) {
        final text = ReminderText(EntryText.of(context));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(when, style: AppText.body),
            const SizedBox(height: AppSpacing.md),
            GroupedList(
              children: <Widget>[
                for (final minutes in offered)
                  GroupedRow(
                    title: text.choice(minutes, wholeDay: wholeDay),
                    selected: chosen.contains(minutes),
                    trailing: SizedBox.square(
                      dimension: 20,
                      child: chosen.contains(minutes)
                          ? const Center(child: GlyphIcon(Glyph.check, size: 13))
                          : null,
                    ),
                    onPressed: () => choice.value = chosen.contains(minutes)
                        ? chosen.difference(<int>{minutes})
                        : <int>{...chosen, minutes},
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        );
      },
    ),
    footer: (sheet) => Row(
      children: <Widget>[
        if (value.isNotEmpty) ...<Widget>[
          Expanded(
            child: GhostButton(
              label: l10n.remindersNone,
              onPressed: () => AppSheetController.of(sheet).close(const <int>[]),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(
          child: PrimaryButton(
            label: l10n.actionDone,
            onPressed: () =>
                AppSheetController.of(sheet).close(ReminderTimes.normalise(choice.value)),
          ),
        ),
      ],
    ),
  );
}
