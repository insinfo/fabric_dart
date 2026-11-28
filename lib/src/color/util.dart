// Port of fabric.js `src/color/util.ts`.

import 'dart:math' as math;

import '../util/internals/js_compat.dart';
import 'typedefs.dart';

/// @param {Number} p
/// @param {Number} q
/// @param {Number} t
/// @return {Number}
double hue2rgb(double p, double q, double t) {
  if (t < 0) {
    t += 1;
  }
  if (t > 1) {
    t -= 1;
  }
  if (t < 1 / 6) {
    return p + (q - p) * 6 * t;
  }
  if (t < 1 / 2) {
    return q;
  }
  if (t < 2 / 3) {
    return p + (q - p) * (2 / 3 - t) * 6;
  }
  return p;
}

/// Adapted from (https://gist.github.com/mjackson/5311256 https://gist.github.com/mjackson)
/// @param {Number} r Red color value
/// @param {Number} g Green color value
/// @param {Number} b Blue color value
/// @param {Number} a Alpha color value pass through
/// @return {TRGBColorSource} Hsl color
TRGBAColorSource rgb2Hsl(double r, double g, double b, double a) {
  r /= 255;
  g /= 255;
  b /= 255;
  final maxValue = math.max(r, math.max(g, b)),
      minValue = math.min(r, math.min(g, b));

  double h = 0, s;
  final l = (maxValue + minValue) / 2;

  if (maxValue == minValue) {
    h = s = 0; // achromatic
  } else {
    final d = maxValue - minValue;
    s = l > 0.5 ? d / (2 - maxValue - minValue) : d / (maxValue + minValue);
    if (maxValue == r) {
      h = (g - b) / d + (g < b ? 6 : 0);
    } else if (maxValue == g) {
      h = (b - r) / d + 2;
    } else if (maxValue == b) {
      h = (r - g) / d + 4;
    }
    h /= 6;
  }

  return [jsRound(h * 360), jsRound(s * 100), jsRound(l * 100), a];
}

double fromAlphaToFloat([String? value]) {
  final v = value ?? '1';
  return parseFloat(v) / (v.endsWith('%') ? 100 : 1);
}

/// Convert a value in the inclusive range [0, 255] to hex
String hexify(double value) {
  final v = math.min(jsRound(value), 255.0);
  if (v.isNaN) return 'NAN';
  return v.toInt().toRadixString(16).toUpperCase().padLeft(2, '0');
}

/// Calculate the grey average value for rgb and pass through alpha
TRGBAColorSource greyAverage(TRGBAColorSource source) {
  final r = source[0], g = source[1], b = source[2];
  final a = source.length > 3 ? source[3] : 1.0;
  final avg = jsRound(r * 0.3 + g * 0.59 + b * 0.11);
  return [avg, avg, avg, a];
}
