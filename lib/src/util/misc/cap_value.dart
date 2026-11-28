// Port of fabric.js `src/util/misc/capValue.ts`.

import 'dart:math' as math;

double capValue(num min, num value, num max) =>
    math.max(min, math.min(value, max)).toDouble();
