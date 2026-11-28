// Port of fabric.js `src/parser/parsePointsAttribute.ts`.

import '../point.dart';
import 'js_compat.dart';

/// Parses "points" attribute, returning an array of values
/// @param {String} points points attribute string
/// @return {Array} array of points
List<XY> parsePointsAttribute(String? points) {
  // points attribute is required and must not be empty
  if (points == null || points.isEmpty) {
    return [];
  }

  // replace commas with whitespace and remove bookending whitespace
  final pointsSplit = points.replaceAll(',', ' ').trim().split(RegExp(r'\s+'));

  final parsedPoints = <XY>[];

  for (var i = 0; i < pointsSplit.length; i += 2) {
    parsedPoints.add(Point(
      parseFloat(pointsSplit[i]),
      // TS: `pointsSplit[i + 1]` is `undefined` (-> NaN) when out of range.
      i + 1 < pointsSplit.length ? parseFloat(pointsSplit[i + 1]) : double.nan,
    ));
  }

  // odd number of points is an error
  // if (parsedPoints.length % 2 !== 0) {
  //   return null;
  // }
  return parsedPoints;
}
