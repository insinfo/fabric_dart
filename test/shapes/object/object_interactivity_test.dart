// Port of fabric.js `src/shapes/Object/Object-interactivity.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/controls/control.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/object/interactive_object.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

/// TS mock canvas `{ viewportTransform?, getZoom }`: a real StaticCanvas with
/// the given viewport transform (its `getZoom()` is `viewportTransform[0]`).
StaticCanvas _mockCanvas([List<double>? viewportTransform]) {
  final canvas = StaticCanvas(null, {'enableRetinaScaling': false});
  if (viewportTransform != null) {
    canvas.viewportTransform = viewportTransform;
  }
  return canvas;
}

/// TS mock canvas `{ getActiveObject() { return x; }, getZoom: () => 1 }`.
class _ActiveObjectCanvas extends Canvas {
  _ActiveObjectCanvas(this.active) : super();
  final FabricObject? active;

  @override
  FabricObject? getActiveObject() => active;
}

/// TS `cObj.isControlVisible = () => false`.
class _HiddenControlsObject extends FabricObject {
  _HiddenControlsObject([super.options]);

  @override
  bool isControlVisible(String controlKey) => false;
}

void _expectActiveControl(
    TActiveControl? actual, FabricObject cObj, String key, String reason) {
  expect(actual, isNotNull, reason: reason);
  expect(actual!.key, key, reason: reason);
  expect(identical(actual.control, cObj.controls[key]), isTrue, reason: reason);
  expect(identical(actual.coord, cObj.oCoords[key]), isTrue, reason: reason);
}

