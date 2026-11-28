// Port of fabric.js `src/util/misc/svgExport.ts`.

import '../../config.dart';
import '../../typedefs.dart';
import '../internals/js_compat.dart';
import 'to_fixed.dart';

/// given an array of 6 number returns something like `"matrix(...numbers)"`
/// @param {TMat2D} transform an array with 6 numbers
/// @return {String} transform matrix for svg
String matrixToSVG(TMat2D transform) =>
    'matrix(${transform.map((value) => jsNumToString(toFixed(value, config.NUM_FRACTION_DIGITS))).join(' ')})';
