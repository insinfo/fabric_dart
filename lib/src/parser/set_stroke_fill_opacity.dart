// Port of fabric.js `src/parser/setStrokeFillOpacity.ts`.

import '../color/color.dart';
import '../shapes/object/fabric_object.dart';
import '../util/misc/to_fixed.dart';
import 'js_compat.dart';

const Map<String, String> _colorAttributesMap = {
  'stroke': 'strokeOpacity',
  'fill': 'fillOpacity',
};

/// @private
/// @param {Object} attributes Array of attributes to parse
Map<String, dynamic> setStrokeFillOpacity(Map<String, dynamic> attributes) {
  final defaults = FabricObject.getDefaults();
  _colorAttributesMap.forEach((attr, colorAttr) {
    if (attributes[colorAttr] == null || attributes[attr] == '') {
      return;
    }
    if (attributes[attr] == null) {
      if (!jsTruthy(defaults[attr])) {
        return;
      }
      attributes[attr] = defaults[attr];
    }
    if (attributes[attr].toString().indexOf('url(') == 0) {
      return;
    }
    final color = Color(attributes[attr]);
    attributes[attr] = color
        .setAlpha(toFixed(
            color.getAlpha() * (attributes[colorAttr] as num).toDouble(), 2))
        .toRgba();
  });
  return attributes;
}
