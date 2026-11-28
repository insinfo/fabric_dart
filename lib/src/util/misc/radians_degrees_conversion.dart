// Port of fabric.js `src/util/misc/radiansDegreesConversion.ts`.

import '../../constants.dart';
import '../../typedefs.dart';

/// Transforms degrees to radians.
/// @param {TDegree} degrees value in degrees
/// @return {TRadian} value in radians
TRadian degreesToRadians(num degrees) => degrees * PiBy180;

/// Transforms radians to degrees.
/// @param {TRadian} radians value in radians
/// @return {TDegree} value in degrees
TDegree radiansToDegrees(num radians) => radians / PiBy180;
