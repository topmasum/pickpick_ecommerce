/// ৳ price with Bangladeshi digit grouping: 1250 -> ৳1,250, 125000 -> ৳1,25,000
String taka(num value) {
  final negative = value < 0;
  final digits = value.abs().round().toString();
  String grouped;
  if (digits.length <= 3) {
    grouped = digits;
  } else {
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    grouped = '${parts.join(',')},$last3';
  }
  return '${negative ? '-' : ''}৳$grouped';
}

String shortDate(DateTime? d) {
  if (d == null) return '';
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final min = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${m[d.month - 1]} ${d.year}, $h:$min ${d.hour < 12 ? 'AM' : 'PM'}';
}
/// "Exception: Cart is empty." -> "Cart is empty."
String cleanError(Object e) => e.toString().replaceFirst('Exception: ', '');

/// Bangladeshi mobile: 01XXXXXXXXX (11 digits), optional +88 / 88 prefix
final bdPhone = RegExp(r'^(?:\+?88)?01[3-9]\d{8}$');