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

  test('screen time is never backed up, and not every package is seen', () {
    const file = '<exclude domain="file" path="screen_time.db" />';
    final rules = File('$main/res/xml/data_extraction_rules.xml').readAsStringSync();
    expect(file.allMatches(rules), hasLength(2));
    expect(File('$main/res/xml/backup_rules.xml').readAsStringSync(), contains(file));
    expect(ScreenTimeStore.fileName, 'screen_time.db');
    expect(manifest, isNot(contains('QUERY_ALL_PACKAGES')));
  });
}
