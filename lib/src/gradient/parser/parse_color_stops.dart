// Port of fabric.js `src/gradient/parser/parseColorStops.ts`.

import 'package:web/web.dart' as web;

import '../../color/color.dart';
import '../../parser/js_compat.dart';
import '../../parser/percent.dart';
import '../../util/internals/if_na_n.dart';
import '../typedefs.dart';

final RegExp _RE_KEY_VALUE_PAIRS = RegExp(r'\s*;\s*');
final RegExp _RE_KEY_VALUE = RegExp(r'\s*:\s*');

String? _orNull(String? v) => v == null || v.isEmpty ? null : v;

ColorStop _parseColorStop(web.Element el, double opacityMultiplier) {
  String? colorValue, opacityValue;
  final style = el.getAttribute('style');
  if (style != null && style.isNotEmpty) {
    final keyValuePairs = style.split(_RE_KEY_VALUE_PAIRS);

    if (keyValuePairs[keyValuePairs.length - 1] == '') {
      keyValuePairs.removeLast();
    }

    for (var i = keyValuePairs.length - 1; i >= 0; i--) {
      final kv =
          keyValuePairs[i].split(_RE_KEY_VALUE).map((s) => s.trim()).toList();
      final key = kv[0];
      final value = kv.length > 1 ? kv[1] : null;
      if (key == 'stop-color') {
        colorValue = value;
      } else if (key == 'stop-opacity') {
        opacityValue = value;
      }
    }
  }

  colorValue = _orNull(colorValue) ??
      _orNull(el.getAttribute('stop-color')) ??
      'rgb(0,0,0)';
  final opacity = ifNaN(
    parseFloat(_orNull(opacityValue) ??
        _orNull(el.getAttribute('stop-opacity')) ??
        ''),
    1,
  );

  final color = Color(colorValue);

  color.setAlpha(color.getAlpha() * opacity * opacityMultiplier);

  return ColorStop(
    offset: parsePercent(el.getAttribute('offset'), 0),
    color: color.toRgba(),
  );
}

/// [opacityAttr]: TS `string | null` (numbers are accepted too).
List<ColorStop> parseColorStops(web.Element el, Object? opacityAttr) {
  final colorStops = <ColorStop>[],
      colorStopEls = el.getElementsByTagName('stop'),
      multiplier = parsePercent(opacityAttr, 1);
  for (var i = colorStopEls.length - 1; i >= 0; i--) {
    colorStops.add(_parseColorStop(colorStopEls.item(i)!, multiplier));
  }
  return colorStops;
}
