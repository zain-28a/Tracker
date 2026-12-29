import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/settings/app_settings.dart';
import 'glass_governor.dart';
import 'glass_shader.dart';
import 'render_glass.dart';

/// Decides which glass tier the app draws.
///
/// The tier is the cheapest of: what the user chose, what the renderer can
/// do, what accessibility asks for (high contrast means solid), and what the
/// governor allows. The governor steps down one tier at a time, only when most
/// frames are truly slow for a long stretch, and never steps up on its own.
/// What it decided lasts for the session and is not stored: the next start, or
/// choosing a glass setting again, begins at the user's tier.
class GlassQualityController extends ChangeNotifier
    with WidgetsBindingObserver
    implements ValueListenable<GlassQuality> {
  /// Creates a controller over the user's [settings]. Call [start] to load
  /// the shader and begin measuring.
  ///
  /// [measureFrames] defaults to off in debug builds, whose frame times say
  /// nothing about the device.
  GlassQualityController({
    required this._settings,
    GlassGovernor? governor,
    this.measureFrames = !kDebugMode,
  }) : _governor = governor ?? GlassGovernor(),
       _requested = _settings.value.glassQuality;

  final ValueListenable<AppSettings> _settings;
  final GlassGovernor _governor;

  /// Whether frame timings may lower the tier.
  final bool measureFrames;

  GlassQuality _requested;
  GlassQuality _governed = GlassQuality.refractive;
  late GlassQuality _value = _resolveNow();
  bool _started = false;
  bool _disposed = false;

  /// The tier to draw.
  @override
  GlassQuality get value => _value;

  /// The best tier the governor still allows this session.
  GlassQuality get governed => _governed;

  /// Combines the four sources into one tier.
  static GlassQuality resolve({
    required GlassQuality requested,
    required bool shaderReady,
    required bool highContrast,
    GlassQuality governed = GlassQuality.refractive,
  }) {
    if (highContrast) return GlassQuality.solid;
    final supported = shaderReady ? GlassQuality.refractive : GlassQuality.frosted;
    // The tiers are declared from dearest to cheapest.
    final index = math.max(requested.index, math.max(supported.index, governed.index));
    return GlassQuality.values[index];
  }

  GlassQuality _resolveNow() => resolve(
    requested: _requested,
    shaderReady: GlassShader.isReady,
    highContrast: WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.highContrast,
    governed: _governed,
  );

  /// Loads the shader and starts listening. Completes when the first tier is
  /// final, so start-up can wait for it.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _settings.addListener(_onSettings);
    if (measureFrames) SchedulerBinding.instance.addTimingsCallback(_onTimings);
    await GlassShader.load();
    if (!_disposed) _update();
  }

  void _onSettings() {
    final requested = _settings.value.glassQuality;
    if (requested == _requested) return;
    _requested = requested;
    _governed = GlassQuality.refractive;
    _governor.reset();
    _update();
  }

  @override
  void didChangeAccessibilityFeatures() => _update();

  void _onTimings(List<ui.FrameTiming> timings) {
    if (!GlassActivity.isFiltering) return;
    final rate = WidgetsBinding.instance.platformDispatcher.implicitView?.display.refreshRate ?? 0;
    // Some devices report 0 or nonsense; judge those as 60 Hz.
    final hertz = rate >= 30 && rate <= 240 ? rate : 60;
    final budget = Duration(microseconds: (1000000 / hertz).round());
    for (final timing in timings) {
      if (reportFrame(raster: timing.rasterDuration, budget: budget)) return;
    }
  }

  /// Gives one frame to the governor. Returns true when the tier went down.
  @visibleForTesting
  bool reportFrame({required Duration raster, required Duration budget}) {
    if (_value == GlassQuality.solid) return false;
    if (!_governor.addFrame(raster: raster, budget: budget)) return false;
    _governed = GlassQuality.values[_value.index + 1];
    debugPrint('Glass steps down to ${_governed.name}: frames were missed.');
    _update();
    return true;
  }

  void _update() {
    final next = _resolveNow();
    if (next == _value) return;
    _value = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_started) {
      WidgetsBinding.instance.removeObserver(this);
      _settings.removeListener(_onSettings);
      if (measureFrames) SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    }
    super.dispose();
  }
}

/// Provides the glass tier to the surfaces below. `AppScope` mounts the app's.
class GlassQualityScope extends InheritedNotifier<ValueListenable<GlassQuality>> {
  /// Provides [quality] to [child].
  const GlassQualityScope({
    super.key,
    required ValueListenable<GlassQuality> quality,
    required super.child,
  }) : super(notifier: quality);

  /// The tier at [context]; rebuilds the caller when it changes.
  ///
  /// Without a scope this is [GlassQuality.frosted], which every renderer can
  /// draw, or solid under high contrast.
  static GlassQuality of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<GlassQualityScope>();
    return scope?.notifier?.value ??
        GlassQualityController.resolve(
          requested: GlassQuality.frosted,
          shaderReady: false,
          highContrast: MediaQuery.maybeHighContrastOf(context) ?? false,
        );
  }
}
