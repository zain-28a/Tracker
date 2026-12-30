// When the app syncs by itself, and what it says about it.

import 'dart:typed_data';

import 'package:disciline/data/cloud/cloud_exception.dart';
import 'package:disciline/features/account/cloud_account.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'account_harness.dart';

Future<void> _until(bool Function() condition) async {
  for (var i = 0; !condition(); i++) {
    if (i == 500) fail('It did not happen.');
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AccountHarness h;
  setUp(() async {
    h = await AccountHarness.open();
    h.service.addUser('a@b.co', 'secret1');
    h.service.addUser('c@b.co', 'secret1');
    addTearDown(h.account.dispose);
  });

  Future<void> idle() => _until(() => !h.account.isSyncing);

  test('without a sign-in nothing is ever sent', () async {
    await h.account.start();
    await h.data.addTracker();
    await h.account.sync();
    expect(h.account.isSignedIn, isFalse);
    expect(h.service.requests, isEmpty);
  });

  test('signing in syncs, and a restart takes the session up again', () async {
    await h.account.start();
    await h.data.addTracker();
    await h.account.signIn(' a@b.co ', 'secret1');
    await idle();
    expect(h.account.syncedAt, h.data.clock.now());
    expect(h.account.problem, isNull);
    expect(h.service.of('a@b.co').contents.keys, <String>['trackers/t']);

    h.account.signOut().ignore();
    await h.account.signIn('a@b.co', 'secret1');
    await idle();
    final restarted = AccountHarness.accountOver(h.data, h.service, h.store);
    addTearDown(restarted.dispose);
    final before = h.syncs;
    await restarted.start();
    expect(restarted.email, 'a@b.co');
    expect(restarted.syncedAt, isNotNull);
    await _until(() => !restarted.isSyncing);
    expect(h.syncs, greaterThan(before));
  });

  test('a restart offline keeps the user signed in and says why nothing moves', () async {
    await h.account.start();
    await h.account.signIn('a@b.co', 'secret1');
    await idle();
    h.service.isOnline = false;
    await h.data.addTracker();
    await h.account.sync();
    expect(h.account.isSignedIn, isTrue);
    expect(h.account.problem, CloudProblem.offline);
    h.service.isOnline = true;
    await h.account.sync();
    expect(h.account.problem, isNull);
    expect(h.service.of('a@b.co').contents, hasLength(1));
  });

  test('a change during a sync goes with a second round', () async {
    await h.account.start();
    await h.account.signIn('a@b.co', 'secret1');
    await idle();
    var changed = false;
    h.service.before = (request) async {
      if (changed || !request.url.path.endsWith('sync_pull')) return;
      changed = true;
      // Not waited for: it takes the lanes the sync may hold.
      h.data.addTracker().ignore();
    };
    await h.account.sync();
    expect(h.service.of('a@b.co').contents, hasLength(1));
  });

  test('an ended session signs out and asks for the password', () async {
    await h.account.start();
    await h.data.addTracker();
    await h.account.signIn('a@b.co', 'secret1');
    await idle();
    h.service.endSessions();
    await h.account.sync();
    expect(h.account.isSignedIn, isFalse);
    expect(h.account.problem, CloudProblem.sessionEnded);
    expect(await h.data.repositories.trackers.all(), hasLength(1));
    await h.account.signIn('a@b.co', 'secret1');
    await idle();
    expect(h.account.problem, isNull);
  });

  test('records of one account go to another only when asked', () async {
    await h.account.start();
    await h.data.addTracker();
    await h.account.signIn('a@b.co', 'secret1');
    await idle();
    await h.account.signOut();
    await h.account.signIn('c@b.co', 'secret1');
    await idle();
    expect(h.account.problem, CloudProblem.otherAccount);
    expect(h.account.syncedAt, isNull);
    expect(h.service.of('c@b.co').contents, isEmpty);
    await h.account.addToThisAccount();
    expect(h.account.problem, isNull);
    expect(h.service.of('c@b.co').contents, hasLength(1));
  });

  test('changing the account in the middle of a sync mixes nothing', () async {
    await h.account.start();
    await h.data.addTracker();
    var left = false;
    h.service.before = (request) async {
      if (left || !request.url.path.endsWith('sync_pull')) return;
      left = true;
      await h.account.signOut();
      await h.account.signIn('c@b.co', 'secret1');
    };
    await h.account.signIn('a@b.co', 'secret1');
    await idle();
    expect(h.account.email, 'c@b.co');
    expect(h.account.problem, CloudProblem.otherAccount);
    expect(h.service.of('a@b.co').contents, isEmpty);
    expect(h.service.of('c@b.co').contents, isEmpty);
  });

  testWidgets('syncs after a change, from time to time, and when it comes back', (tester) async {
    Future<void> pass(Duration time) async {
      await tester.pump(time);
      for (var i = 0; i < 60; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
        await tester.pump(const Duration(milliseconds: 1));
      }
    }

    await tester.runAsync(h.account.start);
    h.account.signIn('a@b.co', 'secret1').ignore();
    await pass(Duration.zero);
    expect(h.syncs, 1);
    h.data.addTracker().ignore();
    await pass(CloudAccount.changeDelay ~/ 2);
    expect(h.syncs, 1);
    await pass(CloudAccount.changeDelay);
    expect(h.syncs, 2);
    expect(h.service.of('a@b.co').contents, hasLength(1));
    await pass(CloudAccount.interval);
    expect(h.syncs, 3);

    for (final state in <AppLifecycleState>[AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await pass(CloudAccount.interval * 3);
    expect(h.syncs, 3, reason: 'nothing to send, and nobody looking');
    for (final state in <AppLifecycleState>[
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await pass(Duration.zero);
    expect(h.syncs, 4);
    h.account.signOut().ignore();
    await pass(CloudAccount.interval * 2);
    expect(h.syncs, 4);
  });

  group('deleting the account', () {
    setUp(() async {
      await h.account.start();
      await h.data.addTracker();
      await h.account.signIn('a@b.co', 'secret1');
      await idle();
      final pictures = h.service.of('a@b.co').pictures;
      for (var i = 0; i < 230; i++) {
        pictures['p$i'] = Uint8List(1);
      }
    });

    test('takes everything out of the cloud and leaves this device whole', () async {
      h.data.clock.advance(const Duration(days: 1));
      final before = await h.data.repositories.trackers.all();
      await h.account.deleteAccount('secret1');
      expect(h.service.has('a@b.co'), isFalse);
      expect(h.service.has('c@b.co'), isTrue);
      expect(h.account.isSignedIn, isFalse);
      expect(h.account.wasDeleted, isTrue);
      expect(h.store.session, isNull);
      expect(await h.data.repositories.trackers.all(), hasLength(before.length));
      // Another account can take the records in without being asked.
      await h.account.signIn('c@b.co', 'secret1');
      await idle();
      expect(h.account.problem, isNull);
      expect(h.service.of('c@b.co').contents, hasLength(1));
    });

    test('needs the password, and a wrong one changes nothing', () async {
      await expectLater(
        h.account.deleteAccount('wrong'),
        throwsA(isA<CloudException>().having((e) => e.problem, 'p', CloudProblem.wrongCredentials)),
      );
      expect(h.account.isSignedIn, isTrue);
      expect(h.service.of('a@b.co').pictures, hasLength(230));
      await idle();
      expect(h.account.problem, isNull);
    });

    test('that stops half way leaves an account that syncs on', () async {
      h.service.before = (request) async {
        if (request.url.path.endsWith('delete_account')) h.service.isBroken = true;
      };
      await expectLater(h.account.deleteAccount('secret1'), throwsA(isA<CloudException>()));
      h.service
        ..before = null
        ..isBroken = false;
      expect(h.account.isSignedIn, isTrue);
      await idle();
      await h.account.sync();
      expect(h.account.problem, isNull);
      expect(h.service.of('a@b.co').contents, hasLength(1));
    });
  });

  test('a new password signs in and syncs', () async {
    await h.account.start();
    await h.data.addTracker();
    await h.account.requestPasswordReset(' a@b.co ');
    await h.account.resetPassword('a@b.co', ' ${h.service.codes['a@b.co']} ', 'a new secret');
    await idle();
    expect(h.account.problem, isNull);
    expect(h.service.of('a@b.co').contents, hasLength(1));
  });
}
