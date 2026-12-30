import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/time/clock.dart';
import '../../domain/models/json.dart';
import 'cloud_config.dart';
import 'cloud_exception.dart';
import 'cloud_session.dart';

/// Accounts by email and password, on the Auth API of Supabase.
///
/// It holds the session, renews it before it runs out, and sends requests on its
/// behalf. Everything it throws is a [CloudException].
class SupabaseAuth {
  /// Creates the client for the project [config].
  SupabaseAuth({
    required this.config,
    required this._client,
    required this._store,
    required this._clock,
  });

  /// The project.
  final CloudConfig config;
  final http.Client _client;
  final SessionStore _store;
  final Clock _clock;

  static const Duration _timeout = Duration(seconds: 30);

  /// A token this close to its end is renewed first.
  static const Duration _margin = Duration(minutes: 1);

  CloudSession? _session;
  Future<CloudSession>? _renewing;

  /// The session, or `null` when nobody is signed in.
  CloudSession? get session => _session;

  /// Takes up the session kept from the last time. Needs no network.
  Future<CloudSession?> restore() async => _session = await _store.read();

  /// Opens an account. Returns the session, or `null` when the address has to be
  /// confirmed first, with the link that was sent to it.
  Future<CloudSession?> signUp(String email, String password) async {
    final answer = await _auth('signup', <String, Object?>{'email': email, 'password': password});
    if (answer['access_token'] is String) return _keep(answer);
    // For an address that has an account, the service answers as for a new one,
    // but without a way to sign in to it.
    final user = answer['user'] ?? answer;
    if (user is Map && user['identities'] is List && (user['identities']! as List).isEmpty) {
      throw const CloudException(CloudProblem.emailTaken);
    }
    return null;
  }

  /// Signs in.
  Future<CloudSession> signIn(String email, String password) async => _keep(
    await _auth(
      'token',
      <String, Object?>{'email': email, 'password': password},
      query: const <String, String>{'grant_type': 'password'},
    ),
  );

  /// Signs in anew to the account that is signed in, to make sure that it is the
  /// user who asks.
  Future<void> confirm(String password) async {
    final session = _session;
    if (session == null) throw const CloudException(CloudProblem.sessionEnded);
    await signIn(session.email, password);
  }

  /// Has a code sent to [email] to choose a new password with. The service does
  /// not tell whether there is such an account.
  Future<void> requestPasswordReset(String email) =>
      _auth('recover', <String, Object?>{'email': email});

  /// Changes the password of the account [email] to [password], with the [code]
  /// from the email, and signs in. Its sessions on other devices end.
  Future<CloudSession> resetPassword(String email, String code, String password) async {
    // A code is good once. When the service then refuses the password, the next
    // try goes on with what the code gave.
    var opened = _opened;
    if (opened == null || opened.email != email || opened.code != code) {
      final answer = await _auth('verify', <String, Object?>{
        'type': 'recovery',
        'email': email,
        'token': code,
      });
      opened = _opened = (email: email, code: code, answer: answer);
    }
    final token = '${opened.answer['access_token']}';
    try {
      await _auth('user', <String, Object?>{'password': password}, method: 'PUT', token: token);
    } on CloudException catch (error) {
      // Any refusal but that of the password itself: only a new code helps.
      if (error.problem == CloudProblem.service && error.detail.startsWith('4')) {
        _opened = null;
        throw CloudException(CloudProblem.wrongCode, error.detail);
      }
      rethrow;
    }
    _opened = null;
    final session = await _keep(opened.answer);
    await _logout(session, scope: 'others');
    return session;
  }

  ({String email, String code, JsonMap answer})? _opened;

  /// Forgets the session without telling the service, which has none any more.
  Future<void> forget() async {
    _session = null;
    await _store.write(null);
  }

  /// Signs out on this device. Works offline too: the service is told if it can
  /// be reached.
  Future<void> signOut() async {
    final session = _session;
    _session = null;
    await _store.write(null);
    if (session != null) await _logout(session, scope: 'local');
  }

