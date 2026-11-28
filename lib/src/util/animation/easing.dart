// Port of fabric.js `src/util/animation/easing.ts`.

/// Easing functions
/// @see http://gizma.com/easing/ Easing Equations by Robert Penner
library;

import 'dart:math' as math;

import '../../constants.dart';

class _Normalized {
  _Normalized(this.a, this.c, this.p, this.s);
  final double a, c, p, s;
}

_Normalized _normalize(double a, double c, double p, double s) {
  if (a < c.abs()) {
    a = c;
    s = p / 4;
  } else {
    //handle the 0/0 case:
    if (c == 0 && a == 0) {
      s = (p / twoMathPi) * math.asin(1);
    } else {
      s = (p / twoMathPi) * math.asin(c / a);
    }
  }
  return _Normalized(a, c, p, s);
}

double _elastic(double a, double s, double p, double t, double d) {
  t -= 1;
  return a * math.pow(2, 10 * t) * math.sin(((t * d - s) * twoMathPi) / p);
}

double _pow(double x, num e) => math.pow(x, e).toDouble();

/// Default sinusoidal easing
double defaultEasing(double t, double b, double c, double d) =>
    -c * math.cos((t / d) * halfPI) + c + b;

/// Cubic easing in
double easeInCubic(double t, double b, double c, double d) =>
    c * _pow(t / d, 3) + b;

/// Cubic easing out
double easeOutCubic(double t, double b, double c, double d) =>
    c * (_pow(t / d - 1, 3) + 1) + b;

/// Cubic easing in and out
double easeInOutCubic(double t, double b, double c, double d) {
  t /= d / 2;
  if (t < 1) {
    return (c / 2) * _pow(t, 3) + b;
  }
  return (c / 2) * (_pow(t - 2, 3) + 2) + b;
}

/// Quartic easing in
double easeInQuart(double t, double b, double c, double d) {
  t /= d;
  return c * t * _pow(t, 3) + b;
}

/// Quartic easing out
double easeOutQuart(double t, double b, double c, double d) {
  t = t / d - 1;
  return -c * (t * _pow(t, 3) - 1) + b;
}

/// Quartic easing in and out
double easeInOutQuart(double t, double b, double c, double d) {
  t /= d / 2;
  if (t < 1) {
    return (c / 2) * _pow(t, 4) + b;
  }
  t -= 2;
  return (-c / 2) * (t * _pow(t, 3) - 2) + b;
}

/// Quintic easing in
double easeInQuint(double t, double b, double c, double d) =>
    c * _pow(t / d, 5) + b;

/// Quintic easing out
double easeOutQuint(double t, double b, double c, double d) =>
    c * (_pow(t / d - 1, 5) + 1) + b;

/// Quintic easing in and out
double easeInOutQuint(double t, double b, double c, double d) {
  t /= d / 2;
  if (t < 1) {
    return (c / 2) * _pow(t, 5) + b;
  }
  return (c / 2) * (_pow(t - 2, 5) + 2) + b;
}

/// Sinusoidal easing in
double easeInSine(double t, double b, double c, double d) =>
    -c * math.cos((t / d) * halfPI) + c + b;

/// Sinusoidal easing out
double easeOutSine(double t, double b, double c, double d) =>
    c * math.sin((t / d) * halfPI) + b;

/// Sinusoidal easing in and out
double easeInOutSine(double t, double b, double c, double d) =>
    (-c / 2) * (math.cos((math.pi * t) / d) - 1) + b;

/// Exponential easing in
double easeInExpo(double t, double b, double c, double d) =>
    t == 0 ? b : c * _pow(2, 10 * (t / d - 1)) + b;

/// Exponential easing out
double easeOutExpo(double t, double b, double c, double d) =>
    t == d ? b + c : c * -(_pow(2, (-10 * t) / d) + 1) + b;

/// Exponential easing in and out
double easeInOutExpo(double t, double b, double c, double d) {
  if (t == 0) {
    return b;
  }
  if (t == d) {
    return b + c;
  }
  t /= d / 2;
  if (t < 1) {
    return (c / 2) * _pow(2, 10 * (t - 1)) + b;
  }
  return (c / 2) * -(_pow(2, -10 * (t - 1)) + 2) + b;
}

/// Circular easing in
double easeInCirc(double t, double b, double c, double d) {
  t /= d;
  return -c * (math.sqrt(1 - t * t) - 1) + b;
}

/// Circular easing out
double easeOutCirc(double t, double b, double c, double d) {
  t = t / d - 1;
  return c * math.sqrt(1 - t * t) + b;
}

