import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';

/// What a glass surface is made of. Lengths are logical pixels.
///
/// The refractive values are the approved mock's "liquid" settings. The
/// frosted values take over where the shader cannot run, and the solid face
/// where nothing may be filtered at all.
@immutable
class GlassMaterial {
  /// Creates a material.
  const GlassMaterial({
    required this.refraction,
    required this.bezel,
    required this.blur,
    required this.tint,
    this.saturation = 1.4,
    this.chroma = 0.06,
    this.specular = 0.85,
    this.shade = 0.3,
    this.frostedBlur = 14,
    this.frostedTint = const Color(0x99121214),
    this.solidFace = AppColors.glassSolid,
    this.lightAngle = -3 * math.pi / 4,
  });

  /// The top bar: a deep bezel along its bottom edge, almost no blur.
  static const GlassMaterial topBar = GlassMaterial(
    refraction: 26,
    bezel: 30,
    blur: 0.8,
    tint: Color(0x0DFFFFFF),
  );

  /// The bottom bar: the same glass, a little thinner.
  static const GlassMaterial bottomBar = GlassMaterial(
    refraction: 26,
    bezel: 22,
    blur: 0.8,
    tint: Color(0x0DFFFFFF),
  );

  /// Sheets: darker and softer, because text is read on them.
  static const GlassMaterial sheet = GlassMaterial(
    refraction: 26,
    bezel: 30,
    blur: 3,
    tint: Color(0x6B08080A),
    frostedBlur: 20,
    frostedTint: Color(0xB80E0E10),
    solidFace: <Color>[AppColors.sheet, AppColors.sheet],
  );

  /// Toasts: small, and dark enough to read over any tile.
  static const GlassMaterial toast = GlassMaterial(
    refraction: 18,
    bezel: 16,
    blur: 3,
    tint: Color(0x8008080A),
    frostedTint: Color(0xB8121214),
  );

  /// The largest distance the backdrop is displaced, at the outline.
  final double refraction;

  /// How far in from the outline the glass curves before it is flat.
  final double bezel;

  /// Backdrop blur (sigma) of the refractive tier.
  final double blur;

  /// Surface tint of the refractive tier.
  final Color tint;

  /// Backdrop saturation; 1 leaves it alone.
  final double saturation;

  /// How much further red bends than green, and green than blue.
  final double chroma;

  /// Strength of the specular and the rim.
  final double specular;

  /// Shade gathered along the edge facing away from the light.
  final double shade;

  /// Backdrop blur (sigma) of the frosted tier.
  final double frostedBlur;

  /// Surface tint of the frosted tier.
  final Color frostedTint;

  /// Face of the solid tier, top to bottom.
  final List<Color> solidFace;

  /// Where the light comes from, on screen: the top left by default. It is a
  /// physical direction, so it does not mirror in right-to-left languages.
  final double lightAngle;

  /// Unit vector toward the light.
  Offset get light => Offset.fromDirection(lightAngle);

