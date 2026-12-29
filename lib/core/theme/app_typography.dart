import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// The three bundled font families. All three are variable fonts.
abstract final class AppFonts {
  /// Arabic and interface text.
  static const String ui = 'Vazirmatn';

  /// Figures and Latin interface text.
  static const String figures = 'Figtree';

  /// The wordmark only.
  static const String wordmark = 'Sora';
}

/// Text styles of the app.
///
/// Interface text is set in Vazirmatn (it carries both Arabic and Latin) and
/// figures in Figtree with tabular numerals, so a changing number never
/// shifts its neighbours. Arabic text never gets letter spacing; the negative
/// tracking below is on figure styles only, which hold Western digits.
///
/// Font sizes are never animated. To change emphasis, cross-fade two styles.
abstract final class AppText {
  /// The page title: 31, bold.
  static final TextStyle title = _ui(31, FontWeight.w700, height: 1.25);

  /// A sheet or section heading: 18, bold.
  static final TextStyle heading = _ui(18, FontWeight.w700);

  /// The name in a list row: 15, medium.
  static final TextStyle rowTitle = _ui(15, FontWeight.w500);

  /// A tile's title: 14, semibold.
  static final TextStyle tileTitle = _ui(14, FontWeight.w600);

  /// Running text: 14.5, regular.
  static final TextStyle body = _ui(14.5, FontWeight.w400, color: AppColors.soft, height: 1.5);

  /// Text typed into a field: 16, regular.
  static final TextStyle field = _ui(16, FontWeight.w400);

  /// Captions above figures and under rows: 12.5, muted.
  static final TextStyle caption = _ui(12.5, FontWeight.w400, color: AppColors.muted);

  /// The second line of a row: 12, muted.
  static final TextStyle meta = _ui(12, FontWeight.w400, color: AppColors.muted);

  /// Chips and pills: 13.
  static final TextStyle chip = _ui(13, FontWeight.w400);

  /// A segment of a segmented control: 13.5.
  static final TextStyle segment = _ui(13.5, FontWeight.w400, color: AppColors.muted);

  /// A bottom bar tab label: 11.5.
  static final TextStyle tab = _ui(11.5, FontWeight.w400, color: AppColors.tabIdle);

  /// The label of a full-width primary button: 16, bold, on white.
  static final TextStyle button = _ui(16, FontWeight.w700, color: AppColors.onWhite);

  /// The label of a small capsule button: 13.5, semibold, on white.
  static final TextStyle buttonSmall = _ui(13.5, FontWeight.w600, color: AppColors.onWhite);

  /// The hero figure: 60, bold.
  static final TextStyle figureHero = _figure(60, FontWeight.w700, letterSpacing: -1.5);

  /// The unit beside the hero figure: 21, semibold, muted.
  static final TextStyle figureHeroUnit = _figure(21, FontWeight.w600, color: AppColors.muted);

  /// A large figure, such as the running timer: 31, bold.
  static final TextStyle figureLarge = _figure(31, FontWeight.w700, letterSpacing: -1);

  /// The figure of a small tile: 25, bold.
  static final TextStyle figureMedium = _figure(25, FontWeight.w700, letterSpacing: -1);

  /// A value in a list row: 15, semibold.
  static final TextStyle figureRow = _figure(15, FontWeight.w600, height: 1.4);

  /// Small figures on axes and labels: 11, muted.
  static final TextStyle figureSmall = _figure(
    11,
    FontWeight.w500,
    color: AppColors.muted,
    height: 1.4,
  );

  /// The wordmark "Disciline": Sora 800 at 27. The top bar also stretches it
  /// 12% taller with [wordmarkStretch].
  static final TextStyle wordmark = TextStyle(
    fontFamily: AppFonts.wordmark,
    fontFamilyFallback: const <String>[AppFonts.figures],
    fontSize: 27,
    fontWeight: FontWeight.w800,
    fontVariations: const <FontVariation>[FontVariation.weight(800)],
    letterSpacing: -0.6,
    height: 1,
    color: AppColors.ink,
    decoration: TextDecoration.none,
  );

  /// Vertical scale applied to the wordmark (`Transform.scale(scaleY:)`).
  static const double wordmarkStretch = 1.12;

  /// A strut that pins the line height of [style], so mixed Arabic and Latin
  /// lines keep one height.
  static StrutStyle strut(TextStyle style) =>
      StrutStyle.fromTextStyle(style, forceStrutHeight: true);

  /// [style] at another weight. Use this instead of `copyWith(fontWeight:)`:
  /// the fonts are variable, and the weight axis has to move with the weight.
  static TextStyle weighted(TextStyle style, FontWeight weight) => style.copyWith(
    fontWeight: weight,
    fontVariations: <FontVariation>[FontVariation.weight(weight.value.toDouble())],
  );

  static TextStyle _ui(
    double size,
    FontWeight weight, {
    Color color = AppColors.ink,
    double height = 1.4,
  }) => TextStyle(
    fontFamily: AppFonts.ui,
    fontFamilyFallback: const <String>[AppFonts.figures],
    fontSize: size,
    fontWeight: weight,
    fontVariations: <FontVariation>[FontVariation.weight(weight.value.toDouble())],
    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    // Said out loud: a style without it inherits Material's tracking under a
    // Scaffold, which breaks the joins of Arabic letters.
    letterSpacing: 0,
    height: height,
    leadingDistribution: TextLeadingDistribution.even,
    color: color,
    decoration: TextDecoration.none,
  );

  static TextStyle _figure(
    double size,
    FontWeight weight, {
    Color color = AppColors.ink,
    double letterSpacing = 0,
    double height = 1,
  }) => TextStyle(
    fontFamily: AppFonts.figures,
    fontFamilyFallback: const <String>[AppFonts.ui],
    fontSize: size,
    fontWeight: weight,
    fontVariations: <FontVariation>[FontVariation.weight(weight.value.toDouble())],
    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    letterSpacing: letterSpacing,
    height: height,
    leadingDistribution: TextLeadingDistribution.even,
    color: color,
    decoration: TextDecoration.none,
  );
}
