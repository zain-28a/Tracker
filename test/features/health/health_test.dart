import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/data/health/health_source.dart';
import 'package:disciline/domain/health/health_data.dart';
import 'package:disciline/features/health/health_screen.dart';
import 'package:disciline/features/health/health_section.dart';
import 'package:disciline/features/health/health_tile.dart';
import 'package:disciline/features/settings/settings_screen.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_health.dart';
import '../../support/test_app.dart';

// The clock of the tests stands at 19:00 on 28 December 2026.
DateTime at(int date, int hour, [int minute = 0]) => DateTime(2026, 12, date, hour, minute);

FakeHealth filled() => FakeHealth()
  ..grant = (sleep: true, heart: true)
  ..recordedSleep = SleepData(sessions: <HealthSpan>[HealthSpan(at(27, 23, 40), at(28, 7, 5))])
  ..recordedHeart = <HeartSample>[HeartSample(at(28, 8), 60), HeartSample(at(28, 9), 80)];

Future<AppServices> pump(
  WidgetTester tester,
  Widget child,
  FakeHealth health, {
  String language = 'en',
  bool enabled = true,
}) async {
  final services = await pumpApp(
    tester,
    child,
    services: testServices(
      settings: AppSettings(languageCode: language, healthEnabled: enabled),
      health: health,
    ),
  );
  await tester.pumpAndSettle();
  return services;
}

Widget scrolled(Widget child) => SingleChildScrollView(child: child);

void main() {
  test('the switch is off by default, kept, and not taken from a file', () {
    expect(const AppSettings().healthEnabled, isFalse);
    const on = AppSettings(healthEnabled: true);
    expect(AppSettings.fromMap(on.toMap()).healthEnabled, isTrue);
    expect(on.takenOverFrom(const AppSettings()).healthEnabled, isFalse);
    expect(const AppSettings().takenOverFrom(on).healthEnabled, isTrue);
  });

  testWidgets('turning it on asks for permission; nothing is read before', (tester) async {
    final health = FakeHealth();
    final services = await pump(tester, scrolled(const HealthSection()), health, enabled: false);
    expect((health.requests, health.reads), (0, 0));

    await tester.tap(find.byType(AppToggle));
    await tester.pumpAndSettle();
    expect(services.settings.value.healthEnabled, isTrue);
    expect(health.requests, 1);
    expect(find.text('Connected.'), findsOneWidget);
  });

  testWidgets('a refusal is said, and can be tried again', (tester) async {
    final health = FakeHealth()..onRequest = (sleep: false, heart: false);
    await pump(tester, scrolled(const HealthSection()), health);
    expect(find.textContaining('Reading is not allowed'), findsOneWidget);
    expect(health.reads, 0);

    health.onRequest = (sleep: true, heart: false);
    await tester.tap(find.text('Allow reading'));
    await tester.pumpAndSettle();
    expect(find.text('Reading heart rate is not allowed.'), findsOneWidget);
  });

  testWidgets('Health Connect missing or out of date', (tester) async {
    final health = FakeHealth()..state = HealthAvailability.needsInstall;
    await pump(tester, scrolled(const HealthTile()), health);
    await tester.tap(find.text('Install or update'));
    await tester.pumpAndSettle();
    expect((health.installs, health.requests, health.reads), (1, 0, 0));
  });

  testWidgets('no health store on the device', (tester) async {
    final health = FakeHealth()..state = HealthAvailability.unavailable;
    await pump(tester, scrolled(const HealthTile()), health);
    expect(find.text('Health Connect cannot be used on this device.'), findsOneWidget);
    expect(find.byType(AppChip), findsNothing);
  });

  testWidgets('permission taken back is noticed on return', (tester) async {
    final health = filled();
    await pump(tester, scrolled(const HealthTile()), health);
    expect(find.textContaining('70'), findsOneWidget);

    health.grant = (sleep: false, heart: false);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.textContaining('Reading is not allowed'), findsOneWidget);
    expect(find.textContaining('70'), findsNothing);
  });

  testWidgets('a failed read offers to try again without asking again', (tester) async {
    final health = filled()..failure = StateError('no');
    await pump(tester, scrolled(const HealthTile()), health);
    health.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(health.requests, 0);
    expect(find.textContaining('70'), findsOneWidget);
  });

  testWidgets('a failed sleep reading leaves the heart rate, and says what failed', (tester) async {
    final health = filled()..sleepFailure = StateError('no');
    await pump(tester, const HealthScreen(), health);
    expect(find.text('The data could not be read.'), findsOneWidget);
    expect(find.textContaining('sleep: StateError'), findsOneWidget);
    expect(find.textContaining('70'), findsWidgets);
  });

  testWidgets('after asking in vain the button opens the page of the system', (tester) async {
    final health = FakeHealth()..onRequest = (sleep: false, heart: false);
    await pump(tester, scrolled(const HealthTile()), health);
    await tester.tap(find.text('Allow reading'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Health Connect'));
    await tester.pumpAndSettle();
    expect((health.requests, health.settingsPages), (1, 1));
  });

  testWidgets('no data is said as such', (tester) async {
    await pump(tester, const HealthScreen(), FakeHealth()..grant = (sleep: true, heart: true));
    expect(find.text('No sleep recorded in the last 7 days.'), findsOneWidget);
    expect(find.text('No heart rate recorded in the last 7 days.'), findsOneWidget);
  });

  for (final language in <String>['en', 'ar']) {
    for (final size in <Size>[const Size(360, 800), const Size(1280, 800)]) {
      testWidgets('the week in $language at ${size.width.round()}', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pump(tester, const HealthScreen(), filled(), language: language);
        expect(tester.takeException(), isNull);
        expect(find.textContaining(language == 'en' ? '7 h 25 min' : '7 س 25 د'), findsWidgets);
        expect(find.textContaining(language == 'en' ? 'bpm' : 'نبضة/د'), findsWidgets);
      });
    }
  }

  testWidgets('Settings shows nothing about it where there is no store', (tester) async {
    await pump(tester, const SettingsScreen(), FakeHealth()..isSupported = false);
    expect(find.byType(HealthSection), findsNothing);
  });
}
