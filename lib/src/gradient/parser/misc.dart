// Port of fabric.js `src/gradient/parser/misc.ts`.

import 'package:web/web.dart' as web;

import '../typedefs.dart';

GradientType parseType(web.Element el) {
  return el.nodeName == 'linearGradient' || el.nodeName == 'LINEARGRADIENT'
      ? 'linear'
      : 'radial';
}

GradientUnits parseGradientUnits(web.Element el) {
  return el.getAttribute('gradientUnits') == 'userSpaceOnUse'
      ? 'pixels'
      : 'percentage';
}
