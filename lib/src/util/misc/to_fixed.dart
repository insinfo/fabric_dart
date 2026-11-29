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
