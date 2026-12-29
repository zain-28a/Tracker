import 'dart:math' as math;

import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';

import '../../../../../core/l10n/l10n.dart';
import '../../../../../core/motion/app_springs.dart';
import '../../../../../core/motion/motion_policy.dart';
import '../../../../../core/theme/app_metrics.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../ui/controls/controls.dart';
import '../../../icons/icon_catalog.g.dart';
import '../../../icons/icon_entry.dart';
import '../../../icons/icon_search.dart';
import '../../../icons/tracker_mark.dart';
import 'mark_cell.dart';
import 'mark_grid.dart';

/// The drawn icons: a search in both languages, a way to each group, and the
/// icons in their groups after the suggested and the recent ones.
class IconBrowser extends StatefulWidget {
  /// Creates the browser.
  const IconBrowser({
    super.key,
    required this.selected,
    required this.color,
    required this.trackerName,
    required this.recent,
    required this.onChosen,
  });

  /// The tracker's mark now.
  final TrackerMark selected;

  /// The tracker's colour.
  final Color color;

  /// What the suggestions go by.
  final String trackerName;

  /// The marks used lately.
  final List<String> recent;

  /// Chooses a mark.
  final ValueChanged<TrackerMark> onChosen;

  @override
  State<IconBrowser> createState() => _IconBrowserState();
}

class _IconBrowserState extends State<IconBrowser> {
  static final Map<IconGroup, List<IconEntry>> _groups = <IconGroup, List<IconEntry>>{
    for (final group in IconGroup.values)
      group: <IconEntry>[
        for (final entry in iconCatalog)
          if (entry.group == group) entry,
      ],
  };

  final TextEditingController _query = TextEditingController();
  final ScrollController _chips = ScrollController();
  final Map<IconGroup, GlobalKey> _chipKeys = <IconGroup, GlobalKey>{
    for (final group in IconGroup.values) group: GlobalKey(),
  };
  late final List<IconEntry> _suggested = IconSearch.suggest(widget.trackerName);
  late bool _outline = switch (widget.selected) {
    IconMark(:final outline) => outline,
    _ => false,
  };

  /// The group at the top of the list.
  IconGroup? _current;

  /// The group being travelled to, whose chip is lit until it is reached.
  IconGroup? _heading;

  @override
  void dispose() {
    _query.dispose();
    _chips.dispose();
    super.dispose();
  }

  void _setOutline(bool outline) {
    setState(() => _outline = outline);
    // The chosen icon changes with the rest, so the tile shows the form.
    if (widget.selected case IconMark(:final entry)) {
      widget.onChosen(IconMark(entry, outline: outline));
    }
  }

  MarkSection _section(
    String? title,
    List<TrackerMark> marks, {
    String place = 'icon',
    required String language,
  }) => MarkSection(
    title: title,
    count: marks.length,
    cell: (context, index) {
      final mark = marks[index];
      return MarkCell(
        key: ValueKey<String>('$place-${mark is IconMark ? mark.entry.key : mark.key}'),
        mark: mark,
        label: switch (mark) {
          IconMark(:final entry) => entry.name(language),
          EmojiMark(:final emoji) => emoji,
          LettersMark(:final letters) => letters,
        },
        color: widget.color,
        selected: mark == widget.selected,
        onPressed: () => widget.onChosen(mark),
      );
    },
  );

  List<TrackerMark> _marks(List<IconEntry> entries) => <TrackerMark>[
    for (final entry in entries) IconMark(entry, outline: _outline),
  ];

  /// How many sections lie before the first group.
  int get _leading => (_suggested.isEmpty ? 0 : 1) + (widget.recent.isEmpty ? 0 : 1);

  List<MarkSection> _sections(AppLocalizations l10n, int columns) {
    final language = l10n.localeName;
    return <MarkSection>[
      if (_suggested.isNotEmpty)
        _section(
          l10n.editorIconSuggested,
          _marks(_suggested),
          place: 'suggested',
          language: language,
        ),
      if (widget.recent.isNotEmpty)
        _section(
          l10n.editorIconRecent,
          // One row: they are a shortcut, not a history.
          widget.recent.take(columns).map(TrackerMark.parse).toSet().toList(),
          place: 'recent',
          language: language,
        ),
      for (final MapEntry(:key, :value) in _groups.entries)
        _section(l10n.editorIconGroup(key.name), _marks(value), language: language),
    ];
  }

  void _goTo(IconGroup group, List<MarkSection> sections, int columns) {
    final position = PrimaryScrollController.of(context).position;
    final offset = math.min(
      MarkGrid.offsetOf(sections, _leading + group.index, columns),
      position.maxScrollExtent,
    );
    _light(group);
    if (!MotionPolicy.of(context).allowsSpatial) {
      position.jumpTo(offset);
      return;
    }
    // From far away only the last stretch is travelled.
    const reach = 700.0;
    final distance = offset - position.pixels;
    if (distance.abs() > reach) position.jumpTo(offset - reach * distance.sign);
    _heading = group;
    position
        .animateTo(offset, duration: AppDurations.page, curve: Curves.easeOutCubic)
        .whenComplete(() => _heading = null);
  }

  bool _onScroll(ScrollNotification scroll, List<MarkSection> sections, int columns) {
    if (scroll.metrics.axis != Axis.vertical || _heading != null) return false;
    IconGroup? current;
    for (final group in IconGroup.values) {
      final top = MarkGrid.offsetOf(sections, _leading + group.index, columns);
      if (top > scroll.metrics.pixels + MarkGrid.headingHeight / 2) break;
      current = group;
    }
    if (current != _current) _light(current);
    return false;
  }

  /// Lights the chip of [group] and brings it into view.
  void _light(IconGroup? group) {
    setState(() => _current = group);
    final chip = _chipKeys[group]?.currentContext;
    if (chip == null) return;
    Scrollable.ensureVisible(
      chip,
      alignment: 0.5,
      duration: MotionPolicy.of(context).allowsSpatial ? AppDurations.page : Duration.zero,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = MarkGrid.columnsFor(constraints.maxWidth);
        final searching = _query.text.trim().isNotEmpty;
        final found = searching ? IconSearch.find(_query.text) : const <IconEntry>[];
        final sections = searching
            ? <MarkSection>[_section(null, _marks(found), language: l10n.localeName)]
            : _sections(l10n, columns);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFieldWell(
                    semanticLabel: l10n.editorIconSearch,
                    hint: l10n.editorIconSearch,
                    controller: _query,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                AppChip(
                  label: l10n.editorIconOutline,
                  selected: _outline,
                  onPressed: () => _setOutline(!_outline),
                ),
              ],
            ),
            if (!searching)
              SingleChildScrollView(
                controller: _chips,
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                child: Row(
                  children: <Widget>[
                    for (final group in IconGroup.values)
                      Padding(
                        key: _chipKeys[group],
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: AppChip(
                          label: l10n.editorIconGroup(group.name),
                          selected: group == _current,
                          onPressed: () => _goTo(group, sections, columns),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: searching && found.isEmpty
                  ? const _NothingFound()
                  : ClipRect(
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (scroll) =>
                            !searching && _onScroll(scroll, sections, columns),
                        child: MarkGrid(sections: sections, columns: columns),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _NothingFound extends StatelessWidget {
  const _NothingFound();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xxl),
    child: Semantics(
      liveRegion: true,
      child: Column(
        children: <Widget>[
          Text(
            context.l10n.editorIconNoResults,
            style: AppText.rowTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.l10n.editorIconNoResultsHint,
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
