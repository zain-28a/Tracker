// The liquid bubble on the bottom bar, drawn for real. Runs on both renderers:
//
//   flutter test --enable-impeller test/features/shell/shell_bubble_render_test.dart
//
// With SHOTS set to a folder it also saves every frame of the passages there,
// to be looked at.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/theme/app_theme.dart';
import 'package:disciline/features/shell/widgets/add_button.dart';
import 'package:disciline/features/shell/widgets/shell_pager.dart';
import 'package:disciline/features/shell/widgets/shell_tab_bar.dart';
import 'package:disciline/features/shell/widgets/shell_tab_pill.dart';
import 'package:disciline/l10n/app_localizations.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';

const double _dpr = 3;
const Size _screen = Size(390, 118);
const Rect _bar = Rect.fromLTWH(14, 33, 362, 66);

Future<void> _loadFonts() async {
  final material = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  for (final (family, path) in <(String, String)>[
    ('Vazirmatn', 'assets/fonts/Vazirmatn.ttf'),
    ('MaterialIcons', '$material/MaterialIcons-Regular.otf'),
  ]) {
    final bytes = await File(path).readAsBytes();
    await (FontLoader(family)..addFont(Future<ByteData>.value(bytes.buffer.asByteData()))).load();
  }
}

class _Stage {
  _Stage(this.tester, this.pager, this.language);

  final WidgetTester tester;
  final ShellPagerController pager;
  final String language;
  int _shot = 0;

  static Future<_Stage> open(
    WidgetTester tester, {
    String language = 'en',
    bool busy = false,
    int page = 0,
    BarIndicator indicator = BarIndicator.bubble,
    GlassQuality quality = GlassQuality.frosted,
    MotionPolicy policy = MotionPolicy.full,
  }) async {
    tester.view.devicePixelRatio = _dpr;
    tester.view.physicalSize = _screen * _dpr;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await _loadFonts();
      await GlassShader.load();
      expect(await LiquidLens.load(), isTrue);
    });
    final pager = ShellPagerController(vsync: tester, count: 4, page: page);
    addTearDown(pager.dispose);
    final names = language == 'ar'
        ? <String>['اليوم', 'الخط الزمني', 'التحليلات', 'المكتبة']
        : <String>['Today', 'Timeline', 'Analytics', 'Library'];
    final icons = <(IconData, IconData)>[
      (Icons.today_outlined, Icons.today_rounded),
      (Icons.timeline_rounded, Icons.timeline_rounded),
      (Icons.insert_chart_outlined_rounded, Icons.insert_chart_rounded),
      (Icons.folder_outlined, Icons.folder_rounded),
    ];
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: FeedbackScope(
          service: const NoopFeedbackService(),
          child: GlassQualityScope(
            quality: ValueNotifier<GlassQuality>(quality),
            child: MotionPolicyScope(
              policy: policy,
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: busy
                        ? const CustomPaint(painter: _Busy())
                        : const ColoredBox(color: Color(0xFF000000)),
                  ),
                  Positioned(
                    left: _bar.left,
                    right: _screen.width - _bar.right,
                    bottom: _screen.height - _bar.bottom,
                    child: GlassBottomBar(
                      contentUnderneath: busy,
                      button: AddButton(onPressed: () {}),
                      child: ShellTabBar(
                        pager: pager,
                        indicator: indicator,
                        destinations: <ShellDestination>[
                          for (final (i, name) in names.indexed)
                            ShellDestination(label: name, icon: icons[i].$1, openIcon: icons[i].$2),
                        ],
                        onSelected: (i) => pager.goTo(i, policy: MotionPolicy.full),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    return _Stage(tester, pager, language);
  }

  Future<Uint8List> pixels() async {
    late Uint8List bytes;
    await tester.runAsync(() async {
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final image = await layer.toImage(Offset.zero & _screen * _dpr);
      bytes = (await image.toByteData())!.buffer.asUint8List();
      image.dispose();
    });
    return bytes;
  }

  /// Saves the screen as the next frame of [name], where frames are wanted.
  Future<void> shoot(String name) async {
    final folder = Platform.environment['SHOTS'];
    if (folder == null) return;
    final number = '${_shot++}'.padLeft(2, '0');
    await tester.runAsync(() async {
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final image = await layer.toImage(Offset.zero & _screen * _dpr);
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      image.dispose();
      File('$folder/$name-$number.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(png.buffer.asUint8List());
    });
  }
}

/// Rows of colour and text, as when a list is scrolled under the bar.
class _Busy extends CustomPainter {
  const _Busy();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFF0B0B0D), BlendMode.src);
    const colors = <int>[0xFF7FA2FF, 0xFF62D2A2, 0xFFF08FA8, 0xFFE3B25A, 0xFFFFFFFF];
    for (var i = 0; i < 40; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH((i * 67) % size.width - 10, (i * 29) % size.height, 46, 12),
          const Radius.circular(6),
        ),
        Paint()..color = Color(colors[i % colors.length]),
      );
    }
  }

  @override
  bool shouldRepaint(_Busy oldDelegate) => false;
}

