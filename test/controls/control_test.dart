// Port of fabric.js `src/controls/Control.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/controls/control.dart';
import 'package:fabric_dart/src/controls/index.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/intersection.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/object/interactive_object.dart';
import 'package:fabric_dart/src/util/misc/object_transforms.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/dom_events.dart';

web.CanvasRenderingContext2D _ctx() {
  final el = web.document.createElement('canvas') as web.HTMLCanvasElement;
  return el.getContext('2d') as web.CanvasRenderingContext2D;
}

/// TS `vi.spyOn(target, 'findControl').mockImplementation(...)`.
class _FindControlMock extends FabricObject {
  _FindControlMock(super.options);

  late Control mockControl;

  @override
  TActiveControl? findControl(Point pointer, [bool forTouch = false]) {
    $$corner = 'test';
    return TActiveControl(
        key: 'test', control: mockControl, coord: oCoords['test']);
  }
}

/// Builds a full [Transform] for the port-only tests below.
Transform _makeTransform(FabricObject target) => Transform(
      target: target,
      corner: '',
      scaleX: target.scaleX,
      scaleY: target.scaleY,
      skewX: target.skewX,
      skewY: target.skewY,
      offsetX: 0,
      offsetY: 0,
      originX: 'left',
      originY: 'top',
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
          originX: 'left', originY: 'top'),
    );

void main() {
  group('Controls', () {
    test('method binding', () {
      final actionContexts = <Control>[];
      final mouseDownContexts = <Control>[];
      final mouseUpContexts = <Control>[];

      // TS `vi.fn()` + `mock.contexts`: in Dart the `this` of a handler is
      // received through the `...WithThis` signatures.
      final control = Control({
        'actionHandler':
            (Control c, web.Event e, Transform t, double x, double y) {
          actionContexts.add(c);
          return false;
        },
        'mouseDownHandler':
            (Control c, web.Event e, Transform? t, double x, double y) {
          mouseDownContexts.add(c);
        },
        'mouseUpHandler':
            (Control c, web.Event e, Transform? t, double x, double y) {
          mouseUpContexts.add(c);
        },
      });

      final target = _FindControlMock({
        'controls': {'test': control, 'test2': control},
        'canvas': Canvas(),
      })
        ..mockControl = control;

      target.setCoords();

      final canvas = Canvas();
      canvas.setActiveObject(target);

      final downEvent = web.MouseEvent(
          'mousedown', web.MouseEventInit(clientX: 0, clientY: 0));
      final moveEvent = web.MouseEvent(
          'mousemove', web.MouseEventInit(clientX: 0, clientY: 0));
      final upEvent =
          web.MouseEvent('mouseup', web.MouseEventInit(clientX: 0, clientY: 0));

      dispatchChecked(canvas.getSelectionElement(), downEvent);
      final doc = web.document;
      dispatchChecked(doc, moveEvent);
      canvas.$currentTransform!.corner = 'test2';
      dispatchChecked(doc, upEvent);

      expect(mouseDownContexts, [control]);
      expect(actionContexts, [control]);
      expect(mouseUpContexts, [control, control]);
    });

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

    group('commonRenderProps', () {
      // PORT NOTE: the TS test uses a mock context with `translate`/`rotate`
      // spies and string color properties; here a real 2d context is used, so
      // the colors read back normalized (`blue` -> `#0000ff`) and the
      // translation is verified through `getTransform()`.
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
        final ctx = _ctx();
        final fabricObject = FabricObject({'cornerSize': 13});

        final result = control.commonRenderProps(ctx, 0, 0, fabricObject);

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
        final control = Control();
        final ctx = _ctx();
        final fabricObject = FabricObject({
          'transparentCorners': true,
          'cornerStrokeColor': 'red',
        });

        final result = control.commonRenderProps(ctx, 0, 0, fabricObject);

        expect(result.stroke, isFalse);
        expect(result.opName, 'stroke');
      });

      test('returns stroke false when no cornerStrokeColor is set', () {
        final control = Control();
        final ctx = _ctx();
        final fabricObject = FabricObject({
          'transparentCorners': false,
          'cornerStrokeColor': '',
        });

        final result = control.commonRenderProps(ctx, 0, 0, fabricObject);

        expect(result.stroke, isFalse);
        expect(result.opName, 'fill');
      });
    });
  });

  // Port-only coverage written during the port phase (no TS counterpart).
  group('Controls (port extras)', () {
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
          e, _makeTransform(target), 0, 0);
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
}
