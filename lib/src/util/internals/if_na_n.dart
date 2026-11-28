// Port of fabric.js `src/util/internals/ifNaN.ts`.

///
/// @param value value to check if NaN
/// @param [valueIfNaN]
/// @returns `fallback` is `value is NaN
double ifNaN(double value, [double? valueIfNaN]) {
  return value.isNaN && valueIfNaN != null ? valueIfNaN : value;
}
