// Port of fabric.js `src/util/misc/sin.ts`.

import 'dart:math' as math;

import '../../constants.dart';
import '../../typedefs.dart';

/// Calculate the cos of an angle, avoiding returning floats for known results
/// This function is here just to avoid getting 0.999999999999999 when dealing
/// with numbers that are really 1 or 0.
/// @param {TRadian} angle the angle
/// @return {Number} the sin value for angle.
double sin(TRadian angle) {
  if (angle == 0) {
    return 0;
  }
  final angleSlice = angle / halfPI;
  final value = angle.sign;
  if (angleSlice == 1) {
    return value;
  } else if (angleSlice == 2) {
    return 0;
  } else if (angleSlice == 3) {
    return -value;
  }
  return math.sin(angle);
}
