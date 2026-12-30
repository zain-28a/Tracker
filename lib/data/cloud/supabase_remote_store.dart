import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../domain/models/json.dart';
import '../sync/remote_store.dart';
import 'cloud_exception.dart';
import 'supabase_auth.dart';

/// [RemoteStore] on Supabase: the two functions and the picture bucket of
/// `supabase/schema.sql`. Everything it throws is a [CloudException].
class SupabaseRemoteStore implements RemoteStore {
  /// Creates the store of the account signed in with [_auth].
  SupabaseRemoteStore(this._auth) : accountId = _auth.session!.userId;

  final SupabaseAuth _auth;

  /// The bucket of the pictures.
  static const String bucket = 'note-pictures';

  @override
  final String accountId;

  @override
  Future<RemotePage> pull({required String? cursor, required int limit}) async {
    final answer = await _call('sync_pull', <String, Object?>{
      'after': int.parse(cursor ?? '0'),
      'max_rows': limit,
    });
    return _read(() {
      final json = JsonReader.of(answer, 'page');
      return RemotePage(
        changes: json.objects('changes', _changeIn),
        cursor: json.string('cursor'),
        hasMore: json.boolean('has_more'),
        serverTime: json.instant('server_time'),
      );
    });
  }

  @override
  Future<List<RemoteChange>> push(List<RemotePush> changes) async {
    final answer = await _call('sync_push', <String, Object?>{
      'changes': <JsonMap>[
        for (final RemotePush(:change, :base) in changes)
          <String, Object?>{
            'kind': change.kind,
            'id': change.id,
            'version': change.version,
            'schema': change.schema,
            // As text, so that the database keeps every character of it.
            'body': change.body == null ? null : jsonEncode(change.body),
            'base': base,
          },
      ],
    });
    return _read(
      () => <RemoteChange>[
        for (final row in answer! as List<Object?>) _changeIn(JsonReader.of(row, 'refused')),
      ],
    );
  }

  static RemoteChange _changeIn(JsonReader json) {
    final text = json.optString('body');
    Object? body;
    try {
      body = text == null ? null : jsonDecode(text);
    } on FormatException {
      // Passed on as a record nobody can read, which the engine leaves alone.
      body = null;
    }
    return RemoteChange(
      kind: json.string('kind'),
      id: json.string('id'),
      version: json.string('version'),
      schema: json.integer('schema'),
      body: text == null ? null : (body is JsonMap ? body : const <String, Object?>{}),
    );
  }

  @override
  Future<void> putPicture(String id, Uint8List bytes) async {
    final answer = await _auth.send(
      'POST',
      '/storage/v1/object/$bucket/$accountId/$id',
      userId: accountId,
      body: bytes,
      headers: const <String, String>{
        'Content-Type': 'application/octet-stream',
        'Cache-Control': 'max-age=31536000',
      },
    );
    if (_isOk(answer) || _storageStatus(answer) == 409) return;
    // Its folder is its own, so what the service refuses is one picture too many.
    if (_storageStatus(answer) case 403 || 413) {
      throw const CloudException(CloudProblem.accountFull, 'pictures');
    }
    throw _errorOf(answer);
  }

  @override
  Future<Uint8List?> getPicture(String id) async {
    final answer = await _auth.send(
      'GET',
      '/storage/v1/object/authenticated/$bucket/$accountId/$id',
      userId: accountId,
    );
    if (_isOk(answer)) return answer.bodyBytes;
    if (_storageStatus(answer) == 404) return null;
    throw _errorOf(answer);
  }

  /// Deletes every picture of the account from the service.
  Future<void> deletePictures() async {
    String? last;
    while (true) {
      final listed = await _auth.send(
        'POST',
        '/storage/v1/object/list/$bucket',
        userId: accountId,
        body: utf8.encode(
          jsonEncode(<String, Object?>{'prefix': '$accountId/', 'limit': 100, 'offset': 0}),
        ),
        headers: _json,
      );
      if (!_isOk(listed)) throw _errorOf(listed);
      final names = _read(
        () => <String>[
          for (final row in jsonDecode(listed.body) as List<Object?>)
            JsonReader.of(row, 'picture').string('name'),
        ],
      );
      if (names.isEmpty) return;
      // Still there after it was deleted: trying for ever would not help.
      if (names.first == last) throw const CloudException(CloudProblem.service, 'not deleted');
      last = names.first;
      final deleted = await _auth.send(
        'DELETE',
        '/storage/v1/object/$bucket',
        userId: accountId,
        body: utf8.encode(
          jsonEncode(<String, Object?>{
            'prefixes': <String>[for (final name in names) '$accountId/$name'],
          }),
        ),
        headers: _json,
      );
      if (!_isOk(deleted)) throw _errorOf(deleted);
    }
  }

  /// Deletes the account and all its records from the service. It has to be free
  /// of pictures, and signed in to within the last minutes.
  Future<void> deleteAccount() => _call('delete_account', const <String, Object?>{});

  static const Map<String, String> _json = <String, String>{'Content-Type': 'application/json'};

  Future<Object?> _call(String function, JsonMap arguments) async {
    final answer = await _auth.send(
      'POST',
      '/rest/v1/rpc/$function',
      userId: accountId,
      body: utf8.encode(jsonEncode(arguments)),
      headers: _json,
    );
    if (!_isOk(answer)) throw _errorOf(answer);
    // A function without a result answers with nothing.
    if (answer.statusCode == 204) return null;
    return _read(() => jsonDecode(utf8.decode(answer.bodyBytes)));
  }

  static bool _isOk(http.Response answer) => answer.statusCode >= 200 && answer.statusCode < 300;

  /// Storage answers with 400 and gives the real status in the body.
  static int _storageStatus(http.Response answer) {
    if (answer.statusCode != 400) return answer.statusCode;
    try {
      final json = jsonDecode(answer.body);
      return json is Map ? int.tryParse('${json['statusCode']}') ?? 400 : 400;
    } on FormatException {
      return 400;
    }
  }

  static CloudException _errorOf(http.Response answer) {
    var code = '';
    try {
      final json = jsonDecode(answer.body);
      if (json is Map) code = '${json['code'] ?? json['error'] ?? ''}';
    } on FormatException {
      code = '';
    }
    return CloudException(switch (answer.statusCode) {
      413 => CloudProblem.accountFull,
      429 => CloudProblem.tooManyAttempts,
      _ => CloudProblem.service,
    }, '${answer.statusCode} $code'.trim());
  }

  static T _read<T>(T Function() read) {
    try {
      return read();
    } on FormatException {
      // Not what it says: it may quote a record.
      throw const CloudException(CloudProblem.service, 'unexpected answer');
    } on TypeError {
      throw const CloudException(CloudProblem.service, 'unexpected answer');
    }
  }
}
