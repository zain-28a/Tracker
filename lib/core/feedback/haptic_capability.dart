import 'package:flutter/foundation.dart';

import 'feedback_service.dart';

/// How richly this device can play haptics.
enum HapticTier {
  /// Android tier A: a precise motor. Every token has its own composed feel.
  rich,

  /// Android tier B: the system's own touch effects.
  clear,

  /// Android tier C: a simple motor without strength control. Only saving,
  /// errors, long presses and crossing a commit threshold play.
  reduced,

  /// iOS: the system feedback generators.
  system,

  /// No haptics here: the web, desktops, and devices without a motor.
  none,

  /// Not known yet: the platform has not answered.
  unknown,
}

/// What the device can play and whether its own settings allow it. The
/// settings screen explains the vibration choice with it.
@immutable
class HapticCapability {
  /// Creates a capability.
  const HapticCapability({required this.tier, this.systemEnabled = true});

  /// Before the platform has answered.
  static const HapticCapability unknown = HapticCapability(tier: HapticTier.unknown);

  /// Where nothing can play.
  static const HapticCapability none = HapticCapability(tier: HapticTier.none);

  /// The detected tier.
  final HapticTier tier;

  /// Whether the device's own touch feedback setting is on. When it is off
  /// nothing plays, whatever the app's setting. iOS does not report it, so it
  /// is always true there.
  final bool systemEnabled;

  /// Whether a vibration setting is worth showing: false where there is no
  /// motor to control.
  bool get isSupported => tier != HapticTier.none;

  @override
  bool operator ==(Object other) =>
      other is HapticCapability && other.tier == tier && other.systemEnabled == systemEnabled;

  @override
  int get hashCode => Object.hash(tier, systemEnabled);

  @override
  String toString() => 'HapticCapability(${tier.name}, systemEnabled: $systemEnabled)';
}

/// A [FeedbackService] that can tell what the device is capable of.
abstract interface class HapticCapabilitySource {
  /// The current capability. It changes once when the platform answers, and
  /// again if the user changes the device's touch feedback setting.
  ValueListenable<HapticCapability> get capability;
}

/// The capability behind any [FeedbackService].
extension FeedbackCapability on FeedbackService {
  /// The live capability, or a constant [HapticCapability.none] for a service
  /// that plays nothing, such as [NoopFeedbackService].
  ValueListenable<HapticCapability> get hapticCapability {
    final service = this;
    return service is HapticCapabilitySource
        ? (service as HapticCapabilitySource).capability
        : const AlwaysCapability(HapticCapability.none);
  }
}

/// A capability that never changes.
class AlwaysCapability implements ValueListenable<HapticCapability> {
  /// Always holds [value].
  const AlwaysCapability(this.value);

  @override
  final HapticCapability value;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}
