import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/feedback/haptic_capability.dart';
import 'package:flutter/foundation.dart';

import '../../../support/test_app.dart';

/// A [RecordingFeedback] that also records intensities and reports a
/// capability the test chooses, for screens that show it.
class FakeFeedbackService extends RecordingFeedback implements HapticCapabilitySource {
  /// Creates a fake for a device with [capability].
  FakeFeedbackService({HapticCapability capability = const HapticCapability(tier: HapticTier.rich)})
    : capability = ValueNotifier<HapticCapability>(capability);

  /// Set its value to act out a change in the device's settings.
  @override
  final ValueNotifier<HapticCapability> capability;

  /// The intensity of each token in [played].
  final List<double> intensities = <double>[];

  @override
  void play(FeedbackToken token, {double intensity = 1}) {
    super.play(token, intensity: intensity);
    intensities.add(intensity);
  }
}
