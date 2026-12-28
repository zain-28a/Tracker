import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../depth/press_reaction.dart';
import '../depth/surface_painting.dart';
import 'glyphs.dart';
import 'hold_pressable.dart';
import 'reject_shake.dart';

/// The number being typed on a [NumberPad].
///
/// The value is the raw text in Western digits, such as `12.5`; empty means
/// nothing typed yet. Edits that would break the limits are refused: they
/// return false and fire [rejected].
class NumberPadController extends ValueNotifier<String> {
  /// Creates a controller, starting from [initial] if given.
  NumberPadController({num? initial, this.maxDecimals = 0, this.maxIntegerDigits = 6, this.max})
    : assert(maxDecimals >= 0 && maxIntegerDigits > 0),
      super(_textOf(initial, maxDecimals));

  /// How many decimals can be typed. With 0 the pad has no decimal key.
  final int maxDecimals;

  /// How many digits can be typed before the decimal point.
  final int maxIntegerDigits;

  /// The largest number accepted.
  final num? max;

  /// Fires when an edit was refused; give it to a [RejectShake].
  final RejectSignal rejected = RejectSignal();

  static String _textOf(num? value, int decimals) =>
      value == null ? '' : AppFormat.number(value, maxDecimals: decimals, grouping: false);

  /// The number typed, or `null` while empty.
  double? get number => double.tryParse(value);

  /// Replaces the text with [number].
  set number(double? number) => value = _textOf(number, maxDecimals);

  /// Types [digit], 0 to 9.
  bool typeDigit(int digit) {
    assert(digit >= 0 && digit <= 9);
    // A leading zero is replaced, not kept: "0" then "5" is "5".
    final next = value == '0' ? '$digit' : '$value$digit';
    final point = next.indexOf('.');
    final fits = point < 0
        ? next.length <= maxIntegerDigits
        : next.length - point - 1 <= maxDecimals;
    if (!fits || (max != null && double.parse(next) > max!)) return _refuse();
    value = next;
    return true;
  }

  /// Types the decimal point.
  bool typePoint() {
    if (maxDecimals == 0 || value.contains('.')) return _refuse();
    value = value.isEmpty ? '0.' : '$value.';
    return true;
  }

  /// Deletes the last character. False when there is none.
  bool backspace() {
    if (value.isEmpty) return false;
    value = value.substring(0, value.length - 1);
    return true;
  }

  /// Deletes everything.
  void clear() => value = '';

  bool _refuse() {
    rejected.reject();
    return false;
  }

  @override
  void dispose() {
    rejected.dispose();
    super.dispose();
  }
}

/// The app's number pad: 1-2-3 from the left in both languages, with keys
/// that type the moment the finger lands. Holding delete keeps deleting.
///
/// Do not place it in scrolling content, or a scroll would type. On a laptop
/// the hardware digits, the point, Backspace and Enter work while the pad has
/// focus.
class NumberPad extends StatelessWidget {
  /// Creates a pad that types into [controller].
  const NumberPad({
    super.key,
    required this.controller,
    required this.deleteLabel,
    required this.pointLabel,
    this.onSubmitted,
    this.autofocus = true,
  });

  /// The number being typed.
  final NumberPadController controller;

  /// Names the delete key for assistive technology.
  final String deleteLabel;

  /// Names the decimal point key for assistive technology.
  final String pointLabel;

  /// Called on the hardware Enter key.
  final VoidCallback? onSubmitted;

  /// Takes hardware keyboard focus when first shown.
  final bool autofocus;

  /// Height of a key.
  static const double keyHeight = 56;

  static const double _gap = 8;

  void _play(BuildContext context, bool accepted) =>
      FeedbackScope.of(context).play(accepted ? FeedbackToken.press : FeedbackToken.error);

  void _delete(BuildContext context) {
    // Deleting from nothing is not a mistake worth a buzz.
    if (controller.backspace()) _play(context, true);
  }

