/// Jalali (Shamsi) calendar utilities.
///
/// Faithful Dart port of the "jalaali-js" algorithm (Behrang Norouzinia,
/// MIT license) — the same implementation the backend uses, so dates
/// shown in the client always match the printed PDFs.
library;

const List<int> _breaks = [
  -61, 9, 38, 199, 426, 686, 756, 818, 1111, 1181, 1210,
  1635, 2060, 2097, 2192, 2262, 2324, 2394, 2456, 3178,
];

const List<String> jalaliMonths = [
  'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
  'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
];

/// Persian weekday names indexed by DateTime.weekday (1=Monday … 7=Sunday).
const List<String> weekdayNames = [
  'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه', 'یکشنبه',
];

/// A Jalali date (year, month 1-12, day).
class JalaliDate {
  const JalaliDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  int get weekday {
    final g = toGregorian();
    return g.weekday;
  }

  String get monthName => jalaliMonths[month - 1];

  String format() {
    String two(int v) => v.toString().padLeft(2, '0');
    return '$year/${two(month)}/${two(day)}';
  }

  DateTime toGregorian() => j2g(this);

  @override
  String toString() => 'JalaliDate($year, $month, $day)';
}

int _div(int a, int b) => a ~/ b;
int _mod(int a, int b) => a % b;

int _g2d(int gy, int gm, int gd) {
  final d = _div((gy + _div(gm - 8, 6) + 100100) * 1461, 4) +
      _div(153 * _mod(gm + 9, 12) + 2, 5) +
      gd -
      34840408;
  return d - _div(_div(gy + 100100 + _div(gm - 8, 6), 100) * 3, 4) + 752;
}

List<int> _d2g(int jdn) {
  var j = 4 * jdn + 139361631;
  j = j + _div(_div(4 * jdn + 183187720, 146097) * 3, 4) * 4 - 3908;

  final i = _div(_mod(j, 1461), 4) * 5 + 308;

  final gd = _div(_mod(i, 153), 5) + 1;
  final gm = _mod(_div(i, 153), 12) + 1;
  final gy = _div(j, 1461) - 100100 + _div(8 - gm, 6);

  return [gy, gm, gd];
}

class _JalCal {
  const _JalCal(this.leap, this.gy, this.march);
  final int leap;
  final int gy;
  final int march;
}

int _leapFromCycle(int jump, int n) {
  var adjusted = n;
  if (jump - n < 6) {
    adjusted = n - jump + _div(jump + 4, 33) * 33;
  }
  var leap = _mod(_mod(adjusted + 1, 33) - 1, 4);
  if (leap == -1) {
    leap = 4;
  }
  return leap;
}

_JalCal _jalCal(int jy) {
  var leapJ = -14;
  var jp = _breaks[0];
  var jump = 0;

  for (var i = 1; i < _breaks.length; i++) {
    final jm = _breaks[i];
    jump = jm - jp;
    if (jy < jm) {
      break;
    }
    leapJ = leapJ + _div(jump, 33) * 8 + _mod(jump, 33) ~/ 4;
    jp = jm;
  }

  final n = jy - jp;

  leapJ = leapJ + _div(n, 33) * 8 + _div(_mod(n, 33) + 3, 4);

  if (_mod(jump, 33) == 4 && jump - n == 4) {
    leapJ += 1;
  }

  final gy = jy + 621;
  final leapG = _div(gy, 4) - _div((_div(gy, 100) + 1) * 3, 4) - 150;
  final march = 20 + leapJ - leapG;

  return _JalCal(_leapFromCycle(jump, n), gy, march);
}

JalaliDate _d2j(int jdn) {
  final gy = _d2g(jdn)[0];
  var jy = gy - 621;
  final r = _jalCal(jy);
  final jdn1f = _g2d(r.gy, 3, r.march);

  var k = jdn - jdn1f;

  if (k >= 0) {
    if (k <= 185) {
      return JalaliDate(jy, 1 + _div(k, 31), _mod(k, 31) + 1);
    }
    k -= 186;
  } else {
    jy -= 1;
    k += 179;
    if (r.leap == 1) {
      k += 1;
    }
  }

  return JalaliDate(jy, 7 + _div(k, 30), _mod(k, 30) + 1);
}

/// Gregorian → Jalali.
JalaliDate toJalali(DateTime g) => _d2j(_g2d(g.year, g.month, g.day));

/// Jalali → Gregorian.
DateTime j2g(JalaliDate j) {
  final r = _jalCal(j.year);
  final jdn = _g2d(r.gy, 3, r.march) +
      (j.month - 1) * 31 -
      _div(j.month, 7) * (j.month - 7) +
      j.day -
      1;
  final g = _d2g(jdn);
  return DateTime(g[0], g[1], g[2]);
}

/// Number of days in a Jalali month (Esfand may have 30 days in leap years).
int jalaliMonthLength(int year, int month) {
  if (month <= 6) return 31;
  if (month < 12) return 30;
  return _jalCal(year).leap == 0 ? 30 : 29;
}

/// Whether [year] is a Jalali leap year.
bool isJalaliLeap(int year) => _jalCal(year).leap == 0;

/// Jalali date for "today".
JalaliDate jalaliNow() => toJalali(DateTime.now());
