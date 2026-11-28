// Port of fabric.js `src/util/misc/cos.ts`.

import 'dart:math' as math;

import '../../constants.dart';
import '../../typedefs.dart';

/// Calculate the cos of an angle, avoiding returning floats for known results
/// This function is here just to avoid getting 0.999999999999999 when dealing
/// with numbers that are really 1 or 0.
/// @param {TRadian} angle the angle
/// @return {Number} the cosin value for angle.
double cos(TRadian angle) {
  if (angle == 0) {
    return 1;
  }
  final angleSlice = angle.abs() / halfPI;
  if (angleSlice == 1 || angleSlice == 3) {
    return 0;
  } else if (angleSlice == 2) {
    return -1;
  }
  return math.cos(angle);
}