void main() {
  group('ObjectInteractivity', () {
    test('isControlVisible', () {
      final cObj = FabricObject({});

      expect(cObj.isControlVisible('tl'), isTrue,
          reason: 'tl control should be visible');
      expect(cObj.isControlVisible('tr'), isTrue,
          reason: 'tr control should be visible');
      expect(cObj.isControlVisible('br'), isTrue,
          reason: 'br control should be visible');
      expect(cObj.isControlVisible('bl'), isTrue,
          reason: 'bl control should be visible');
      expect(cObj.isControlVisible('ml'), isTrue,
          reason: 'ml control should be visible');
      expect(cObj.isControlVisible('mt'), isTrue,
          reason: 'mt control should be visible');
      expect(cObj.isControlVisible('mr'), isTrue,
          reason: 'mr control should be visible');
      expect(cObj.isControlVisible('mb'), isTrue,
          reason: 'mb control should be visible');
      expect(cObj.isControlVisible('mtr'), isTrue,
          reason: 'mtr control should be visible');
    });

    test('setControlVisible', () {
      final cObj = FabricObject({});

      cObj.setControlVisible('tl', false);
      expect(cObj.isControlVisible('tl'), isFalse,
          reason: 'tl control should not be visible');

      cObj.setControlVisible('tl', true);
      expect(cObj.isControlVisible('tl'), isTrue,
          reason: 'tl control should be visible again');
    });

    test('setControlVisible is per object', () {
      final cObj = FabricObject({});
      final cObj2 = FabricObject({});

      cObj.setControlVisible('tl', false);
      expect(cObj.isControlVisible('tl'), isFalse,
          reason: 'setting to false worked for cObj');
      expect(cObj2.isControlVisible('tl'), isTrue,
          reason: 'setting to false did not work for cObj2');

      cObj.controls['tl']!.setVisibility(false);
      expect(cObj2.isControlVisible('tl'), isTrue,
          reason: 'setting directly on controls does not affect other objects');

      cObj.setControlVisible('tl', true);
      expect(cObj.isControlVisible('tl'), isTrue,
          reason: 'object setting takes precedence');

      // restore original visibility
      cObj.controls['tl']!.setVisibility(true);
    });

    test('setControlsVisibility', () {
      final cObj = FabricObject({});

      cObj.setControlsVisibility({
        'bl': false,
        'br': false,
        'mb': false,
        'ml': false,
        'mr': false,
        'mt': false,
        'tl': false,
        'tr': false,
        'mtr': false,
      });

      for (final key in [
        'tl',
        'tr',
        'br',
        'bl',
        'ml',
        'mt',
        'mr',
        'mb',
        'mtr'
      ]) {
        expect(cObj.isControlVisible(key), isFalse,
            reason: '$key control should not be visible');
      }

      cObj.setControlsVisibility({
        'bl': true,
        'br': true,
        'mb': true,
        'ml': true,
        'mr': true,
        'mt': true,
        'tl': true,
        'tr': true,
        'mtr': true,
      });

      for (final key in [
        'tl',
        'tr',
        'br',
        'bl',
        'ml',
        'mt',
        'mr',
        'mb',
        'mtr'
      ]) {
        expect(cObj.isControlVisible(key), isTrue,
            reason: '$key control should be visible again');
      }
    });

    test('corner coords', () {
      final cObj = FabricObject({
        'top': 15,
        'left': 15,
        'width': 10,
        'height': 10,
        'strokeWidth': 0,
        'canvas': _mockCanvas(),
      });
      cObj.setCoords();

      expect(cObj.oCoords['tl']!.corner.tl.x.toStringAsFixed(2), '3.50',
          reason: 'tl corner.tl.x');
      expect(cObj.oCoords['tl']!.corner.tl.y.toStringAsFixed(2), '3.50',
          reason: 'tl corner.tl.y');
      expect(cObj.oCoords['tl']!.corner.tr.x.toStringAsFixed(2), '16.50',
          reason: 'tl corner.tr.x');
      expect(cObj.oCoords['tl']!.corner.tr.y.toStringAsFixed(2), '3.50',
          reason: 'tl corner.tr.y');
      expect(cObj.oCoords['tl']!.corner.bl.x.toStringAsFixed(2), '3.50',
          reason: 'tl corner.bl.x');
      expect(cObj.oCoords['tl']!.corner.bl.y.toStringAsFixed(2), '16.50',
          reason: 'tl corner.bl.y');
      expect(cObj.oCoords['tl']!.corner.br.x.toStringAsFixed(2), '16.50',
          reason: 'tl corner.br.x');
      expect(cObj.oCoords['tl']!.corner.br.y.toStringAsFixed(2), '16.50',
          reason: 'tl corner.br.y');
      expect(cObj.oCoords['bl']!.corner.tl.x.toStringAsFixed(2), '3.50',
          reason: 'bl corner.tl.x');
      expect(cObj.oCoords['bl']!.corner.tl.y.toStringAsFixed(2), '13.50',
          reason: 'bl corner.tl.y');
      expect(cObj.oCoords['bl']!.corner.tr.x.toStringAsFixed(2), '16.50',
          reason: 'bl corner.tr.x');
      expect(cObj.oCoords['bl']!.corner.tr.y.toStringAsFixed(2), '13.50',
          reason: 'bl corner.tr.y');
      expect(cObj.oCoords['bl']!.corner.bl.x.toStringAsFixed(2), '3.50',
          reason: 'bl corner.bl.x');
      expect(cObj.oCoords['bl']!.corner.bl.y.toStringAsFixed(2), '26.50',
          reason: 'bl corner.bl.y');
      expect(cObj.oCoords['bl']!.corner.br.x.toStringAsFixed(2), '16.50',
          reason: 'bl corner.br.x');
      expect(cObj.oCoords['bl']!.corner.br.y.toStringAsFixed(2), '26.50',
          reason: 'bl corner.br.y');
      expect(cObj.oCoords['tr']!.corner.tl.x.toStringAsFixed(2), '13.50',
          reason: 'tr corner.tl.x');
      expect(cObj.oCoords['tr']!.corner.tl.y.toStringAsFixed(2), '3.50',
          reason: 'tr corner.tl.y');
      expect(cObj.oCoords['tr']!.corner.tr.x.toStringAsFixed(2), '26.50',
          reason: 'tr corner.tr.x');
      expect(cObj.oCoords['tr']!.corner.tr.y.toStringAsFixed(2), '3.50',
          reason: 'tr corner.tr.y');
      expect(cObj.oCoords['tr']!.corner.bl.x.toStringAsFixed(2), '13.50',
          reason: 'tr corner.bl.x');
      expect(cObj.oCoords['tr']!.corner.bl.y.toStringAsFixed(2), '16.50',
          reason: 'tr corner.bl.y');
      expect(cObj.oCoords['tr']!.corner.br.x.toStringAsFixed(2), '26.50',
          reason: 'tr corner.br.x');
      expect(cObj.oCoords['tr']!.corner.br.y.toStringAsFixed(2), '16.50',
          reason: 'tr corner.br.y');
      expect(cObj.oCoords['br']!.corner.tl.x.toStringAsFixed(2), '13.50',
          reason: 'br corner.tl.x');
      expect(cObj.oCoords['br']!.corner.tl.y.toStringAsFixed(2), '13.50',
          reason: 'br corner.tl.y');
      expect(cObj.oCoords['br']!.corner.tr.x.toStringAsFixed(2), '26.50',
          reason: 'br corner.tr.x');
      expect(cObj.oCoords['br']!.corner.tr.y.toStringAsFixed(2), '13.50',
          reason: 'br corner.tr.y');
      expect(cObj.oCoords['br']!.corner.bl.x.toStringAsFixed(2), '13.50',
          reason: 'br corner.bl.x');
      expect(cObj.oCoords['br']!.corner.bl.y.toStringAsFixed(2), '26.50',
          reason: 'br corner.bl.y');
      expect(cObj.oCoords['br']!.corner.br.x.toStringAsFixed(2), '26.50',
          reason: 'br corner.br.x');
      expect(cObj.oCoords['br']!.corner.br.y.toStringAsFixed(2), '26.50',
          reason: 'br corner.br.y');
      expect(cObj.oCoords['mtr']!.corner.tl.x.toStringAsFixed(2), '8.50',
          reason: 'mtr corner.tl.x');
      expect(cObj.oCoords['mtr']!.corner.tl.y.toStringAsFixed(2), '-36.50',
          reason: 'mtr corner.tl.y');
      expect(cObj.oCoords['mtr']!.corner.tr.x.toStringAsFixed(2), '21.50',
          reason: 'mtr corner.tr.x');
      expect(cObj.oCoords['mtr']!.corner.tr.y.toStringAsFixed(2), '-36.50',
          reason: 'mtr corner.tr.y');
      expect(cObj.oCoords['mtr']!.corner.bl.x.toStringAsFixed(2), '8.50',
          reason: 'mtr corner.bl.x');
      expect(cObj.oCoords['mtr']!.corner.bl.y.toStringAsFixed(2), '-23.50',
          reason: 'mtr corner.bl.y');
      expect(cObj.oCoords['mtr']!.corner.br.x.toStringAsFixed(2), '21.50',
          reason: 'mtr corner.br.x');
      expect(cObj.oCoords['mtr']!.corner.br.y.toStringAsFixed(2), '-23.50',
          reason: 'mtr corner.br.y');
    });

    test('corner coords with a rotated viewport transform', () {
      final cObj = FabricObject({
        'left': 0,
        'top': 0,
        'width': 100,
        'height': 100,
        'strokeWidth': 0,
      });
      cObj.canvas = _mockCanvas([0, 1, -1, 0, 0, 0]);
      cObj.setCoords();

      expect(cObj.oCoords['tl']!.x, closeTo(50, 0.005),
          reason: 'tl.x is rotated 90 degrees');
      expect(cObj.oCoords['tl']!.y, closeTo(-50, 0.005),
          reason: 'tl.y is rotated 90 degrees');
      expect(cObj.oCoords['tr']!.x, closeTo(50, 0.005),
          reason: 'tr.x is rotated 90 degrees');
      expect(cObj.oCoords['tr']!.y, closeTo(50, 0.005),
          reason: 'tr.y is rotated 90 degrees');
      expect(cObj.oCoords['br']!.x, closeTo(-50, 0.005),
          reason: 'br.x is rotated 90 degrees');
      expect(cObj.oCoords['br']!.y, closeTo(50, 0.005),
          reason: 'br.y is rotated 90 degrees');
      expect(cObj.oCoords['bl']!.x, closeTo(-50, 0.005),
          reason: 'bl.x is rotated 90 degrees');
      expect(cObj.oCoords['bl']!.y, closeTo(-50, 0.005),
          reason: 'bl.y is rotated 90 degrees');
    });

    test('corner coords with a non-uniform viewport transform', () {
      // originX/Y default to 'center', so left=0,top=0 puts the canvas-space center
      // at (0,0). With vpt=[2,0,0,3,0,0] (no translation) the screen center is also
      // at (0,0); controls should span ±(width*scaleX/2) × ±(height*scaleY/2).
      final cObj = FabricObject({
        'left': 0,
        'top': 0,
        'width': 100,
        'height': 100,
        'strokeWidth': 0,
      });
      cObj.canvas = _mockCanvas([2, 0, 0, 3, 0, 0]);
      cObj.setCoords();

      expect(cObj.oCoords['tl']!.x, closeTo(-100, 0.005),
          reason: 'tl.x: half-width scaled by scaleX=2');
      expect(cObj.oCoords['tl']!.y, closeTo(-150, 0.005),
          reason: 'tl.y: half-height scaled by scaleY=3');
      expect(cObj.oCoords['br']!.x, closeTo(100, 0.005),
          reason: 'br.x: half-width scaled by scaleX=2');
      expect(cObj.oCoords['br']!.y, closeTo(150, 0.005),
          reason: 'br.y: half-height scaled by scaleY=3');
    });

    test('_renderControls rotates by the combined viewport and object angle',
        () {
      final cObj =
          FabricObject({'width': 100, 'height': 100, 'strokeWidth': 0});
      const cos = math.sqrt1_2, sin = math.sqrt1_2;
      cObj.canvas = _mockCanvas([cos, sin, -sin, cos, 0, 0]);
      final rotateCalls = <List<Object?>>[];
      // TS mock context object with `vi.fn()` methods.
      final ctx = JSObject();
      ctx['save'] = (() {}).toJS;
      ctx['restore'] = (() {}).toJS;
      ctx['translate'] = ((JSAny? x, JSAny? y) {}).toJS;
      ctx['rotate'] = ((JSNumber angle) {
        rotateCalls.add([angle.toDartDouble]);
      }).toJS;
      ctx['lineWidth'] = 0.toJS;
      ctx['globalAlpha'] = 0.toJS;
      cObj.$renderControls(ctx as web.CanvasRenderingContext2D,
          {'hasBorders': false, 'hasControls': false});

      expect(rotateCalls.length, 1);
      expect(rotateCalls[0][0] as double, closeTo(math.pi / 4, 0.005));
    });

    // set size for bottom left corner and have different results for bl than normal setCornerCoords test
    test('corner coords: custom control size', () {
      //set custom corner size
      final sharedControls =
          FabricObject.createControls()['controls'] as Map<String, Control>;
      sharedControls['bl']!.sizeX = 30;
      sharedControls['bl']!.sizeY = 10;

      final cObj = FabricObject({
        'top': 15,
        'left': 15,
        'width': 10,
        'height': 10,
        'strokeWidth': 0,
        'controls': sharedControls,
        'canvas': _mockCanvas(),
      });
      cObj.setCoords();

      expect(cObj.oCoords['tl']!.corner.tl.x.toStringAsFixed(2), '3.50',
          reason: 'tl corner.tl.x');
      expect(cObj.oCoords['tl']!.corner.tl.y.toStringAsFixed(2), '3.50',
          reason: 'tl corner.tl.y');
      expect(cObj.oCoords['tl']!.corner.tr.x.toStringAsFixed(2), '16.50',
          reason: 'tl corner.tr.x');
      expect(cObj.oCoords['tl']!.corner.tr.y.toStringAsFixed(2), '3.50',
          reason: 'tl corner.tr.y');
      expect(cObj.oCoords['tl']!.corner.bl.x.toStringAsFixed(2), '3.50',
          reason: 'tl corner.bl.x');
      expect(cObj.oCoords['tl']!.corner.bl.y.toStringAsFixed(2), '16.50',
          reason: 'tl corner.bl.y');
      expect(cObj.oCoords['tl']!.corner.br.x.toStringAsFixed(2), '16.50',
          reason: 'tl corner.br.x');
      expect(cObj.oCoords['tl']!.corner.br.y.toStringAsFixed(2), '16.50',
          reason: 'tl corner.br.y');
      expect(cObj.oCoords['bl']!.corner.tl.x.toStringAsFixed(2), '-5.00',
          reason: 'bl corner.tl.x');
      expect(cObj.oCoords['bl']!.corner.tl.y.toStringAsFixed(2), '15.00',
          reason: 'bl corner.tl.y');
      expect(cObj.oCoords['bl']!.corner.tr.x.toStringAsFixed(2), '25.00',
          reason: 'bl corner.tr.x');
      expect(cObj.oCoords['bl']!.corner.tr.y.toStringAsFixed(2), '15.00',
          reason: 'bl corner.tr.y');
      expect(cObj.oCoords['bl']!.corner.bl.x.toStringAsFixed(2), '-5.00',
          reason: 'bl corner.bl.x');
      expect(cObj.oCoords['bl']!.corner.bl.y.toStringAsFixed(2), '25.00',
          reason: 'bl corner.bl.y');
      expect(cObj.oCoords['bl']!.corner.br.x.toStringAsFixed(2), '25.00',
          reason: 'bl corner.br.x');
      expect(cObj.oCoords['bl']!.corner.br.y.toStringAsFixed(2), '25.00',
          reason: 'bl corner.br.y');
      expect(cObj.oCoords['tr']!.corner.tl.x.toStringAsFixed(2), '13.50',
          reason: 'tr corner.tl.x');
      expect(cObj.oCoords['tr']!.corner.tl.y.toStringAsFixed(2), '3.50',
          reason: 'tr corner.tl.y');
      expect(cObj.oCoords['tr']!.corner.tr.x.toStringAsFixed(2), '26.50',
          reason: 'tr corner.tr.x');
      expect(cObj.oCoords['tr']!.corner.tr.y.toStringAsFixed(2), '3.50',
          reason: 'tr corner.tr.y');
      expect(cObj.oCoords['tr']!.corner.bl.x.toStringAsFixed(2), '13.50',
          reason: 'tr corner.bl.x');
      expect(cObj.oCoords['tr']!.corner.bl.y.toStringAsFixed(2), '16.50',
          reason: 'tr corner.bl.y');
      expect(cObj.oCoords['tr']!.corner.br.x.toStringAsFixed(2), '26.50',
          reason: 'tr corner.br.x');
      expect(cObj.oCoords['tr']!.corner.br.y.toStringAsFixed(2), '16.50',
          reason: 'tr corner.br.y');
      expect(cObj.oCoords['br']!.corner.tl.x.toStringAsFixed(2), '13.50',
          reason: 'br corner.tl.x');
      expect(cObj.oCoords['br']!.corner.tl.y.toStringAsFixed(2), '13.50',
          reason: 'br corner.tl.y');
      expect(cObj.oCoords['br']!.corner.tr.x.toStringAsFixed(2), '26.50',
          reason: 'br corner.tr.x');
      expect(cObj.oCoords['br']!.corner.tr.y.toStringAsFixed(2), '13.50',
          reason: 'br corner.tr.y');
      expect(cObj.oCoords['br']!.corner.bl.x.toStringAsFixed(2), '13.50',
          reason: 'br corner.bl.x');
      expect(cObj.oCoords['br']!.corner.bl.y.toStringAsFixed(2), '26.50',
          reason: 'br corner.bl.y');
      expect(cObj.oCoords['br']!.corner.br.x.toStringAsFixed(2), '26.50',
          reason: 'br corner.br.x');
      expect(cObj.oCoords['br']!.corner.br.y.toStringAsFixed(2), '26.50',
          reason: 'br corner.br.y');
      expect(cObj.oCoords['mtr']!.corner.tl.x.toStringAsFixed(2), '8.50',
          reason: 'mtr corner.tl.x');
      expect(cObj.oCoords['mtr']!.corner.tl.y.toStringAsFixed(2), '-36.50',
          reason: 'mtr corner.tl.y');
      expect(cObj.oCoords['mtr']!.corner.tr.x.toStringAsFixed(2), '21.50',
          reason: 'mtr corner.tr.x');
      expect(cObj.oCoords['mtr']!.corner.tr.y.toStringAsFixed(2), '-36.50',
          reason: 'mtr corner.tr.y');
      expect(cObj.oCoords['mtr']!.corner.bl.x.toStringAsFixed(2), '8.50',
          reason: 'mtr corner.bl.x');
      expect(cObj.oCoords['mtr']!.corner.bl.y.toStringAsFixed(2), '-23.50',
          reason: 'mtr corner.bl.y');
      expect(cObj.oCoords['mtr']!.corner.br.x.toStringAsFixed(2), '21.50',
          reason: 'mtr corner.br.x');
      expect(cObj.oCoords['mtr']!.corner.br.y.toStringAsFixed(2), '-23.50',
          reason: 'mtr corner.br.y');

      // reset
      sharedControls['bl']!.sizeX = 0;
      sharedControls['bl']!.sizeY = 0;
    });

    test('findControl', () {
      final cObj = FabricObject({
        'top': 25,
        'left': 25,
        'width': 30,
        'height': 30,
        'strokeWidth': 0,
        'canvas': _mockCanvas(),
      });

      cObj.setCoords();
      cObj.canvas = _ActiveObjectCanvas(cObj);

      for (final key in [
        'br',
        'tl',
        'tr',
        'bl',
        'mr',
        'ml',
        'mt',
        'mb',
        'mtr'
      ]) {
        _expectActiveControl(
            cObj.findControl(cObj.oCoords[key]!), cObj, key, '$key control');
      }
      expect(cObj.findControl(Point()), isNull, reason: 'empty point');
    });

    test('findControl for touches', () {
      final cObj = FabricObject({
        'top': 10,
        'left': 10,
        'width': 30,
        'height': 30,
        'strokeWidth': 0,
        'canvas': _mockCanvas(),
      });

      cObj.setCoords();
      cObj.canvas = _ActiveObjectCanvas(cObj);

      final pointNearBr = Point(
        cObj.oCoords['br']!.x + cObj.cornerSize / 3,
        cObj.oCoords['br']!.y + cObj.cornerSize / 3,
      );

      expect(cObj.findControl(pointNearBr)!.key, 'br',
          reason: 'cornerSize/3 near br returns br');
      expect(cObj.findControl(pointNearBr, true)!.key, 'br',
          reason: 'touch event cornerSize/3 near br returns br');

      final pointNearBrTouch = Point(
        cObj.oCoords['br']!.x + cObj.touchCornerSize / 3,
        cObj.oCoords['br']!.y + cObj.touchCornerSize / 3,
      );

      expect(cObj.findControl(pointNearBrTouch, true)!.key, 'br',
          reason: 'touch event touchCornerSize/3 near br returns br');
      expect(cObj.findControl(pointNearBrTouch, false), isNull,
          reason:
              'not touch event touchCornerSize/3 near br returns undefined');
    });

    test('findControl for non active object', () {
      final cObj = FabricObject({
        'top': 10,
        'left': 10,
        'width': 30,
        'height': 30,
        'strokeWidth': 0,
        'canvas': _mockCanvas(),
      });

      cObj.setCoords();
      cObj.canvas = _ActiveObjectCanvas(null);

      expect(cObj.findControl(cObj.oCoords['mtr']!), isNull,
          reason: 'object is not active');
    });

    test('findControl for non visible control', () {
      final cObj = _HiddenControlsObject({
        'top': 10,
        'left': 10,
        'width': 30,
        'height': 30,
        'strokeWidth': 0,
        'canvas': _mockCanvas(),
      });

      cObj.setCoords();
      cObj.canvas = _ActiveObjectCanvas(cObj);

      // TS: `cObj.isControlVisible = () => false` (see _HiddenControlsObject)

      expect(cObj.findControl(cObj.oCoords['mtr']!), isNull,
          reason: 'control is not visible');
    });

    test('_calculateCurrentDimensions', () {
      final cObj = FabricObject({'width': 10, 'height': 15, 'strokeWidth': 0});

      var dim = cObj.$calculateCurrentDimensions();

      expect(dim.x, 10, reason: 'width without transformations');
      expect(dim.y, 15, reason: 'height without transformations');

      cObj.strokeWidth = 2;
      dim = cObj.$calculateCurrentDimensions();

      expect(dim.x, 12, reason: 'strokeWidth should be added to dimension');
      expect(dim.y, 17, reason: 'strokeWidth should be added to dimension');

      cObj.scaleX = 2;
      dim = cObj.$calculateCurrentDimensions();

      expect(dim.x, 24, reason: 'width should be doubled');
      expect(dim.y, 17, reason: 'height should not change');

      cObj.scaleY = 2;
      dim = cObj.$calculateCurrentDimensions();

      expect(dim.x, 24, reason: 'width should not change');
      expect(dim.y, 34, reason: 'height should be doubled');

      cObj.angle = 45;
      dim = cObj.$calculateCurrentDimensions();

      expect(dim.x, 24, reason: 'width should not change with rotation');
      expect(dim.y, 34, reason: 'height should not change with rotation');

      cObj.skewX = 45;
      dim = cObj.$calculateCurrentDimensions();

      expect(dim.x.toStringAsFixed(0), '58',
          reason: 'width should change with skewX');
      expect(dim.y.toStringAsFixed(0), '34',
          reason: 'height should not change with skewX');

      cObj.skewY = 45;
      dim = cObj.$calculateCurrentDimensions();

      expect(dim.x.toStringAsFixed(0), '82',
          reason: 'width should not change with skewY');
      expect(dim.y.toStringAsFixed(0), '58',
          reason: 'height should change with skewY');

      cObj.padding = 10;
      dim = cObj.$calculateCurrentDimensions();

      expect(dim.x.toStringAsFixed(0), '102',
          reason: 'width should change with padding');
      expect(dim.y.toStringAsFixed(0), '78',
          reason: 'height should change with padding');
    });

    test('_calculateCurrentDimensions with a rotated viewport transform', () {
      final cObj =
          FabricObject({'width': 200, 'height': 200, 'strokeWidth': 0});
      const cos = math.sqrt1_2, sin = math.sqrt1_2;
      cObj.canvas = _mockCanvas([cos, sin, -sin, cos, 0, 0]);

      final dim = cObj.$calculateCurrentDimensions();

      expect(dim.x, closeTo(200, 0.005),
          reason: 'width is independent of viewport rotation');
      expect(dim.y, closeTo(200, 0.005),
          reason: 'height is independent of viewport rotation');
    });

    test('_calculateCurrentDimensions with a non-uniform viewport transform',
        () {
      final cObj =
          FabricObject({'width': 200, 'height': 100, 'strokeWidth': 0});
      cObj.canvas = _mockCanvas([2, 0, 0, 3, 0, 0]);

      final dim = cObj.$calculateCurrentDimensions();

      expect(dim.x, closeTo(400, 0.005), reason: 'width scales by vpt scaleX');
      expect(dim.y, closeTo(300, 0.005), reason: 'height scales by vpt scaleY');
    });

    test('_getTransformedDimensions', () {
      final cObj = FabricObject({'width': 10, 'height': 15, 'strokeWidth': 0});

      var dim = cObj.$getTransformedDimensions();

      expect(dim.x, 10, reason: 'width without transformations');
      expect(dim.y, 15, reason: 'height without transformations');

      cObj.strokeWidth = 2;
      dim = cObj.$getTransformedDimensions();

      expect(dim.x, 12, reason: 'strokeWidth should be added to dimension');
      expect(dim.y, 17, reason: 'strokeWidth should be added to dimension');

      cObj.scaleX = 2;
      dim = cObj.$getTransformedDimensions();

      expect(dim.x, 24, reason: 'width should be doubled');
      expect(dim.y, 17, reason: 'height should not change');

      cObj.scaleY = 2;
      dim = cObj.$getTransformedDimensions();

      expect(dim.x, 24, reason: 'width should not change');
      expect(dim.y, 34, reason: 'height should be doubled');

      cObj.angle = 45;
      dim = cObj.$getTransformedDimensions();

      expect(dim.x, 24, reason: 'width should not change with rotation');
      expect(dim.y, 34, reason: 'height should not change with rotation');

      cObj.skewX = 45;
      dim = cObj.$getTransformedDimensions();

      expect(dim.x.toStringAsFixed(0), '58',
          reason: 'width should change with skewX');
      expect(dim.y.toStringAsFixed(0), '34',
          reason: 'height should not change with skewX');

      cObj.skewY = 45;
      dim = cObj.$getTransformedDimensions();

      expect(dim.x.toStringAsFixed(0), '82',
          reason: 'width should not change with skewY');
      expect(dim.y.toStringAsFixed(0), '58',
          reason: 'height should change with skewY');

      cObj.padding = 10;
      dim = cObj.$getTransformedDimensions();

      expect(dim.x.toStringAsFixed(0), '82',
          reason: 'width should not change with padding');
      expect(dim.y.toStringAsFixed(0), '58',
          reason: 'height should not change with padding');
    });

    test('_getNonTransformedDimensions', () {
      final cObj = FabricObject({'width': 10, 'height': 15, 'strokeWidth': 0});

      var dim = cObj.$getNonTransformedDimensions();

      expect(dim.x, 10, reason: 'width without transformations');
      expect(dim.y, 15, reason: 'height without transformations');

      cObj.strokeWidth = 2;
      dim = cObj.$getNonTransformedDimensions();

      expect(dim.x, 12, reason: 'strokeWidth should be added to dimension');
      expect(dim.y, 17, reason: 'strokeWidth should be added to dimension');

      cObj.scaleX = 2;
      dim = cObj.$getNonTransformedDimensions();

      expect(dim.x, 12, reason: 'width should not change with scale');
      expect(dim.y, 17, reason: 'height should not change with scale');

      cObj.scaleY = 2;
      dim = cObj.$getNonTransformedDimensions();

      expect(dim.x, 12, reason: 'width should not change with scale');
      expect(dim.y, 17, reason: 'height should not change with scale');

      cObj.angle = 45;
      dim = cObj.$getNonTransformedDimensions();

      expect(dim.x, 12, reason: 'width should not change with rotation');
      expect(dim.y, 17, reason: 'height should not change with rotation');

      cObj.skewX = 45;
      dim = cObj.$getNonTransformedDimensions();

      expect(dim.x, 12, reason: 'width should not change with skewX');
      expect(dim.y, 17, reason: 'height should not change with skewX');

      cObj.skewY = 45;
      dim = cObj.$getNonTransformedDimensions();

      expect(dim.x, 12, reason: 'width should not change with skewY');
      expect(dim.y, 17, reason: 'height should not change with skewY');

      cObj.padding = 10;
      dim = cObj.$getNonTransformedDimensions();

      expect(dim.x, 12, reason: 'width should not change with padding');
      expect(dim.y, 17, reason: 'height should not change with padding');
    });
  });
}
