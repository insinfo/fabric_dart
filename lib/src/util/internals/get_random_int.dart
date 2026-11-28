// Port of fabric.js `src/util/internals/getRandomInt.ts`.

import 'dart:math' as math;

final math.Random _random = math.Random();

/// Source of `Math.random()`; replaceable for tests.
double Function() mathRandom = _random.nextDouble;

/// Returns random number between 2 specified ones.
/// @param {Number} min lower limit
/// @param {Number} max upper limit
/// @return {Number} random value (between min and max)
int getRandomInt(int min, int max) =>
    (mathRandom() * (max - min + 1)).floor() + min; // NOSONAR: drawing randomness.
