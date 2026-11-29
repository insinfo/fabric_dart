// Port of fabric.js `src/util/misc/toFixed.ts`.

import '../internals/js_compat.dart';

/// A wrapper around Number#toFixed, which contrary to native method returns number, not string.
/// @param {number|string} number number to operate on
/// @param {number} fractionDigits number of fraction digits to "leave"
/// @return {number}
///
/// PORT NOTE (perf): finite doubles skip the generic JS-semantics helpers.
/// An integral value (|x| < 1e21) is returned unchanged (`-0` → `0`, like
/// `parseFloat('0.00')`); any other finite value is formatted with the
/// native `toFixed` and parsed back, which is exactly what the slow path
/// does without the regex-based `parseFloat`.
double toFixed(Object number, int fractionDigits) {
  if (number is double &&
      number.isFinite &&
      fractionDigits >= 0 &&
      fractionDigits <= 20) {
    if (number == number.truncateToDouble() && number.abs() < 1e21) {
      return number == 0 ? 0.0 : number;
    }
    return double.parse(number.toStringAsFixed(fractionDigits));
  }
  return parseFloat(jsToFixed(jsNumber(number), fractionDigits));
}

/// PORT NOTE: Dart-only shortcut for `String(toFixed(number, fractionDigits))`
/// (the `${toFixed(...)}` of the SVG export), with the same result.
///
/// `parseFloat(n.toFixed(d))` printed back by JS is the `toFixed` string
/// without its trailing fraction zeros (and `-0` as `0`) whenever that string
/// has at most 15 significant digits (a decimal with <= 15 significant digits
/// is the shortest round-trip representation of its nearest double) and
/// `fractionDigits <= 6` (results >= 1e-6 are never printed with an
/// exponent). Other cases take the generic path.
String toFixedString(num number, int fractionDigits) {
  if (fractionDigits >= 0 && fractionDigits <= 6) {
    final d = number.toDouble();
    // false for NaN and infinities
    if (d.abs() < 1e21) {
      // Same string as `jsToFixed` here, except `-0.0` (kept as `-0...`,
      // printed as `0` below like JS does for `-0`).
      final stripped =
          _stripFixed(d.toStringAsFixed(fractionDigits), fractionDigits);
      if (stripped != null) return stripped;
    }
  }
  return jsNumToString(toFixed(number, fractionDigits));
}

/// [s] (a `toFixed(fractionDigits)` result: `-?\d+(\.\d{fractionDigits})?`)
/// without trailing fraction zeros, or `null` when it may have more than 15
/// significant digits (every digit is counted, which is conservative).
String? _stripFixed(String s, int fractionDigits) {
  final len = s.length;
  var end = len;
  if (fractionDigits > 0) {
    // the dot is at `len - fractionDigits - 1`
    final dot = len - fractionDigits - 1;
    while (end > dot + 1 && s.codeUnitAt(end - 1) == 0x30) {
      end--;
    }
    if (end == dot + 1) end = dot;
  }
  final negative = s.codeUnitAt(0) == 0x2d;
  // digits in s[0, end): minus the sign and the dot (if still there)
  var digits = end - (negative ? 1 : 0);
  if (fractionDigits > 0 && end > len - fractionDigits - 1) digits--;
  if (digits > 15) return null;
  if (negative && end == 2 && s.codeUnitAt(1) == 0x30) return '0';
  return end == len ? s : s.substring(0, end);
}
