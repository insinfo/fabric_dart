// PORT NOTE: Dart-only helper library (no TS counterpart).
//
// The SVG parser, the path utilities, Gradient/Pattern/Shadow rely heavily on
// JavaScript number semantics that Dart does not reproduce natively:
// * `parseFloat(str)` parses the longest numeric *prefix* (`'10px'` -> 10)
//   and returns `NaN` instead of throwing;
// * number -> string conversion (`${n}`, `[a, b].join(' ')`) prints integral
//   doubles without a trailing `.0` (`1` and not `1.0`).
// These helpers emulate those semantics.

/// Exact powers of ten representable as doubles (`1e0` .. `1e22`).
const List<double> _pow10 = <double>[
  1e0, 1e1, 1e2, 1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9, 1e10, 1e11, //
  1e12, 1e13, 1e14, 1e15, 1e16, 1e17, 1e18, 1e19, 1e20, 1e21, 1e22,
];

/// End index of the last literal read by [scanJsNumber] /
/// [_scanUnsigned] (`-1` when nothing matched).
int _scanEnd = -1;

/// End (exclusive) of the numeric literal read by the last [scanJsNumber]
/// call, or `-1` when it found no number.
int get scanJsNumberEnd => _scanEnd;

/// JS `StrWhiteSpaceChar` (WhiteSpace + LineTerminator), the characters
/// skipped by `parseFloat` before the number.
bool _isJsWhitespace(int c) {
  if (c <= 0x20) return c == 0x20 || (c >= 0x09 && c <= 0x0d);
  if (c < 0xa0) return false;
  return c == 0xa0 ||
      c == 0x1680 ||
      (c >= 0x2000 && c <= 0x200a) ||
      c == 0x2028 ||
      c == 0x2029 ||
      c == 0x202f ||
      c == 0x205f ||
      c == 0x3000 ||
      c == 0xfeff;
}

/// Reads the longest prefix of `s[i, end)` matching
/// `(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?` (an unsigned JS decimal
/// literal, the exponent only counts when followed by digits) and returns its
/// value. Sets [_scanEnd] to the end of the literal, or to `-1` (returning
/// `NaN`) when there is none.
double _scanUnsigned(String s, int i, int end) {
  final start = i;
  // Up to 15 significant digits are accumulated exactly in [m]
  // (< 10^15 < 2^53); more digits fall back to the platform parser.
  var m = 0.0;
  var digits = 0;
  var exact = true;
  var intDigits = 0;
  while (i < end) {
    final d = s.codeUnitAt(i) - 0x30;
    if (d < 0 || d > 9) break;
    if (digits > 0 || d != 0) {
      if (digits < 15) {
        m = m * 10 + d;
        digits++;
      } else {
        exact = false;
      }
    }
    intDigits++;
    i++;
  }
  var fracDigits = 0;
  if (i < end && s.codeUnitAt(i) == 0x2e) {
    var j = i + 1;
    while (j < end) {
      final d = s.codeUnitAt(j) - 0x30;
      if (d < 0 || d > 9) break;
      if (digits > 0 || d != 0) {
        if (digits < 15) {
          m = m * 10 + d;
          digits++;
        } else {
          exact = false;
        }
      }
      fracDigits++;
      j++;
    }
    if (intDigits == 0 && fracDigits == 0) {
      // a lone '.'
      _scanEnd = -1;
      return double.nan;
    }
    i = j;
  } else if (intDigits == 0) {
    _scanEnd = -1;
    return double.nan;
  }
  var exp = 0;
  if (i < end && (s.codeUnitAt(i) | 0x20) == 0x65) {
    var j = i + 1;
    var expNegative = false;
    if (j < end) {
      final c = s.codeUnitAt(j);
      if (c == 0x2b || c == 0x2d) {
        expNegative = c == 0x2d;
        j++;
      }
    }
    final expStart = j;
    while (j < end) {
      final d = s.codeUnitAt(j) - 0x30;
      if (d < 0 || d > 9) break;
      if (exp < 100000) exp = exp * 10 + d;
      j++;
    }
    if (j > expStart) {
      i = j;
      if (expNegative) exp = -exp;
    } else {
      exp = 0;
    }
  }
  _scanEnd = i;
  if (m == 0) return 0.0;
  if (exact) {
    // Clinger's fast path: both operands are exact, so the single IEEE
    // operation is correctly rounded (same result as JS `parseFloat`).
    final k = exp - fracDigits;
    if (k == 0) return m;
    if (k > 0 && k <= 22) return m * _pow10[k];
    if (k < 0 && k >= -22) return m / _pow10[-k];
  }
  return _slowParse(s, start, i, intDigits, fracDigits);
}

