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
    this.rim = 0.56,
    this.rimSide = 0.08,
    this.haze = 0.1,
    this.shade = 0.18,
    this.frostedBlur = 14,
    this.frostedTint = const Color(0x99121214),
    this.solidFace = AppColors.glassSolid,
    this.clearWhenIdle = false,
    this.lightAngle = -2 * math.pi / 3,
  });

  /// The top bar: a deep bezel along its bottom edge, almost no blur.
  static const GlassMaterial topBar = GlassMaterial(
    refraction: 26,
    bezel: 30,
    blur: 0.8,
    tint: Color(0x0DFFFFFF),
    rim: 0.44,
    rimSide: 0.06,
    haze: 0.06,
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
    tint: Color(0x80121215),
    frostedBlur: 20,
    frostedTint: Color(0xC2141417),
    solidFace: <Color>[AppColors.sheet, AppColors.sheet],
    rim: 0.42,
    rimSide: 0.05,
    haze: 0.04,
  );

  /// Toasts: small, and dark enough to read over any tile.
  static const GlassMaterial toast = GlassMaterial(
    refraction: 18,
    bezel: 16,
    blur: 3,
    tint: Color(0x8008080A),
    frostedTint: Color(0xB8121214),
    rim: 0.5,
    rimSide: 0.07,
    haze: 0.06,
  );

  /// A slab under the top bar with names on it: dark enough to read them over
  /// what scrolls beneath, clear enough to see it bend at the edges.
  static const GlassMaterial slab = GlassMaterial(
    refraction: 22,
    bezel: 16,
    blur: 2.4,
    tint: Color(0x8F0C0C0F),
    frostedTint: Color(0xB8101013),
    rim: 0.42,
    rimSide: 0.06,
    haze: 0.05,
  );

  /// A bubble that slides over names on a [slab], stirred up by [energy], 0 to
  /// 1. As clear as the lens of a wheel, with a breath of light in it, so that
  /// it is seen where nothing passes under its edges.
  factory GlassMaterial.bubble(double energy) => GlassMaterial(
    refraction: 11 + 7 * energy,
    bezel: 13,
    blur: 0,
    tint: const Color(0x1CFFFFFF),
    saturation: 1,
    chroma: 0.12,
    rim: 0.5 + 0.12 * energy,
    rimSide: 0.1,
    haze: 0.08,
    frostedTint: const Color(0xD9242428),
    solidFace: const <Color>[Color(0xFF2A2A2E), Color(0xFF1C1C1F)],
    clearWhenIdle: true,
  );

  /// The lens over the chosen row of a wheel, stirred up by [energy], 0 to 1.
  ///
  /// Clear and sharp in the middle, where the value is read; the bend and a
  /// trace of colour are at the edges. It lies in a dark well with nothing but
  /// digits below, so where no backdrop can be read it stays clear.
  factory GlassMaterial.wheelLens(double energy) => GlassMaterial(
    refraction: 12 + 6 * energy,
    bezel: 15,
    blur: 0,
    tint: const Color(0x0DFFFFFF),
    saturation: 1,
    chroma: 0.12,
    rim: 0.4 + 0.14 * energy,
    rimSide: 0.06,
    haze: 0.07,
    clearWhenIdle: true,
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

  /// How bright the hairline along the outline gets where it faces the light
  /// and something bright lies behind the glass.
  ///
  /// The rim is a reflection, not an outline (owner decision 54): it is at its
  /// best on a short arc toward the light, comes back weaker on the far side
  /// and all but goes out in between.
  final double rim;

  /// What is left of the hairline along the sides.
  final double rimSide;

  /// The faint gain of light over the curve of the bezel, which tells the
  /// thickness of the glass. Less on large surfaces.
  final double haze;

  /// Shade gathered along the edge facing away from the light.
  final double shade;

  /// Backdrop blur (sigma) of the frosted tier.
  final double frostedBlur;

  /// Surface tint of the frosted tier.
  final Color frostedTint;

  /// Face of the solid tier, top to bottom.
  final List<Color> solidFace;

  /// Whether the glass stays clear where its backdrop cannot be read, inside a
  /// fade for example, instead of showing the plain dark face. For a lens over
  /// something that must stay readable.
  final bool clearWhenIdle;

  /// Where the light comes from, on screen: from above and a little
  /// to the left by default. It is a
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
      rim: rim,
      rimSide: rimSide,
      haze: haze,
      shade: shade,
      frostedBlur: frostedBlur,
      frostedTint: Color.lerp(frostedTint, solidFace.last.withValues(alpha: 1), t)!,
      solidFace: solidFace,
      clearWhenIdle: clearWhenIdle,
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
      other.rim == rim &&
      other.rimSide == rimSide &&
      other.haze == haze &&
      other.shade == shade &&
      other.frostedBlur == frostedBlur &&
      other.frostedTint == frostedTint &&
      other.solidFace == solidFace &&
      other.clearWhenIdle == clearWhenIdle &&
      other.lightAngle == lightAngle;

  @override
  int get hashCode => Object.hash(
    refraction,
    bezel,
    blur,
    tint,
    saturation,
    chroma,
    rim,
    rimSide,
    haze,
    shade,
    frostedBlur,
    frostedTint,
    solidFace,
    clearWhenIdle,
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

  /// What is left of the light over plain black. Glass shines with what is
  /// around it; in the dark there is little to reflect. The painted tiers
  /// cannot see their backdrop and stay at this.
  static const double inTheDark = 0.78;

  /// How much of the light returns on the side away from it.
  static const double counterLight = 0.3;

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

  /// The light over a dark backdrop at a point [inside] pixels in from an
  /// outline that faces [normal]: how much white is added and how much shade,
  /// each 0 to 1.
  static ({double white, double shade}) light({
    required double inside,
    required double bezel,
    required Offset normal,
    required Offset toLight,
    required double rim,
    required double rimSide,
    required double haze,
    required double shade,
  }) {
    final edge = 1 - (inside / bezel).clamp(0.0, 1.0);
    final facing = normal.dx * toLight.dx + normal.dy * toLight.dy;
    final line = rimLine(inside) * (rimSide + (rim - rimSide) * reflection(facing));
    final thickness = haze * edge * edge * edge * (0.4 + 0.6 * math.max(facing, 0));
    return (
      white: ((line + thickness) * inTheDark).clamp(0.0, 1.0),
      shade: (shade * edge * edge * math.max(-facing, 0)).clamp(0.0, 1.0),
    );
  }

  /// How much of the light an edge turned [facing] it (1 toward, -1 away)
  /// sends back: all of it on a short arc, a weaker answer opposite, and
  /// nothing at right angles, with no hard end between them.
  static double reflection(double facing) {
    final toward = math.max(facing, 0), away = math.max(-facing, 0);
    return toward * toward * toward + counterLight * away * away * away;
  }

  /// The hairline along the outline: whole at the edge, gone about 1 px in.
  static double rimLine(double inside) =>
      math.max(1 - math.max(inside - 0.3, 0) / 0.8, 0).toDouble();
}

/// A small lamp near the glass: it lights the surface around [center] and
/// brightens the rim. The bottom bar has one under the add button.
@immutable
class GlassLamp {
  /// Creates a lamp.
  const GlassLamp({
    required this.center,
    this.radius = 78,
    this.strength = 0.1,
    this.rimRadius = 86,
    this.rimStrength = 0.34,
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
  static const double rimGain = 0.3;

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
