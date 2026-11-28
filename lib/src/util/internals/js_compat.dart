// Dart-only helpers (no TS counterpart) that reproduce JavaScript number
// semantics the fabric.js code relies on implicitly:
// string interpolation of numbers, `parseFloat`, `parseInt`, `Math.round`,
// `Number#toFixed`, `%` with negative operands.
//
// The basic helpers (`parseFloat`, `jsNumber`, `jsNumToString`, `jsToString`,
// `jsTruthy`) live in `parser/js_compat.dart` and are re-exported here so that
// importing both libraries never causes ambiguous names.

import '../../parser/js_compat.dart';

export '../../parser/js_compat.dart'
    show parseFloat, jsNumber, jsNumToString, jsToString, jsTruthy;

/// Alias of [jsNumToString] accepting `null` (prints `undefined`).
String jsNumberToString(num? value) =>
    value == null ? 'undefined' : jsNumToString(value);

/// Alias of [parseFloat].
double jsParseFloat(Object? value) => parseFloat(value);

/// JS `parseInt(value, radix)`. Returns `NaN` (as double) if not parseable,
/// so the return type is `double`.
double jsParseInt(Object? value, [int radix = 10]) {
  if (value == null) return double.nan;
  var str = value is num && value is! int
      ? jsNumToString(value)
      : value.toString();
  str = str.trimLeft();
  var sign = 1;
  if (str.startsWith('-')) {
    sign = -1;
    str = str.substring(1);
  } else if (str.startsWith('+')) {
    str = str.substring(1);
  }
  if (radix == 16 && (str.startsWith('0x') || str.startsWith('0X'))) {
    str = str.substring(2);
  }
  var end = 0;
  while (end < str.length) {
    final digit = _digitValue(str.codeUnitAt(end));
    if (digit < 0 || digit >= radix) break;
    end++;
  }
  if (end == 0) return double.nan;
  return (sign * int.parse(str.substring(0, end), radix: radix)).toDouble();
}

int _digitValue(int c) {
  if (c >= 48 && c <= 57) return c - 48;
  if (c >= 97 && c <= 122) return c - 87;
  if (c >= 65 && c <= 90) return c - 55;
  return -1;
}

/// JS `Math.round`: rounds half up (towards +Infinity), unlike Dart's
/// `round()` which rounds half away from zero. NaN/Infinity pass through.
double jsRound(num value) {
  final d = value.toDouble();
  if (d.isNaN || d.isInfinite) return d;
  final r = d.floorToDouble();
  return d - r >= 0.5 ? r + 1 : r;
}

/// JS `Number#toFixed(digits)`.
String jsToFixed(num value, int fractionDigits) {
  final d = value.toDouble();
  if (d.isNaN) return 'NaN';
  if (d.abs() >= 1e21) return jsNumToString(d);
  var s = d.toStringAsFixed(fractionDigits);
  // JS prints `-0` only as `0`: (-0).toFixed(2) === '0.00', but
  // (-0.001).toFixed(2) === '-0.00' (same as Dart). Normalize true -0.
  if (d == 0 && s.startsWith('-')) s = s.substring(1);
  return s;
}

/// JS `%` operator (sign follows the dividend), e.g. `-1 % 360 === -1`.
double jsMod(num a, num b) => a.toDouble().remainder(b.toDouble());