  /// This material turned opaque by [amount], 0 to 1.
  ///
  /// A sheet does this as it reaches full height. At 1 the backdrop is no
  /// longer filtered.
  GlassMaterial solidified(double amount) {
    final t = amount.clamp(0.0, 1.0);
    if (t == 0) return this;
    return GlassMaterial(
      refraction: refraction,
      bezel: bezel,
      blur: blur,
      tint: Color.lerp(tint, solidFace.last.withValues(alpha: 1), t)!,
      saturation: saturation,
      chroma: chroma,
      specular: specular,
      shade: shade,
      frostedBlur: frostedBlur,
      frostedTint: Color.lerp(frostedTint, solidFace.last.withValues(alpha: 1), t)!,
      solidFace: solidFace,
      lightAngle: lightAngle,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassMaterial &&
      other.refraction == refraction &&
      other.bezel == bezel &&
      other.blur == blur &&
      other.tint == tint &&
      other.saturation == saturation &&
      other.chroma == chroma &&
      other.specular == specular &&
      other.shade == shade &&
      other.frostedBlur == frostedBlur &&
      other.frostedTint == frostedTint &&
      other.solidFace == solidFace &&
      other.lightAngle == lightAngle;

  @override
  int get hashCode => Object.hash(
    refraction,
    bezel,
    blur,
    tint,
    saturation,
    chroma,
    specular,
    shade,
    frostedBlur,
    frostedTint,
    solidFace,
    lightAngle,
  );
}

/// The physics of the bezel, mirrored from `shaders/liquid_glass.frag`.
///
/// `t` runs across the bezel: 0 at the outline, 1 where the glass is flat.
abstract final class GlassOptics {
  /// Index of refraction of the glass.
  static const double ior = 1.5;

  /// Glass below the bezel, in bezel heights.
  static const double base = 0.35;

  /// The largest value of the refraction curve before it is normalised.
  static const double shiftPeak = 0.7477;

  static const double _lightZ = 0.9;

  /// Height of the bezel: a squircle, steep at the outline, level at the end.
  static double height(double t) {
    final u = 1 - t;
    return math.pow(math.max(1 - u * u * u * u, 0), 0.25).toDouble();
  }

  /// Slope of [height].
  static double slope(double t) {
    final h = math.max(height(t), 0.001), u = 1 - t;
    return (u * u * u) / (h * h * h);
  }

  /// How far a vertical ray is carried sideways by Snell's law, 0 to 1.
  static double refraction(double t) {
    final x = t.clamp(0.01, 1.0);
    final incoming = math.atan(slope(x));
    final refracted = math.asin(math.sin(incoming) / ior);
    return math.tan(incoming - refracted) * (base + height(x)) / shiftPeak;
  }

  /// The light at a point [inside] pixels in from an outline that faces
  /// [normal]: how much white is added and how much shade, each 0 to 1.
  static ({double white, double shade}) light({
    required double inside,
    required double bezel,
    required Offset normal,
    required Offset toLight,
    required double specular,
    required double shade,
  }) {
    final t = (inside / bezel).clamp(0.0, 1.0);
    final edge = 1 - t;
    final facing = normal.dx * toLight.dx + normal.dy * toLight.dy;
    final s = math.min(slope(math.max(t, 0.001)) * 0.6, 6.0);
    final rim = rimLine(inside);
    final white =
        _highlight(s, facing) * 0.68 +
        _highlight(s, -facing) * 0.29 +
        edge * edge * edge * 0.16 +
        edge * edge * 0.05 +
        rim * (0.12 + 0.6 * math.max(facing, 0) + 0.3 * math.max(-facing, 0));
    return (
      white: (white * specular).clamp(0.0, 1.0),
      shade: (shade * edge * edge * math.max(-facing, 0)).clamp(0.0, 1.0),
    );
  }

  /// The hairline along the outline: whole at the edge, gone 1.5 px in.
  static double rimLine(double inside) =>
      math.max(1 - math.max(inside - 0.4, 0) / 1.1, 0).toDouble();

  /// Highlight of a light over a surface of slope [s] turned [facing] the
  /// light, less what the flat top already returns.
  static double _highlight(double s, double facing) {
    final along =
        (s * facing + _lightZ) / (math.sqrt(s * s + 1) * math.sqrt(1 + _lightZ * _lightZ));
    final flat = _lightZ / math.sqrt(1 + _lightZ * _lightZ);
    return math.max(_pow6(math.max(along, 0)) - _pow6(flat), 0);
  }

  static double _pow6(double x) => x * x * x * x * x * x;
}

/// A small lamp near the glass: it lights the surface around [center] and
/// brightens the rim. The bottom bar has one under the add button.
@immutable
class GlassLamp {
  /// Creates a lamp.
  const GlassLamp({
    required this.center,
    this.radius = 78,
    this.strength = 0.13,
    this.rimRadius = 86,
    this.rimStrength = 0.6,
  });

  /// Where the lamp is, measured from the middle of the top edge.
  final Offset center;

  /// How far its light reaches over the surface.
  final double radius;

  /// White added to the surface at the centre.
  final double strength;

  /// How far its light reaches along the rim.
  final double rimRadius;

  /// White added to the rim at the centre.
  final double rimStrength;

  @override
  bool operator ==(Object other) =>
      other is GlassLamp &&
      other.center == center &&
      other.radius == radius &&
      other.strength == strength &&
      other.rimRadius == rimRadius &&
      other.rimStrength == rimStrength;

  @override
  int get hashCode => Object.hash(center, radius, strength, rimRadius, rimStrength);
}

/// The light under a finger or a mouse pointer.
@immutable
class GlassTouch {
  /// Creates a touch light.
  const GlassTouch({required this.position, required this.strength});

  /// No touch.
  static const GlassTouch none = GlassTouch(position: Offset.zero, strength: 0);

  /// How far the light reaches.
  static const double radius = 96;

  /// White added to the surface under the finger.
  static const double surfaceGain = 0.16;

  /// White added to the rim under the finger.
  static const double rimGain = 0.5;

  /// Where it is, in the local pixels of the surface.
  final Offset position;

  /// 0 for none, 1 for a finger down.
  final double strength;

  @override
  bool operator ==(Object other) =>
      other is GlassTouch && other.position == position && other.strength == strength;

  @override
  int get hashCode => Object.hash(position, strength);
}
