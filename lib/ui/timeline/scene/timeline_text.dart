import 'dart:ui' show Color;

/// The roles text plays on the timeline.
enum TimelineTextRole {
  /// A label on the axis.
  axis,

  /// The heading over the axis.
  context,

  /// The title of a task or appointment.
  title,

  /// The second line of a pendant, captions of deadline marks.
  meta,

  /// The name and length under a logged range.
  span,

  /// The number on a group.
  count,

  /// The time on the now chip.
  chip,

  /// The time left on a deadline thread, the time on a dragged task.
  pill,
}

/// One line of text: a main part and an optional quieter part after it.
class TimelineText {
  /// Creates a line. Text longer than [maxWidth] ends in an ellipsis.
  const TimelineText(
    this.role,
    this.text, {
    this.secondary,
    this.color,
    this.maxWidth = double.infinity,
  });

  /// The role, which decides the style.
  final TimelineTextRole role;

  /// The main part.
  final String text;

  /// The quieter part, separated by a dot.
  final String? secondary;

  /// Replaces the role's colour.
  final Color? color;

  /// The widest it may be.
  final double maxWidth;

  @override
  bool operator ==(Object other) =>
      other is TimelineText &&
      other.role == role &&
      other.text == text &&
      other.secondary == secondary &&
      other.color == color &&
      other.maxWidth == maxWidth;

  @override
  int get hashCode => Object.hash(role, text, secondary, color, maxWidth);
}

/// Measures lines of text, so that layout can be computed and tested without
/// painting.
abstract interface class TimelineTextMeasurer {
  /// The width of [text], after truncation.
  double widthOf(TimelineText text);

  /// The height of one line in [role].
  double heightOf(TimelineTextRole role);
}
