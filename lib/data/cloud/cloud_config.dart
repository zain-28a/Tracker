/// The Supabase project the app syncs with, given at build time:
///
/// ```
/// flutter build apk --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
///   --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
/// ```
///
/// Without both there are no accounts, and the app is wholly local. The key is
/// public by design: what an account may reach is decided by the row-level
/// security in `supabase/schema.sql`.
class CloudConfig {
  const CloudConfig._(this.url, this.key);

  /// The project at [url] with its publishable [key], or `null` when either is
  /// missing or cannot be right. A secret key is refused: it must never be in an
  /// app.
  static CloudConfig? of({required String url, required String key}) {
    final uri = Uri.tryParse(url.trim());
    final trimmed = key.trim();
    if (uri == null || uri.host.isEmpty || trimmed.isEmpty) return null;
    if (uri.scheme != 'https' && uri.host != 'localhost' && uri.host != '127.0.0.1') return null;
    if (trimmed.startsWith('sb_secret_')) return null;
    return CloudConfig._(uri.replace(path: '', query: null, fragment: null), trimmed);
  }

  /// The project of this build, or `null`.
  static CloudConfig? fromEnvironment() => of(
    url: const String.fromEnvironment('SUPABASE_URL'),
    key: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  /// The address of the project.
  final Uri url;

  /// The publishable key.
  final String key;

  /// The address of [path] in the project.
  Uri resolve(String path, [Map<String, String>? query]) =>
      Uri(scheme: url.scheme, host: url.host, port: url.port, path: path, queryParameters: query);
}