  KeyEventResult _handleKey(BuildContext context, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.backspace) {
      controller.backspace();
      return KeyEventResult.handled;
    }
    if (onSubmitted != null &&
        event is KeyDownEvent &&
        (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter)) {
      onSubmitted!();
      return KeyEventResult.handled;
    }
    final digit = digitOf(event.character);
    if (digit != null) {
      controller.typeDigit(digit);
      return KeyEventResult.handled;
    }
    if (const <String>{'.', ',', '٫'}.contains(event.character) && controller.maxDecimals > 0) {
      controller.typePoint();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// The digit [character] stands for, Western or Arabic-Indic, or `null`.
  @visibleForTesting
  static int? digitOf(String? character) {
    if (character == null || character.length != 1) return null;
    final code = character.codeUnitAt(0);
    if (code >= 0x30 && code <= 0x39) return code - 0x30;
    if (code >= 0x0660 && code <= 0x0669) return code - 0x0660;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    Widget digit(int n) => _PadKey(
      semanticLabel: '$n',
      onTrigger: () => _play(context, controller.typeDigit(n)),
      child: Text('$n', style: AppText.figureMedium),
    );
    final rows = <List<Widget>>[
      for (final first in const <int>[1, 4, 7])
        <Widget>[digit(first), digit(first + 1), digit(first + 2)],
      <Widget>[
        if (controller.maxDecimals > 0)
          _PadKey(
            semanticLabel: pointLabel,
            onTrigger: () => _play(context, controller.typePoint()),
            child: Text('.', style: AppText.figureMedium),
          )
        else
          const SizedBox.shrink(),
        digit(0),
        _PadKey(
          semanticLabel: deleteLabel,
          repeats: true,
          onTrigger: () => _delete(context),
          child: const GlyphIcon(Glyph.backspace, size: 23, stroke: 1.9),
        ),
      ],
    ];
    return Focus(
      autofocus: autofocus,
      onKeyEvent: (_, event) => _handleKey(context, event),
      child: GeometryLtr(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final (i, row) in rows.indexed)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : _gap),
                child: Row(
                  children: <Widget>[
                    for (final (j, key) in row.indexed) ...<Widget>[
                      if (j > 0) const SizedBox(width: _gap),
                      Expanded(child: key),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PadKey extends StatelessWidget {
  const _PadKey({
    required this.semanticLabel,
    required this.onTrigger,
    required this.child,
    this.repeats = false,
  });

  final String semanticLabel;
  final VoidCallback onTrigger;
  final Widget child;
  final bool repeats;

  static const double _radius = 18;

  @override
  Widget build(BuildContext context) => PressReaction(
    builder: (context, press, onPressedChanged) => HoldPressable(
      onTrigger: onTrigger,
      commitOnDown: true,
      repeats: repeats,
      semanticLabel: semanticLabel,
      pressedScale: 0.95,
      borderRadius: BorderRadius.circular(_radius),
      onPressedChanged: onPressedChanged,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _KeyPainter(press),
          child: SizedBox(
            height: NumberPad.keyHeight,
            child: Center(child: child),
          ),
        ),
      ),
    ),
  );
}

/// A key is a dark raised face that flashes lighter under the finger.
class _KeyPainter extends CustomPainter {
  const _KeyPainter(this.press) : super(repaint: press);

  final ValueListenable<double> press;

  @override
  void paint(Canvas canvas, Size size) {
    final p = press.value.clamp(0.0, 1.0);
    final rect = Offset.zero & size;
    drawRaised(canvas, rect, _PadKey._radius, RaisedStyle.dark, press: p);
    if (p > 0) {
      drawSoftRect(
        canvas,
        rect,
        _PadKey._radius,
        Paint()..color = AppColors.ink.withValues(alpha: 0.12 * p),
      );
    }
  }

  @override
  bool shouldRepaint(_KeyPainter oldDelegate) => oldDelegate.press != press;
}
