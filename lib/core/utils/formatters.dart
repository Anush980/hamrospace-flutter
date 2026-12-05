/// Nepali-style grouping: 1,50,000.
String formatNumber(num value) {
  final s = value.round().toString();
  if (s.length <= 3) return s;
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${parts.join(',')},$last3';
}

String formatRs(num value) => 'Rs ${formatNumber(value)}';

String formatDate(DateTime d) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

/// Compact price for map pins: Rs 800, Rs 18k, Rs 1.5L.
String formatRsShort(num value) {
  String trim(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
  if (value < 1000) return 'Rs ${value.round()}';
  if (value < 100000) return 'Rs ${trim(value / 1000)}k';
  return 'Rs ${trim(value / 100000)}L';
}

String formatDateTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '${formatDate(d)}, $h:$m ${d.hour >= 12 ? 'PM' : 'AM'}';
}
