import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/theme/app_metrics.dart';
import 'package:disciline/ui/glass/debug/glass_gallery.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:disciline/ui/glass/render_glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

const Key _child = Key('child');

Widget _surface({
  GlassQuality? quality,
  bool contentUnderneath = true,
  bool interactive = false,
  double pressStretch = 0,
}) => Center(
  child: GlassSurface(
    shape: GlassBottomBarShape.shape,
    material: GlassMaterial.bottomBar,
    lamp: GlassBottomBarShape.lamp,
    quality: quality,
    contentUnderneath: contentUnderneath,
    interactive: interactive,
    pressStretch: pressStretch,
    child: const SizedBox(key: _child, width: 340, height: 66),
  ),
);

int _filters(WidgetTester tester) => tester.layers.whereType<GlassFilterLayer>().length;

void main() {
  for (final quality in GlassQuality.values) {
    testWidgets('${quality.name} builds, sizes to its child and shows it', (tester) async {
      await pumpApp(tester, _surface(quality: quality));
      expect(tester.takeException(), isNull);
      expect(find.byKey(_child), findsOneWidget);
      expect(tester.getSize(find.byType(GlassSurface)), const Size(340, 66));
      expect(_filters(tester), quality == GlassQuality.solid ? 0 : 1);
    });
  }

  testWidgets('drops its backdrop filter while nothing lies underneath', (tester) async {
    await pumpApp(tester, _surface(quality: GlassQuality.frosted));
    expect(_filters(tester), 1);
    expect(GlassActivity.isFiltering, isTrue);
    await pumpApp(tester, _surface(quality: GlassQuality.frosted, contentUnderneath: false));
    expect(_filters(tester), 0);
    expect(GlassActivity.isFiltering, isFalse);
  });

  testWidgets('switches tier in place, keeping the state of its child', (tester) async {
    final quality = ValueNotifier<GlassQuality>(GlassQuality.solid);
    addTearDown(quality.dispose);
    await pumpApp(tester, GlassQualityScope(quality: quality, child: _surface()));
    final element = tester.element(find.byKey(_child));
    for (final next in <GlassQuality>[GlassQuality.frosted, GlassQuality.solid]) {
      quality.value = next;
      await tester.pump();
      expect(_filters(tester), next == GlassQuality.solid ? 0 : 1);
      expect(tester.element(find.byKey(_child)), same(element));
    }
  });

  testWidgets('without a scope, high contrast is solid', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(highContrast: true),
        child: Directionality(textDirection: TextDirection.ltr, child: _surface()),
      ),
    );
    expect(_filters(tester), 0);
  });

  testWidgets('the app root follows the glass setting', (tester) async {
    final services = await pumpApp(tester, _surface());
    await tester.pump();
    expect(_filters(tester), 1);
    await services.settings.update((s) => s.copyWith(glassQuality: GlassQuality.solid));
    await tester.pump();
    expect(_filters(tester), 0);
  });

  testWidgets('its presence fades it without losing the filter', (tester) async {
    final presence = ValueNotifier<double>(0);
    addTearDown(presence.dispose);
    await pumpApp(
      tester,
      Center(
        child: GlassToastSurface(
          presence: presence,
          child: const SizedBox(key: _child, width: 120, height: 20),
        ),
      ),
    );
    expect(_filters(tester), 0, reason: 'nothing to draw yet');
    for (final (value, filters) in const <(double, int)>[(0.5, 1), (1.02, 1), (0, 0)]) {
      presence.value = value;
      await tester.pump();
      expect(_filters(tester), filters, reason: '$value');
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('survives a fade above it', (tester) async {
    await pumpApp(tester, Opacity(opacity: 0.5, child: _surface(quality: GlassQuality.frosted)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('gives under a finger and springs back, at full motion only', (tester) async {
    Future<double> widthWhilePressed(MotionPolicy policy) async {
      await pumpApp(
        tester,
        MotionPolicyScope(
          policy: policy,
          child: _surface(quality: GlassQuality.solid, interactive: true, pressStretch: 0.02),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getTopLeft(find.byKey(_child)) + const Offset(40, 33),
      );
      await tester.pumpAndSettle();
      final width = tester.getRect(find.byKey(_child)).width;
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(_child)).width, closeTo(340, 0.1));
      return width;
    }

    expect(await widthWhilePressed(MotionPolicy.full), closeTo(346.8, 0.1));
    expect(await widthWhilePressed(MotionPolicy.reduced), closeTo(340, 0.01));
    expect(await widthWhilePressed(MotionPolicy.minimal), closeTo(340, 0.01));
  });

  for (final interactive in const <bool>[false, true]) {
    final kind = interactive ? 'interactive' : 'plain';
    testWidgets('$kind glass absorbs taps and lets those in the cradle through', (tester) async {
      var taps = 0;
      await pumpApp(
        tester,
        Stack(
          children: <Widget>[
            Positioned.fill(
              child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => taps++),
            ),
            Positioned(
              left: 0,
              top: 0,
              width: 340,
              height: 66,
              child: GlassSurface(
                shape: GlassBottomBarShape.shape,
                material: GlassMaterial.bottomBar,
                quality: GlassQuality.solid,
                interactive: interactive,
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      );
      await tester.tapAt(const Offset(60, 33));
      expect(taps, 0);
      await tester.tapAt(const Offset(170, 20));
      expect(taps, 1);
    });
  }

  for (final language in <String>['en', 'ar']) {
    testWidgets('bars keep their left to right order in $language', (tester) async {
      const start = Key('start'), end = Key('end'), button = Key('button');
      await pumpApp(
        tester,
        const Column(
          children: <Widget>[
            GlassTopBar(
              leading: SizedBox(key: start, width: 90, height: 27),
              trailing: SizedBox(key: end, width: 32, height: 32),
            ),
            GlassBottomBar(
              button: SizedBox(key: button),
              child: Row(children: <Widget>[SizedBox(key: _child, width: 40, height: 66)]),
            ),
          ],
        ),
        languageCode: language,
      );
      expect(tester.getTopLeft(find.byKey(start)).dx, 20);
      expect(tester.getTopRight(find.byKey(end)).dx, 800 - 16);
      expect(tester.getTopLeft(find.byKey(_child)).dx, 0);

      final bar = tester.getRect(find.byType(GlassBottomBar));
      expect(bar.height, GlassBottomBarShape.height);
      expect(
        tester.getRect(find.byKey(button)),
        GlassBottomBarShape.buttonRect(bar.width).shift(bar.topLeft),
      );
      expect(
        tester.getRect(find.byType(GlassSurface).last),
        GlassBottomBarShape.barRect(bar.width).shift(bar.topLeft),
      );
    });
  }

  testWidgets('the top bar clears the status bar', (tester) async {
    tester.view.viewPadding = const FakeViewPadding(top: 90);
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      const Align(
        alignment: Alignment.topCenter,
        child: GlassTopBar(leading: SizedBox(key: _child)),
      ),
    );
    final bar = tester.getRect(find.byType(GlassTopBar));
    expect(bar.height, AppSizes.topBarHeight + 30);
    expect(tester.getCenter(find.byKey(_child)).dy, 30 + AppSizes.topBarHeight / 2);
  });

  testWidgets('a sheet stops filtering once it is solid', (tester) async {
    Widget sheet(double solidity) => GlassSheetSurface(
      solidity: solidity,
      child: const SizedBox(key: _child, height: 300, width: 300),
    );
    await pumpApp(tester, Center(child: sheet(0)));
    expect(_filters(tester), 1);
    await pumpApp(tester, Center(child: sheet(1)));
    expect(_filters(tester), 0);
    expect(find.byKey(_child), findsOneWidget);
  });

  testWidgets('a toast wraps its message with a full touch target of height', (tester) async {
    await pumpApp(
      tester,
      const Center(
        child: GlassToastSurface(child: SizedBox(key: _child, width: 120, height: 20)),
      ),
    );
    expect(tester.getSize(find.byType(GlassToastSurface)), const Size(120 + 18 + 8, 52));
  });

  testWidgets('the gallery shows every surface and switches tier', (tester) async {
    await pumpApp(tester, const GlassGallery(initialQuality: GlassQuality.frosted));
    expect(find.byType(GlassSurface), findsNWidgets(4));
    await tester.tap(find.text(GlassQuality.solid.name));
    await tester.pumpAndSettle();
    expect(_filters(tester), 0);
    expect(tester.takeException(), isNull);
  });
}
