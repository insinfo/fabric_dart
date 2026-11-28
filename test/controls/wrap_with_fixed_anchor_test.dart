// Port of fabric.js `src/controls/wrapWithFixedAnchor.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/controls/wrap_with_fixed_anchor.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/transform.dart';

Transform createTransformData() => createPartialTransform(
      FabricObject({
        'width': 100,
        'height': 100,
        'top': 100,
        'left': 100,
        'originX': 'center',
        'originY': 'center',
        'scaleX': 5,
        'scaleY': 6,
      }),
      originX: 'left',
      originY: 'top',
    );

void main() {
  group('wrapWithFixedAnchor', () {
    test('it maintains an object fixed on a constrain point', () {
      bool actionToWrap(
          web.Event eventData, Transform transform, double x, double y) {
        transform.target.scaleX = 7;
        transform.target.scaleY = 7;
        return true;
      }

      final wrappedAction = wrapWithFixedAnchor(actionToWrap);
      final transformData = createTransformData();
      final target = transformData.target;
      // we are testing a left, top transform
      expect(transformData.originX, 'left');
      expect(transformData.originY, 'top');
      final targetTopLeftCorner = target.translateToGivenOrigin(
        Point(target.left, target.top),
        target.originX,
        target.originY,
        'left',
        'top',
      );
      // target position is 100,
      expect(target.top, 100);
      expect(target.left, 100);
      // target anchor corner is different
      expect(targetTopLeftCorner.y, -203);
      expect(targetTopLeftCorner.x, -152.5);
      final event = web.MouseEvent('move');
      wrappedAction(event, transformData, 0, 0);
      final newTargetTopLeftCorner = target.translateToGivenOrigin(
        Point(target.left, target.top),
        target.originX,
        target.originY,
        'left',
        'top',
      );
      // after transform the position of the object moved.
      expect(target.top, 150.5);
      expect(target.left, 201);
      // but the target anchor position didn't move
      expect(newTargetTopLeftCorner.y, targetTopLeftCorner.y);
      expect(newTargetTopLeftCorner.x, targetTopLeftCorner.x);
    });

    test('the fixed anchor point works with an origin swap', () {
      bool actionToWrap(
          web.Event eventData, Transform transform, double x, double y) {
        transform.target.scaleX = 7;
        transform.target.scaleY = 7;
        transform.originX = 'right';
        transform.originY = 'bottom';
        return true;
      }

      final wrappedAction = wrapWithFixedAnchor(actionToWrap);

      final transformData = createTransformData();
      final target = transformData.target;
      // we are testing a left, top transform
      expect(transformData.originX, 'left');
      expect(transformData.originY, 'top');
      final targetTopLeftCorner = target.translateToGivenOrigin(
        Point(target.left, target.top),
        target.originX,
        target.originY,
        transformData.originX,
        transformData.originY,
      );
      // target position is 100,
      expect(target.top, 100);
      expect(target.left, 100);
      // target anchor corner is different
      expect(targetTopLeftCorner.y, -203);
      expect(targetTopLeftCorner.x, -152.5);
      final event = web.MouseEvent('move');
      wrappedAction(event, transformData, 0, 0);
      final newTargetAnchorPosition = target.translateToGivenOrigin(
        Point(target.left, target.top),
        target.originX,
        target.originY,
        transformData.originX,
        transformData.originY,
      );
      // transform data ended up being right,bottom
      expect(transformData.originX, 'right');
      expect(transformData.originY, 'bottom');
      // after transform the position of the object moved.
      expect(target.top, -556.5);
      expect(target.left, -506);
      // but the target anchor position didn't move from the topLeftCorner
      expect(newTargetAnchorPosition.y, targetTopLeftCorner.y);
      expect(newTargetAnchorPosition.x, targetTopLeftCorner.x);
      // while the new top left corner of the object moved away
      final newTopLeftCorner = target.translateToGivenOrigin(
        Point(target.left, target.top),
        target.originX,
        target.originY,
        'left',
        'top',
      );
      expect(newTopLeftCorner.y, -910);
      expect(newTopLeftCorner.x, -859.5);
    });
  });
}
