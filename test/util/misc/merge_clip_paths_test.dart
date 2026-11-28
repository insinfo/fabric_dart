// Port of fabric.js `src/util/misc/mergeClipPaths.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/util/internals/js_compat.dart';
import 'package:fabric_dart/src/util/misc/merge_clip_paths.dart';
import 'package:test/test.dart';

List<String> roundArray(List<num> array) =>
    array.map((val) => jsToFixed(val, 4)).toList();

void main() {
  group('mergeClipPaths', () {
    test('mergeClipPaths', () {
      final rectA = Rect({
        'width': 100,
        'height': 100,
        'scaleX': 2,
        'skewX': 3,
        'angle': 10,
      });
      final clipPathA = Group([rectA], {'scaleY': 3, 'angle': -18});
      final rectB = Rect({
        'left': 1,
        'width': 100,
        'height': 100,
        'scaleY': 2.4,
        'skewX': 3,
        'skewY': 5,
        'angle': 10,
      });
      final clipPathB = Group([rectB], {'skewX': 34, 'angle': 36});
      final result = mergeClipPaths(clipPathA, clipPathB);
      final resultingMatrix = result.clipPath!.calcTransformMatrix();
      final expectedMatrix = roundArray([
        0.5877852522924731, 0.2696723314583158, -0.41255083562929973,
        // changes when swapping the default centers
        0.37782470175621224, 0.9511 /*-149.58276216465225 */,
        0.103 /* -0.7631646697634125 */,
      ]);
      expect(result.inverted, false,
          reason: 'the final clipPathB is not inverted');
      expect(identical(result.clipPath, clipPathB), isTrue,
          reason: 'clipPathB is the final clipPath');
      expect(roundArray(resultingMatrix), expectedMatrix,
          reason: 'the clipPath has a new transform');
    });

    test('mergeClipPaths with swapping', () {
      final rectA = Rect({
        'width': 100,
        'height': 100,
        'scaleX': 2,
        'skewX': 3,
        'angle': 10,
      });
      final clipPathA = Group([
        rectA
      ], {
        'scaleY': 3,
        'angle': -18,
        'inverted': true,
      });
      final rectB = Rect({
        'width': 100,
        'height': 100,
        'scaleY': 2.4,
        'skewX': 3,
        'skewY': 5,
        'angle': 10,
      });
      final clipPathB = Group([rectB], {'skewX': 34, 'angle': 36});
      final result = mergeClipPaths(clipPathA, clipPathB);
      final resultingMatrix = result.clipPath!.calcTransformMatrix();
      final expectedMatrix = roundArray([
        1.1334741052686363, -0.8090169943749471, 1.237652506887899,
        // changes when swapping origins defaults
        1.7633557568774187, 0 /* 170.49272017489145 */,
        0 /* -119.66926584287677 */,
      ]);
      expect(result.inverted, false,
          reason: 'the final clipPathA is not inverted');
      expect(identical(result.clipPath, clipPathA), isTrue,
          reason: 'clipPathA is the final clipPath');
      expect(roundArray(resultingMatrix), expectedMatrix,
          reason: 'the clipPath has a new transform');
    });

    test('mergeClipPaths with both inverted', () {
      final rectA = Rect({
        'width': 100,
        'height': 100,
        'scaleX': 2,
        'skewX': 3,
        'angle': 10,
      });
      final clipPathA = Group([
        rectA
      ], {
        'scaleY': 3,
        'angle': -18,
        'inverted': true,
      });
      final rectB = Rect({
        'width': 100,
        'height': 100,
        'scaleY': 2.4,
        'skewX': 3,
        'skewY': 5,
        'angle': 10,
      });
      final clipPathB = Group([
        rectB
      ], {
        'skewX': 34,
        'angle': 36,
        'inverted': true,
      });
      final result = mergeClipPaths(clipPathA, clipPathB);
      expect(result.inverted, true, reason: 'the final clipPathB is inverted');
      expect(identical(result.clipPath, clipPathB), isTrue,
          reason: 'clipPathB is the final clipPath');
    });
  });
}
