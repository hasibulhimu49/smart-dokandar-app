/// Bangla number, money and date formatting helpers.
library;

const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
const _months = [
  'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', //
  'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
];
const _weekdays = [
  'সোমবার',
  'মঙ্গলবার',
  'বুধবার',
  'বৃহস্পতিবার',
  'শুক্রবার',
  'শনিবার',
  'রবিবার', //
];

/// Replaces ASCII digits with Bangla digits.
String bn(Object value) {
  final s = value.toString();
  final b = StringBuffer();
  for (final c in s.codeUnits) {
    b.write(c >= 48 && c <= 57 ? _bnDigits[c - 48] : String.fromCharCode(c));
  }
  return b.toString();
}

/// Replaces Bangla digits with ASCII digits.
String en(String s) {
  var out = s;
  for (var i = 0; i < 10; i++) {
    out = out.replaceAll(_bnDigits[i], '$i');
  }
  return out;
}

/// Parses a number typed in either Bangla or ASCII digits.
double? parseNum(String? s) {
  if (s == null) return null;
  final cleaned = en(s).replaceAll(',', '').replaceAll('৳', '').trim();
  if (cleaned.isEmpty) return null;
  return double.tryParse(cleaned);
}

String _trimDecimals(num n, int digits) {
  var s = n.toStringAsFixed(digits);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return s;
}

/// Groups digits the South Asian way: 1,25,000.
String _group(String intPart) {
  if (intPart.length <= 3) return intPart;
  final last3 = intPart.substring(intPart.length - 3);
  var rest = intPart.substring(0, intPart.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${parts.join(',')},$last3';
}

/// Plain grouped number in Bangla digits, e.g. ১,২৫,০০০.
String amount(num n) {
  final s = _trimDecimals(n.abs(), 2);
  final dot = s.indexOf('.');
  final intPart = dot < 0 ? s : s.substring(0, dot);
  final frac = dot < 0 ? '' : s.substring(dot);
  return bn('${_group(intPart)}$frac');
}

/// Money with the taka sign, e.g. ৳ ৮,৪৫০. [signed] adds a leading + or -.
String taka(num n, {bool signed = false}) {
  final sign = n < 0 ? '-' : (signed && n > 0 ? '+' : '');
  return '$sign৳ ${amount(n)}';
}

/// Quantity without trailing zeros, e.g. ২.৫.
String qty(num n) => bn(_trimDecimals(n, 3));

/// Value for pre-filling a number text field (ASCII digits).
String fieldNum(num n) => _trimDecimals(n, 2);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime dayStart(DateTime d) => DateTime(d.year, d.month, d.day);

String bnDate(DateTime d, {bool year = true}) =>
    '${bn(d.day)} ${_months[d.month - 1]}${year ? ' ${bn(d.year)}' : ''}';

String bnWeekday(DateTime d) => _weekdays[d.weekday - 1];

/// Time with the part of the day, e.g. সকাল ১০:৩০ or রাত ৮:১৫.
String bnTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  final part = switch (d.hour) {
    >= 4 && < 6 => 'ভোর',
    >= 6 && < 12 => 'সকাল',
    >= 12 && < 15 => 'দুপুর',
    >= 15 && < 18 => 'বিকাল',
    >= 18 && < 20 => 'সন্ধ্যা',
    _ => 'রাত',
  };
  return '$part ${bn(h)}:${bn(m)}';
}

/// আজ / গতকাল / full date.
String bnDay(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  if (sameDay(d, n)) return 'আজ';
  if (sameDay(d, n.subtract(const Duration(days: 1)))) return 'গতকাল';
  return bnDate(d, year: d.year != n.year);
}

String bnDateTime(DateTime d) => '${bnDay(d)}, ${bnTime(d)}';

/// Normalises a Bangladeshi mobile number to 11 ASCII digits, or null.
String? normalizePhone(String? input) {
  if (input == null) return null;
  var s = en(input).replaceAll(RegExp(r'[^0-9]'), '');
  if (s.startsWith('880')) s = s.substring(2);
  if (s.length == 10 && s.startsWith('1')) s = '0$s';
  if (s.length == 11 && s.startsWith('01')) return s;
  return null;
}

String prettyPhone(String phone) => phone.length == 11
    ? bn('${phone.substring(0, 5)}-${phone.substring(5)}')
    : bn(phone);

// ---- Form validators -------------------------------------------------------

String? requiredText(String? v, {String message = 'এই ঘরটি পূরণ করুন'}) =>
    (v == null || v.trim().isEmpty) ? message : null;

String? phoneValidator(String? v, {bool optional = false}) {
  if (v == null || v.trim().isEmpty) {
    return optional ? null : 'মোবাইল নম্বর দিন';
  }
  return normalizePhone(v) == null ? '১১ সংখ্যার সঠিক মোবাইল নম্বর দিন' : null;
}

String? amountValidator(
  String? v, {
  bool optional = false,
  bool allowZero = false,
  double? max,
  String? maxMessage,
}) {
  if (v == null || v.trim().isEmpty) {
    return optional ? null : 'পরিমাণ লিখুন';
  }
  final n = parseNum(v);
  if (n == null) return 'সঠিক সংখ্যা লিখুন';
  if (n < 0 || (!allowZero && n == 0)) return 'শূন্যের বেশি লিখুন';
  if (max != null && n > max + 0.001) {
    return maxMessage ?? '${taka(max)}-এর বেশি হবে না';
  }
  return null;
}