/// Correctly rounded conversion of the (valid, unsigned) literal `s[start,
/// end)` by the platform parser, normalised to `int.frac[e...]` (`'5.'`,
/// `'.5'`, `'5.e3'` are not accepted by every Dart platform).
double _slowParse(
  String s,
  int start,
  int end,
  int intDigits,
  int fracDigits,
) {
  final intPart = intDigits == 0 ? '0' : s.substring(start, start + intDigits);
  var i = start + intDigits;
  var fracPart = '0';
  if (i < end && s.codeUnitAt(i) == 0x2e) {
    if (fracDigits > 0) fracPart = s.substring(i + 1, i + 1 + fracDigits);
    i += 1 + fracDigits;
  }
  return double.parse('$intPart.$fracPart${s.substring(i, end)}');
}

/// Reads a JS numeric literal (optional sign, then `Infinity` or a decimal
/// literal) starting exactly at [i] (no whitespace skipping) and returns its
/// value; [scanJsNumberEnd] tells where it ended (`-1`, with `NaN`, when no
/// number starts at [i]).
double scanJsNumber(String s, [int i = 0, int? end]) {
  final e = end ?? s.length;
  if (i >= e) {
    _scanEnd = -1;
    return double.nan;
  }
  var negative = false;
  final c = s.codeUnitAt(i);
  if (c == 0x2d || c == 0x2b) {
    negative = c == 0x2d;
    i++;
  }
  if (i < e && s.codeUnitAt(i) == 0x49 && i + 8 <= e) {
    if (s.startsWith('Infinity', i)) {
      _scanEnd = i + 8;
      return negative ? double.negativeInfinity : double.infinity;
    }
  }
  final value = _scanUnsigned(s, i, e);
  return negative ? -value : value;
}

/// Reads a signed decimal literal (`[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?`,
/// the `reNum` of the SVG parser, so no `Infinity`) starting exactly at [i];
/// [scanJsNumberEnd] tells where it ended (`-1`, with `NaN`, when no number
/// starts at [i]).
double scanJsDecimal(String s, int i, int end) {
  var negative = false;
  if (i < end) {
    final c = s.codeUnitAt(i);
    if (c == 0x2d || c == 0x2b) {
      negative = c == 0x2d;
      i++;
    }
  }
  final value = _scanUnsigned(s, i, end);
  return negative ? -value : value;
}

/// JS `parseFloat(value)`.
///
/// Accepts `num` (returned as double), `String` (longest numeric prefix after
/// leading whitespace) or anything else (converted with `toString()` like JS).
/// Returns `double.nan` when no number can be parsed.
double parseFloat(Object? value) {
  if (value is num) return value.toDouble();
  if (value == null) return double.nan;
  final str = value is String ? value : value.toString();
  final end = str.length;
  var i = 0;
  while (i < end && _isJsWhitespace(str.codeUnitAt(i))) {
    i++;
  }
  return scanJsNumber(str, i, end);
}

/// JS `Number(value)` for strings/numbers (whole string must be numeric,
/// surrounding whitespace ignored, empty string is `0`).
double jsNumber(Object? value) {
  if (value is num) return value.toDouble();
  if (value is bool) return value ? 1 : 0;
  if (value == null) return 0;
  final str = value.toString().trim();
  if (str.isEmpty) return 0;
  final parsed = scanJsNumber(str);
  if (parsed.isNaN) return double.nan;
  return _scanEnd == str.length ? parsed : double.nan;
}

final RegExp _reDotZeroE = RegExp(r'\.0e');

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
  if (!s.contains('e')) return s;
  s = s.replaceFirst(_reDotZeroE, 'e');
  if (!s.contains('e-') && !s.contains('e+')) {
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
