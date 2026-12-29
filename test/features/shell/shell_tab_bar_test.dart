import 'dart:math' as math;

import 'package:disciline/core/theme/app_colors.dart';
import 'package:disciline/features/shell/widgets/shell_pager.dart';
import 'package:disciline/features/shell/widgets/shell_tab_bar.dart';
import 'package:disciline/features/shell/widgets/shell_tab_layout.dart';
import 'package:disciline/features/shell/widgets/shell_tab_pill.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../today/today_harness.dart';
import 'shell_harness.dart';

double _luminance(Color c) => c.computeLuminance();

double _contrast(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// The drawn rectangle of [finder], its transforms applied.
Rect _drawn(WidgetTester tester, Finder finder) {
  final box = tester.renderObject<RenderBox>(finder);
  return MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);
}

/// The two sizes of a tab's label: idle first, open second.
Finder _labels(String label) =>
    find.descendant(of: find.byType(ShellTabBar), matching: find.text(label));

void main() {
  test('labels keep 4.5 to 1 over the worst backdrops on every tier', () {
    const shade = Color.fromRGBO(0, 0, 0, ShellTabShade.strength);
    // The pill is brightest at its top, above the labels: count it in full.
    final pill = AppColors.ink.withValues(alpha: ShellTabPill.topLight);
    final surfaces = <String, Color>{
      for (final backdrop in <Color>[
        AppColors.ink,
        ...AppColors.trackerPalette,
      ]) ...<String, Color>{
        'refractive over $backdrop': Color.alphaBlend(GlassMaterial.bottomBar.tint, backdrop),
        'frosted over $backdrop': Color.alphaBlend(GlassMaterial.bottomBar.frostedTint, backdrop),
      },
      'solid': GlassMaterial.bottomBar.solidFace.first,
    };
    surfaces.forEach((name, surface) {
      final behind = Color.alphaBlend(shade, surface);
      expect(_contrast(AppColors.tabIdle, behind), greaterThan(4.5), reason: name);
      expect(
        _contrast(AppColors.ink, Color.alphaBlend(pill, behind)),
        greaterThan(4.5),
        reason: '$name, open',
      );
    });
    expect(_luminance(AppColors.tabIdle), greaterThan(0.55));
  });

  test('the open tab takes room from its neighbour and from nobody else', () {
    const layout = ShellTabLayout(count: 4, width: 360);
    expect(layout.widthOf(0, 0), greaterThan(layout.widthOf(1, 0) * 1.3));
    expect(layout.widthOf(2, 0), layout.widthOf(3, 0));
    expect(layout.widthOf(0, 0) + layout.widthOf(1, 0), closeTo(layout.touchWidth * 2, 1e-9));
    for (var p = 0.0; p <= 3; p += 0.1) {
      for (var i = 0; i < 3; i++) {
        expect(layout.centerOf(i, p), lessThan(layout.centerOf(i + 1, p)));
      }
    }
    // A side with one tab less holds it in the middle, at the same size.
    const three = ShellTabLayout(count: 3, leading: 1, width: 360);
    const side = (360 - ShellTabLayout.centerGap) / 2 - ShellTabLayout.edge;
    for (var p = 0.0; p <= 2; p += 0.25) {
      expect(three.centerOf(0, p), closeTo(ShellTabLayout.edge + side / 2, 1e-9));
    }
    expect(three.widthOf(0, 0), layout.widthOf(0, 0));
    expect(three.centerOf(1, 1), layout.centerOf(2, 2));
    expect(three.centerOf(2, 2), layout.centerOf(3, 3));
    // Any number of tabs will do.
    const six = ShellTabLayout(count: 6, width: 440);
    expect(six.markAt(5).center, closeTo(440 - ShellTabLayout.edge - six.widthOf(5, 5) / 2, 1e-9));
  });

  for (final language in <String>['en', 'ar']) {
    testWidgets('[$language] labels fit a small phone with large text', (tester) async {
      final l10n = stringsOf(language);
      final names = <String>[
        l10n.tabToday,
        l10n.shellTabTimeline,
        l10n.tabAnalytics,
        l10n.shellTabLibrary,
      ];
      final harness = await openHarness(tester, language);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpScreen(tester, harness, shell, size: const Size(360, 640));
      final bar = tester.getRect(find.byType(ShellTabBar));
      for (var open = 0; open < names.length; open++) {
        await tester.tap(tabNamed(names[open]));
        await settle(tester);
        final rects = <Rect>[
          for (var i = 0; i < names.length; i++)
            _drawn(tester, _labels(names[i]).at(i == open ? 1 : 0)),
        ];
        for (var i = 0; i < rects.length; i++) {
          expect(bar.deflate(4).contains(rects[i].centerLeft), isTrue, reason: names[i]);
          expect(bar.deflate(4).contains(rects[i].centerRight), isTrue, reason: names[i]);
          if (i > 0) {
            expect(rects[i].left - rects[i - 1].right, greaterThan(1), reason: names[i]);
          }
        }
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('[$language] the open label is clearly larger and follows the pages', (
      tester,
    ) async {
      final l10n = stringsOf(language);
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, shell);
      double height(String label, int form) => _drawn(tester, _labels(label).at(form)).height;
      expect(height(l10n.tabToday, 1), greaterThan(height(l10n.shellTabTimeline, 0) * 1.2));

      final todayOpen = height(l10n.tabToday, 1);
      final timelineIdle = height(l10n.shellTabTimeline, 1);
      final pager = tester.widget<ShellPager>(find.byType(ShellPager)).controller;
      final finger = await tester.startGesture(const Offset(250, 620));
      await finger.moveBy(const Offset(-40, 0));
      await finger.moveBy(const Offset(-160, 0));
      await tester.pump();
      final middle = pager.position;
      expect(middle, inExclusiveRange(0.3, 0.7));
      // Half way, one has given up what the other has gained.
      expect(height(l10n.tabToday, 1), lessThan(todayOpen * 0.95));
      expect(height(l10n.shellTabTimeline, 1), greaterThan(timelineIdle * 1.05));
      await finger.moveBy(const Offset(190, 0));
      await tester.pump();
      expect(pager.position, lessThan(0.1));
      await finger.up();
      await settle(tester);
      expect(pager.position, 0);
    });
  }
}
