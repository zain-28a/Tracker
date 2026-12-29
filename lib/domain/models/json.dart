import '../../core/time/logical_day.dart';

/// A JSON object as the models read and write it.
typedef JsonMap = Map<String, Object?>;

/// Thrown when stored or imported data does not have the shape a model
/// needs. [path] names the offending value, for example
/// `trackers[2].fields[0].type`.
class ModelFormatException implements FormatException {
  /// Creates the error for the value at [path].
  const ModelFormatException(this.path, this.problem);

  /// Where in the document the bad value is.
  final String path;

  /// What is wrong with it, in plain English.
  final String problem;

  @override
  String get message => '$path: $problem';

  @override
  Object? get source => null;

  @override
  int? get offset => null;

  @override
  String toString() => 'ModelFormatException: $message';
}

/// Reads typed values out of a JSON object and reports clear errors that
/// carry the path of the value.
class JsonReader {
  /// Wraps [map], which sits at [path] in its document.
  JsonReader(Map<Object?, Object?> map, [this.path = r'$']) : _map = map;

  /// Wraps [value] after checking that it is a JSON object.
  factory JsonReader.of(Object? value, [String path = r'$']) {
    if (value is! Map) throw ModelFormatException(path, 'expected an object');
    return JsonReader(value, path);
  }

  final Map<Object?, Object?> _map;

  /// Where the object sits in its document.
  final String path;

  String _at(String key) => '$path.$key';

  Never _fail(String key, String problem) => throw ModelFormatException(_at(key), problem);

  /// Whether [key] is present and not null.
  bool has(String key) => _map[key] != null;

  /// A required string.
  String string(String key) => optString(key) ?? _fail(key, 'is required');

  /// A string, or `null` when absent.
  String? optString(String key) {
    final value = _map[key];
    if (value == null) return null;
    if (value is String) return value;
    _fail(key, 'expected text');
  }

  /// A required whole number.
  int integer(String key) => optInteger(key) ?? _fail(key, 'is required');

  /// A whole number, or `null` when absent.
  int? optInteger(String key) {
    final value = _map[key];
    if (value == null) return null;
    if (value is int) return value;
    if (value is double && value == value.truncateToDouble() && value.isFinite) {
      return value.toInt();
    }
    _fail(key, 'expected a whole number');
  }

  /// A required finite number.
  double number(String key) => optNumber(key) ?? _fail(key, 'is required');

  /// A finite number, or `null` when absent.
  double? optNumber(String key) {
    final value = _map[key];
    if (value == null) return null;
    if (value is num && value.isFinite) return value.toDouble();
    _fail(key, 'expected a number');
  }

  /// A required boolean.
  bool boolean(String key) => optBoolean(key) ?? _fail(key, 'is required');

  /// A boolean, or `null` when absent.
  bool? optBoolean(String key) {
    final value = _map[key];
    if (value == null) return null;
    if (value is bool) return value;
    _fail(key, 'expected true or false');
  }

  /// A required instant, written as ISO 8601. Returned in UTC.
  DateTime instant(String key) => optInstant(key) ?? _fail(key, 'is required');

  /// An instant, or `null` when absent.
  DateTime? optInstant(String key) {
    final text = optString(key);
    if (text == null) return null;
    final parsed = DateTime.tryParse(text);
    if (parsed == null) _fail(key, 'expected an ISO 8601 date and time');
    return parsed.toUtc();
  }

  /// A required logical date, written `yyyy-MM-dd`.
  LogicalDate date(String key) => optDate(key) ?? _fail(key, 'is required');

  /// A logical date, or `null` when absent.
  LogicalDate? optDate(String key) {
    final text = optString(key);
    if (text == null) return null;
    try {
      return LogicalDate.parse(text);
    } on FormatException {
      _fail(key, 'expected a date as yyyy-MM-dd');
    }
  }

  /// A required value of [values], stored by name.
  T enumValue<T extends Enum>(String key, List<T> values) {
    final name = string(key);
    for (final value in values) {
      if (value.name == name) return value;
    }
    _fail(key, 'unknown value "$name"');
  }

  /// A required nested object.
  JsonReader object(String key) => optObject(key) ?? _fail(key, 'is required');

  /// A nested object, or `null` when absent.
  JsonReader? optObject(String key) {
    final value = _map[key];
    if (value == null) return null;
    if (value is Map) return JsonReader(value, _at(key));
    _fail(key, 'expected an object');
  }

  /// A list, each item converted by [item], which receives the item and its
  /// path. An absent list reads as empty.
  List<T> list<T>(String key, T Function(Object? value, String path) item) {
    final value = _map[key];
    if (value == null) return <T>[];
    if (value is! List) _fail(key, 'expected a list');
    return <T>[for (var i = 0; i < value.length; i++) item(value[i], '${_at(key)}[$i]')];
  }

  /// A list of objects, each converted by [item].
  List<T> objects<T>(String key, T Function(JsonReader reader) item) =>
      list(key, (value, path) => item(JsonReader.of(value, path)));

  /// A list of strings.
  List<String> strings(String key) => list(key, (value, path) {
    if (value is String) return value;
    throw ModelFormatException(path, 'expected text');
  });

  /// The keys and raw values of a nested object; empty when absent.
  Map<String, Object?> entries(String key) {
    final value = _map[key];
    if (value == null) return <String, Object?>{};
    if (value is! Map) _fail(key, 'expected an object');
    return <String, Object?>{for (final e in value.entries) e.key.toString(): e.value};
  }
}

/// Writes [instant] the way [JsonReader.instant] reads it: ISO 8601 in UTC.
String? instantToJson(DateTime? instant) => instant?.toUtc().toIso8601String();

/// Whether two instants are the same moment, whatever zone each is in.
bool sameInstant(DateTime? a, DateTime? b) =>
    a == null || b == null ? a == b : a.isAtSameMomentAs(b);

/// A hash that agrees with [sameInstant].
int instantHash(DateTime? instant) => instant?.microsecondsSinceEpoch.hashCode ?? 0;

/// Element-wise list equality.
bool sameItems<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Marks a `copyWith` argument that was not passed, so `null` can be passed
/// on purpose to clear a value.
const Object unset = _Unset();

class _Unset {
  const _Unset();
}

/// Whether two pieces of plain JSON are equal all the way down.
bool sameJson(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.entries.every((e) => b.containsKey(e.key) && sameJson(e.value, b[e.key]));
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!sameJson(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}
