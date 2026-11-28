// Port of fabric.js `src/controls/Control.spec.ts`, `changeWidth.test.ts`,
// `wrapWithFixedAnchor.spec.ts` (subset: no vitest spies / DOM dispatch).
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/controls/index.dart';
import 'package:fabric_dart/src/controls/control.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/intersection.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/util/misc/object_transforms.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

web.CanvasRenderingContext2D _ctx() {
  final el = web.document.createElement('canvas') as web.HTMLCanvasElement;
  return el.getContext('2d') as web.CanvasRenderingContext2D;
}

/// TS tests build `{ target, corner, originX, originY } as Transform`.
Transform makeTransform(
  FabricObject target, {
  String corner = '',
  Object originX = 'left',
  Object originY = 'top',
}) =>
    Transform(
      target: target,
      corner: corner,
      scaleX: target.scaleX,
      scaleY: target.scaleY,
      skewX: target.skewX,
      skewY: target.skewY,
      offsetX: 0,
      offsetY: 0,
      originX: originX,
      originY: originY,
      ex: 0,
      ey: 0,
      lastX: 0,
      lastY: 0,
      theta: 0,
      width: target.width,
      height: target.height,
      shiftKey: false,
      altKey: false,
      original: TransformOriginal.fromMap(saveObjectTransform(target),
          originX: originX, originY: originY),
    );

