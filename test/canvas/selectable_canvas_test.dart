// Port of fabric.js `src/canvas/SelectableCanvas.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

/// TS `vi.spyOn(canvas, '_setupCurrentTransform')`.
class _SpyCanvas extends Canvas {
  _SpyCanvas();

  int setupCurrentTransformCalls = 0;

  @override
  void $setupCurrentTransform(
    web.Event e,
    FabricObject target,
    bool alreadySelected,
  ) {
    setupCurrentTransformCalls++;
    super.$setupCurrentTransform(e, target, alreadySelected);
  }
}

void main() {
  group('Selectable Canvas', () {
    group('_pointIsInObjectSelectionArea', () {
      test('points and selection area', () {
        final object = FabricObject({
          'left': 60,
          'top': 65,
          'width': 40,
          'height': 50,
          'angle': 0,
          'padding': 0,
        });

        final canvas = Canvas(null, {'renderOnAddRemove': false});
        canvas.add([object]);

        // point1 is outside object because object starts at 40,40
        final point1 = Point(30, 30);
        expect(canvas.$pointIsInObjectSelectionArea(object, point1), false);
        // point2 is contained in object
        final point2 = Point(40, 40);
        expect(canvas.$pointIsInObjectSelectionArea(object, point2), true);
        // point3 is contained of object
        final point3 = Point(65, 50);
        expect(canvas.$pointIsInObjectSelectionArea(object, point3), true);
        // point4 is outside of object (bottom)
        final point4 = Point(45, 95);
        expect(canvas.$pointIsInObjectSelectionArea(object, point4), false);
        // point5 is outside of object (top)
        final point5 = Point(50, 30);
        expect(canvas.$pointIsInObjectSelectionArea(object, point5), false);
        // point6 is outside of object (right)
        final point6 = Point(90, 45);
        expect(canvas.$pointIsInObjectSelectionArea(object, point6), false);
      });

      test('points and selection area, with rotation', () {
        final object = FabricObject({
          'left': 25,
          'top': 20,
          'width': 40,
          'height': 50,
          'angle': 90,
          'padding': 0,
          'originX': 'center',
          'originY': 'center',
        });

        final canvas = Canvas(null, {'renderOnAddRemove': false});
        canvas.add([object]);

        // point1 is contained in object top left
        final point1 = Point(0, 0);
        expect(canvas.$pointIsInObjectSelectionArea(object, point1), true);
        // point2 is contained in object bottom right
        final point2 = Point(50, 40);
        expect(canvas.$pointIsInObjectSelectionArea(object, point2), true);
        // point3 is outside of object (bottom) because object is rotate
        final point3 = Point(20, 41);
        expect(canvas.$pointIsInObjectSelectionArea(object, point3), false);
        // point4 is outside of object (right)
        final point4 = Point(51, 25);
        expect(canvas.$pointIsInObjectSelectionArea(object, point4), false);
        // point5 is outside of object (top left)
        final point5 = Point(-1, -1);
        expect(canvas.$pointIsInObjectSelectionArea(object, point5), false);
      });

      test('points and selection area, with rotation and scaling', () {
        final object = FabricObject({
          'left': 50,
          'top': 40,
          'width': 40,
          'height': 50,
          'angle': 90,
          'padding': 0,
          'scaleX': 2,
          'scaleY': 2,
          'originX': 'center',
          'originY': 'center',
        });

        final canvas = Canvas(null, {'renderOnAddRemove': false});
        canvas.add([object]);

        // point1 is contained in object top left
        final point1 = Point(0, 0);
        expect(canvas.$pointIsInObjectSelectionArea(object, point1), true);
        // point2 is contained in object bottom right
        final point2 = Point(100, 80);
        expect(canvas.$pointIsInObjectSelectionArea(object, point2), true);
        // point3 is outside of object (bottom) because object is rotate
        final point3 = Point(40, 82);
        expect(canvas.$pointIsInObjectSelectionArea(object, point3), false);
        // point4 is outside of object (right)
        final point4 = Point(102, 50);
        expect(canvas.$pointIsInObjectSelectionArea(object, point4), false);
        // point5 is outside of object (top left)
        final point5 = Point(-2, -2);
        expect(canvas.$pointIsInObjectSelectionArea(object, point5), false);
      });

      test(
          'points and selection area, with rotation and scaling and the strokeWidth',
          () {
        final object = FabricObject({
          'left': 50,
          'top': 40,
          'width': 40,
          'height': 50,
          'angle': 90,
          'padding': 0,
          'scaleX': 2,
          'scaleY': 2,
          'strokeWidth': 2,
          'originX': 'center',
          'originY': 'center',
        });

        final canvas = Canvas(null, {'renderOnAddRemove': false});
        canvas.add([object]);

        // point1 is contained in object top left
        final point1 = Point(-2, -2);
        expect(canvas.$pointIsInObjectSelectionArea(object, point1), true);
        // point2 is contained in object bottom right
        final point2 = Point(102, 82);
        expect(canvas.$pointIsInObjectSelectionArea(object, point2), true);
        // point3 is outside of object (bottom) because object is rotate
        final point3 = Point(40, 83);
        expect(canvas.$pointIsInObjectSelectionArea(object, point3), false);
        // point4 is outside of object (right)
        final point4 = Point(103, 50);
        expect(canvas.$pointIsInObjectSelectionArea(object, point4), false);
        // point5 is outside of object (top left)
        final point5 = Point(-3, -3);
        expect(canvas.$pointIsInObjectSelectionArea(object, point5), false);
      });

      test(
          'points and selection area, with rotation and scaling and the strokeWidth and strokeUniform',
          () {
        final object = FabricObject({
          'left': 50,
          'top': 40,
          'width': 40,
          'height': 50,
          'angle': 90,
          'padding': 0,
          'scaleX': 2,
          'scaleY': 2,
          'strokeWidth': 2,
          'strokeUniform': true,
          'originX': 'center',
          'originY': 'center',
        });

        final canvas = Canvas(null, {'renderOnAddRemove': false});
        canvas.add([object]);

        // point1 is contained in object top left
        final point1 = Point(-1, -1);
        expect(canvas.$pointIsInObjectSelectionArea(object, point1), true);
        // point2 is contained in object bottom right
        final point2 = Point(101, 81);
        expect(canvas.$pointIsInObjectSelectionArea(object, point2), true);
        // point3 is outside of object (bottom) because object is rotate
        final point3 = Point(40, 82);
        expect(canvas.$pointIsInObjectSelectionArea(object, point3), false);
        // point4 is outside of object (right)
        final point4 = Point(102, 50);
        expect(canvas.$pointIsInObjectSelectionArea(object, point4), false);
        // point5 is outside of object (top left)
        final point5 = Point(-2, -2);
        expect(canvas.$pointIsInObjectSelectionArea(object, point5), false);
      });

      test(
          'points and selection area, with rotation and scaling and the strokeWidth and strokeUniform and padding',
          () {
        final object = FabricObject({
          'left': 50,
          'top': 40,
          'width': 40,
          'height': 50,
          'angle': 90,
          'padding': 5,
          'scaleX': 2,
          'scaleY': 2,
          'strokeWidth': 2,
          'strokeUniform': true,
          'originX': 'center',
          'originY': 'center',
        });

        final canvas = Canvas(null, {'renderOnAddRemove': false});
        canvas.add([object]);

        // point1 is contained in object top left
        final point1 = Point(-6, -6);
        expect(canvas.$pointIsInObjectSelectionArea(object, point1), true);
        // point2 is contained in object bottom right padding area
        final point2 = Point(106, 86);
        expect(canvas.$pointIsInObjectSelectionArea(object, point2), true);
        // point3 is outside of object (bottom) because object is rotate
        final point3 = Point(40, 88);
        expect(canvas.$pointIsInObjectSelectionArea(object, point3), false);
        // point4 is outside of object (right)
        final point4 = Point(108, 50);
        expect(canvas.$pointIsInObjectSelectionArea(object, point4), false);
        // point5 is outside of object (top left)
        final point5 = Point(-7, -7);
        expect(canvas.$pointIsInObjectSelectionArea(object, point5), false);
      });

      test(
          'points and selection area, with rotation and scaling and the strokeWidth and padding',
          () {
        final object = FabricObject({
          'left': 50,
          'top': 40,
          'width': 40,
          'height': 50,
          'angle': 90,
          'padding': 5,
          'scaleX': 2,
          'scaleY': 2,
          'strokeWidth': 2,
          'originX': 'center',
          'originY': 'center',
        });

        final canvas = Canvas(null, {'renderOnAddRemove': false});
        canvas.add([object]);

        // point1 is contained in object top left
        final point1 = Point(-7, -7);
        expect(canvas.$pointIsInObjectSelectionArea(object, point1), true);
        // point2 is contained in object bottom right padding area
        final point2 = Point(107, 87);
        expect(canvas.$pointIsInObjectSelectionArea(object, point2), true);
        // point3 is outside of object (bottom) because object is rotate
        final point3 = Point(40, 88);
        expect(canvas.$pointIsInObjectSelectionArea(object, point3), false);
        // point4 is outside of object (right)
        final point4 = Point(107, 50);
        expect(canvas.$pointIsInObjectSelectionArea(object, point4), false);
        // point5 is outside of object (top left)
        final point5 = Point(-8, -8);
        expect(canvas.$pointIsInObjectSelectionArea(object, point5), false);
      });

      test('points and selection area, with the strokeWidth and padding', () {
        final object = FabricObject({
          'left': 20,
          'top': 25,
          'width': 40,
          'height': 50,
          'padding': 5,
          'strokeWidth': 2,
          'originX': 'center',
          'originY': 'center',
        });

        final canvas = Canvas(null, {'renderOnAddRemove': false});
        canvas.add([object]);

        // point1 is contained in object top left
        final point1 = Point(-6, -6);
        expect(canvas.$pointIsInObjectSelectionArea(object, point1), true);
        // point2 is contained in object bottom right padding area
        final point2 = Point(46, 56);
        expect(canvas.$pointIsInObjectSelectionArea(object, point2), true);
        // point3 is outside of object (bottom) because object is rotate
        final point3 = Point(20, 57);
        expect(canvas.$pointIsInObjectSelectionArea(object, point3), false);
        // point4 is outside of object (right)
        final point4 = Point(47, 20);
        expect(canvas.$pointIsInObjectSelectionArea(object, point4), false);
        // point5 is outside of object (top left)
        final point5 = Point(-7, -7);
        expect(canvas.$pointIsInObjectSelectionArea(object, point5), false);
      });
      test('points and selection area, group transformation and padding', () {
        final object = FabricObject({
          'left': 10,
          'top': 10,
          'width': 10,
          'height': 10,
          'padding': 5,
          'strokeWidth': 0,
        });

        final object2 = FabricObject({
          'left': 40,
          'top': 40,
          'width': 10,
          'height': 10,
          'padding': 5,
          'strokeWidth': 0,
        });

        final canvas = Canvas(null, {'renderOnAddRemove': false});
        final group = Group([object, object2], {'scaleX': 2, 'scaleY': 2});
        group.setPositionByOrigin(Point(5, 5), 'left', 'top');
        canvas.add([group]);

        for (var y = -1; y <= 31; y++) {
          for (var x = -1; x <= 31; x++) {
            expect(
              canvas.$pointIsInObjectSelectionArea(
                  object, Point(x.toDouble(), y.toDouble())),
              x >= 0 && x <= 30 && y >= 0 && y <= 30,
              reason: '($x, $y)',
            );
          }
        }
      });
    });

    group('searchPossibleTargets', () {
      FabricObject smallObject([double left = 0]) => FabricObject({
            'left': left,
            'top': 0,
            'width': 10,
            'height': 10,
            'padding': 0,
            'strokeWidth': 0,
          });

      test(
          'the target returned will stop at the first non interactive container',
          () {
        final object = smallObject();
        final groupB =
            Group([object], {'interactive': true, 'subTargetCheck': true});
        final groupC =
            Group([groupB], {'interactive': false, 'subTargetCheck': true});
        final groupD =
            Group([groupC], {'interactive': true, 'subTargetCheck': true});
        final canvas = Canvas(null, {'renderOnAddRemove': false});
        canvas.add([groupD]);
        final info = canvas.searchPossibleTargets(
            canvas.getObjects(), groupD.getCenterPoint());
        expect(info.target, same(groupC));
        expect(info.subTargets, hasLength(3));
        expect(info.subTargets[0], same(object));
        expect(info.subTargets[1], same(groupB));
        expect(info.subTargets[2], same(groupC));
      });

      test(
          'a interactive group covered by a non interactive group wont be selected',
          () {
        final object = smallObject();
        final groupB =
            Group([object], {'interactive': true, 'subTargetCheck': true});
        final groupC =
            Group([groupB], {'interactive': false, 'subTargetCheck': true});
        final groupD =
            Group([groupC], {'interactive': true, 'subTargetCheck': true});
        final groupE =
            Group([groupD], {'interactive': true, 'subTargetCheck': true});
        final canvas = Canvas(null, {'renderOnAddRemove': false});
        canvas.add([groupE]);
        final info = canvas.searchPossibleTargets(
            canvas.getObjects(), groupD.getCenterPoint());
        expect(info.target, same(groupC));
        expect(info.subTargets, hasLength(4));
        expect(info.subTargets[0], same(object));
        expect(info.subTargets[1], same(groupB));
        expect(info.subTargets[2], same(groupC));
        expect(info.subTargets[3], same(groupD));
      });

      test('nested non interactive groups with subTargetCheck', () {
        final object = smallObject();
        final object2 = smallObject(20);
        final object3 = smallObject(40);

        final nestedGroup = Group([
          object2,
          object3
        ], {
          'interactive': false,
          'subTargetCheck': true,
        });

        final canvas = Canvas(null, {'renderOnAddRemove': false});
        final group = Group([
          object,
          nestedGroup
        ], {
          'interactive': true,
          'subTargetCheck': true,
        });
        canvas.add([group]);

        final object2Position = object2.getCenterPoint();
        final target = canvas
            .searchPossibleTargets(canvas.getObjects(), object2Position)
            .target;
        expect(target, same(nestedGroup));

        nestedGroup.set({'interactive': true});
        final nestedTarget = canvas
            .searchPossibleTargets(canvas.getObjects(), object2Position)
            .target;
        expect(nestedTarget, same(object2));
      });
    });

    group('setupCurrentTransform', () {
      for (final controlKey in [
        'tl',
        'mt',
        'tr',
        'mr',
        'br',
        'mb',
        'bl',
        'ml',
        'mtr',
      ]) {
        for (final zoom in [false, true]) {
          test(
              "should fire before:transform event { controlKey: '$controlKey', zoom: $zoom }",
              () {
            final canvas = _SpyCanvas();
            final canvasOffset = canvas.calcOffset();
            final object = FabricObject({
              'left': 50,
              'top': 50,
              'width': 50,
              'height': 50,
            });
            canvas.add([object]);
            canvas.setActiveObject(object);
            if (zoom) canvas.zoomToPoint(Point(25, 25), 2);
            expect(canvas.$currentTransform, isNull);

            var spy = 0;
            canvas.on('before:transform', (_) => spy++);

            final corner = object.oCoords[controlKey]!.corner;
            final tl = corner.tl, tr = corner.tr, bl = corner.bl;
            canvas.getSelectionElement().dispatchEvent(
                  web.MouseEvent(
                    'mousedown',
                    web.MouseEventInit(
                      clientX: (canvasOffset.left + (tl.x + tr.x) / 2).round(),
                      clientY: (canvasOffset.top + (tl.y + bl.y) / 2).round(),
                      button: 0,
                    ),
                  ),
                );

            expect(canvas.setupCurrentTransformCalls, 1);
            expect(canvas.$currentTransform, isNotNull);
            expect(canvas.$currentTransform!.target, same(object));
            expect(canvas.$currentTransform!.corner, controlKey);
            expect(spy, 1);
            // release the document listeners added by the mousedown
            web.document.dispatchEvent(web.MouseEvent('mouseup'));
          });
        }
      }
    });

    group('_discardActiveObject', () {
      test('will clear hovered target if the target is the active selection',
          () {
        final objects = [FabricObject(), FabricObject()];
        final canvas = Canvas();
        canvas.add(objects);
        final as = ActiveSelection(objects);
        as.canvas = canvas;
        canvas.$hoveredTarget = as;
        canvas.setActiveObject(as);
        expect(canvas.$activeObject, same(as));
        expect(canvas.$hoveredTarget, same(as));
        canvas.discardActiveObject();
        expect(canvas.$activeObject, isNull);
        expect(canvas.$hoveredTarget, isNull);
      });
    });
  });
}