void main() {
  const frame = Duration(milliseconds: 16);

  for (final (name, language, busy) in const <(String, String, bool)>[
    ('tap', 'en', false),
    ('tap-ar-busy', 'ar', true),
  ]) {
    testWidgets('a tap sends the bubble under the button ($name)', (tester) async {
      final stage = await _Stage.open(tester, language: language, busy: busy, page: 1);
      await stage.shoot(name);
      stage.pager.goTo(2, policy: MotionPolicy.full);
      for (var i = 0; i < 26; i++) {
        await tester.pump(frame);
        await stage.shoot(name);
      }
      await tester.pumpAndSettle(frame);
      await stage.shoot(name);
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'nothing runs at rest');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a far tap crosses the whole bar', (tester) async {
    final stage = await _Stage.open(tester);
    stage.pager.goTo(3, policy: MotionPolicy.full);
    for (var i = 0; i < 26; i++) {
      await tester.pump(frame);
      await stage.shoot('far');
    }
    await tester.pumpAndSettle(frame);
    await stage.shoot('far');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a finger drags it slowly under the button and lets go', (tester) async {
    final stage = await _Stage.open(tester, page: 1);
    final finger = await tester.startGesture(_bar.topLeft + const Offset(110, 33));
    for (var i = 0; i < 60; i++) {
      await finger.moveBy(const Offset(2.5, 0));
      await tester.pump(frame);
      if (i % 4 == 3) await stage.shoot('slow');
    }
    expect(stage.pager.position, greaterThan(1.7));
    await finger.up();
    await tester.pumpAndSettle(frame);
    await stage.shoot('slow');
    expect(stage.pager.page.value, 2);
  });

  testWidgets('a drag beside the bubble moves nothing', (tester) async {
    final stage = await _Stage.open(tester);
    await tester.dragFrom(_bar.topLeft + const Offset(320, 40), const Offset(-150, 0));
    await tester.pumpAndSettle(frame);
    expect(stage.pager.position, 0);
  });

  testWidgets('the pill takes over where the bubble may not be', (tester) async {
    await _Stage.open(tester);
    expect(find.byType(LiquidLens), findsOneWidget);
    await _Stage.open(tester, indicator: BarIndicator.pill);
    expect(find.byType(LiquidLens), findsNothing);
    expect(find.byType(ShellTabPill), findsOneWidget);
    await _Stage.open(tester, quality: GlassQuality.solid);
    expect(find.byType(LiquidLens), findsNothing);
    await _Stage.open(tester, policy: MotionPolicy.reduced);
    expect(find.byType(LiquidLens), findsNothing);
  });

  testWidgets('at rest, the label under it is as white and sharp as without it', (tester) async {
    // The white of the label, in a band through its middle.
    Future<List<int>> label(BarIndicator indicator, double middle) async {
      final stage = await _Stage.open(tester, indicator: indicator, page: 1);
      final pixels = await stage.pixels();
      final width = (_screen.width * _dpr).round();
      final y = ((_bar.top + middle) * _dpr).round();
      return <int>[
        for (var x = ((_bar.left + 86) * _dpr).round(); x < (_bar.left + 126) * _dpr; x++)
          math.max(0, pixels[(y * width + x) * 4 + 1] - 128),
      ];
    }

    final bubble = await label(BarIndicator.bubble, 44.5);
    final pill = await label(BarIndicator.pill, 47);
    var difference = 0;
    for (var i = 0; i < bubble.length; i++) {
      difference += (bubble[i] - pill[i]).abs();
    }
    expect(bubble.reduce(math.max), greaterThan(100));
    expect(difference / bubble.length, lessThan(8));
  });
}
