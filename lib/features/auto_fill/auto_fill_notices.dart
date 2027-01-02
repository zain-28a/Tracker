import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/models.dart';
import '../../ui/controls/controls.dart';
import 'auto_fill_state.dart';
import 'auto_filler.dart';

/// Tiles about trackers that fill themselves: the offer to one that could,
/// and what is in the way of one that should. Nothing when all is well.
class AutoFillNotices extends StatefulWidget {
  /// On Today: about every tracker, each with a way to send it away.
  const AutoFillNotices({super.key}) : trackerId = null;

  /// On the page of one tracker, where a working link is shown as well.
  const AutoFillNotices.of(String this.trackerId, {super.key});

  /// The only tracker to speak of.
  final String? trackerId;

  @override
  State<AutoFillNotices> createState() => _AutoFillNoticesState();
}

class _AutoFillNoticesState extends State<AutoFillNotices> {
  late final AutoFiller _filler = AppScope.of(context).autoFill;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _filler.start();
    });
  }

  @override
  Widget build(BuildContext context) {
    final declined = AppScope.settingsOf(context).autoFillDeclined;
    final one = widget.trackerId;
    return ListenableBuilder(
      listenable: _filler,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final tracker in _filler.trackers)
            if (one == null ? !declined.contains(tracker.id) : tracker.id == one)
              if (_notice(context, tracker) case final notice?)
                Padding(
                  key: ValueKey<String>(tracker.id),
                  padding: const EdgeInsets.only(bottom: AppSpacing.tileGap),
                  child: DepthTile(child: notice),
                ),
        ],
      ),
    );
  }

  Widget? _notice(BuildContext context, Tracker tracker) {
    final l10n = context.l10n;
    if (_filler.suggestionFor(tracker) case final source?) {
      return _Notice(
        title: switch (source) {
          AutoFillSource.screenTime => l10n.autoFillOfferScreenTime(tracker.name),
          AutoFillSource.sleep => l10n.autoFillOfferSleep(tracker.name),
        },
        body: Text(autoFillPrivacy(l10n, source), style: AppText.meta),
        actions: <Widget>[
          GhostButton(
            compact: true,
            label: l10n.autoFillTurnOn,
            onPressed: () => unawaited(_filler.link(tracker, source)),
          ),
          if (widget.trackerId == null) _notNow(l10n, tracker),
        ],
      );
    }
    final source = tracker.autoFill;
    if (source == null) return null;
    final works = switch (_filler.statusOf(source)) {
      AutoFillStatus.off || AutoFillStatus.blocked || AutoFillStatus.empty => false,
      AutoFillStatus.unsupported || AutoFillStatus.checking || AutoFillStatus.ready => true,
    };
    final isFine = works && _filler.errorOf(source) == null;
    if (isFine && widget.trackerId == null) return null;
    return _Notice(
      title: isFine ? l10n.autoFillTitle : l10n.autoFillStopped(tracker.name),
      body: AutoFillState(source),
      actions: <Widget>[if (widget.trackerId == null) _notNow(l10n, tracker)],
    );
  }

  Widget _notNow(AppLocalizations l10n, Tracker tracker) => GhostButton(
    compact: true,
    label: l10n.autoFillNotNow,
    onPressed: () => unawaited(
      AppScope.of(context).settings
          .update((s) => s.copyWith(autoFillDeclined: <String>[...s.autoFillDeclined, tracker.id])),
    ),
  );
}

/// What linking a tracker to [source] means for the user's data.
String autoFillPrivacy(AppLocalizations l10n, AutoFillSource source) => switch (source) {
  AutoFillSource.screenTime => l10n.autoFillPrivacyScreenTime,
  AutoFillSource.sleep => l10n.autoFillPrivacySleep,
};

class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.body, required this.actions});

  final String title;
  final Widget body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Semantics(header: true, child: Text(title, style: AppText.rowTitle)),
      const SizedBox(height: AppSpacing.xs),
      body,
      if (actions.isNotEmpty) ...<Widget>[
        const SizedBox(height: AppSpacing.sm),
        Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: actions),
      ],
    ],
  );
}
