import 'package:flutter/foundation.dart';

import '../../../ui/ink/ink.dart';

/// Ink that was copied, to be pasted into any note while the app runs.
abstract final class InkClipboard {
  /// The strokes, or `null` when nothing was copied.
  static final ValueNotifier<List<InkStroke>?> strokes = ValueNotifier<List<InkStroke>?>(null);
}
