import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/models/json.dart';

/// Proof that the user is signed in.
class CloudSession {
  /// Creates a session.
  const CloudSession({
    required this.userId,
    required this.email,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  /// Reads what [toJson] wrote. Throws a [FormatException].
  factory CloudSession.fromJson(Object? value) {
    final json = JsonReader.of(value, 'session');
    return CloudSession(
      userId: json.string('userId'),
      email: json.string('email'),
      accessToken: json.string('accessToken'),
      refreshToken: json.string('refreshToken'),
      expiresAt: json.instant('expiresAt'),
    );
  }

  /// The id of the account.
  final String userId;

  /// The address it was opened with.
  final String email;

  /// Sent with every request, valid until [expiresAt].
  final String accessToken;

  /// Good for one new session.
  final String refreshToken;

  /// When [accessToken] ends, by the clock of this device.
  final DateTime expiresAt;

  /// The JSON form.
  JsonMap toJson() => <String, Object?>{
    'userId': userId,
    'email': email,
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresAt': instantToJson(expiresAt),
  };
}

/// Keeps the session between starts of the app.
abstract interface class SessionStore {
  /// The session kept, or `null`.
  Future<CloudSession?> read();

  /// Keeps [session] in place of the last; `null` forgets it.
  Future<void> write(CloudSession? session);
}

/// The platform's safe place: encrypted with a key of the Android Keystore, the
/// iOS keychain, or encrypted browser storage. It is no part of the database,
/// so no export ever holds a session.
class SecureSessionStore implements SessionStore {
  /// Creates the store.
  const SecureSessionStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;
  static const String _key = 'cloud_session';

  @override
  Future<CloudSession?> read() async {
    try {
      final text = await _storage.read(key: _key);
      return text == null ? null : CloudSession.fromJson(jsonDecode(text));
    } on Exception {
      // Damaged, or restored onto another phone whose key is a different one:
      // the user signs in again.
      return null;
    }
  }

  @override
  Future<void> write(CloudSession? session) async {
    try {
      session == null
          ? await _storage.delete(key: _key)
          : await _storage.write(key: _key, value: jsonEncode(session.toJson()));
    } on Exception {
      // The session then lasts until the app is closed.
      return;
    }
  }
}

/// A [SessionStore] that forgets everything with the app. For tests.
class MemorySessionStore implements SessionStore {
  /// The session kept.
  CloudSession? session;

  @override
  Future<CloudSession?> read() async => session;

  @override
  Future<void> write(CloudSession? session) async => this.session = session;
}
