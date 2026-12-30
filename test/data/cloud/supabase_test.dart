// The adapter to Supabase over fake HTTP: accounts, sessions, and the sync of two
// devices through it.

import 'dart:convert';
import 'dart:typed_data';

import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/cloud/cloud_config.dart';
import 'package:disciline/data/cloud/cloud_exception.dart';
import 'package:disciline/data/cloud/cloud_session.dart';
import 'package:disciline/data/cloud/supabase_auth.dart';
import 'package:disciline/data/cloud/supabase_remote_store.dart';
import 'package:disciline/data/sync/remote_store.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/fake_supabase.dart';
import '../sync/sync_harness.dart';

Matcher throwsProblem(CloudProblem problem) =>
    throwsA(isA<CloudException>().having((e) => e.problem, 'problem', problem));

void main() {
  late FixedClock clock;
  late FakeSupabase service;
  late MemorySessionStore store;
  late SupabaseAuth auth;

  SupabaseAuth authOver(SessionStore store, {http.Client? client}) => SupabaseAuth(
    config: FakeSupabase.config,
    client: client ?? service.client(),
    store: store,
    clock: clock,
  );

  setUp(() {
    clock = FixedClock(DateTime(2026, 12, 10, 12));
    service = FakeSupabase(clock);
    store = MemorySessionStore();
    auth = authOver(store);
  });

  group('configuration', () {
    test('needs both values, a safe address and a key that may be public', () {
      expect(CloudConfig.fromEnvironment(), isNull, reason: 'a build without values');
      expect(CloudConfig.of(url: '', key: 'k'), isNull);
      expect(CloudConfig.of(url: 'https://x.supabase.co', key: ' '), isNull);
      expect(CloudConfig.of(url: 'x.supabase.co', key: 'k'), isNull);
      expect(CloudConfig.of(url: 'http://x.supabase.co', key: 'k'), isNull);
      expect(CloudConfig.of(url: 'https://x.supabase.co', key: 'sb_secret_1'), isNull);
      String jwt(String role) =>
          'e30.${base64Url.encode(utf8.encode('{"role":"$role"}')).replaceAll('=', '')}.x';
      expect(CloudConfig.of(url: 'https://x.supabase.co', key: jwt('service_role')), isNull);
      expect(CloudConfig.of(url: 'https://x.supabase.co', key: 'a.b.c'), isNull);
      expect(CloudConfig.of(url: 'https://x.supabase.co', key: jwt('anon')), isNotNull);
      final config = CloudConfig.of(url: ' https://x.supabase.co/ ', key: ' k ')!;
      expect(config.key, 'k');
      expect(
        '${config.resolve('/auth/v1/token', {'a': 'b'})}',
        'https://x.supabase.co/auth/v1/token?a=b',
      );
    });
  });

  group('accounts', () {
    test('sign up, sign out, sign in', () async {
      final session = (await auth.signUp('a@b.co', 'secret1'))!;
      expect(session.email, 'a@b.co');
      expect(store.session!.accessToken, session.accessToken);
      await auth.signOut();
      expect(auth.session, isNull);
      expect(store.session, isNull);
      expect(service.requests.last.url.path, '/auth/v1/logout');
      expect((await auth.signIn('a@b.co', 'secret1')).userId, session.userId);
      expect(service.requests.last.headers, isNot(contains('Authorization')));
    });

    test('an address that has to be confirmed', () async {
      service.confirmsEmails = true;
      expect(await auth.signUp('a@b.co', 'secret1'), isNull);
      await expectLater(auth.signIn('a@b.co', 'secret1'), throwsProblem(CloudProblem.unconfirmed));
      service.confirm('a@b.co');
      await auth.signIn('a@b.co', 'secret1');
      await expectLater(auth.signUp('a@b.co', 'secret2'), throwsProblem(CloudProblem.emailTaken));
    });

    test('each refusal is told apart', () async {
      service.addUser('a@b.co', 'secret1');
      await expectLater(
        auth.signIn('a@b.co', 'wrong'),
        throwsProblem(CloudProblem.wrongCredentials),
      );
      await expectLater(auth.signUp('a@b.co', 'secret1'), throwsProblem(CloudProblem.emailTaken));
      await expectLater(auth.signUp('c@b.co', '1'), throwsProblem(CloudProblem.weakPassword));
      service.isBroken = true;
      await expectLater(auth.signIn('a@b.co', 'secret1'), throwsProblem(CloudProblem.service));
      service.isOnline = false;
      await expectLater(auth.signIn('a@b.co', 'secret1'), throwsProblem(CloudProblem.offline));
      final busy = authOver(store, client: MockClient((_) async => http.Response('{}', 429)));
      await expectLater(busy.signIn('a@b.co', 'x'), throwsProblem(CloudProblem.tooManyAttempts));
      expect(auth.session, isNull);
    });

    test('signing out works offline', () async {
      await auth.signUp('a@b.co', 'secret1');
      service.isOnline = false;
      await auth.signOut();
      expect(store.session, isNull);
    });

    test('a damaged session is none', () {
      expect(() => CloudSession.fromJson(<String, Object?>{'userId': 1}), throwsFormatException);
    });
  });

  group('a forgotten password', () {
    setUp(() => service.addUser('a@b.co', 'secret1'));

    test('is replaced with the code from the email, and other devices are signed out', () async {
      final other = authOver(MemorySessionStore());
      await other.signIn('a@b.co', 'secret1');
      await auth.requestPasswordReset('a@b.co');
      await auth.requestPasswordReset('nobody@b.co');
      expect(service.codes.keys, <String>['a@b.co']);
      await expectLater(
        auth.resetPassword('a@b.co', '000000', 'a new secret'),
        throwsProblem(CloudProblem.wrongCode),
      );
      expect(auth.session, isNull);
      await auth.resetPassword('a@b.co', service.codes['a@b.co']!, 'a new secret');
      expect(store.session, isNotNull);
      await SupabaseRemoteStore(auth).pull(cursor: null, limit: 1);
      await expectLater(
        SupabaseRemoteStore(other).pull(cursor: null, limit: 1),
        throwsProblem(CloudProblem.sessionEnded),
      );
      await expectLater(
        other.signIn('a@b.co', 'secret1'),
        throwsProblem(CloudProblem.wrongCredentials),
      );
    });

    test('a refused password does not cost the code, and signs nobody in', () async {
      await auth.requestPasswordReset('a@b.co');
      final code = service.codes['a@b.co']!;
      await expectLater(
        auth.resetPassword('a@b.co', code, 'leaked secret'),
        throwsProblem(CloudProblem.weakPassword),
      );
      expect(auth.session, isNull);
      expect(store.session, isNull);
      await auth.resetPassword('a@b.co', code, 'a new secret');
      expect(auth.session, isNotNull);
    });

    test('the password it already has will do', () async {
      await auth.requestPasswordReset('a@b.co');
      await auth.resetPassword('a@b.co', service.codes['a@b.co']!, 'secret1');
      expect(auth.session, isNotNull);
    });
  });

  test('closed sign-ups and a full account are told', () async {
    service.isClosed = true;
    await expectLater(auth.signUp('a@b.co', 'secret1'), throwsProblem(CloudProblem.signUpsClosed));
    service
      ..addUser('a@b.co', 'secret1')
      ..isFull = true;
    await auth.signIn('a@b.co', 'secret1');
    final remote = SupabaseRemoteStore(auth);
    await expectLater(remote.push(const <RemotePush>[]), throwsProblem(CloudProblem.accountFull));
    await expectLater(
      remote.putPicture('p', Uint8List(1)),
      throwsProblem(CloudProblem.accountFull),
    );
  });

  test('nothing follows to another address, and no error quotes an answer', () async {
    await auth.signUp('a@b.co', 'secret1');
    final odd = authOver(
      store,
      client: MockClient((request) async {
        expect(request.followRedirects, isFalse);
        return http.Response('{"access_token":"tell-nobody"', 200);
      }),
    );
    await odd.restore();
    for (final call in <Future<void> Function()>[
      () => SupabaseRemoteStore(odd).pull(cursor: null, limit: 1),
      () => odd.signIn('a@b.co', 'secret1'),
      odd.signOut,
    ]) {
      try {
        await call();
      } on CloudException catch (error) {
        expect('$error', isNot(contains('tell-nobody')));
      }
    }
  });

  group('sessions', () {
    late SupabaseRemoteStore remote;
    setUp(() async {
      await auth.signUp('a@b.co', 'secret1');
      remote = SupabaseRemoteStore(auth);
      service.requests.clear();
    });

    Iterable<String> paths() => service.requests.map((r) => r.url.path.split('/').last);

    test('go on after a restart, and are renewed before they run out', () async {
      final later = authOver(store);
      expect((await later.restore())!.email, 'a@b.co');
      clock.advance(const Duration(hours: 5));
      await SupabaseRemoteStore(later).pull(cursor: null, limit: 1);
      expect(paths(), <String>['token', 'sync_pull']);
      expect(store.session!.accessToken, later.session!.accessToken);
    });

    test('are renewed once for requests at the same time', () async {
      clock.advance(const Duration(hours: 5));
      await Future.wait(<Future<void>>[
        for (var i = 0; i < 4; i++) remote.pull(cursor: null, limit: 1),
      ]);
      expect(paths().where((path) => path == 'token'), hasLength(1));
    });

    test('are renewed when the service no longer takes the token', () async {
      service.forgetTokens();
      await remote.pull(cursor: null, limit: 1);
      expect(paths(), <String>['sync_pull', 'token', 'sync_pull']);
      // Storage says it in its own way.
      service.forgetTokens();
      service.requests.clear();
      expect(await remote.getPicture('p'), isNull);
      expect(paths(), <String>['p', 'token', 'p']);
    });

    test('renewed by another tab are taken over', () async {
      final tab = authOver(store);
      await tab.restore();
      clock.advance(const Duration(hours: 5));
      await SupabaseRemoteStore(tab).pull(cursor: null, limit: 1);
      service.requests.clear();
      await remote.pull(cursor: null, limit: 1);
      expect(paths(), <String>['sync_pull']);
    });

    test('that are ended sign the user out; a missing network does not', () async {
      clock.advance(const Duration(hours: 5));
      service.isOnline = false;
      await expectLater(remote.pull(cursor: null, limit: 1), throwsProblem(CloudProblem.offline));
      service
        ..isOnline = true
        ..isBroken = true;
      await expectLater(remote.pull(cursor: null, limit: 1), throwsProblem(CloudProblem.service));
      expect(auth.session, isNotNull);
      service
        ..isBroken = false
        ..endSessions();
      await expectLater(
        remote.pull(cursor: null, limit: 1),
        throwsProblem(CloudProblem.sessionEnded),
      );
      expect(auth.session, isNull);
      expect(store.session, isNull);
    });

    test('of another account never carry the requests of the first', () async {
      service.addUser('c@b.co', 'secret1');
      await auth.signIn('c@b.co', 'secret1');
      service.requests.clear();
      await expectLater(
        remote.push(const <RemotePush>[]),
        throwsProblem(CloudProblem.sessionEnded),
      );
      expect(service.requests, isEmpty);
    });
  });

  test('records keep every character, and pictures every byte', () async {
    await auth.signUp('a@b.co', 'secret1');
    final remote = SupabaseRemoteStore(auth);
    final body = <String, Object?>{'id': 'n', 'title': 'مرحبا \u0000 😀 \\u0000', 'w': 1.0};
    RemotePush push(String version, String? base) => RemotePush(
      RemoteChange(kind: 'notes', id: 'n', version: version, schema: 4, body: body),
      base: base,
    );
    expect(await remote.push(<RemotePush>[push('v1', null)]), isEmpty);
    final refused = await remote.push(<RemotePush>[push('v2', null)]);
    expect(refused.single.version, 'v1');
    expect(refused.single.body, body);
    final page = await remote.pull(cursor: null, limit: 10);
    expect(page.changes.single.body, body);
    expect(page.hasMore, isFalse);
    expect(page.serverTime.isAtSameMomentAs(clock.now()), isTrue);
    expect((await remote.pull(cursor: page.cursor, limit: 10)).changes, isEmpty);
    // The body goes as text: PostgreSQL's own JSON refuses some characters.
    final sent = jsonDecode(service.requests[1].body) as Map<String, Object?>;
    expect(((sent['changes']! as List).single as Map)['body'], isA<String>());

    final bytes = Uint8List.fromList(List<int>.generate(256, (i) => i));
    await remote.putPicture('p', bytes);
    await remote.putPicture('p', bytes);
    expect(await remote.getPicture('p'), bytes);
    expect(await remote.getPicture('q'), isNull);
  });

  test('an answer that makes no sense is a failure of the service', () async {
    await auth.signUp('a@b.co', 'secret1');
    for (final answer in <String>['', '[]', '{"changes":[]}', '{"changes":[1],"cursor":"1"}']) {
      final odd = authOver(store, client: MockClient((_) async => http.Response(answer, 200)));
      await odd.restore();
      await expectLater(
        SupabaseRemoteStore(odd).pull(cursor: null, limit: 1),
        throwsProblem(CloudProblem.service),
      );
    }
  });

  test('two devices come together through it, and accounts stay apart', () async {
    final pair = await Pair.open();
    service = FakeSupabase(pair.account.clock);
    clock = pair.account.clock;
    service.addUser('a@b.co', 'secret1');
    service.addUser('c@b.co', 'secret1');
    await pair.a.data.addTracker();
    await pair.a.data.logHours(2);
    await pair.a.data.services.noteImages.write('p', Uint8List.fromList(<int>[7]));
    final notes = pair.a.data.services.notes;
    await notes.save(
      notes.draft().copyWith(
        document: NoteDocument(<NoteBlock>[ImageBlock('b', imageId: 'p', width: 1, height: 1)]),
      ),
    );
    await pair.b.data.addTracker(id: 'u');

    Future<SupabaseRemoteStore> signedIn(String email) async {
      final auth = authOver(MemorySessionStore());
      await auth.signIn(email, 'secret1');
      return SupabaseRemoteStore(auth);
    }

    final onA = await signedIn('a@b.co');
    final onB = await signedIn('a@b.co');
    await pair.a.engine.sync(onA);
    await pair.b.engine.sync(onB);
    await pair.a.engine.sync(onA);
    expect(await pair.a.contents(), await pair.b.contents());
    expect(await pair.a.contents(), hasLength(4));
    expect(await pair.b.data.services.noteImages.read('p'), <int>[7]);
    expect(service.of('c@b.co').contents, isEmpty);
  });
}
