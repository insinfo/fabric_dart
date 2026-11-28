// Port of fabric.js `src/gradient/parser/parseCoords.ts`.

import 'package:web/web.dart' as web;

import '../../parser/js_compat.dart';
import '../../parser/percent.dart';
import '../../typedefs.dart';
import '../typedefs.dart';
import 'misc.dart';

Map<String, double> _convertPercentUnitsToValues(
  Map<String, Object> valuesToConvert, {
  required double width,
  required double height,
  required GradientUnits gradientUnits,
}) {
  double finalValue;
  return valuesToConvert.entries.fold<Map<String, double>>({}, (acc, entry) {
    final prop = entry.key;
    final propValue = entry.value;
    if (propValue == 'Infinity') {
      finalValue = 1;
    } else if (propValue == '-Infinity') {
      finalValue = 0;
    } else {
      final isString = propValue is String;
      finalValue =
          isString ? parseFloat(propValue) : (propValue as num).toDouble();
      if (isString && isPercent(propValue)) {
        finalValue *= 0.01;
        if (gradientUnits == 'pixels') {
          // then we need to fix those percentages here in svg parsing
          if (prop == 'x1' || prop == 'x2' || prop == 'r2') {
            finalValue *= width;
          }
          if (prop == 'y1' || prop == 'y2') {
            finalValue *= height;
          }
        }
      }
    }
    acc[prop] = finalValue;
    return acc;
  });
}

String? _getValue(web.Element el, String key) {
  final v = el.getAttribute(key);
  return v == null || v.isEmpty ? null : v;
}

Map<String, Object> parseLinearCoords(web.Element el) {
  return {
    'x1': _getValue(el, 'x1') ?? 0,
    'y1': _getValue(el, 'y1') ?? 0,
    'x2': _getValue(el, 'x2') ?? '100%',
    'y2': _getValue(el, 'y2') ?? 0,
  };
}

Map<String, Object> parseRadialCoords(web.Element el) {
  return {
    'x1': _getValue(el, 'fx') ?? _getValue(el, 'cx') ?? '50%',
    'y1': _getValue(el, 'fy') ?? _getValue(el, 'cy') ?? '50%',
    'r1': 0,
    'x2': _getValue(el, 'cx') ?? '50%',
    'y2': _getValue(el, 'cy') ?? '50%',
    'r2': _getValue(el, 'r') ?? '50%',
  };
}

Map<String, double> parseCoords(web.Element el, TSize size) {
  return _convertPercentUnitsToValues(
    parseType(el) == 'linear' ? parseLinearCoords(el) : parseRadialCoords(el),
    width: size.width,
    height: size.height,
    gradientUnits: parseGradientUnits(el),
  );
}
