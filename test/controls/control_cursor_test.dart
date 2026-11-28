// Port of fabric.js `src/controls/Control-cursor.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/controls/scale_skew.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/interactive_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/typedefs.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

final points = <(Point, String)>[
  (Point(0, 0), 'nw-resize'),
  (Point(0, 50), 'w-resize'),
  (Point(0, 100), 'sw-resize'),
  (Point(50, 100), 's-resize'),
  (Point(100, 100), 'se-resize'),
  (Point(100, 50), 'e-resize'),
  (Point(100, 0), 'ne-resize'),
  (Point(50, 0), 'n-resize'),
];

/// TS `oCoord as TOCoord` (a plain point).
TOCoord asTOCoord(Point p) {
  TCornerPoint corner() =>
      TCornerPoint(tl: Point(), tr: Point(), bl: Point(), br: Point());
  return TOCoord(p.x, p.y, corner: corner(), touchCorner: corner());
}

void main() {
  group('fabric.controls.cursor', () {
    late Canvas canvas;
    late Rect rect, groupRect;
    late Group grp;
    setUpAll(() {
      canvas = Canvas(null);
      rect = Rect({'width': 100, 'height': 100, 'left': 50, 'top': 50});
      groupRect = Rect({'width': 100, 'height': 100, 'left': 50, 'top': 50});
      grp = Group([
        groupRect
      ], {
        'interactive': true,
        'subTargetCheck': true,
      });
      canvas.add([rect, grp]);
    });

    for (final (oCoord, expectedCursor) in points) {
      // vitest `%s` formatting of the Point instance and of the string
      group(
          'For a cursor on Point { x: ${oCoord.x.toInt()}, y: ${oCoord.y.toInt()} } '
          'and an object with center on 50,50 we expect $expectedCursor', () {
        for (final (flipX, flipY) in const [
          (false, false),
          (false, true),
          (true, false),
          (true, true),
        ]) {
          test('when flipX is $flipX and flipY is $flipY', () {
            final pointerEvent = web.MouseEvent('mousemove');
            rect.set({'flipX': flipX, 'flipY': flipY});
            groupRect.set({'flipX': flipX, 'flipY': flipY});
            final res = scaleSkewCursorStyleHandler(
              pointerEvent,
              rect.controls['tr']!,
              rect,
              asTOCoord(oCoord),
            );
            expect(res, expectedCursor);
            final resGroup = scaleSkewCursorStyleHandler(
              pointerEvent,
              groupRect.controls['tr']!,
              groupRect,
              asTOCoord(oCoord),
            );
            expect(resGroup, expectedCursor);
          });
        }
      });
    }
  });
}