  /// Ends the session of this device or those of all others, if the service can
  /// be reached.
  Future<void> _logout(CloudSession session, {required String scope}) async {
    try {
      final request =
          http.Request('POST', config.resolve('/auth/v1/logout', <String, String>{'scope': scope}))
            ..followRedirects = false
            ..headers.addAll(<String, String>{
              'apikey': config.key,
              'Authorization': 'Bearer ${session.accessToken}',
            });
      await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 5));
    } on Exception {
      return;
    }
  }

  /// Sends a request for the account [userId] and returns the answer, whatever its
  /// status. A token the service no longer takes is renewed once. Nothing is sent
  /// when another account, or none, is signed in by now.
  Future<http.Response> send(
    String method,
    String path, {
    required String userId,
    List<int>? body,
    Map<String, String> headers = const <String, String>{},
  }) async {
    Future<http.Response> attempt(CloudSession session) => _exchange(
      http.Request(method, config.resolve(path))
        ..headers.addAll(<String, String>{
          'apikey': config.key,
          'Authorization': 'Bearer ${session.accessToken}',
          ...headers,
        })
        ..bodyBytes = body ?? const <int>[],
    );

    final session = await _current(userId);
    final answer = await attempt(session);
    if (!_isUnauthorized(answer)) return answer;
    final renewed = await _renew(session);
    final again = await attempt(renewed);
    if (_isUnauthorized(again)) throw const CloudException(CloudProblem.sessionEnded);
    return again;
  }

  /// Storage reports a token that ran out as a bad request that names 403.
  static bool _isUnauthorized(http.Response answer) {
    if (answer.statusCode == 401) return true;
    if (answer.statusCode != 400 && answer.statusCode != 403) return false;
    final text = answer.body.toLowerCase();
    return text.contains('jwt') || text.contains('"exp"') || text.contains(r'\"exp\"');
  }

  Future<CloudSession> _current(String userId) async {
    final session = _session;
    if (session == null || session.userId != userId) {
      throw const CloudException(CloudProblem.sessionEnded);
    }
    final fresh = _clock.now().add(_margin).isBefore(session.expiresAt);
    return fresh ? session : _renew(session);
  }

  /// A new session in place of [old]. Calls at the same time share one, since a
  /// refresh token is good only once.
  Future<CloudSession> _renew(CloudSession old) =>
      _renewing ??= _renewNow(old).whenComplete(() => _renewing = null);

  Future<CloudSession> _renewNow(CloudSession old) async {
    final current = _session;
    if (current?.userId != old.userId) throw const CloudException(CloudProblem.sessionEnded);
    if (current!.accessToken != old.accessToken) return current;
    // Another tab of the browser may have renewed it.
    final kept = await _store.read();
    if (kept != null && kept.userId == old.userId && kept.refreshToken != old.refreshToken) {
      return _session = kept;
    }
    try {
      return await _keep(
        await _auth(
          'token',
          <String, Object?>{'refresh_token': old.refreshToken},
          query: const <String, String>{'grant_type': 'refresh_token'},
        ),
        replaces: old,
      );
    } on CloudException catch (error) {
      if (error.problem != CloudProblem.sessionEnded) rethrow;
      if (identical(_session, old)) {
        _session = null;
        await _store.write(null);
      }
      rethrow;
    }
  }

  Future<CloudSession> _keep(JsonMap answer, {CloudSession? replaces}) async {
    final CloudSession session;
    try {
      final json = JsonReader(answer);
      final user = json.object('user');
      session = CloudSession(
        userId: user.string('id'),
        email: user.optString('email') ?? '',
        accessToken: json.string('access_token'),
        refreshToken: json.string('refresh_token'),
        expiresAt: _clock.now().toUtc().add(
          Duration(seconds: json.optInteger('expires_in') ?? 3600),
        ),
      );
    } on FormatException {
      // Not what it says: it may quote the answer, and with it a token.
      throw const CloudException(CloudProblem.service, 'unexpected answer');
    }
    // Signed out while the answer was on its way.
    if (replaces != null && !identical(_session, replaces)) {
      throw const CloudException(CloudProblem.sessionEnded);
    }
    _session = session;
    await _store.write(session);
    return session;
  }

  Future<JsonMap> _auth(
    String path,
    JsonMap body, {
    Map<String, String>? query,
    String method = 'POST',
    String? token,
  }) async {
    final answer = await _exchange(
      http.Request(method, config.resolve('/auth/v1/$path', query))
        ..headers.addAll(<String, String>{
          'apikey': config.key,
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        })
        ..bodyBytes = utf8.encode(jsonEncode(body)),
    );
    final json = _jsonOf(answer);
    if (answer.statusCode >= 200 && answer.statusCode < 300 && json != null) return json;
    // The password asked for is the one it has.
    if (json?['error_code'] == 'same_password') return json!;
    throw _errorOf(answer.statusCode, json, renewing: body.containsKey('refresh_token'));
  }

  static CloudException _errorOf(int status, JsonMap? json, {required bool renewing}) {
    final code = json?['error_code'] ?? json?['error'];
    final detail = '$status $code';
    if (status == 429) return CloudException(CloudProblem.tooManyAttempts, detail);
    if (status >= 500 || code == null) return CloudException(CloudProblem.service, detail);
    // Whatever the reason, this refresh token is no good any more.
    if (renewing) return CloudException(CloudProblem.sessionEnded, detail);
    return CloudException(switch (code) {
      'invalid_credentials' || 'invalid_grant' => CloudProblem.wrongCredentials,
      'email_not_confirmed' => CloudProblem.unconfirmed,
      'user_already_exists' || 'email_exists' => CloudProblem.emailTaken,
      'otp_expired' || 'otp_disabled' => CloudProblem.wrongCode,
      'signup_disabled' => CloudProblem.signUpsClosed,
      'weak_password' => CloudProblem.weakPassword,
      'validation_failed' || 'email_address_invalid' => CloudProblem.invalidEmail,
      _ => CloudProblem.service,
    }, detail);
  }

  static JsonMap? _jsonOf(http.Response answer) {
    try {
      final json = jsonDecode(utf8.decode(answer.bodyBytes));
      return json is JsonMap ? json : null;
    } on FormatException {
      return null;
    }
  }

  Future<http.Response> _exchange(http.Request request) async {
    try {
      // A token never follows to another address.
      request.followRedirects = false;
      return await _client.send(request).then(http.Response.fromStream).timeout(_timeout);
    } on Exception catch (error) {
      // No network, no such host, no answer in time.
      throw CloudException(CloudProblem.offline, '${error.runtimeType}');
    }
  }
}
