// Port of fabric.js `src/parser/parseTransformAttribute.ts`.

import '../constants.dart' show ROTATE, SCALE, SKEW_X, SKEW_Y, iMatrix;
import '../point.dart';
import '../typedefs.dart';
import '../util/internals/cleanup_svg_attribute.dart';
import '../util/misc/matrix.dart';
import 'constants.dart' show reNum;
import 'js_compat.dart';

// == begin transform regexp
const String _p = '($reNum)';
const String _skewX = r'(skewX)\(' '$_p' r'\)';
const String _skewY = r'(skewY)\(' '$_p' r'\)';
const String _rotate = r'(rotate)\(' '$_p(?: $_p $_p)?' r'\)';
const String _scale = r'(scale)\(' '$_p(?: $_p)?' r'\)';
const String _translate = r'(translate)\(' '$_p(?: $_p)?' r'\)';
const String _matrix = r'(matrix)\(' '$_p $_p $_p $_p $_p $_p' r'\)';
const String _transform =
    '(?:$_matrix|$_translate|$_rotate|$_scale|$_skewX|$_skewY)';
const String _transforms = '(?:$_transform*)';
const String _transformList = r'^\s*(?:' '$_transforms' r'?)\s*$';
// http://www.w3.org/TR/SVG/coords.html#TransformAttribute
final RegExp _reTransformList = RegExp(_transformList);
final RegExp _reTransform = RegExp(_transform);
final RegExp _reTransformAll = RegExp(_transform);
// == end transform regexp

/// Parses "transform" attribute, returning an array of values
/// @param {String} attributeValue String containing attribute value
/// @return {TTransformMatrix} Array of 6 elements representing transformation matrix
TMat2D parseTransformAttribute(String attributeValue) {
  // first we clean the string
  attributeValue = cleanupSvgAttribute(attributeValue)
      // remove spaces around front parentheses
      .replaceAllMapped(
          RegExp(r'\s*([()])\s*', caseSensitive: false), (m) => m.group(1)!);

  // start with identity matrix
  final matrices = <TMat2D>[];

  // return if no argument was given or
  // an argument does not match transform attribute regexp
  if (attributeValue.isEmpty || !_reTransformList.hasMatch(attributeValue)) {
    return [...iMatrix];
  }

  for (final match in _reTransformAll.allMatches(attributeValue)) {
    final transformMatch = _reTransform.firstMatch(match.group(0)!);
    if (transformMatch == null) {
      continue;
    }
    TMat2D matrix = iMatrix;
    final matchedParams = <String>[
      for (var i = 0; i <= transformMatch.groupCount; i++)
        if (transformMatch.group(i) != null &&
            transformMatch.group(i)!.isNotEmpty)
          transformMatch.group(i)!,
    ];
    final operation = matchedParams[1];
    final args = matchedParams.sublist(2).map(parseFloat).toList();
    double? arg(int i) => i < args.length ? args[i] : null;

    switch (operation) {
      case 'translate':
        matrix = createTranslateMatrix(arg(0)!, arg(1) ?? 0);
        break;
      case ROTATE:
        matrix = createRotateMatrix(
          TRotateMatrixArgs(angle: arg(0) ?? 0),
          Point(arg(1) ?? 0, arg(2) ?? 0),
        );
        break;
      case SCALE:
        matrix = createScaleMatrix(arg(0)!, arg(1));
        break;
      case SKEW_X:
        matrix = createSkewXMatrix(arg(0)!);
        break;
      case SKEW_Y:
        matrix = createSkewYMatrix(arg(0)!);
        break;
      case 'matrix':
        matrix = [arg(0)!, arg(1)!, arg(2)!, arg(3)!, arg(4)!, arg(5)!];
        break;
    }

    // snapshot current matrix into matrices array
    matrices.add(matrix);
  }

  return multiplyTransformMatrixArray(matrices);
}
