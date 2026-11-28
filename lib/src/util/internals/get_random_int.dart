// Port of fabric.js `src/util/internals/getRandomInt.ts`.

import 'dart:math' as math;

final math.Random _random = math.Random();

/// Source of `Math.random()`; replaceable for tests.
double Function() mathRandom = _random.nextDouble;

/// Returns random number between 2 specified ones.
///
/// JS numbers: bounds may be fractional (brushes pass pointer coordinates),
/// so — exactly like `Math.floor(Math.random() * (max - min + 1)) + min` —
/// the result is a `double`.
/// @param {Number} min lower limit
/// @param {Number} max upper limit
/// @return {Number} random value (between min and max)
double getRandomInt(num min, num max) =>
    (mathRandom() * (max - min + 1)).floorToDouble() +
    min; // NOSONAR: drawing randomness.
