import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:disciline/ui/glass/glass_governor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

const Duration _budget = Duration(microseconds: 16667);
const Duration _fast = Duration(milliseconds: 5);
const Duration _slow = Duration(milliseconds: 30);

GlassGovernor _governor() => GlassGovernor(warmUpFrames: 5, windowFrames: 20, windowsToTrip: 2);

void main() {
  group('resolve', () {
    GlassQuality resolve(
      GlassQuality requested, {
      bool shader = true,
      bool contrast = false,
      GlassQuality governed = GlassQuality.refractive,
    }) => GlassQualityController.resolve(
      requested: requested,
      shaderReady: shader,
      highContrast: contrast,
      governed: governed,
    );

    test('follows the setting when everything is supported', () {
      for (final quality in GlassQuality.values) {
        expect(resolve(quality), quality);
      }
    });

    test('falls to frosted without the shader, and never raises a lower choice', () {
      expect(resolve(GlassQuality.refractive, shader: false), GlassQuality.frosted);
      expect(resolve(GlassQuality.solid, shader: false), GlassQuality.solid);
    });

    test('high contrast is always solid', () {
      expect(resolve(GlassQuality.refractive, contrast: true), GlassQuality.solid);
    });

    test('the governor is a ceiling', () {
      expect(
        resolve(GlassQuality.refractive, governed: GlassQuality.frosted),
        GlassQuality.frosted,
      );
      expect(resolve(GlassQuality.solid, governed: GlassQuality.frosted), GlassQuality.solid);
    });
  });

  group('governor', () {
    int framesUntilTrip(GlassGovernor governor, Duration Function(int frame) raster, int limit) {
      for (var i = 0; i < limit; i++) {
        if (governor.addFrame(raster: raster(i), budget: _budget)) return i + 1;
      }
      return -1;
    }

    test('stays quiet while frames are on time', () {
      expect(framesUntilTrip(_governor(), (_) => _fast, 500), -1);
    });

    test('trips after the warm-up and two bad windows', () {
      expect(framesUntilTrip(_governor(), (_) => _slow, 500), 5 + 20 + 20);
    });

    test('ignores a hitch and a single bad window', () {
      expect(framesUntilTrip(_governor(), (i) => i % 10 == 0 ? _slow : _fast, 500), -1);
      expect(framesUntilTrip(_governor(), (i) => i < 25 ? _slow : _fast, 500), -1);
    });

    test('judges against real slowness, not the budget of a fast display', () {
      const hertz120 = Duration(microseconds: 8333);
      bool miss(int milliseconds, Duration budget) => GlassGovernor.isMiss(
        raster: Duration(milliseconds: milliseconds),
        budget: budget,
      );
      // 60 to 90 frames a second on a 120 Hz phone.
      expect(miss(11, hertz120), isFalse);
      expect(miss(17, hertz120), isFalse);
      expect(miss(20, hertz120), isFalse);
      expect(miss(21, hertz120), isTrue);
      // At 60 Hz the floor is one and a half frames.
      expect(miss(24, _budget), isFalse);
      expect(miss(26, _budget), isTrue);
    });

    test('by default it takes five bad windows in a row after a long warm-up', () {
      expect(framesUntilTrip(GlassGovernor(), (_) => _slow, 5000), 240 + 5 * 180);
      // Half of the frames slow is still not enough.
      expect(framesUntilTrip(GlassGovernor(), (i) => i.isEven ? _slow : _fast, 5000), -1);
      // A good window starts the count over.
      expect(
        framesUntilTrip(GlassGovernor(), (i) => (i - 240) ~/ 180 % 5 == 4 ? _fast : _slow, 20000),
        -1,
      );
    });

    test('measures afresh after it trips', () {
      final governor = _governor();
      expect(framesUntilTrip(governor, (_) => _slow, 500), 45);
      expect(framesUntilTrip(governor, (_) => _slow, 44), -1);
    });
  });

  group('controller', () {
    late ValueNotifier<AppSettings> settings;
    late GlassQualityController controller;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      settings = ValueNotifier<AppSettings>(const AppSettings(glassQuality: GlassQuality.frosted));
      controller = GlassQualityController(
        settings: settings,
        governor: _governor(),
        measureFrames: false,
      );
    });

    tearDown(() {
      controller.dispose();
      settings.dispose();
    });

    void miss(int frames) {
      for (var i = 0; i < frames; i++) {
        controller.reportFrame(raster: _slow, budget: _budget);
      }
    }

    test('follows the setting', () async {
      await controller.start();
      expect(controller.value, GlassQuality.frosted);
      var changes = 0;
      controller.addListener(() => changes++);
      settings.value = const AppSettings(glassQuality: GlassQuality.solid);
      expect(controller.value, GlassQuality.solid);
      settings.value = const AppSettings(glassQuality: GlassQuality.solid, dayStartHour: 4);
      expect(changes, 1);
    });

    test('steps down once for a sustained miss and does not come back up', () async {
      await controller.start();
      miss(45);
      expect(controller.value, GlassQuality.solid);
      for (var i = 0; i < 500; i++) {
        controller.reportFrame(raster: _fast, budget: _budget);
      }
      expect(controller.value, GlassQuality.solid);
    });

    test('choosing a setting again lifts the governor', () async {
      await controller.start();
      miss(45);
      settings.value = const AppSettings(glassQuality: GlassQuality.solid);
      settings.value = const AppSettings(glassQuality: GlassQuality.frosted);
      expect(controller.value, GlassQuality.frosted);
    });

    testWidgets('high contrast turns the glass solid while it is on', (tester) async {
      await tester.runAsync(controller.start);
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        highContrast: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      expect(controller.value, GlassQuality.solid);
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
      expect(controller.value, GlassQuality.frosted);
    });
  });
}
