import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'feedback_service.dart';
import 'haptic_capability.dart';

/// Turns tokens into vibrations on one platform.
///
/// `PlatformFeedbackService` decides whether a token plays; an engine only
/// decides how it feels. Engines never throw.
abstract interface class HapticEngine {
  /// What the device can play.
  ValueListenable<HapticCapability> get capability;

  /// Plays [token]. [intensity] (0 to 1) shapes continuous tokens and
  /// [strength] (0 to 1) softens every token where the platform can do so.
  void play(FeedbackToken token, {required double intensity, required double strength});

  /// Releases listeners.
  void dispose();
}

/// The engine for the platform the app is running on.
HapticEngine createHapticEngine() {
  if (kIsWeb) return const SilentHapticEngine();
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => AndroidHapticEngine(),
    TargetPlatform.iOS => const IosHapticEngine(),
    _ => const SilentHapticEngine(),
  };
}

/// Android: sends tokens to `FeedbackPlugin` in Kotlin, which knows the
/// device's tier and what each token feels like on it.
class AndroidHapticEngine implements HapticEngine {
  /// Creates the engine, asks for the capability, and asks again whenever the
  /// app returns to the foreground, because the user may have changed the
  /// system's touch feedback setting meanwhile.
  AndroidHapticEngine() {
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
    unawaited(refresh());
  }

  /// The channel shared with `FeedbackPlugin.kt`.
  @visibleForTesting
  static const MethodChannel channel = MethodChannel('disciline/feedback');

  final ValueNotifier<HapticCapability> _capability = ValueNotifier<HapticCapability>(
    HapticCapability.unknown,
  );
  late final AppLifecycleListener _lifecycle;
  bool _disposed = false;

  @override
  ValueListenable<HapticCapability> get capability => _capability;

  /// Reads the capability from the platform. Keeps the last known one when the
  /// platform does not answer.
  Future<void> refresh() async {
    try {
      final answer = await channel.invokeMapMethod<String, Object?>('capability');
      if (answer == null || _disposed) return;
      _capability.value = HapticCapability(
        tier: HapticTier.values.asNameMap()[answer['tier']] ?? HapticTier.unknown,
        systemEnabled: answer['systemEnabled'] != false,
      );
    } on Object catch (error) {
      _logFailure(error);
    }
  }

  @override
  void play(FeedbackToken token, {required double intensity, required double strength}) {
    unawaited(_send(token, intensity, strength));
  }

  Future<void> _send(FeedbackToken token, double intensity, double strength) async {
    try {
      await channel.invokeMethod<void>('play', <String, Object>{
        'token': token.name,
        'intensity': intensity,
        'strength': strength,
      });
    } on Object catch (error) {
      _logFailure(error);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _lifecycle.dispose();
    _capability.dispose();
  }
}

/// iOS: Flutter's built-in [HapticFeedback], which wraps the system feedback
/// generators.
///
/// Flutter offers no soft or rigid impact and no Core Haptics, so soft plays
/// as light, rigid as medium, milestones as the success notification, and
/// [FeedbackToken.resist] stays silent: a fixed pulse cannot rise with a pull.
class IosHapticEngine implements HapticEngine {
  /// Creates the engine.
  const IosHapticEngine();

  @override
  ValueListenable<HapticCapability> get capability =>
      const AlwaysCapability(HapticCapability(tier: HapticTier.system));

  @override
  void play(FeedbackToken token, {required double intensity, required double strength}) {
    // The generators have fixed strengths, so a softer medium is a light.
    final medium = strength < 1 ? HapticFeedback.lightImpact : HapticFeedback.mediumImpact;
    final haptic = switch (token) {
      FeedbackToken.tick ||
      FeedbackToken.scrubTick ||
      FeedbackToken.selection => HapticFeedback.selectionClick,
      FeedbackToken.toggleOn ||
      FeedbackToken.toggleOff ||
      FeedbackToken.press ||
      FeedbackToken.dragDrop ||
      FeedbackToken.thresholdDisarm => HapticFeedback.lightImpact,
      FeedbackToken.longPress ||
      FeedbackToken.dragStart ||
      FeedbackToken.dragSnap ||
      FeedbackToken.thresholdArm ||
      FeedbackToken.timerStart ||
      FeedbackToken.timerStop => medium,
      FeedbackToken.success ||
      FeedbackToken.milestone ||
      FeedbackToken.celebrate => HapticFeedback.successNotification,
      FeedbackToken.warning => HapticFeedback.warningNotification,
      FeedbackToken.error => HapticFeedback.errorNotification,
      FeedbackToken.resist => null,
    };
    if (haptic != null) unawaited(_run(haptic));
  }

  Future<void> _run(Future<void> Function() haptic) async {
    try {
      await haptic();
    } on Object catch (error) {
      _logFailure(error);
    }
  }

  @override
  void dispose() {}
}

/// The web and desktops: nothing plays.
class SilentHapticEngine implements HapticEngine {
  /// Creates the engine.
  const SilentHapticEngine();

  @override
  ValueListenable<HapticCapability> get capability => const AlwaysCapability(HapticCapability.none);

  @override
  void play(FeedbackToken token, {required double intensity, required double strength}) {}

  @override
  void dispose() {}
}

/// Feedback is never worth an error the user can see, so a failure is only
/// noted while debugging.
void _logFailure(Object error) {
  if (kDebugMode) debugPrint('Haptic feedback failed: $error');
}
