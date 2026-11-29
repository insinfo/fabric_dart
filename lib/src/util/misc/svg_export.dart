// Port of fabric.js `src/util/misc/svgExport.ts`.

import '../../config.dart';
import '../../typedefs.dart';
import 'to_fixed.dart';

/// given an array of 6 number returns something like `"matrix(...numbers)"`
/// @param {TMat2D} transform an array with 6 numbers
/// @return {String} transform matrix for svg
String matrixToSVG(TMat2D transform) {
  // PORT NOTE: same string as the `map`/`join` of the TS, built directly.
  final digits = config.NUM_FRACTION_DIGITS;
  final buffer = StringBuffer('matrix(');
  for (var i = 0; i < transform.length; i++) {
    if (i > 0) buffer.write(' ');
    buffer.write(toFixedString(transform[i], digits));
  }
  buffer.write(')');
  return buffer.toString();
}
