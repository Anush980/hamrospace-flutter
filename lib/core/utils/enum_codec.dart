/// Dart enums are camelCase (`perMonth`), the API uses SCREAMING_SNAKE (`PER_MONTH`).
String enumToApi(Enum value) => value.name
    .replaceAllMapped(RegExp(r'[A-Z]'), (m) => '_${m[0]}')
    .toUpperCase();

T enumFromApi<T extends Enum>(List<T> values, Object? raw, {required T fallback}) {
  if (raw is String) {
    for (final v in values) {
      if (enumToApi(v) == raw) return v;
    }
  }
  return fallback;
}

T? enumFromApiOrNull<T extends Enum>(List<T> values, Object? raw) {
  if (raw is String) {
    for (final v in values) {
      if (enumToApi(v) == raw) return v;
    }
  }
  return null;
}
