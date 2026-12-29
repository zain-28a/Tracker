import 'package:disciline/core/feedback/feedback_rate_limiter.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/feedback/feedback_sounds.dart';
import 'package:disciline/core/feedback/haptic_capability.dart';
import 'package:disciline/core/feedback/haptic_engine.dart';
import 'package:disciline/core/feedback/platform_feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_feedback_service.dart';

class _RecordingEngine implements HapticEngine {
  final List<({FeedbackToken token, double intensity, double strength})> calls = [];

  Iterable<FeedbackToken> get tokens => calls.map((call) => call.token);

  @override
  final ValueNotifier<HapticCapability> capability = ValueNotifier<HapticCapability>(
    const HapticCapability(tier: HapticTier.clear),
  );

  @override
  void play(FeedbackToken token, {required double intensity, required double strength}) =>
      calls.add((token: token, intensity: intensity, strength: strength));

  @override
  void dispose() {}
}

class _RecordingSounds implements FeedbackSounds {
  final List<FeedbackToken> played = <FeedbackToken>[];

  @override
  void play(FeedbackToken token) => played.add(token);
}

void main() {
  late Duration now;
  late _RecordingEngine engine;
  late _RecordingSounds sounds;
  late ValueNotifier<AppSettings> settings;
  late PlatformFeedbackService service;

  setUp(() {
    now = Duration.zero;
    engine = _RecordingEngine();
    sounds = _RecordingSounds();
    settings = ValueNotifier<AppSettings>(const AppSettings());
    service = PlatformFeedbackService(
      settings: settings,
      engine: engine,
      rateLimiter: FeedbackRateLimiter(elapsed: () => now),
      sounds: sounds,
    );
  });

  void playAll() => FeedbackToken.values.forEach(service.play);

  /// Plays [token] every millisecond for [length] and returns how many got
  /// through.
  int playFor(Duration length, FeedbackToken token, {double intensity = 1}) {
    engine.calls.clear();
    for (var i = 0; i < length.inMilliseconds; i++) {
      service.play(token, intensity: intensity);
      now += const Duration(milliseconds: 1);
    }
    return engine.calls.length;
  }

  group('setting levels', () {
    test('full plays every token at full strength', () {
      playAll();
      expect(engine.tokens, FeedbackToken.values);
      expect(engine.calls.map((call) => call.strength).toSet(), <double>{1});
    });

    test('light keeps outcomes and long presses, softer', () {
      settings.value = const AppSettings(haptics: HapticsLevel.light);
      playAll();
      expect(engine.tokens, <FeedbackToken>[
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
      ]);
      expect(engine.calls.map((call) => call.strength).toSet(), <double>{
        PlatformFeedbackService.lightStrength,
      });
    });

    test('off plays nothing, and a change applies at once', () {
      settings.value = const AppSettings(haptics: HapticsLevel.off);
      playAll();
      expect(engine.calls, isEmpty);

      settings.value = const AppSettings();
      service.play(FeedbackToken.success);
      expect(engine.tokens, <FeedbackToken>[FeedbackToken.success]);
    });
  });

  group('rate limit', () {
    test('ticks play at most once every 40 ms', () {
      expect(playFor(const Duration(milliseconds: 200), FeedbackToken.tick), 5);
    });

    test('scrub ticks play at most once every 50 ms', () {
      expect(playFor(const Duration(milliseconds: 200), FeedbackToken.scrubTick), 4);
    });

    test('resist pulses come closer together as the pull grows', () {
      const second = Duration(seconds: 1);
      final slack = playFor(second, FeedbackToken.resist, intensity: 0);
      now += second;
      final half = playFor(second, FeedbackToken.resist, intensity: 0.5);
      now += second;
      final taut = playFor(second, FeedbackToken.resist);
      expect(<int>[slack, half, taut], <int>[8, 11, 20]);
    });

    test('tokens are limited separately and single events never are', () {
      service
        ..play(FeedbackToken.tick)
        ..play(FeedbackToken.scrubTick)
        ..play(FeedbackToken.tick)
        ..play(FeedbackToken.success)
        ..play(FeedbackToken.success);
      expect(engine.tokens, <FeedbackToken>[
        FeedbackToken.tick,
        FeedbackToken.scrubTick,
        FeedbackToken.success,
        FeedbackToken.success,
      ]);
    });

    test('the default clock is real time', () {
      final limiter = FeedbackRateLimiter();
      expect(limiter.allow(FeedbackToken.tick), isTrue);
      expect(limiter.allow(FeedbackToken.success), isTrue);
    });
  });

  test('intensity is kept within 0 to 1', () {
    for (final intensity in <double>[-1, 0.4, 7, double.nan, double.infinity]) {
      now += const Duration(seconds: 1);
      service.play(FeedbackToken.resist, intensity: intensity);
    }
    expect(engine.calls.map((call) => call.intensity), <double>[0, 0.4, 1, 0, 1]);
  });

  group('sounds', () {
    test('are off by default', () {
      playAll();
      expect(sounds.played, isEmpty);
    });

    test('play for outcomes only when turned on, whatever the haptics level', () {
      settings.value = const AppSettings(haptics: HapticsLevel.off, soundsEnabled: true);
      playAll();
      expect(sounds.played, <FeedbackToken>[
        FeedbackToken.timerStart,
        FeedbackToken.timerStop,
        FeedbackToken.success,
        FeedbackToken.error,
        FeedbackToken.milestone,
        FeedbackToken.celebrate,
      ]);
      expect(engine.calls, isEmpty);
    });
  });

  group('capability', () {
    test('is reachable from the plain service type', () {
      final FeedbackService plain = service;
      expect(plain.hapticCapability.value.tier, HapticTier.clear);
    });

    test('is none for a service that plays nothing', () {
      expect(const NoopFeedbackService().hapticCapability.value, HapticCapability.none);
    });

    test('can be chosen and changed through the fake, which records tokens', () {
      final fake = FakeFeedbackService();
      final FeedbackService plain = fake;
      final seen = <HapticCapability>[];
      plain.hapticCapability.addListener(() => seen.add(plain.hapticCapability.value));
      fake.capability.value = const HapticCapability(tier: HapticTier.rich, systemEnabled: false);
      plain.play(FeedbackToken.resist, intensity: 0.3);

      expect(seen.single.systemEnabled, isFalse);
      expect(fake.played, <FeedbackToken>[FeedbackToken.resist]);
      expect(fake.intensities, <double>[0.3]);
    });
  });
}
