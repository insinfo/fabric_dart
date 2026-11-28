// Port of fabric.js `src/util/misc/toFixed.ts`.

import '../internals/js_compat.dart';

/// A wrapper around Number#toFixed, which contrary to native method returns number, not string.
/// @param {number|string} number number to operate on
/// @param {number} fractionDigits number of fraction digits to "leave"
/// @return {number}
double toFixed(Object number, int fractionDigits) =>
    parseFloat(jsToFixed(jsNumber(number), fractionDigits));
