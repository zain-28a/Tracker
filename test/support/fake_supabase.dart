// Supabase as the app meets it over HTTP: accounts, the two functions of
// supabase/schema.sql and the picture bucket, all in memory.

import 'dart:convert';
import 'dart:typed_data';

import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/cloud/cloud_config.dart';
import 'package:disciline/data/sync/remote_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_remote_store.dart';

/// The service, with any number of accounts.
class FakeSupabase {
  /// Creates a service without accounts.
  FakeSupabase(this.clock);

  /// Its address and key.
  static final CloudConfig config = CloudConfig.of(
    url: 'https://project.supabase.co',
    key: 'sb_publishable_test',
    resetsPasswords: true,
  )!;

  /// The clock of the service.
  final FixedClock clock;

  /// Whether a new address has to be confirmed first.
  bool confirmsEmails = false;

  /// Whether it can be reached.
  bool isOnline = true;

  /// Whether it takes no new accounts.
  bool isClosed = false;

  /// Whether every account is full.
  bool isFull = false;

  /// The codes sent to choose a new password with, by address.
  final Map<String, String> codes = <String, String>{};

  /// Whether there is an account [email].
  bool has(String email) => _users.containsKey(email);

  /// Answers with a failure of its own.
  bool isBroken = false;

  /// Every request so far.
  final List<http.Request> requests = <http.Request>[];

  /// Runs before a request is answered.
  Future<void> Function(http.Request request)? before;

  final Map<String, (String password, FakeAccount data)> _users = <String, (String, FakeAccount)>{};
  final Set<String> _unconfirmed = <String>{};
  final Map<String, (String email, DateTime until)> _tokens = <String, (String, DateTime)>{};
  final Map<String, String> _refresh = <String, String>{};
  final Map<String, DateTime> _signedInAt = <String, DateTime>{};
  int _count = 0;

  /// What the account [email] holds.
  FakeAccount of(String email) => _users[email]!.$2;

  /// Opens an account directly.
  void addUser(String email, String password) =>
      _users[email] = (password, FakeAccount(clock, id: 'user-${_users.length + 1}'));

  /// Acts out the link in the email.
  void confirm(String email) => _unconfirmed.remove(email);

  /// Ends every session, as after a change of password.
  void endSessions() {
    _tokens.clear();
    _refresh.clear();
  }

  /// Makes access tokens useless and leaves the sessions.
  void forgetTokens() => _tokens.clear();

  /// A client that reaches it.
  http.Client client() => MockClient((request) async {
    if (!isOnline) throw http.ClientException('No route to host', request.url);
    requests.add(request);
    await before?.call(request);
    if (isBroken) return http.Response('<html>Bad gateway</html>', 502);
    if (request.headers['apikey'] != config.key) return _json(401, {'message': 'Invalid API key'});
    final path = request.url.path;
    if (path.startsWith('/auth/v1/')) return _auth(path.substring(9), request);
    final bearer = request.headers['Authorization']?.replaceFirst('Bearer ', '');
    final token = _tokens[bearer];
    final isStorage = path.startsWith('/storage/v1/');
    if (token == null || clock.now().isAfter(token.$2)) {
      return isStorage
          ? _json(400, {
              'statusCode': '403',
              'error': 'Unauthorized',
              'message': '"exp" claim timestamp check failed',
            })
          : _json(401, {'code': 'PGRST303', 'message': 'JWT expired'});
    }
    final account = of(token.$1);
    return isStorage ? _storage(account, request) : _rpc(account, request);
  });

