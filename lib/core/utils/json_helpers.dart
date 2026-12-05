typedef Json = Map<String, dynamic>;

Json asJson(Object? value) => value is Map
    ? Json.from(value)
    : throw const FormatException('Expected a JSON object');

DateTime? asDate(Object? v) => v is String ? DateTime.tryParse(v) : null;

double? asDouble(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

int? asInt(Object? v) {
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

List<T> asList<T>(Object? v, T Function(Json json) parse) => v is List
    ? v.whereType<Map>().map((e) => parse(Json.from(e))).toList()
    : <T>[];

List<String> asStringList(Object? v) =>
    v is List ? v.map((e) => '$e').toList() : <String>[];

/// Formats a date for the API as a UTC instant, keeping the selected calendar day.
///
/// Date pickers return local midnight. We reinterpret the picked fields as UTC
/// and append `Z`, so 4 Dec 2026 in the app becomes `2026-12-04T00:00:00Z`
/// instead of shifting to the previous UTC day. The backend deserializes this
/// into `java.time.Instant` without needing a lenient parser.
String toApiDateTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}'
      'T${two(d.hour)}:${two(d.minute)}:${two(d.second)}Z';
}

/// Drops null / empty values so they don't become `key=` in the query string.
Map<String, dynamic> cleanQuery(Map<String, dynamic> input) {
  final out = <String, dynamic>{};
  input.forEach((k, v) {
    if (v == null) return;
    if (v is String && v.isEmpty) return;
    if (v is Iterable && v.isEmpty) return;
    out[k] = v;
  });
  return out;
}

Map<String, dynamic> cleanBody(Map<String, dynamic> input) {
  final out = <String, dynamic>{};
  input.forEach((k, v) {
    if (v != null) out[k] = v;
  });
  return out;
}
