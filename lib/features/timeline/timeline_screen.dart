import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/accessibility/screen_reader.dart';
import '../../core/direction.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_metrics.dart';
import '../../ui/controls/controls.dart';
import '../../ui/timeline/timeline.dart';
import '../shell/shell_destinations.dart';
import '../shell/shell_metrics.dart';
import '../shell/shell_scope.dart';
import 'timeline_actions.dart';
import 'timeline_model.dart';
import 'timeline_rows.dart';
import 'timeline_source.dart';
import 'timeline_words.dart';
import 'widgets/agenda_list.dart';
import 'widgets/item_card.dart';
import 'widgets/level_bar.dart';

/// The Timeline tab: the thread above, and below it a slab with the level of
/// zoom and either the list of what is on the thread or the card of what was
/// chosen there.
///
/// On a wide screen the list and the card stand side by side; on a low one the
/// slab stands beside the thread. For a screen reader the list is everything.
class TimelineScreen extends StatefulWidget {
  /// Creates the screen.
  const TimelineScreen({super.key});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> with SingleTickerProviderStateMixin {
  late final AppServices _app = AppScope.of(context);
  late final TimelineSource _source = TimelineSource(_app);
  late final TimelineActions _actions = TimelineActions(context, _source);
  final TimelineController _controller = TimelineController();
  final GlobalKey<AgendaListState> _list = GlobalKey<AgendaListState>();

  /// How far the card has come up, 0 to 1.
  late final SpringController _card = SpringController(vsync: this, spring: AppSprings.smooth);

  late TimelineWords _words;
  late TimelineStrings _strings;
  TimelineModel _model = TimelineModel.empty;
  AgendaRows _rows = AgendaRows.none;
  bool _isReady = false;
  Timer? _change;

  /// The members of a group that no zoom can part.
  List<String> _group = const <String>[];

  /// The last thing the card showed; it stays while the card leaves.
  Widget? _shown;

  @override
  void initState() {
    super.initState();
    _source.addListener(_read);
    _source.day.addListener(_write);
    _controller
      ..addListener(_onChoice)
      ..moves.addListener(_cover);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _write();
  }

  @override
  void dispose() {
    _change?.cancel();
    _source.day.removeListener(_write);
    _source.dispose();
    _controller.dispose();
    _card.dispose();
    super.dispose();
  }

  /// Days near today are written by name, so a new day needs new words.
  void _write() {
    _words = TimelineWords.of(context);
    _strings = _words.strings((id) => _model[id]);
    if (_isReady) setState(() {});
  }

  void _read() {
    final model = _source.model;
    if (model == null) return;
    setState(() {
      _model = model;
      _isReady = true;
      _sort();
    });
    final selected = _controller.selectedId;
    if (selected != null && model[selected] == null) _controller.select(null);
  }

  /// Puts the rows in order, now and whenever a task becomes overdue.
  void _sort() {
    final now = _app.clock.now().toLocal();
    _rows = AgendaRows(_model.data, now, _source.day.rule);
    _change?.cancel();
    final next = _rows.nextChangeMs - now.millisecondsSinceEpoch;
    if (next.isFinite && next < const Duration(days: 2).inMilliseconds) {
      _change = Timer(Duration(milliseconds: math.max(1000, next.ceil() + 50)), () {
        if (mounted) setState(_sort);
      });
    }
  }

  void _cover() {
    if (_controller.visibleRange case (final first, final last)) _source.cover(first, last);
  }

  bool get _hasChoice =>
      _controller.selectedId != null || _controller.opening != null || _group.isNotEmpty;

  void _onChoice() {
    if (_controller.selectedId != null || _controller.opening != null) _group = const <String>[];
    final target = _hasChoice ? 1.0 : 0.0;
    if (_card.target != target) _card.animateTo(target, policy: MotionPolicy.of(context));
    setState(() {});
  }

  void _close() {
    _group = const <String>[];
    _controller.select(null);
    _onChoice();
  }

  void _showGroup(List<String> ids) {
    _controller.select(null);
    _group = ids;
    _onChoice();
  }

  /// Chosen in the list: the thread goes there if it is not on it.
  void _choose(String id) {
    _list.currentState?.yieldLead();
    final range = _controller.visibleRange;
    final row = _rows.rows.where((row) => row.id == id && row.kind == AgendaRowKind.item);
    final ms = row.firstOrNull?.ms;
    final isClose = switch (_controller.level) {
      TimelineLevel.hours || TimelineLevel.day || TimelineLevel.week => true,
      _ => false,
    };
    final isShown =
        ms != null &&
        range != null &&
        ms > range.$1.millisecondsSinceEpoch &&
        ms < range.$2.millisecondsSinceEpoch;
    if (!(isClose && isShown) && _controller.reveal(id)) return;
    _controller.select(id);
  }

  void _move(String id, DateTime start) {
    if (_model[id] case final item?) unawaited(_actions.move(item, start));
  }

  void _stretch(String id, DateTime start, DateTime end) {
    if (_model[id] case final item?) unawaited(_actions.stretch(item, start, end));
  }

  /// The least width at which the list and the card stand side by side.
  static const double _sideBySide = 760;

  /// Below this height the slab stands beside the thread.
  static const double _low = 520;

  static const double _controlWidth = 420;

  /// Tapping the tab of the timeline leads back to now.
  void _returnToNow() {
    _list.currentState?.yieldLead();
    _close();
    _controller.goToNow();
  }

  @override
  Widget build(BuildContext context) => ShellPlace(
    name: ShellTab.timeline,
    onBack: _hasChoice ? _close : null,
    onReselect: _returnToNow,
    child: ScreenReaderBuilder(builder: (_, isReading) => _screen(isReading)),
  );

  Widget _screen(bool isReading) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final bars = ShellMetrics.scrollPadding(context, size.width);
      final top = bars.top - ShellMetrics.barGap;
      if (isReading) {
        return Padding(
          padding: EdgeInsets.only(top: top),
          child: Stack(
            children: <Widget>[
              // The thread keeps the time for the list.
              Positioned.fill(
                child: ExcludeSemantics(
                  child: Opacity(opacity: 0, child: _thread(EdgeInsets.zero)),
                ),
              ),
              Positioned.fill(child: _slab(size.width, bars.bottom)),
            ],
          ),
        );
      }
      if (size.height < _low && size.width > size.height) {
        const width = 320.0;
        return GeometryLtr(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _thread(EdgeInsets.only(top: top, bottom: bars.bottom)),
              ),
              SizedBox(
                width: width,
                child: Padding(
                  padding: EdgeInsets.only(top: top + AppSpacing.sm),
                  child: ReadingDirection(child: _slab(width, bars.bottom)),
                ),
              ),
            ],
          ),
        );
      }
      final share = size.width >= _sideBySide ? 0.6 : 0.56;
      final edge = (size.height * share).roundToDouble();
      return Stack(
        children: <Widget>[
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: edge,
            child: _thread(EdgeInsets.only(top: top, bottom: AppSpacing.xs)),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: edge,
            bottom: 0,
            child: Center(
              child: SizedBox(
                width: math.min(size.width, ShellMetrics.contentMaxWidth),
                child: _slab(math.min(size.width, ShellMetrics.contentMaxWidth), bars.bottom),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _thread(EdgeInsets insets) => Listener(
    onPointerDown: (_) => _list.currentState?.yieldLead(),
    child: !_isReady
        ? const SizedBox.expand()
        : TimelineView(
            data: _model.data,
            strings: _strings,
            clock: _app.clock,
            logicalDay: _source.day.rule,
            controller: _controller,
            insets: insets,
            asList: false,
            opens: true,
            onGroup: _showGroup,
            onReschedule: _move,
            onStretch: _stretch,
          ),
  );

  /// The slab under the thread. It runs on past the bottom of the screen, so
  /// only its upper corners show.
  Widget _slab(double width, double bottomInset) {
    const past = AppRadii.tile * 2;
    final isWide = width >= _sideBySide;
    final list = !_isReady
        ? const SizedBox.shrink()
        : _model.isEmpty
        ? EmptyState(message: _words.tasks.l10n.timelineEmpty)
        : AgendaList(
            key: _list,
            rows: _rows,
            model: _model,
            words: _words,
            controller: _controller,
            bottomInset: bottomInset,
            onSelect: _choose,
          );
    if (_hasChoice) _shown = _buildCard(bottomInset) ?? _shown;
    return Stack(
      children: <Widget>[
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: -past,
          child: DepthTile(
            padding: const EdgeInsets.only(bottom: past),
            clipContent: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _controlWidth),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.md,
                        AppSpacing.xs,
                      ),
                      child: LevelBar(controller: _controller),
                    ),
                  ),
                ),
                Expanded(child: isWide ? _beside(list) : _inPlace(list)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget? _buildCard(double bottomInset) {
    final opening = _controller.opening;
    if (opening != null) {
      return OpeningCard(
        opening: opening,
        words: _words,
        actions: _actions,
        onClose: _close,
        bottomInset: bottomInset,
      );
    }
    final item = _model[_controller.selectedId];
    if (item != null) {
      return ItemCard(
        key: ValueKey<String>(item.id),
        item: item,
        words: _words,
        screen: context,
        isOverdue: _rows.overdue.contains(item.id),
        onClose: _close,
        bottomInset: bottomInset,
      );
    }
    final items = <TimelineItem>[for (final id in _group) ?_model[id]];
    if (items.isEmpty) return null;
    return GroupCard(
      items: items,
      words: _words,
      onSelect: _controller.select,
      onClose: _close,
      bottomInset: bottomInset,
    );
  }

  /// The card comes up where the list was.
  Widget _inPlace(Widget list) {
    final slides = MotionPolicy.of(context).allowsSpatial;
    return AnimatedBuilder(
      animation: _card,
      builder: (context, _) {
        final t = _card.value.clamp(0.0, 1.0);
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            _present(isOpen: !_hasChoice, opacity: (1 - t * 2).clamp(0.0, 1.0), child: list),
            if (_shown case final card? when t > 0)
              _present(
                isOpen: _hasChoice,
                opacity: (t * 2 - 1).clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, slides ? (1 - t) * 44 : 0),
                  child: card,
                ),
              ),
          ],
        );
      },
    );
  }

  static Widget _present({required bool isOpen, required double opacity, required Widget child}) =>
      IgnorePointer(
        ignoring: !isOpen,
        child: ExcludeSemantics(
          excluding: !isOpen,
          child: Opacity(opacity: opacity, child: child),
        ),
      );

  static const double _cardWidth = 380;

  /// The card opens beside the list.
  Widget _beside(Widget list) => AnimatedBuilder(
    animation: _card,
    builder: (context, _) {
      final t = _card.value.clamp(0.0, 1.0);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(child: list),
          ClipRect(
            child: SizedBox(
              width: _cardWidth * t,
              child: OverflowBox(
                alignment: AlignmentDirectional.topStart,
                minWidth: _cardWidth,
                maxWidth: _cardWidth,
                child: _present(isOpen: _hasChoice, opacity: t, child: _shown ?? const SizedBox()),
              ),
            ),
          ),
        ],
      );
    },
  );
}