void main() {
  group('Controls', () {
    test('corners coords definition order', () {
      final control = Control({'sizeX': 20, 'sizeY': 20});
      final coords =
          control.calcCornerCoords(0, 0, 10, 10, false, FabricObject());
      expect(
        // TS `Object.values(coords)` follows the definition order tl, tr, br, bl.
        Intersection.isPointInPolygon(
            Point(15, 10), [coords.tl, coords.tr, coords.br, coords.bl]),
        isTrue,
      );
    });

    test('options are assigned', () {
      final control = Control({
        'x': -0.5,
        'y': 0,
        'offsetY': -40,
        'withConnection': true,
        'actionName': 'rotate',
        'cursorStyle': 'pointer',
        'custom': 'value',
      });
      expect(control.x, -0.5);
      expect(control.y, 0);
      expect(control.offsetY, -40);
      expect(control.withConnection, isTrue);
      expect(control.actionName, 'rotate');
      expect(control.cursorStyle, 'pointer');
      expect(control.getProperty('custom'), 'value');
    });

    test('method binding of functions receiving the control', () {
      final contexts = <Control>[];
      bool actionHandler(
          Control c, web.Event e, Transform t, double x, double y) {
        contexts.add(c);
        return true;
      }

      dynamic mouseDownHandler(
          Control c, web.Event e, Transform? t, double x, double y) {
        contexts.add(c);
      }

      final control = Control({
        'actionHandler': actionHandler,
        'mouseDownHandler': mouseDownHandler,
      });
      final target = FabricObject();
      final e = web.MouseEvent('mousedown');
      control.getActionHandler(e, target, control)!(
          e, makeTransform(target), 0, 0);
      control.getMouseDownHandler(e, target, control)!(e, null, 0, 0);
      expect(contexts, [control, control]);
    });

    test('positionHandler / render overrides from options', () {
      var rendered = false;
      final control = Control({
        'positionHandler':
            (Point dim, List<double> m, FabricObject o, Control c) =>
                Point(1, 2),
        'render': (web.CanvasRenderingContext2D ctx, double l, double t,
            Map<String, dynamic> s, FabricObject o) {
          rendered = true;
        },
      });
      final p = control.positionHandler(
          Point(), [1, 0, 0, 1, 0, 0], FabricObject(), control);
      expect(p.x, 1);
      expect(p.y, 2);
      control.render(_ctx(), 0, 0, null, FabricObject());
      expect(rendered, isTrue);
    });

    test('default positionHandler', () {
      final control = Control({'x': 0.5, 'y': -0.5, 'offsetX': 3});
      final p = control.positionHandler(
          Point(100, 50), [1, 0, 0, 1, 10, 10], FabricObject(), control);
      expect(p.x, 63);
      expect(p.y, -15);
    });

    test('getTransformAnchorPoint', () {
      final control = Control({'x': 0.5, 'y': -0.5});
      final anchor = control.getTransformAnchorPoint();
      expect(anchor.x, 0);
      expect(anchor.y, 1);
      final custom = TOriginXY(x: 'left', y: 'top');
      control.transformAnchorPoint = custom;
      expect(control.getTransformAnchorPoint(), same(custom));
    });

    test('getVisibility', () {
      final control = Control();
      final object = FabricObject();
      expect(control.getVisibility(object, 'tl'), isTrue);
      object.$controlsVisibility = {'tl': false};
      expect(control.getVisibility(object, 'tl'), isFalse);
      control.setVisibility(false);
      expect(control.getVisibility(object, 'br'), isFalse);
    });

    group('commonRenderProps', () {
      test('returns default values from fabricObject', () {
        final control = Control();
        final ctx = _ctx();
        final fabricObject = FabricObject({
          'cornerSize': 13,
          'cornerColor': 'blue',
          'transparentCorners': false,
          'cornerStrokeColor': 'red',
        });
        final result = control.commonRenderProps(ctx, 10, 20, fabricObject);
        expect(result.stroke, isTrue);
        expect(result.xSize, 13);
        expect(result.ySize, 13);
        expect(result.transparentCorners, isFalse);
        expect(result.opName, 'fill');
        expect((ctx.fillStyle as JSString).toDart, '#0000ff');
        expect((ctx.strokeStyle as JSString).toDart, '#ff0000');
        final m = ctx.getTransform();
        expect(m.e, 10);
        expect(m.f, 20);
      });

      test('uses control sizeX and sizeY when set', () {
        final control = Control({'sizeX': 20, 'sizeY': 30});
        final result = control.commonRenderProps(
            _ctx(), 0, 0, FabricObject({'cornerSize': 13}));
        expect(result.xSize, 20);
        expect(result.ySize, 30);
      });

      test('styleOverride takes precedence over fabricObject properties', () {
        final control = Control();
        final ctx = _ctx();
        final fabricObject = FabricObject({
          'cornerSize': 13,
          'cornerColor': 'blue',
          'transparentCorners': false,
          'cornerStrokeColor': 'red',
        });
        final result = control.commonRenderProps(ctx, 0, 0, fabricObject, {
          'cornerSize': 25,
          'cornerColor': 'green',
          'transparentCorners': true,
          'cornerStrokeColor': 'yellow',
        });
        expect(result.stroke, isFalse);
        expect(result.xSize, 25);
        expect(result.ySize, 25);
        expect(result.transparentCorners, isTrue);
        expect(result.opName, 'stroke');
        expect((ctx.fillStyle as JSString).toDart, '#008000');
        expect((ctx.strokeStyle as JSString).toDart, '#ffff00');
      });

      test('returns stroke false when transparentCorners is true', () {
        final result = Control().commonRenderProps(
            _ctx(),
            0,
            0,
            FabricObject(
                {'transparentCorners': true, 'cornerStrokeColor': 'red'}));
        expect(result.stroke, isFalse);
        expect(result.opName, 'stroke');
      });

      test('returns stroke false when no cornerStrokeColor is set', () {
        final result = Control().commonRenderProps(
            _ctx(),
            0,
            0,
            FabricObject(
                {'transparentCorners': false, 'cornerStrokeColor': ''}));
        expect(result.stroke, isFalse);
        expect(result.opName, 'fill');
      });
    });

    test('default controls sets', () {
      expect(createObjectDefaultControls().keys,
          ['ml', 'mr', 'mb', 'mt', 'tl', 'tr', 'bl', 'br', 'mtr']);
      final textbox = createTextboxDefaultControls();
      expect(textbox['mr']!.actionName, 'resizing');
      expect(textbox['ml']!.actionName, 'resizing');
      expect(textbox['mtr']!.actionName, 'rotate');
      expect(textbox['mtr']!.offsetY, -40);
      final poly = createPolyControls(3);
      expect(poly.keys, ['p0', 'p1', 'p2']);
      expect(poly['p0']!.actionName, 'modifyPoly');
    });
  });

  group('wrapWithFixedAnchor', () {
    Transform createTransformData() => makeTransform(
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

    test('it maintains an object fixed on a constrain point', () {
      bool actionToWrap(web.Event e, Transform transform, double x, double y) {
        transform.target.scaleX = 7;
        transform.target.scaleY = 7;
        return true;
      }

      final wrappedAction = wrapWithFixedAnchor(actionToWrap);
      final transformData = createTransformData();
      final target = transformData.target;
      final corner = target.translateToGivenOrigin(
          Point(target.left, target.top),
          target.originX,
          target.originY,
          'left',
          'top');
      expect(target.top, 100);
      expect(target.left, 100);
      expect(corner.y, -203);
      expect(corner.x, -152.5);
      wrappedAction(web.MouseEvent('move'), transformData, 0, 0);
      final newCorner = target.translateToGivenOrigin(
          Point(target.left, target.top),
          target.originX,
          target.originY,
          'left',
          'top');
      expect(target.top, 150.5);
      expect(target.left, 201);
      expect(newCorner.y, corner.y);
      expect(newCorner.x, corner.x);
    });
  });

  group('changeWidth', () {
    late Canvas canvas;
    late Rect target;
    late Transform transform;
    final eventData = web.MouseEvent('mousemove');

    Transform prepareTransform(FabricObject target, String corner) {
      final origin = canvas.$getOriginFromCorner(target, corner);
      return makeTransform(target,
          corner: corner, originX: origin.x, originY: origin.y);
    }

    setUp(() {
      canvas = Canvas();
      target = Rect({'left': 50, 'top': 50, 'width': 100, 'height': 100});
      canvas.add([target]);
      transform = prepareTransform(target, 'mr');
    });

    tearDown(() {
      canvas.off();
      canvas.clear();
    });

    test('changeWidth changes the width', () {
      expect(target.width, 100);
      final changed = changeWidth(eventData, transform, 200, 300);
      expect(changed, isTrue);
      expect(target.width, 199.5);
      expect(target.left, 99.75);
      expect(target.top, 50);
    });

    test('changeWidth changes the width with decimals', () {
      final changed = changeWidth(eventData, transform, 200.2, 300);
      expect(changed, isTrue);
      expect(target.width, closeTo(199.7, 1e-9));
      expect(target.left, closeTo(99.85, 1e-9));
      expect(target.top, 50);
    });

    test("changeWidth does not change the width of target's other side", () {
      final changed =
          changeWidth(eventData, prepareTransform(target, 'ml'), 200, 300);
      expect(changed, isFalse);
      expect(target.width, 100);
      final changed2 =
          changeWidth(eventData, prepareTransform(target, 'mr'), -200, 300);
      expect(changed2, isFalse);
      expect(target.width, 100);
      expect(target.left, 50);
      expect(target.top, 50);
    });

    test('changeWidth changes the width with centered transform', () {
      transform.originX = 'center';
      transform.originY = 'center';
      changeWidth(eventData, transform, 200, 300);
      expect(target.width, 299);
      expect(target.left, 50);
      expect(target.top, 50);
    });

    test('changeWidth changes the width with big strokeWidth', () {
      transform.target.strokeWidth = 15;
      changeWidth(eventData, transform, 200, 300);
      expect(target.width, 192.5);
    });

    test('changeWidth with big strokeWidth and strokeUniform', () {
      transform.target.strokeWidth = 15;
      transform.target.strokeUniform = true;
      changeWidth(eventData, transform, 200, 300);
      expect(target.width, 192.5);
    });

    test('changeWidth with big strokeWidth and strokeUniform + scaling', () {
      transform.target.strokeWidth = 15;
      transform.target.strokeUniform = true;
      transform.target.scaleX = 3;
      changeWidth(eventData, transform, 200, 300);
      expect(target.width.ceil(), 98);
    });

    test('changeWidth with big strokeWidth + scaling', () {
      transform.target.strokeWidth = 15;
      transform.target.scaleX = 3;
      changeWidth(eventData, transform, 200, 300);
      expect(target.width.ceil(), 93);
    });

    test('changeWidth will fire events on canvas and target resizing', () {
      var canvasFired = false, targetFired = false;
      canvas.on('object:resizing', (options) {
        expect(options.target, same(target));
        canvasFired = true;
      });
      target.on('resizing', (options) {
        expect(options['e'], same(eventData));
        expect(options['transform'], same(transform));
        expect((options['pointer'] as Point).eq(Point(200, 300)), isTrue);
        targetFired = true;
      });
      changeWidth(eventData, transform, 200, 300);
      expect(canvasFired, isTrue);
      expect(targetFired, isTrue);
    });
  });
}
