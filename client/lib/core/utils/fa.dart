/// Persian text formatting: digits, money, dates.
library;

import 'jalali.dart';

const List<String> _persianDigits = [
  '۰',
  '۱',
  '۲',
  '۳',
  '۴',
  '۵',
  '۶',
  '۷',
  '۸',
  '۹',
];

const Map<String, String> _toEnglishDigits = {
  '۰': '0',
  '۱': '1',
  '۲': '2',
  '۳': '3',
  '۴': '4',
  '۵': '5',
  '۶': '6',
  '۷': '7',
  '۸': '8',
  '۹': '9',
  '٠': '0',
  '١': '1',
  '٢': '2',
  '٣': '3',
  '٤': '4',
  '٥': '5',
  '٦': '6',
  '٧': '7',
  '٨': '8',
  '٩': '9',
};

/// Converts Persian (and Arabic-Indic) digits in [input] to English
/// digits — used to normalize user-entered identifiers such as record
/// numbers before they are stored or searched.
String enDigits(String input) {
  var out = input;
  _toEnglishDigits.forEach((fa, en) {
    out = out.replaceAll(fa, en);
  });
  return out;
}

/// Converts Latin digits in [input] to Persian digits.
String faDigits(String input) {
  var out = input;
  for (var i = 0; i < 10; i++) {
    out = out.replaceAll('$i', _persianDigits[i]);
  }
  return out;
}

/// Persian rendering of any non-negative integer (۱، ۱۰، ۲۴ …).
/// Safe for any magnitude — day numbers, session numbers, page counts.
String faDigit(int d) => faDigits('$d');

/// Formats an integer amount with thousands separators, Persian digits:
/// 1500000 → «۱٬۵۰۰٬۰۰۰»
String faMoney(num? amount, {String suffix = ' تومان'}) {
  if (amount == null) {
    return '—';
  }
  final plain = amount is int
      ? amount.toString()
      : (amount as double).toStringAsFixed(
          amount.truncateToDouble() == amount ? 0 : 2,
        );
  final parts = plain.split('.');
  final grouped = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (m) => '٬',
  );
  var result = grouped;
  if (parts.length > 1 && parts[1].isNotEmpty) {
    result += '٫${parts[1]}';
  }
  return faDigits(result) + suffix;
}

/// Same as [faMoney] without the currency suffix.
String faNumber(num? amount) => faMoney(amount, suffix: '');

/// Short axis label for large amounts: 1_500_000 → «۱٫۵ م».
/// Values under ۱۰٬۰۰۰ stay fully grouped so small counts stay exact.
String faCompact(num? amount) {
  if (amount == null) {
    return '—';
  }
  final negative = amount < 0;
  final v = amount.abs().toDouble();
  String body;
  if (v >= 1000000000) {
    body = '${_oneDecimal(v / 1000000000)} میلیارد';
  } else if (v >= 1000000) {
    body = '${_oneDecimal(v / 1000000)} م';
  } else if (v >= 10000) {
    body = '${_oneDecimal(v / 1000)} ه';
  } else {
    return faNumber(amount);
  }
  final text = faDigits(body);
  return negative ? '-$text' : text;
}

String _oneDecimal(double v) {
  final rounded = (v * 10).round() / 10;
  if ((rounded - rounded.roundToDouble()).abs() < 0.001) {
    return rounded.round().toString();
  }
  return rounded.toStringAsFixed(1).replaceAll('.', '٫');
}

/// Jalali date + Persian digits: 1404/07/02 → «۱۴۰۴/۰۷/۰۲».
String faDate(DateTime? date) {
  if (date == null) {
    return '—';
  }
  return faDigits(toJalali(date).format());
}

/// Long Jalali date: «سه‌شنبه ۲ مهر ۱۴۰۴».
String faDateLong(DateTime? date) {
  if (date == null) {
    return '—';
  }
  final j = toJalali(date);
  return '${weekdayNames[date.weekday - 1]} ${faDigit(j.day)} ${j.monthName} ${faDigits('${j.year}')}';
}

/// Jalali date + time: «۱۴۰۴/۰۷/۰۲ - ۱۰:۳۰».
String faDateTime(DateTime? date) {
  if (date == null) {
    return '—';
  }
  final hh = date.hour.toString().padLeft(2, '0');
  final mm = date.minute.toString().padLeft(2, '0');
  return '${faDate(date)} - ${faDigits('$hh:$mm')}';
}

/// Just the clock time: «۱۰:۳۰».
String faTime(DateTime? date) {
  if (date == null) {
    return '—';
  }
  final hh = date.hour.toString().padLeft(2, '0');
  final mm = date.minute.toString().padLeft(2, '0');
  return faDigits('$hh:$mm');
}

/// File sizes: 1234567 → «۱٫۲ م‌ب».
String faFileSize(num? bytes) {
  if (bytes == null) {
    return '—';
  }
  const units = ['بایت', 'ک‌ب', 'م‌ب', 'گ‌ب'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final text = value >= 10 || unit == 0
      ? value.round().toString()
      : value.toStringAsFixed(1).replaceAll('.0', '');
  return '${faDigits(text)} ${units[unit]}';
}
