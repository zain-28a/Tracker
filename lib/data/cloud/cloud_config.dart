import 'dart:convert';

/// The Supabase project the app syncs with, given at build time:
///
/// ```
/// flutter build apk --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
///   --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
/// ```
///
/// `--dart-define=PASSWORD_RESET=true` offers a new password by a code sent to the
/// address. It needs the project to send such codes; see `supabase/README.md`.
///
/// Without both there are no accounts, and the app is wholly local. The key is
/// public by design: what an account may reach is decided by the row-level
/// security in `supabase/schema.sql`.
class CloudConfig {
  const CloudConfig._(this.url, this.key, {required this.resetsPasswords});

  /// The project at [url] with its publishable [key], or `null` when either is
  /// missing or cannot be right. A secret key is refused: it must never be in an
  /// app.
  static CloudConfig? of({required String url, required String key, bool resetsPasswords = false}) {
    final uri = Uri.tryParse(url.trim());
    final trimmed = key.trim();
    if (uri == null || uri.host.isEmpty || trimmed.isEmpty) return null;
    if (uri.scheme != 'https' && uri.host != 'localhost' && uri.host != '127.0.0.1') return null;
    if (trimmed.startsWith('sb_secret_') || _isServiceKey(trimmed)) return null;
    return CloudConfig._(
      uri.replace(path: '', query: null, fragment: null),
      trimmed,
      resetsPasswords: resetsPasswords,
    );
  }

  /// Whether [key] is one of the older keys, a JWT, and not the public one.
  static bool _isServiceKey(String key) {
    final parts = key.split('.');
    if (parts.length != 3) return false;
    try {
      final claims = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      return claims is! Map || claims['role'] != 'anon';
    } on FormatException {
      return true;
    }
  }

  /// The project of this build, or `null`.
  static CloudConfig? fromEnvironment() => of(
    url: const String.fromEnvironment('SUPABASE_URL'),
    key: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
    resetsPasswords: const bool.fromEnvironment('PASSWORD_RESET'),
  );

  /// The address of the project.
  final Uri url;

  /// The publishable key.
  final String key;

  /// Whether the project sends codes to choose a new password with.
  final bool resetsPasswords;

  /// The address of [path] in the project.
  Uri resolve(String path, [Map<String, String>? query]) =>
      Uri(scheme: url.scheme, host: url.host, port: url.port, path: path, queryParameters: query);
}