/// Circular easing in and out
double easeInOutCirc(double t, double b, double c, double d) {
  t /= d / 2;
  if (t < 1) {
    return (-c / 2) * (math.sqrt(1 - _pow(t, 2)) - 1) + b;
  }
  t -= 2;
  return (c / 2) * (math.sqrt(1 - t * t) + 1) + b;
}

/// Elastic easing in
double easeInElastic(double t, double b, double c, double d) {
  const s = 1.70158;
  final a = c;
  double p = 0;
  if (t == 0) {
    return b;
  }
  t /= d;
  if (t == 1) {
    return b + c;
  }
  if (p == 0) {
    p = d * 0.3;
  }
  final n = _normalize(a, c, p, s);
  return -_elastic(n.a, n.s, n.p, t, d) + b;
}

/// Elastic easing out
double easeOutElastic(double t, double b, double c, double d) {
  const s = 1.70158;
  final a = c;
  double p = 0;
  if (t == 0) {
    return b;
  }
  t /= d;
  if (t == 1) {
    return b + c;
  }
  if (p == 0) {
    p = d * 0.3;
  }
  final n = _normalize(a, c, p, s);
  return n.a * _pow(2, -10 * t) * math.sin(((t * d - n.s) * twoMathPi) / n.p) +
      n.c +
      b;
}

/// Elastic easing in and out
double easeInOutElastic(double t, double b, double c, double d) {
  const s = 1.70158;
  final a = c;
  double p = 0;
  if (t == 0) {
    return b;
  }
  t /= d / 2;
  if (t == 2) {
    return b + c;
  }
  if (p == 0) {
    p = d * (0.3 * 1.5);
  }
  final n = _normalize(a, c, p, s);
  if (t < 1) {
    return -0.5 * _elastic(n.a, n.s, n.p, t, d) + b;
  }
  t -= 1;
  return n.a *
          _pow(2, -10 * t) *
          math.sin(((t * d - n.s) * twoMathPi) / n.p) *
          0.5 +
      n.c +
      b;
}

/// Backwards easing in
///
/// PORT NOTE: as in TS, array/color animations pass the item index as 5th
/// argument, which overrides `s`.
double easeInBack(double t, double b, double c, double d, [num? s]) {
  final ss = (s ?? 1.70158).toDouble();
  t /= d;
  return c * t * t * ((ss + 1) * t - ss) + b;
}

/// Backwards easing out
double easeOutBack(double t, double b, double c, double d, [num? s]) {
  final ss = (s ?? 1.70158).toDouble();
  t = t / d - 1;
  return c * (t * t * ((ss + 1) * t + ss) + 1) + b;
}

/// Backwards easing in and out
double easeInOutBack(double t, double b, double c, double d, [num? s]) {
  var ss = (s ?? 1.70158).toDouble();
  t /= d / 2;
  if (t < 1) {
    ss *= 1.525;
    return (c / 2) * (t * t * ((ss + 1) * t - ss)) + b;
  }
  t -= 2;
  ss *= 1.525;
  return (c / 2) * (t * t * ((ss + 1) * t + ss) + 2) + b;
}

/// Bouncing easing out
double easeOutBounce(double t, double b, double c, double d) {
  if ((t /= d) < 1 / 2.75) {
    return c * (7.5625 * t * t) + b;
  } else if (t < 2 / 2.75) {
    t -= 1.5 / 2.75;
    return c * (7.5625 * t * t + 0.75) + b;
  } else if (t < 2.5 / 2.75) {
    t -= 2.25 / 2.75;
    return c * (7.5625 * t * t + 0.9375) + b;
  } else {
    t -= 2.625 / 2.75;
    return c * (7.5625 * t * t + 0.984375) + b;
  }
}

/// Bouncing easing in
double easeInBounce(double t, double b, double c, double d) =>
    c - easeOutBounce(d - t, 0, c, d) + b;

/// Bouncing easing in and out
double easeInOutBounce(double t, double b, double c, double d) => t < d / 2
    ? easeInBounce(t * 2, 0, c, d) * 0.5 + b
    : easeOutBounce(t * 2 - d, 0, c, d) * 0.5 + c * 0.5 + b;

/// Quadratic easing in
double easeInQuad(double t, double b, double c, double d) {
  t /= d;
  return c * t * t + b;
}

/// Quadratic easing out
double easeOutQuad(double t, double b, double c, double d) {
  t /= d;
  return -c * t * (t - 2) + b;
}

/// Quadratic easing in and out
double easeInOutQuad(double t, double b, double c, double d) {
  t /= d / 2;
  if (t < 1) {
    return (c / 2) * _pow(t, 2) + b;
  }
  t -= 1;
  return (-c / 2) * (t * (t - 2) - 1) + b;
}