  static http.Response _json(int status, Object? body) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: const <String, String>{'content-type': 'application/json'},
  );

  static http.Response _refusal(int status, String code) =>
      _json(status, <String, Object?>{'code': status, 'error_code': code, 'msg': code});

  http.Response _session(String email) {
    final access = 'access-${++_count}';
    final refresh = 'refresh-$_count';
    _tokens[access] = (email, clock.now().add(const Duration(hours: 1)));
    _refresh[refresh] = email;
    return _json(200, <String, Object?>{
      'access_token': access,
      'token_type': 'bearer',
      'expires_in': 3600,
      'refresh_token': refresh,
      'user': <String, Object?>{'id': of(email).id, 'email': email},
    });
  }

  http.Response _auth(String path, http.Request request) {
    final body = request.body.isEmpty ? <String, Object?>{} : jsonDecode(request.body) as Map;
    final email = '${body['email']}';
    switch ((path, request.url.queryParameters['grant_type'])) {
      case ('signup', _) when isClosed:
        return _refusal(422, 'signup_disabled');
      case ('recover', _):
        if (has(email)) codes[email] = '${100000 + ++_count}';
        return _json(200, <String, Object?>{});
      case ('verify', _):
        if (body['type'] != 'recovery' || codes[email] != body['token']) {
          return _refusal(403, 'otp_expired');
        }
        codes.remove(email);
        return _session(email);
      case ('user', _):
        final owner = _tokens[request.headers['Authorization']?.replaceFirst('Bearer ', '')]?.$1;
        if (request.method != 'PUT' || owner == null) return _refusal(403, 'bad_jwt');
        final password = '${body['password']}';
        if (password.contains('leaked')) return _refusal(422, 'weak_password');
        if (_users[owner]!.$1 == password) return _refusal(422, 'same_password');
        _users[owner] = (password, of(owner));
        return _json(200, <String, Object?>{'id': of(owner).id});
      case ('signup', _):
        if ('${body['password']}'.length < 6) return _refusal(422, 'weak_password');
        if (_users.containsKey(email)) {
          return confirmsEmails
              ? _json(200, <String, Object?>{'id': 'x', 'email': email, 'identities': <Object?>[]})
              : _refusal(422, 'user_already_exists');
        }
        addUser(email, '${body['password']}');
        if (!confirmsEmails) return _session(email);
        _unconfirmed.add(email);
        return _json(200, <String, Object?>{
          'id': of(email).id,
          'email': email,
          'identities': <Object?>[
            <String, Object?>{'provider': 'email'},
          ],
        });
      case ('token', 'password'):
        if (_users[email]?.$1 != body['password']) return _refusal(400, 'invalid_credentials');
        if (_unconfirmed.contains(email)) return _refusal(400, 'email_not_confirmed');
        _signedInAt[email] = clock.now();
        return _session(email);
      case ('token', 'refresh_token'):
        final owner = _refresh.remove(body['refresh_token']);
        return owner == null ? _refusal(400, 'refresh_token_not_found') : _session(owner);
      case ('logout', _):
        final bearer = request.headers['Authorization']?.replaceFirst('Bearer ', '');
        final owner = _tokens[bearer]?.$1;
        if (request.url.queryParameters['scope'] == 'others') {
          _tokens.removeWhere((token, of) => of.$1 == owner && token != bearer);
          _refresh.removeWhere(
            (token, of) => of == owner && token != bearer!.replaceFirst('access', 'refresh'),
          );
        }
        return http.Response('', 204);
    }
    return http.Response('', 404);
  }

  static Map<String, Object?> _row(RemoteChange change) => <String, Object?>{
    'kind': change.kind,
    'id': change.id,
    'version': change.version,
    'schema': change.schema,
    'body': change.body == null ? null : jsonEncode(change.body),
  };

  Future<http.Response> _rpc(FakeAccount account, http.Request request) async {
    final body = jsonDecode(request.body) as Map<String, Object?>;
    final store = FakeRemoteStore(account);
    switch (request.url.path) {
      case '/rest/v1/rpc/sync_pull':
        final page = await store.pull(
          cursor: '${body['after']! as int}',
          limit: body['max_rows']! as int,
        );
        return _json(200, <String, Object?>{
          'changes': <Object?>[for (final change in page.changes) _row(change)],
          'cursor': page.cursor,
          'has_more': page.hasMore,
          'server_time': page.serverTime.toUtc().toIso8601String(),
        });
      case '/rest/v1/rpc/delete_account':
        final email = _users.keys.firstWhere((email) => identical(of(email), account));
        final at = _signedInAt[email];
        if (account.pictures.isNotEmpty ||
            at == null ||
            clock.now().difference(at) > const Duration(minutes: 10)) {
          return _json(403, <String, Object?>{'code': '28000', 'message': 'Sign in again first'});
        }
        _users.remove(email);
        _tokens.removeWhere((_, of) => of.$1 == email);
        _refresh.removeWhere((_, of) => of == email);
        return http.Response('', 204);
      case '/rest/v1/rpc/sync_push' when isFull:
        return _json(413, <String, Object?>{'code': '54000', 'message': 'The account is full'});
      case '/rest/v1/rpc/sync_push':
        final refused = await store.push(<RemotePush>[
          for (final row in body['changes']! as List<Object?>)
            if (row case final Map<String, Object?> row)
              RemotePush(
                RemoteChange(
                  kind: row['kind']! as String,
                  id: row['id']! as String,
                  version: row['version']! as String,
                  schema: row['schema']! as int,
                  body: row['body'] == null
                      ? null
                      : jsonDecode(row['body']! as String) as Map<String, Object?>,
                ),
                base: row['base'] as String?,
              ),
        ]);
        return _json(200, <Object?>[for (final change in refused) _row(change)]);
    }
    return http.Response('', 404);
  }

  http.Response _storage(FakeAccount account, http.Request request) {
    final parts = request.url.pathSegments;
    if (parts.contains('list')) {
      final body = jsonDecode(request.body) as Map;
      if (body['prefix'] != '${account.id}/') return _json(200, <Object?>[]);
      return _json(200, <Object?>[
        for (final name in account.pictures.keys.take(body['limit'] as int))
          <String, Object?>{'name': name, 'id': name},
      ]);
    }
    if (request.method == 'DELETE') {
      final names = (jsonDecode(request.body) as Map)['prefixes'] as List;
      for (final name in names) {
        final [folder, id] = '$name'.split('/');
        if (folder == account.id) account.pictures.remove(id);
      }
      return _json(200, <Object?>[]);
    }
    final id = parts.last;
    // Row-level security: the folder is that of the account.
    if (parts[parts.length - 2] != account.id || parts[parts.length - 3] != 'note-pictures') {
      return _json(400, {'statusCode': '403', 'error': 'Unauthorized', 'message': 'policy'});
    }
    if (request.method == 'GET') {
      final bytes = account.pictures[id];
      return bytes == null
          ? _json(400, {'statusCode': '404', 'error': 'not_found', 'message': 'Object not found'})
          : http.Response.bytes(bytes, 200);
    }
    if (isFull) {
      return _json(400, {'statusCode': '403', 'error': 'Unauthorized', 'message': 'policy'});
    }
    if (account.pictures.containsKey(id)) {
      return _json(400, {'statusCode': '409', 'error': 'Duplicate', 'message': 'Exists already'});
    }
    account.pictures[id] = Uint8List.fromList(request.bodyBytes);
    return _json(200, {'Key': 'note-pictures/$id'});
  }
}
