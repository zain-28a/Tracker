import 'package:flutter/widgets.dart';

import '../../../../../app/app_scope.dart';
import '../../../../../core/l10n/l10n.dart';
import '../../../../../core/theme/app_metrics.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../ui/controls/controls.dart';
import '../../../../../ui/sheets/app_sheet.dart';
import '../../../icons/tracker_mark.dart';
import '../../../tracker_badge.dart';
import '../../editor_controller.dart';
import 'emoji_tab.dart';
import 'icon_browser.dart';
import 'letters_tab.dart';

/// Opens the icon picker. The tracker takes each icon as it is tapped, and
/// shows it on its own tile at the top; closing the sheet in any way keeps it.
Future<void> showIconSheet(BuildContext context, EditorController controller) async {
  final settings = AppScope.of(context).settings;
  final before = controller.tracker.icon;
  await showAppSheet<void>(
    context,
    title: context.l10n.editorIconTitle,
    barrierLabel: context.l10n.actionClose,
    detents: const <SheetDetent>{SheetDetent.full},
    ownScroll: true,
    builder: (context) => _IconPicker(controller: controller, recent: settings.value.recentIcons),
  );
  final after = controller.tracker.icon;
  if (after != before) await settings.update((s) => s.withRecentIcon(after));
}

enum _Tab { icons, emoji, letters }

class _IconPicker extends StatefulWidget {
  const _IconPicker({required this.controller, required this.recent});

  final EditorController controller;

  /// As it was when the sheet opened: the row must not move under the finger.
  final List<String> recent;

  @override
  State<_IconPicker> createState() => _IconPickerState();
}

class _IconPickerState extends State<_IconPicker> {
  late _Tab _tab = switch (TrackerMark.parse(widget.controller.tracker.icon)) {
    IconMark() => _Tab.icons,
    EmojiMark() => _Tab.emoji,
    LettersMark() => _Tab.letters,
  };

  void _choose(TrackerMark mark) => widget.controller.edit((t) => t.copyWith(icon: mark.key));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final tracker = widget.controller.tracker;
        final color = Color(tracker.color);
        final selected = TrackerMark.parse(tracker.icon);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Preview(name: tracker.name, iconKey: tracker.icon, color: color),
            const SizedBox(height: AppSpacing.md),
            SegmentedControl<_Tab>(
              segments: <Segment<_Tab>>[
                Segment<_Tab>(value: _Tab.icons, label: l10n.editorIconTabIcons),
                Segment<_Tab>(value: _Tab.emoji, label: l10n.editorIconTabEmoji),
                Segment<_Tab>(value: _Tab.letters, label: l10n.editorIconTabLetters),
              ],
              selected: _tab,
              onChanged: (tab) => setState(() => _tab = tab),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: switch (_tab) {
                _Tab.icons => IconBrowser(
                  selected: selected,
                  color: color,
                  trackerName: tracker.name,
                  recent: widget.recent,
                  onChosen: _choose,
                ),
                _Tab.emoji => EmojiTab(selected: selected, color: color, onChosen: _choose),
                _Tab.letters => LettersTab(
                  selected: selected,
                  color: color,
                  trackerName: tracker.name,
                  onChosen: _choose,
                ),
              },
            ),
          ],
        );
      },
    );
  }
}

/// The tracker as its row will look.
class _Preview extends StatelessWidget {
  const _Preview({required this.name, required this.iconKey, required this.color});

  final String name;
  final String iconKey;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mark = TrackerMark.parse(iconKey);
    final language = Localizations.localeOf(context).languageCode;
    return DepthTile(
      hero: true,
      child: Row(
        children: <Widget>[
          TrackerBadge(iconKey: iconKey, color: color, size: 52),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  name.trim().isEmpty ? l10n.editorNameLabel : name.trim(),
                  style: name.trim().isEmpty
                      ? AppText.rowTitle.copyWith(color: AppText.meta.color)
                      : AppText.rowTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  switch (mark) {
                    IconMark(:final entry) => entry.name(language),
                    EmojiMark() => l10n.editorIconTabEmoji,
                    LettersMark() => l10n.editorIconTabLetters,
                  },
                  style: AppText.meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          PrimaryButton.compact(
            label: l10n.actionDone,
            inScroller: false,
            onPressed: () => AppSheetController.of(context).close(),
          ),
        ],
      ),
    );
  }
}
