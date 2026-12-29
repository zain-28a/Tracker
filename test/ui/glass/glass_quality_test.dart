import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:disciline/ui/glass/glass_governor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

const Duration _budget = Duration(microseconds: 16667);
const Duration _fast = Duration(milliseconds: 5);
const Duration _slow = Duration(milliseconds: 40);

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
    /// Feeds frames whose raster time and interval are both [time].
    int framesUntilTrip(GlassGovernor governor, Duration Function(int frame) time, int limit) {
      for (var i = 0; i < limit; i++) {
        if (governor.addFrame(raster: time(i), interval: time(i), budget: _budget)) return i + 1;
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
        interval: Duration(milliseconds: milliseconds),
        budget: budget,
      );
      // Anything down to about 30 frames a second is let be.
      for (final time in <int>[11, 17, 25, 32]) {
        expect(miss(time, hertz120), isFalse, reason: '$time ms');
        expect(miss(time, _budget), isFalse, reason: '$time ms');
      }
      expect(miss(33, hertz120), isTrue);
      expect(miss(33, _budget), isTrue);
      expect(miss(45, const Duration(microseconds: 33333)), isFalse, reason: 'a 30 Hz display');
    });

    test('needs both signals: raster time alone may be waiting, an interval a pause', () {
      bool miss(Duration raster, Duration interval) =>
          GlassGovernor.isMiss(raster: raster, interval: interval, budget: _budget);
      expect(miss(_slow, _slow), isTrue);
      expect(miss(_slow, _budget), isFalse);
      expect(miss(_fast, _slow), isFalse);
    });

    test('by default it takes eight windows in a row, most of their frames slow', () {
      expect(framesUntilTrip(GlassGovernor(), (_) => _slow, 9000), 240 + 8 * 180);
      expect(framesUntilTrip(GlassGovernor(), (i) => i % 5 < 3 ? _slow : _fast, 9000), -1);
      // A good window starts the count over.
      expect(
        framesUntilTrip(GlassGovernor(), (i) => (i - 240) ~/ 180 % 8 == 7 ? _fast : _slow, 20000),
        -1,
      );
    });

    test('leaves out hitches, gaps, and the frames after a transition', () {
      const long = Duration(milliseconds: 300);
      final governor = _governor();
      // One frame short of tripping.
      expect(framesUntilTrip(governor, (_) => _slow, 5 + 39), -1);
      for (var i = 0; i < 50; i++) {
        expect(governor.addFrame(raster: long, interval: long, budget: _budget), isFalse);
        expect(governor.addFrame(raster: _slow, interval: long, budget: _budget), isFalse);
      }
      governor.settle();
      expect(framesUntilTrip(governor, (_) => _slow, 100), governor.settleFrames + 1);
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
      settings = ValueNotifier<AppSettings>(const AppSettings());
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

    void feed(int frames, Duration time) {
      for (var i = 0; i < frames; i++) {
        controller.reportFrame(raster: time, interval: time, budget: _budget);
      }
    }

    void choose(GlassChoice choice) => settings.value = AppSettings(glassChoice: choice);

    test('follows the setting', () async {
      choose(GlassChoice.frosted);
      await controller.start();
      expect(controller.value, GlassQuality.frosted);
      expect(controller.limit, isNull);
      var changes = 0;
      controller.addListener(() => changes++);
      choose(GlassChoice.solid);
      expect(controller.value, GlassQuality.solid);
      settings.value = const AppSettings(glassChoice: GlassChoice.solid, dayStartHour: 4);
      expect(changes, 1);
    });

    test('automatic steps down for a sustained miss, says why and stays there', () async {
      await controller.start();
      // Tests cannot run the shader, so automatic begins at frosted.
      expect(controller.value, GlassQuality.frosted);
      expect(controller.limit, GlassLimit.unsupported);
      feed(45, _slow);
      expect(controller.value, GlassQuality.solid);
      expect(controller.limit, GlassLimit.slow);
      feed(500, _fast);
      expect(controller.value, GlassQuality.solid);
    });

    test('an explicit choice is final', () async {
      choose(GlassChoice.frosted);
      await controller.start();
      feed(5000, _slow);
      expect(controller.value, GlassQuality.frosted);
      expect(controller.limit, isNull);
    });

    test('choosing a setting again lifts the governor', () async {
      await controller.start();
      feed(45, _slow);
      choose(GlassChoice.refractive);
      expect(controller.governed, GlassQuality.refractive);
      expect(controller.limit, GlassLimit.unsupported);
      choose(GlassChoice.automatic);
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
