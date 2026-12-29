import 'package:flutter/foundation.dart';

import '../settings/app_settings.dart';
import 'feedback_rate_limiter.dart';
import 'feedback_service.dart';
import 'feedback_sounds.dart';
import 'haptic_capability.dart';
import 'haptic_engine.dart';

/// The app's real [FeedbackService].
///
/// It applies the user's settings and the rate limit, then hands the token to
/// the platform's [HapticEngine]. It never throws and never waits.
///
/// ```dart
/// final feedback = PlatformFeedbackService(settings: settingsController);
/// feedback.play(FeedbackToken.success);
/// ```
class PlatformFeedbackService implements FeedbackService, HapticCapabilitySource {
  /// Creates the service. It reads [settings] on every call, so a change
  /// applies at once. The other parameters are for tests and for sounds later.
  PlatformFeedbackService({
    required this._settings,
    HapticEngine? engine,
    FeedbackRateLimiter? rateLimiter,
    this._sounds = const SilentFeedbackSounds(),
  }) : _engine = engine ?? createHapticEngine(),
       _rateLimiter = rateLimiter ?? FeedbackRateLimiter();

  /// The tokens that play at [HapticsLevel.light]: outcomes, long presses, and
  /// the point where letting go commits an action.
  static const Set<FeedbackToken> lightTokens = <FeedbackToken>{
    FeedbackToken.longPress,
    FeedbackToken.dragStart,
    FeedbackToken.thresholdArm,
    FeedbackToken.timerStart,
    FeedbackToken.timerStop,
    FeedbackToken.success,
    FeedbackToken.warning,
    FeedbackToken.error,
    FeedbackToken.milestone,
    FeedbackToken.celebrate,
  };

  /// The strength at [HapticsLevel.light]: one perceptible step (a ratio of
  /// 1.4) below full.
  static const double lightStrength = 0.7;

  final ValueListenable<AppSettings> _settings;
  final HapticEngine _engine;
  final FeedbackRateLimiter _rateLimiter;
  final FeedbackSounds _sounds;

  @override
  ValueListenable<HapticCapability> get capability => _engine.capability;

  @override
  void play(FeedbackToken token, {double intensity = 1}) {
    final settings = _settings.value;
    final level = settings.haptics;
    final safeIntensity = intensity.isNaN ? 0.0 : intensity.clamp(0.0, 1.0);

    if (_playsAt(level, token) && _rateLimiter.allow(token, intensity: safeIntensity)) {
      _engine.play(
        token,
        intensity: safeIntensity,
        strength: level == HapticsLevel.light ? lightStrength : 1,
      );
    }
    if (settings.soundsEnabled && FeedbackSounds.tokens.contains(token)) _sounds.play(token);
  }

  static bool _playsAt(HapticsLevel level, FeedbackToken token) => switch (level) {
    HapticsLevel.off => false,
    HapticsLevel.light => lightTokens.contains(token),
    HapticsLevel.full => true,
  };

  /// Releases the platform listeners. The app keeps one service for its whole
  /// life, so only tests need this.
  void dispose() => _engine.dispose();
}
