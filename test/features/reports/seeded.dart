// The preview's made-up autumn over an in-memory database, for screen tests.

import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';
import '../analytics/preview_app.dart' show seedPreview;
import 'preview_app.dart' show seedTasks;

/// Services at 10:00 on [now] (a Sunday by default) with the autumn logged,
/// in a view of [size].
Future<AppServices> seededServices(
  WidgetTester tester, {
  required String language,
  Size size = const Size(390, 844),
  DateTime? now,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return (await tester.runAsync(() async {
    final services = testServices(
      clock: FixedClock(now ?? DateTime(2026, 12, 27, 10)),
      repositories: await SembastRepositories.inMemory(),
      settings: AppSettings(languageCode: language),
    );
    await seedPreview(services, arabic: language == 'ar');
    await seedTasks(services, arabic: language == 'ar');
    return services;
  }))!;
}

/// Lets the database answer and the motion finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}
