// PORT NOTE: Dart-only helper library (no TS counterpart).
//
// The SVG parser, the path utilities, Gradient/Pattern/Shadow rely heavily on
// JavaScript number semantics that Dart does not reproduce natively:
// * `parseFloat(str)` parses the longest numeric *prefix* (`'10px'` -> 10)
//   and returns `NaN` instead of throwing;
// * number -> string conversion (`${n}`, `[a, b].join(' ')`) prints integral
//   doubles without a trailing `.0` (`1` and not `1.0`).
// These helpers emulate those semantics.

final RegExp _reFloatPrefix = RegExp(
  r'^[+-]?(?:Infinity|(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)',
);

/// JS `parseFloat(value)`.
///
/// Accepts `num` (returned as double), `String` (longest numeric prefix after
/// leading whitespace) or anything else (converted with `toString()` like JS).
/// Returns `double.nan` when no number can be parsed.
double parseFloat(Object? value) {
  if (value is num) return value.toDouble();
  if (value == null) return double.nan;
  final str = value.toString().trimLeft();
  final match = _reFloatPrefix.firstMatch(str);
  if (match == null) return double.nan;
  final s = match.group(0)!;
  if (s.endsWith('Infinity')) {
    return s.startsWith('-') ? double.negativeInfinity : double.infinity;
  }
  return double.tryParse(s) ??
      // `1.` / `+.5` style literals not accepted by every Dart platform.
      double.tryParse(s.endsWith('.') ? '${s}0' : s.replaceFirst('.', '0.')) ??
      double.nan;
}

/// JS `Number(value)` for strings/numbers (whole string must be numeric,
/// surrounding whitespace ignored, empty string is `0`).
double jsNumber(Object? value) {
  if (value is num) return value.toDouble();
  if (value is bool) return value ? 1 : 0;
  if (value == null) return 0;
  final str = value.toString().trim();
  if (str.isEmpty) return 0;
  final parsed = parseFloat(str);
  if (parsed.isNaN) return double.nan;
  final match = _reFloatPrefix.firstMatch(str);
  return match != null && match.group(0)!.length == str.length
      ? parsed
      : double.nan;
}

/// JS `String(number)` / template literal number formatting.
///
/// `1.0` -> `'1'`, `-0.0` -> `'0'`, `NaN` -> `'NaN'`, `Infinity` -> `'Infinity'`,
/// `1e21` -> `'1e+21'`, `1e-7` -> `'1e-7'`.
String jsNumToString(num value) {
  final d = value.toDouble();
  if (d.isNaN) return 'NaN';
  if (d.isInfinite) return d > 0 ? 'Infinity' : '-Infinity';
  // `-0.0` (and `0`) print as `0` in JS.
  if (d == 0) return '0';
  if (d == d.truncateToDouble() && d.abs() < 1e21) {
    return d.toInt().toString();
  }
  var s = d.toString();
  // Dart: 1e-7 -> '1e-7', 1e+21 -> '1e+21', 1.5e-7 -> '1.5e-7' (same as JS).
  // Dart prints `1.0e-7` on some platforms: normalise.
  s = s.replaceFirst(RegExp(r'\.0e'), 'e');
  if (s.contains('e') && !s.contains('e-') && !s.contains('e+')) {
    s = s.replaceFirst('e', 'e+');
  }
  return s;
}

/// JS string conversion of an arbitrary value (`String(value)` / `` `${value}` ``)
/// using [jsNumToString] for numbers.
String jsToString(Object? value) {
  if (value is num) return jsNumToString(value);
  if (value == null) return 'null';
  return value.toString();
}

/// JS truthiness (`!!value`).
bool jsTruthy(Object? value) {
  if (value == null) return false;
  if (value is bool) return value;
  if (value is num) return value != 0 && !value.isNaN;
  if (value is String) return value.isNotEmpty;
  return true;
}
