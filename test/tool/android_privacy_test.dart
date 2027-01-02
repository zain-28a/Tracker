// What the Android project promises in docs/security.md. No Android build runs in the
// tests, so this reads the files.

import 'dart:io';

import 'package:disciline/data/screen_time/screen_time_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const main = 'android/app/src/main';
  final manifest = File('$main/AndroidManifest.xml').readAsStringSync();

  test('no traffic in the clear, and no pages opened by links', () {
    expect(manifest, contains('android:usesCleartextTraffic="false"'));
    expect(manifest, matches(RegExp(r'flutter_deeplinking_enabled"\s+android:value="false"')));
  });

  test('only the ways in that Android itself needs are open', () {
    final open = RegExp(r'<(activity|activity-alias|receiver|service|provider)\b[^>]*>')
        .allMatches(manifest)
        .map((match) => match[0]!)
        .where((tag) => !tag.contains('android:exported="false"'))
        .map((tag) => RegExp('android:name="([^"]+)"').firstMatch(tag)![1]);
    expect(open, <String>['.MainActivity', 'ViewPermissionUsageActivity']);
  });

  test('backups are encrypted, and never hold the session', () {
    expect(manifest, contains('android:dataExtractionRules="@xml/data_extraction_rules"'));
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
    final rules = File('$main/res/xml/data_extraction_rules.xml').readAsStringSync();
    expect(rules, contains('<cloud-backup disableIfNoEncryptionCapabilities="true">'));
    expect('<exclude domain="sharedpref" path="." />'.allMatches(rules), hasLength(2));
    final older = File('$main/res/xml/backup_rules.xml').readAsStringSync();
    expect(older, isNot(contains('domain="sharedpref"')));
    expect('requireFlags="clientSideEncryption"'.allMatches(older), hasLength(1));
  });

  test('the channels have the same names on both sides, and are registered', () {
    const kotlin = '$main/kotlin/com/disciline/disciline';
    final activity = File('$kotlin/MainActivity.kt').readAsStringSync();
    expect(activity, contains(': FlutterFragmentActivity()'));
    for (final (name, plugin, dart) in <(String, String, String)>[
      (
        'disciline/screen_time',
        'screentime/ScreenTimePlugin',
        'lib/data/screen_time/android_screen_time_source.dart',
      ),
      (
        'disciline/health',
        'health/HealthSettingsPlugin',
        'lib/data/health/health_connect_source.dart',
      ),
    ]) {
      expect(File('$kotlin/$plugin.kt').readAsStringSync(), contains('"$name"'));
      expect(File(dart).readAsStringSync(), contains("MethodChannel('$name')"));
      expect(activity, contains('plugins.add(${plugin.split('/').last}())'));
    }
  });

  test('Health Connect is asked for what is read, and can show why', () {
    final asked = RegExp(r'android\.permission\.health\.(\w+)')
        .allMatches(manifest)
        .map((m) => m[1]);
    expect(asked, <String>['READ_SLEEP', 'READ_HEART_RATE']);
    expect(manifest, contains('androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE'));
    expect(manifest, contains('android.intent.action.VIEW_PERMISSION_USAGE'));
    expect(manifest, contains('android.intent.category.HEALTH_PERMISSIONS'));
  });

  test('screen time is never backed up, and not every package is seen', () {
    const file = '<exclude domain="file" path="screen_time.db" />';
    final rules = File('$main/res/xml/data_extraction_rules.xml').readAsStringSync();
    expect(file.allMatches(rules), hasLength(2));
    expect(File('$main/res/xml/backup_rules.xml').readAsStringSync(), contains(file));
    expect(ScreenTimeStore.fileName, 'screen_time.db');
    expect(manifest, isNot(contains('QUERY_ALL_PACKAGES')));
  });
}
