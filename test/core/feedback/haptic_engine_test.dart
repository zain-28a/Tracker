import 'dart:io';

import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/feedback/haptic_capability.dart';
import 'package:disciline/core/feedback/haptic_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;

  /// Every call made to the plugin and to Flutter's own haptics.
  final pluginCalls = <MethodCall>[];
  final systemHaptics = <Object?>[];
  Object? capabilityAnswer;

  setUp(() {
    pluginCalls.clear();
    systemHaptics.clear();
    capabilityAnswer = <String, Object?>{'tier': 'rich', 'systemEnabled': true};
    messenger.setMockMethodCallHandler(AndroidHapticEngine.channel, (call) async {
      pluginCalls.add(call);
      return call.method == 'capability' ? capabilityAnswer : null;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') systemHaptics.add(call.arguments);
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(AndroidHapticEngine.channel, null);
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    debugDefaultTargetPlatformOverride = null;
  });

  group('Android', () {
    test('sends every token by name with its intensity and strength', () async {
      final engine = AndroidHapticEngine();
      addTearDown(engine.dispose);
      await pumpEventQueue();
      pluginCalls.clear();

      for (final token in FeedbackToken.values) {
        engine.play(token, intensity: 0.25, strength: 0.7);
      }
      await pumpEventQueue();

      expect(pluginCalls.map((call) => call.method).toSet(), <String>{'play'});
      expect(pluginCalls.map((call) => call.arguments), <Object>[
        for (final token in FeedbackToken.values)
          <String, Object>{'token': token.name, 'intensity': 0.25, 'strength': 0.7},
      ]);
      expect(systemHaptics, isEmpty);
    });

    test('the Kotlin vocabulary knows exactly the Dart tokens', () {
      final source = File(
        'android/app/src/main/kotlin/com/disciline/disciline/feedback/HapticVocabulary.kt',
      ).readAsStringSync();
      final keys = RegExp(
        r'^    [A-Z_]+\("(\w+)"',
        multiLine: true,
      ).allMatches(source).map((match) => match[1]).toList();
      expect(keys, FeedbackToken.values.map((token) => token.name).toList());
    });

    test('reports each tier and the system setting', () async {
      for (final tier in <HapticTier>[
        HapticTier.rich,
        HapticTier.clear,
        HapticTier.reduced,
        HapticTier.none,
      ]) {
        capabilityAnswer = <String, Object?>{'tier': tier.name, 'systemEnabled': false};
        final engine = AndroidHapticEngine();
        expect(engine.capability.value, HapticCapability.unknown);
        await pumpEventQueue();
        expect(engine.capability.value, HapticCapability(tier: tier, systemEnabled: false));
        engine.dispose();
      }
    });

    test('an unfamiliar tier reads as unknown', () async {
      capabilityAnswer = <String, Object?>{'tier': 'someday'};
      final engine = AndroidHapticEngine();
      addTearDown(engine.dispose);
      await pumpEventQueue();
      expect(engine.capability.value, HapticCapability.unknown);
    });

    test('asks again when the app returns to the foreground', () async {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final engine = AndroidHapticEngine();
      addTearDown(engine.dispose);
      await pumpEventQueue();
      expect(engine.capability.value.systemEnabled, isTrue);

      capabilityAnswer = <String, Object?>{'tier': 'rich', 'systemEnabled': false};
      binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(engine.capability.value.systemEnabled, isFalse);
    });

    test('an answer that arrives after dispose is ignored', () async {
      AndroidHapticEngine().dispose();
      await pumpEventQueue();
    });

    test('survives a missing plugin and a failing one', () async {
      messenger.setMockMethodCallHandler(AndroidHapticEngine.channel, null);
      final engine = AndroidHapticEngine();
      addTearDown(engine.dispose);
      engine.play(FeedbackToken.success, intensity: 1, strength: 1);
      await pumpEventQueue();

      messenger.setMockMethodCallHandler(AndroidHapticEngine.channel, (call) async {
        throw PlatformException(code: 'broken');
      });
      engine.play(FeedbackToken.success, intensity: 1, strength: 1);
      await engine.refresh();
      await pumpEventQueue();
      expect(engine.capability.value, HapticCapability.unknown);
    });
  });

  group('iOS', () {
    const selection = 'HapticFeedbackType.selectionClick';
    const light = 'HapticFeedbackType.lightImpact';
    const medium = 'HapticFeedbackType.mediumImpact';
    const success = 'HapticFeedbackType.successNotification';
    const expected = <FeedbackToken, String?>{
      FeedbackToken.tick: selection,
      FeedbackToken.scrubTick: selection,
      FeedbackToken.selection: selection,
      FeedbackToken.toggleOn: light,
      FeedbackToken.toggleOff: light,
      FeedbackToken.press: light,
      FeedbackToken.longPress: medium,
      FeedbackToken.dragStart: medium,
      FeedbackToken.dragSnap: medium,
      FeedbackToken.dragDrop: light,
      FeedbackToken.resist: null,
      FeedbackToken.thresholdArm: medium,
      FeedbackToken.thresholdDisarm: light,
      FeedbackToken.timerStart: medium,
      FeedbackToken.timerStop: medium,
      FeedbackToken.success: success,
      FeedbackToken.warning: 'HapticFeedbackType.warningNotification',
      FeedbackToken.error: 'HapticFeedbackType.errorNotification',
      FeedbackToken.milestone: success,
      FeedbackToken.celebrate: success,
    };

    test('plays the built-in feedback for every token', () async {
      expect(expected.keys, FeedbackToken.values);
      const engine = IosHapticEngine();
      for (final MapEntry(key: token, value: type) in expected.entries) {
        systemHaptics.clear();
        engine.play(token, intensity: 1, strength: 1);
        await pumpEventQueue();
        expect(systemHaptics, <String>[?type], reason: token.name);
      }
      expect(pluginCalls, isEmpty);
    });

    test('a softer medium impact is a light one', () async {
      const IosHapticEngine().play(FeedbackToken.longPress, intensity: 1, strength: 0.7);
      await pumpEventQueue();
      expect(systemHaptics, <String>[light]);
    });

    test('survives a platform failure', () async {
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        throw PlatformException(code: 'broken');
      });
      const IosHapticEngine().play(FeedbackToken.success, intensity: 1, strength: 1);
      await pumpEventQueue();
    });
  });

  test('the silent engine of the web and desktops makes no call', () async {
    const engine = SilentHapticEngine();
    for (final token in FeedbackToken.values) {
      engine.play(token, intensity: 1, strength: 1);
    }
    await pumpEventQueue();
    expect(pluginCalls, isEmpty);
    expect(systemHaptics, isEmpty);
    expect(engine.capability.value.isSupported, isFalse);
  });

  test('each platform gets its engine', () {
    Type engineOn(TargetPlatform platform) {
      debugDefaultTargetPlatformOverride = platform;
      final engine = createHapticEngine();
      addTearDown(engine.dispose);
      return engine.runtimeType;
    }

    expect(engineOn(TargetPlatform.android), AndroidHapticEngine);
    expect(engineOn(TargetPlatform.iOS), IosHapticEngine);
    expect(engineOn(TargetPlatform.macOS), SilentHapticEngine);
    expect(engineOn(TargetPlatform.windows), SilentHapticEngine);
    expect(engineOn(TargetPlatform.linux), SilentHapticEngine);
  }, skip: kIsWeb);
}
