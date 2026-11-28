// Port of fabric.js `src/shapes/Object/InteractiveObject.spec.ts`
// (+ `__snapshots__/InteractiveObject.spec.ts.snap`).
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/controls/control.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/object/interactive_object.dart';
import 'package:fabric_dart/src/util/misc/radians_degrees_conversion.dart';
import 'package:test/test.dart';

import '../../support/matchers.dart';

/// `InteractiveObject.spec.ts.snap` > `Interactive + BaseObject default values 1`.
const Map<String, dynamic> _defaultValuesSnapshot = {
  'absolutePositioned': false,
  'activeOn': 'down',
  'angle': 0,
  'backgroundColor': '',
  'borderColor': 'rgb(178,204,255)',
  'borderDashArray': null,
  'borderOpacityWhenMoving': 0.4,
  'borderScaleFactor': 1,
  'centeredRotation': true,
  'centeredScaling': false,
  'clipPath': null,
  'cornerColor': 'rgb(178,204,255)',
  'cornerDashArray': null,
  'cornerSize': 13,
  'cornerStrokeColor': '',
  'cornerStyle': 'rect',
  'dirty': true,
  'evented': true,
  'excludeFromExport': false,
  'fill': 'rgb(0,0,0)',
  'fillRule': 'nonzero',
  'flipX': false,
  'flipY': false,
  'globalCompositeOperation': 'source-over',
  'hasBorders': true,
  'hasControls': true,
  'height': 0,
  'hoverCursor': null,
  'includeDefaultValues': true,
  'inverted': false,
  'left': 0,
  'lockMovementX': false,
  'lockMovementY': false,
  'lockRotation': false,
  'lockScalingFlip': false,
  'lockScalingX': false,
  'lockScalingY': false,
  'lockSkewingX': false,
  'lockSkewingY': false,
  'minScaleLimit': 0,
  'moveCursor': null,
  'noScaleCache': true,
  'objectCaching': true,
  'opacity': 1,
  'originX': 'center',
  'originY': 'center',
  'padding': 0,
  'paintFirst': 'fill',
  'perPixelTargetFind': false,
  'scaleX': 1,
  'scaleY': 1,
  'selectable': true,
  'selectionBackgroundColor': '',
  'shadow': null,
  'skewX': 0,
  'skewY': 0,
  'stroke': null,
  'strokeDashArray': null,
  'strokeDashOffset': 0,
  'strokeLineCap': 'butt',
  'strokeLineJoin': 'miter',
  'strokeMiterLimit': 4,
  'strokeUniform': false,
  'strokeWidth': 1,
  'top': 0,
  'touchCornerSize': 24,
  'transparentCorners': true,
  'visible': true,
  'width': 0,
};

void main() {
  group('InteractiveObject', () {
    test('tests constructor & properties', () {
      final obj = InteractiveFabricObject();
      expect(obj, isA<InteractiveFabricObject>());
      expect(obj.selectable, isTrue);
    });

    test('Interactive + BaseObject default values', () {
      final defaults = Map<String, dynamic>.of(FabricObject.getDefaults())
        ..remove('controls');
      // PORT NOTE: the snapshot lists `clipPath: undefined`; Dart maps have no
      // `undefined`, a missing key and a `null` value are equivalent here.
      final normalized = <String, dynamic>{
        'clipPath': null,
        ...defaults,
      };
      expect(normalized, equals(_defaultValuesSnapshot));
    });

    group('setCoords for objects inside group with rotation', () {
      test('all corners are rotated as much as the object total angle', () {
        final canvas = Canvas();
        final object = FabricObject({
          'left': 25,
          'top': 60,
          'width': 75,
          'height': 100,
          'angle': 10,
          'scaleY': 2,
          'fill': 'blue',
        });
        final group = Group([
          object
        ], {
          'angle': 30,
          'scaleX': 2,
          'interactive': true,
          'subTargetCheck': true,
        });
        canvas.add([group]);
        group.setCoords();
        final objectAngle = jsRound(object.getTotalAngle());
        expect(objectAngle, equals(35));
        for (final cornerPoint in object.oCoords.values) {
          final controlAngle = jsRound(radiansToDegrees(math.atan2(
            cornerPoint.corner.tr.y - cornerPoint.corner.tl.y,
            cornerPoint.corner.tr.x - cornerPoint.corner.tl.x,
          )));
          expect(controlAngle, equals(objectAngle));
        }
      });
    });

    test('getActiveControl', () {
      final object = FabricObject({'canvas': Canvas()});
      final control = Control();
      object.controls = {'control': control};
      object.setCoords();
      expect(object.getActiveControl(), isNull);
      object.$$corner = 'control';
      final active = object.getActiveControl()!;
      expect(active.key, 'control');
      expect(identical(active.control, control), isTrue);
      expect(identical(active.coord, object.oCoords['control']), isTrue);
    });
  });
}
