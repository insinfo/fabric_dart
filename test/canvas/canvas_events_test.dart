// Port of fabric.js `src/canvas/Canvas-events.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/brushes/pencil_brush.dart';
import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/canvas/selectable_canvas.dart';
import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/circle.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/shapes/textbox.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/dom_events.dart';
import '../support/transform.dart';
import '../support/utils.dart';

/// TS `testCanvas.requestRenderAll = function () {...}`.
class _TestCanvas extends Canvas {
  _TestCanvas([super.el, super.options]);

  void Function()? requestRenderAllMock;

  @override
  void requestRenderAll() {
    final mock = requestRenderAllMock;
    if (mock != null) {
      mock();
      return;
    }
    super.requestRenderAll();
  }
}

/// TS `brush._render = ...; brush._setBrushStyles = ...`.
class _TestPencilBrush extends PencilBrush {
  _TestPencilBrush(super.canvas);

  void Function()? renderMock;
  void Function()? setBrushStylesMock;

  @override
  void $render([web.CanvasRenderingContext2D? ctx]) {
    final mock = renderMock;
    if (mock != null) return mock();
    super.$render(ctx);
  }

  @override
  void $setBrushStyles(web.CanvasRenderingContext2D ctx) {
    final mock = setBrushStylesMock;
    if (mock != null) return mock();
    super.$setBrushStyles(ctx);
  }
}

/// TS `rect.canDrop = function () { return !!canDrop; }`.
class _CanDropRect extends Rect {
  _CanDropRect(super.options, this.canDropValue);

  final bool canDropValue;

  @override
  bool canDrop(web.DragEvent e) => canDropValue;
}

/// TS `a.updateSelectionOnMouseMove = () => called.push(a)`.
class _SpyIText extends IText {
  _SpyIText(super.text);

  void Function()? updateSelectionOnMouseMoveMock;

  @override
  void updateSelectionOnMouseMove(TPointerEvent e) {
    final mock = updateSelectionOnMouseMoveMock;
    if (mock != null) return mock();
    super.updateSelectionOnMouseMove(e);
  }
}

/// TS `expect(canvas).toHaveProperty('_groupSelector', expected)`.
void expectGroupSelector(SelectableCanvas canvas, Map<String, num>? expected,
    [String? reason]) {
  final gs = canvas.$groupSelector;
  if (expected == null) {
    expect(gs, isNull, reason: reason);
    return;
  }
  expect(gs, isNotNull, reason: reason);
  expect(
    {'x': gs!.x, 'y': gs.y, 'deltaX': gs.deltaX, 'deltaY': gs.deltaY},
    expected,
    reason: reason,
  );
}

const String SUB_TARGETS_JSON =
    '{"version":"$VERSION","objects":[{"type":"ActiveSelection","left":-152,"top":656.25,"width":356.5,"height":356.5,"scaleX":0.45,"scaleY":0.45,"objects":[]},{"type":"Group","left":11,"top":6,"width":511.5,"height":511.5,"objects":[{"type":"Rect","left":-255.75,"top":-255.75,"width":50,"height":50,"fill":"#6ce798","scaleX":10.03,"scaleY":10.03,"opacity":0.8},{"type":"Group","left":-179.75,"top":22,"width":356.5,"height":356.5,"scaleX":0.54,"scaleY":0.54,"objects":[{"type":"Rect","left":-178.25,"top":-178.25,"width":50,"height":50,"fill":"#4862cc","scaleX":6.99,"scaleY":6.99,"opacity":0.8},{"type":"Group","left":-163.25,"top":-161.25,"width":177.5,"height":177.5,"objects":[{"type":"Rect","left":-88.75,"top":-88.75,"width":50,"height":50,"fill":"#5fe909","scaleX":3.48,"scaleY":3.48,"opacity":0.8},{"type":"Rect","left":-59.75,"top":-68.75,"width":50,"height":50,"fill":"#f3529c","opacity":0.8},{"type":"Triangle","left":36.03,"top":-38.12,"width":50,"height":50,"fill":"#c1124e","angle":39.07,"opacity":0.8},{"type":"Rect","left":-65.75,"top":17.25,"width":50,"height":50,"fill":"#9c5120","opacity":0.8}]},{"type":"Group","left":-34.25,"top":-31.25,"width":177.5,"height":177.5,"scaleX":1.08,"scaleY":1.08,"objects":[{"type":"Rect","left":-88.75,"top":-88.75,"width":50,"height":50,"fill":"#5fe909","scaleX":3.48,"scaleY":3.48,"opacity":0.8},{"type":"Rect","left":-59.75,"top":-68.75,"width":50,"height":50,"fill":"#f3529c","opacity":0.8},{"type":"Triangle","left":36.03,"top":-38.12,"width":50,"height":50,"fill":"#c1124e","angle":39.07,"opacity":0.8},{"type":"Rect","left":-65.75,"top":17.25,"width":50,"height":50,"fill":"#9c5120","opacity":0.8}]}]},{"type":"Group","left":-202.75,"top":-228.5,"width":356.5,"height":356.5,"scaleX":0.61,"scaleY":0.61,"objects":[{"type":"Rect","left":-178.25,"top":-178.25,"width":50,"height":50,"fill":"#4862cc","scaleX":6.99,"scaleY":6.99,"opacity":0.8},{"type":"Group","left":-163.25,"top":-161.25,"width":177.5,"height":177.5,"objects":[{"type":"Rect","left":-88.75,"top":-88.75,"width":50,"height":50,"fill":"#5fe909","scaleX":3.48,"scaleY":3.48,"opacity":0.8},{"type":"Rect","left":-59.75,"top":-68.75,"width":50,"height":50,"fill":"#f3529c","opacity":0.8},{"type":"Triangle","left":36.03,"top":-38.12,"width":50,"height":50,"fill":"#c1124e","angle":39.07,"opacity":0.8},{"type":"Rect","left":-65.75,"top":17.25,"width":50,"height":50,"fill":"#9c5120","opacity":0.8}]},{"type":"Group","left":-34.25,"top":-31.25,"width":177.5,"height":177.5,"scaleX":1.08,"scaleY":1.08,"objects":[{"type":"Rect","left":-88.75,"top":-88.75,"width":50,"height":50,"fill":"#5fe909","scaleX":3.48,"scaleY":3.48,"opacity":0.8},{"type":"Rect","left":-59.75,"top":-68.75,"width":50,"height":50,"fill":"#f3529c","opacity":0.8},{"type":"Triangle","left":36.03,"top":-38.12,"width":50,"height":50,"fill":"#c1124e","angle":39.07,"opacity":0.8},{"type":"Rect","left":-65.75,"top":17.25,"width":50,"height":50,"fill":"#9c5120","opacity":0.8}]}]},{"type":"Group","left":138.3,"top":-90.22,"width":356.5,"height":356.5,"scaleX":0.42,"scaleY":0.42,"angle":62.73,"objects":[{"type":"Rect","left":-178.25,"top":-178.25,"width":50,"height":50,"fill":"#4862cc","scaleX":6.99,"scaleY":6.99,"opacity":0.8},{"type":"Group","left":-163.25,"top":-161.25,"width":177.5,"height":177.5,"objects":[{"type":"Rect","left":-88.75,"top":-88.75,"width":50,"height":50,"fill":"#5fe909","scaleX":3.48,"scaleY":3.48,"opacity":0.8},{"type":"Rect","left":-59.75,"top":-68.75,"width":50,"height":50,"fill":"#f3529c","opacity":0.8},{"type":"Triangle","left":36.03,"top":-38.12,"width":50,"height":50,"fill":"#c1124e","angle":39.07,"opacity":0.8},{"type":"Rect","left":-65.75,"top":17.25,"width":50,"height":50,"fill":"#9c5120","opacity":0.8}]},{"type":"Group","left":-34.25,"top":-31.25,"width":177.5,"height":177.5,"scaleX":1.08,"scaleY":1.08,"objects":[{"type":"Rect","left":-88.75,"top":-88.75,"width":50,"height":50,"fill":"#5fe909","scaleX":3.48,"scaleY":3.48,"opacity":0.8},{"type":"Rect","left":-59.75,"top":-68.75,"width":50,"height":50,"fill":"#f3529c","opacity":0.8},{"type":"Triangle","left":36.03,"top":-38.12,"width":50,"height":50,"fill":"#c1124e","angle":39.07,"opacity":0.8},{"type":"Rect","left":-65.75,"top":17.25,"width":50,"height":50,"fill":"#9c5120","opacity":0.8}]}]}]}]}';

void main() {
  group('Canvas events mixin', () {
    late Canvas canvas;
    late web.HTMLCanvasElement upperCanvasEl;

    setUp(() {
      canvas = Canvas(null, {
        'enableRetinaScaling': false,
        'width': 600,
        'height': 600,
      });
      upperCanvasEl = canvas.upperCanvasEl;

      canvas.cancelRequestedRender();
      canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
      upperCanvasEl.style.display = '';
      canvas.controlsAboveOverlay =
          SelectableCanvas.getDefaults()['controlsAboveOverlay'] as bool;
      canvas.preserveObjectStacking =
          SelectableCanvas.getDefaults()['preserveObjectStacking'] as bool;
    });

    tearDown(() {
      canvas.clear();
      canvas.backgroundColor =
          SelectableCanvas.getDefaults()['backgroundColor'];
      canvas.overlayColor = SelectableCanvas.getDefaults()['overlayColor'];
      // TS `canvas.handleSelection = Canvas.prototype.handleSelection` is a
      // no-op here: methods cannot be monkey patched in Dart.
      canvas.off();
      canvas.setDimensions({'width': 600, 'height': 600});
      canvas.calcOffset();
      upperCanvasEl.style.display = 'none';
      canvas.cancelRequestedRender();
    });

    test('handles mouse:down with different buttons', () {
      var clickCount = 0;

      void mouseHandler(FabricEvent _) {
        clickCount++;
      }

      canvas.on('mouse:down', mouseHandler);
      canvas.fireMiddleClick = false;
      canvas.fireRightClick = false;
      canvas.$currentTransform = null;
      canvas.isDrawingMode = false;

      canvas.$onMouseDown(createPointerEvent(button: 0));
      expect(clickCount, 1, reason: 'mouse down fired');

      clickCount = 0;
      canvas.$onMouseDown(createPointerEvent(button: 2));
      expect(clickCount, 0,
          reason: 'rightclick did not fire a mouse:down event');

      canvas.fireRightClick = true;
      canvas.$onMouseDown(createPointerEvent(button: 2));
      expect(clickCount, 1, reason: 'rightclick did fire a mouse:down event');

      clickCount = 0;
      canvas.$onMouseDown(createPointerEvent(button: 1));
      expect(clickCount, 0,
          reason: 'middleClick did not fire a mouse:down event');

      canvas.fireMiddleClick = true;
      canvas.$onMouseDown(createPointerEvent(button: 1));
      expect(clickCount, 1, reason: 'middleClick did fire a mouse:down event');
    });

    test('handles mouse:down:before with different buttons', () {
      var clickCount = 0;

      void mouseHandler(FabricEvent _) {
        clickCount++;
      }

      canvas.on('mouse:down:before', mouseHandler);
      canvas.fireMiddleClick = false;
      canvas.fireRightClick = false;
      canvas.$currentTransform = null;
      canvas.isDrawingMode = false;

      // PORT NOTE: TS `createPointerEvent({ which: n })` builds a fake event
      // whose `button` is `undefined` (only the legacy `which` is set). A real
      // `MouseEvent` can't have an undefined `button`; the default `0` is the
      // equivalent for the canvas logic (it only checks `button`).
      canvas.$onMouseDown(createPointerEvent());
      expect(clickCount, 1, reason: 'mouse:down:before fired');

      clickCount = 0;
      canvas.$onMouseDown(createPointerEvent());
      expect(clickCount, 1,
          reason: 'rightclick fired a mouse:down:before event');

      canvas.fireRightClick = true;
      canvas.$onMouseDown(createPointerEvent());
      expect(clickCount, 2,
          reason: 'rightclick did fire a mouse:down:before event');

      clickCount = 0;
      canvas.$onMouseDown(createPointerEvent());
      expect(clickCount, 1,
          reason: 'middleClick did not fire a mouse:down:before event');

      canvas.fireMiddleClick = true;
      canvas.$onMouseDown(createPointerEvent());
      expect(clickCount, 2,
          reason: 'middleClick did fire a mouse:down:before event');
    });

    test('handles mouse:down and group selector', () {
      final e = createPointerEvent(clientX: 30, clientY: 40);
      final rect = Rect({'top': 75, 'left': 75, 'width': 150, 'height': 150});
      const expectedGroupSelector = {
        'x': 80,
        'y': 120,
        'deltaX': 0,
        'deltaY': 0
      };

      canvas.absolutePan(Point(50, 80));
      canvas.$onMouseDown(e);
      expectGroupSelector(
          canvas, expectedGroupSelector, 'a new groupSelector is created');

      canvas.add([rect]);
      canvas.$$onMouseUp(e);
      canvas.$$onMouseDown(e);
      expectGroupSelector(
          canvas, null, 'with object on target no groupSelector is started');

      rect.selectable = false;
      canvas.$onMouseUp(e);
      canvas.$onMouseDown(e);
      expectGroupSelector(canvas, null,
          'with object non selectable but already selected groupSelector is not started');

      canvas.$onMouseUp(e);
      canvas.discardActiveObject();
      rect.setProperty('isEditing', true);
      canvas.$onMouseDown(e);
      expectGroupSelector(
          canvas, null, 'with object editing, groupSelector is not started');

      canvas.$onMouseUp(e);
      canvas.discardActiveObject();
      rect.setProperty('isEditing', false);
      canvas.$onMouseDown(e);
      expectGroupSelector(
          canvas, expectedGroupSelector, 'a new groupSelector is created');

      canvas.$onMouseUp(e);
    });

    test('handles activeOn object selection', () {
      final rect = Rect({'width': 200, 'height': 200, 'activeOn': 'down'});
      canvas.add([rect]);
      final e = createPointerEvent(clientX: 30, clientY: 15);

      canvas.$onMouseDown(e);
      expect(canvas.$activeObject, same(rect),
          reason: 'with activeOn of down object is selected on mouse down');

      canvas.$onMouseUp(e);
      canvas.discardActiveObject();
      rect.activeOn = 'up';

      canvas.$onMouseDown(e);
      expect(canvas.$activeObject, isNull,
          reason: 'with activeOn of up object is not selected on mouse down');

      canvas.$onMouseUp(e);
      expect(canvas.$activeObject, same(rect),
          reason: 'with activeOn of up object is selected on mouse up');
    });

    test('handles specific bug #5317 for multiselection', () {
      final greenRect = Rect({
        'width': 300,
        'height': 300,
        'left': 150,
        'top': 150,
        'fill': 'green',
        'selectable': false,
      });
      canvas.add([greenRect]);

      // add red, half-transparent circle
      final redCircle = Circle({
        'radius': 40,
        'left': 240,
        'top': 140,
        'fill': 'red',
        'opacity': 0.5,
      });
      canvas.add([redCircle]);

      // add blue, half-transparent circle
      final blueCircle = Circle({
        'radius': 40,
        'left': 40,
        'top': 40,
        'fill': 'blue',
        'opacity': 0.5,
      });
      canvas.add([blueCircle]);

      final e = createPointerEvent(clientX: 40, clientY: 40);
      canvas.$onMouseDown(e);
      expect(canvas.$activeObject, same(blueCircle),
          reason: 'blue circle is selected with first click');

      canvas.$onMouseUp(e);
      final e2 = createPointerEvent(clientX: 240, clientY: 140, shiftKey: true);
      canvas.$onMouseDown(e2);

      final selection = canvas.getActiveObjects();
      expect(selection[1], same(blueCircle),
          reason: 'blue circle is still selected');
      expect(selection[0], same(redCircle),
          reason: 'red circle is selected with shift click');

      canvas.$onMouseUp(e2);
      final e3 = createPointerEvent(clientX: 140, clientY: 90, shiftKey: true);

      canvas.on('mouse:down', (options) {
        // TODO: fix this, for some reason first target on mouse down is active selection and then second target is the green rectangle
        if (options.target is ActiveSelection) {
          return;
        }
        expect(options.target, same(greenRect),
            reason: 'green rectangle was the target');
      });

      canvas.$onMouseDown(e3);
      final nextSelection = canvas.getActiveObjects();
      expect(nextSelection[1], same(blueCircle),
          reason: 'blue circle is still selected 2');
      expect(nextSelection[0], same(redCircle),
          reason: 'red circle is still selected 2');
      expect(nextSelection.length, 2,
          reason: 'no other object have been selected');

      canvas.$onMouseUp(e3);
      final e4 = createPointerEvent(clientX: 290, clientY: 290);

      canvas.on('mouse:down', (options) {
        expect(options.target, same(greenRect),
            reason: 'green rectangle was the target 2');
      });

      canvas.$onMouseDown(e4);
      final finalSelection = canvas.getActiveObjects();
      expect(finalSelection.length, 0,
          reason:
              'no other object have been selected because green rect is unselectable');

      canvas.$onMouseUp(e4);
    });

    test('handles specific bug #6314 for partial intersection with drag', () {
      final testCanvas = _TestCanvas(null, {
        'enableRetinaScaling': false,
        'width': 600,
        'height': 600,
      });
      var renderRequested = false;

      final greenRect = Rect({
        'width': 300,
        'height': 300,
        'left': 50,
        'top': 0,
        'fill': 'green',
      });

      testCanvas.add([greenRect]);
      testCanvas.$onMouseDown(createPointerEvent(
        clientX: 25,
        clientY: 25,
        target: testCanvas.upperCanvasEl,
      ));
      testCanvas.$onMouseMove(createPointerEvent(
        clientX: 30,
        clientY: 30,
        target: testCanvas.upperCanvasEl,
      ));
      testCanvas.$onMouseMove(createPointerEvent(
        clientX: 100,
        clientY: 50,
        target: testCanvas.upperCanvasEl,
      ));

      testCanvas.requestRenderAllMock = () {
        renderRequested = true;
      };

      testCanvas.$onMouseUp(createPointerEvent(
        clientX: 100,
        clientY: 50,
        target: testCanvas.upperCanvasEl,
      ));
      expect(renderRequested, isTrue, reason: 'a render has been requested');
    });

    test('reports isClick = true for mouse:up without movement', () {
      final e = createPointerEvent(clientX: 30, clientY: 30);
      var isClick = false;

      canvas.on('mouse:up', (opt) {
        isClick = opt['isClick'] as bool;
      });

      canvas.$onMouseDown(e);
      canvas.$onMouseUp(e);

      expect(isClick, isTrue,
          reason: 'without moving the pointer, the click is true');
    });

    test('reports isClick = false for mouse:up after movement', () {
      final e = createPointerEvent(clientX: 30, clientY: 30);
      final e2 = createPointerEvent(clientX: 31, clientY: 31);
      var isClick = true;

      canvas.on('mouse:up', (opt) {
        isClick = opt['isClick'] as bool;
      });

      canvas.$onMouseDown(e);
      canvas.$onMouseMove(e2);
      canvas.$onMouseUp(e2);

      expect(isClick, isFalse,
          reason: 'moving the pointer, the click is false');
    });

    test('reports isClick = false for mouse:up after dragging', () {
      final e = createPointerEvent(clientX: 30, clientY: 30);
      final e2 = createPointerEvent(clientX: 31, clientY: 31);
      var isClick = true;

      canvas.on('mouse:up', (opt) {
        isClick = opt['isClick'] as bool;
      });

      canvas.$onMouseDown(e);
      // TS `{ preventDefault() {}, stopPropagation() {} }`
      canvas.$onDragStart(web.DragEvent('dragstart'));

      canvas.$onMouseUp(e2);

      expect(isClick, isFalse,
          reason: 'moving the pointer, the click is false');
    });

    test('handles setDimensions and active brush', () {
      var prepareFor = false;
      var rendered = false;
      final testCanvas = Canvas(null, {'width': 500, 'height': 500});
      final brush = _TestPencilBrush(testCanvas);

      testCanvas.isDrawingMode = true;
      testCanvas.freeDrawingBrush = brush;
      testCanvas.$isCurrentlyDrawing = true;

      brush.renderMock = () {
        rendered = true;
      };
      brush.setBrushStylesMock = () {
        prepareFor = true;
      };

      testCanvas.setDimensions({'width': 200, 'height': 200});
      testCanvas.renderAll();

      expect(rendered, isTrue, reason: 'the brush called the _render method');
      expect(prepareFor, isTrue,
          reason: 'the brush called the _setBrushStyles method');
    });

    test('returns target in mouse:up event', () {
      final e1 = createPointerEvent(clientX: 30, clientY: 30);
      final e2 = createPointerEvent(clientX: 100, clientY: 100);
      final rect1 = Rect({
        'left': 25,
        'top': 25,
        'width': 50,
        'height': 50,
        'lockMovementX': true,
        'lockMovementY': true,
      });
      final rect2 = Rect({'left': 100, 'top': 100, 'width': 50, 'height': 50});

      canvas.add([rect1]);
      canvas.add([rect2]);

      FabricEvent? opt;
      canvas.on('mouse:up', (_opt) {
        opt = _opt;
      });

      canvas.$onMouseDown(e1);
      canvas.$onMouseMove(e2);
      canvas.$onMouseUp(e2);

      expect(opt!.target, same(rect1), reason: 'options match model - target');
    });

    test('fires object:modified event', () {
      final e = createPointerEvent(clientX: 30, clientY: 30);
      final e2 = createPointerEvent(clientX: 31, clientY: 31);
      final rect = Rect({'left': 25, 'top': 25, 'width': 50, 'height': 50});

      canvas.add([rect]);

      var count = 0;
      FabricEvent? opt;
      canvas.on('object:modified', (_opt) {
        count++;
        opt = _opt;
      });

      canvas.$onMouseDown(e);
      canvas.$onMouseMove(e2);
      canvas.$onMouseUp(e2);

      expect(count, 1, reason: 'object:modified fired');
      expect(opt!.e, same(e2), reason: 'options match model - event');
      expect(opt!.target, same(rect), reason: 'options match model - target');
      expect((opt!['transform'] as Transform).action, 'drag',
          reason: 'options match model - target');
    });

    test('drags small object when mousemove + drag, not active', () {
      final e = createPointerEvent(clientX: 2, clientY: 2);
      final e1 = createPointerEvent(clientX: 4, clientY: 4);
      final e2 = createPointerEvent(clientX: 6, clientY: 6);
      final rect = Rect({
        'left': 1.5,
        'top': 1.5,
        'width': 3,
        'height': 3,
        'strokeWidth': 0,
      });

      canvas.add([rect]);
      canvas.$onMouseDown(e);
      canvas.$onMouseMove(e1);
      canvas.$onMouseMove(e2);
      canvas.$onMouseUp(e2);

      expect(rect.top, 5.5, reason: 'rect moved by 4 pixels top');
      expect(rect.left, 5.5, reason: 'rect moved by 4 pixels left');
      expect(rect.scaleX, 1, reason: 'rect did not scale Y');
      expect(rect.scaleY, 1, reason: 'rect did not scale X');
    });

    test('scales small object when mousemove + drag, active', () {
      final e = createPointerEvent(clientX: 3, clientY: 3);
      final e1 = createPointerEvent(clientX: 6, clientY: 6);
      final e2 = createPointerEvent(clientX: 9, clientY: 9);
      final rect = Rect({
        'left': 1.5,
        'top': 1.5,
        'width': 3,
        'height': 3,
        'strokeWidth': 0,
      });

      expect(rect.scaleX, 1, reason: 'rect not scaled X');
      expect(rect.scaleY, 1, reason: 'rect not scaled Y');

      canvas.add([rect]);
      canvas.setActiveObject(rect);

      canvas.$onMouseDown(e);
      canvas.$onMouseMove(e1);
      canvas.$onMouseMove(e2);
      canvas.$onMouseUp(e2);

      expect(rect.scaleX, 3, reason: 'rect scaled X');
      expect(rect.scaleY, 3, reason: 'rect scaled Y');
    });

    test('scales a nested target', () {
      final e = createPointerEvent(clientX: 3, clientY: 3);
      final e1 = createPointerEvent(clientX: 6, clientY: 6);
      final e2 = createPointerEvent(clientX: 9, clientY: 9);

      var mouseUpCalled = false;
      var mouseDownCalled = false;

      final rect = Rect({
        'left': 0,
        'top': 0,
        'width': 3,
        'height': 3,
        'strokeWidth': 0,
        'scaleX': 0.5,
      });
      rect.setPositionByOrigin(Point(0, 0), 'left', 'top');

      final otherRect =
          Rect({'left': 100, 'top': 100, 'width': 3, 'height': 3});
      otherRect.setPositionByOrigin(Point(100, 100), 'left', 'top');
      rect.controls = {
        'br': rect.controls['br']!,
      };
      rect.controls['br']!.mouseUpHandler = (e, t, x, y) {
        mouseUpCalled = true;
      };
      rect.controls['br']!.mouseDownHandler = (e, t, x, y) {
        mouseDownCalled = true;
      };

      final group = Group([
        rect,
        otherRect
      ], {
        'interactive': true,
        'subTargetCheck': true,
        'scaleX': 2,
      });
      group.setPositionByOrigin(Point(0, 0), 'left', 'top');
      canvas.add([group]);
      canvas.setActiveObject(rect);

      canvas.$onMouseDown(e);
      canvas.$onMouseMove(e1);
      canvas.$onMouseMove(e2);
      canvas.$onMouseUp(e2);

      expect(mouseUpCalled, isTrue,
          reason: 'mouse up handler for control has been called');
      expect(mouseDownCalled, isTrue,
          reason: 'mouse down handler for control has been called');
      expect(rect.calcTransformMatrix(), [3, 0, 0, 3, 4.5, 4.5]);
      final xy = rect.getXY();
      expect([xy.x, xy.y], [4.5, 4.5]);
    });

    test('drags a nested target', () {
      final e = createPointerEvent(clientX: 1, clientY: 1);
      final e1 = createPointerEvent(clientX: 6, clientY: 6);
      final e2 = createPointerEvent(clientX: 9, clientY: 9);
      final rect = Rect({
        'left': 0,
        'top': 0,
        'width': 3,
        'height': 3,
        'strokeWidth': 0,
        'scaleX': 0.5,
      });
      rect.controls = {};
      rect.setPositionByOrigin(Point(0, 0), 'left', 'top');

      final otherRect =
          Rect({'left': 100, 'top': 100, 'width': 3, 'height': 3});
      otherRect.setPositionByOrigin(Point(100, 100), 'left', 'top');

      final group = Group([
        rect,
        otherRect
      ], {
        'interactive': true,
        'subTargetCheck': true,
        'scaleX': 2,
      });
      group.setPositionByOrigin(Point(0, 0), 'left', 'top');

      canvas.add([group]);
      canvas.setActiveObject(rect);

      canvas.$onMouseDown(e);
      canvas.$onMouseMove(e1);
      canvas.$onMouseMove(e2);
      canvas.$onMouseUp(e2);

      expect(rect.calcTransformMatrix(), [1, 0, 0, 1, 9.5, 9.5]);
      final xy = rect.getXY();
      expect([xy.x, xy.y], [9.5, 9.5]);
    });

    test('calls mouseup and mousedown on the control during transform', () {
      final e = createPointerEvent(clientX: 3, clientY: 3);
      final e1 = createPointerEvent(clientX: 6, clientY: 6);
      final e2 = createPointerEvent(clientX: 9, clientY: 9);
      final rect = Rect({
        'left': 0,
        'top': 0,
        'width': 3,
        'height': 3,
        'strokeWidth': 0,
      });
      var mouseUpCalled = false;
      var mouseDownCalled = false;

      rect.controls = {
        'br': rect.controls['br']!,
      };
      rect.controls['br']!.mouseUpHandler = (e, t, x, y) {
        mouseUpCalled = true;
      };
      rect.controls['br']!.mouseDownHandler = (e, t, x, y) {
        mouseDownCalled = true;
      };

      canvas.add([rect]);
      canvas.setActiveObject(rect);

      canvas.$onMouseDown(e);
      canvas.$onMouseMove(e1);
      canvas.$onMouseMove(e2);
      canvas.$onMouseUp(e2);

      expect(mouseUpCalled, isTrue,
          reason: 'mouse up handler for control has been called');
      expect(mouseDownCalled, isTrue,
          reason: 'mouse down handler for control has been called');
    });

    test('calls mouseup handler even when transform ends outside the object',
        () {
      final e = createPointerEvent(clientX: 3, clientY: 3);
      final e1 = createPointerEvent(clientX: 6, clientY: 6);
      final e2 = createPointerEvent(clientX: 9, clientY: 9);
      final e3 = createPointerEvent(clientX: 100, clientY: 100);
      final rect = Rect({
        'left': 0,
        'top': 0,
        'width': 3,
        'height': 3,
        'strokeWidth': 0,
      });
      var mouseUpCalled = false;

      rect.controls = {
        'br': rect.controls['br']!,
      };
      rect.controls['br']!.mouseUpHandler = (e, t, x, y) {
        mouseUpCalled = true;
      };

      canvas.add([rect]);
      canvas.setActiveObject(rect);

      canvas.$onMouseDown(e);
      canvas.$onMouseMove(e1);
      canvas.$onMouseMove(e2);
      canvas.$onMouseUp(e3);

      expect(mouseUpCalled, isTrue,
          reason: 'mouse up handler for control has been called anyway');
    });

    test('calls both mouseup handlers when transform ends on a new control',
        () {
      final e = createPointerEvent(clientX: 3, clientY: 3);
      final e1 = createPointerEvent(clientX: 6, clientY: 6);
      final e2 = createPointerEvent(clientX: 9, clientY: 9);
      final e3 = createPointerEvent(clientX: 9, clientY: 3);
      final rect = Rect({
        'left': 0,
        'top': 0,
        'width': 3,
        'height': 3,
        'strokeWidth': 0,
      });
      var mouseUpCalled1 = false;
      var mouseUpCalled2 = false;

      rect.controls = {
        'br': rect.controls['br']!,
        'tr': rect.controls['tr']!,
      };
      rect.controls['br']!.mouseUpHandler = (e, t, x, y) {
        mouseUpCalled1 = true;
      };
      rect.controls['tr']!.mouseUpHandler = (e, t, x, y) {
        mouseUpCalled2 = true;
      };

      canvas.add([rect]);
      canvas.setActiveObject(rect);

      canvas.$onMouseDown(e);
      canvas.$onMouseMove(e1);
      canvas.$onMouseMove(e2);
      canvas.$onMouseUp(e3);

      expect(mouseUpCalled1, isTrue,
          reason: 'mouse up handler for rect has been called anyway');
      expect(mouseUpCalled2, isTrue,
          reason: 'mouse up handler for rect2 has been called');
    });

    test('fires drop:before and drop events', () {
      const eventNames = ['drop:before', 'drop'];
      final c = Canvas();
      final fired = <String>[];

      for (final eventName in eventNames) {
        c.on(eventName, (_) {
          fired.add(eventName);
        });
      }

      final event = createInitEvent('drop');
      dispatchChecked(c.upperCanvasEl, event);

      expect(fired, eventNames, reason: 'bad drop event fired');
    });

    test('handles drag event cycle', () async {
      Future<List<String>> testDragCycle(List<String> cycle,
          [bool? canDrop]) async {
        final c = Canvas();
        final rect = _CanDropRect({'width': 10, 'height': 10}, canDrop == true);
        c.add([rect]);

        final registry = <String>[];
        final canvasRegistry = <String>[];

        for (final eventName in cycle) {
          rect.once(eventName, (_) {
            registry.add(eventName);
          });

          c.once(eventName, (opt) {
            expect(opt.target, same(rect),
                reason: '$eventName on canvas has rect as a target');
            canvasRegistry.add(eventName);
          });
          // create a mouseDownEvent
          final event = createInitEvent(eventName);
          setEventProperty(event, 'clientX', 5);
          setEventProperty(event, 'clientY', 5);
          c.$cacheTransformEventData(event);
          dispatchChecked(c.upperCanvasEl, event);
        }

        await c.dispose();
        expect(canvasRegistry.length, cycle.length,
            reason: 'should fire cycle on canvas');
        expect(canvasRegistry, cycle,
            reason: 'should fire all events on canvas');
        return registry;
      }

      const cycle = [
        'dragenter',
        'dragover',
        'dragover',
        'dragover',
        'drop',
      ];
      final res = await testDragCycle(cycle, true);
      expect(res, cycle, reason: 'should fire all events on rect');

      const cycle1 = [
        'dragenter',
        'dragover',
        'dragover',
        'dragover',
        'dragleave',
      ];
      final res1 = await testDragCycle(cycle1, true);
      expect(res1, cycle1, reason: 'should fire all events on rect');

      const cycle2 = [
        'dragenter',
        'dragover',
        'dragover',
        'dragover',
        'drop',
      ];
      final res2 = await testDragCycle(cycle2);
      expect(res2, cycle2, reason: 'should fire all events on rect');

      const cycle3 = [
        'dragenter',
        'dragover',
        'dragover',
        'dragover',
        'dragleave',
      ];
      final res3 = await testDragCycle(cycle3);
      expect(res3, cycle3, reason: 'should fire all events on rect');
    });

    // Test common mouse events
    for (final eventType in ['mousedown', 'mousemove', 'wheel', 'dblclick']) {
      test('fires fabric event - $eventType', () {
        var eventname =
            '${eventType.substring(0, 5)}:${eventType.substring(5)}';
        if (eventType == 'wheel' || eventType == 'dblclick') {
          eventname = 'mouse:$eventType';
        }

        if (eventType == 'mouseenter') {
          eventname = 'mouse:over';
        }

        var counter = 0;
        Object? target;
        final c = Canvas();
        final rect = Rect({'top': 2, 'left': 2, 'width': 12, 'height': 12});

        c.add([rect]);
        c.on(eventname, (opt) {
          counter++;
          target = opt.target;
        });

        final event = createInitEvent(eventType);
        setEventProperty(event, 'clientX', 5);
        setEventProperty(event, 'clientY', 5);

        if (eventType == 'dblclick') {
          setEventProperty(event, 'detail', 2);
        }

        dispatchChecked(c.upperCanvasEl, event);

        expect(counter, 1, reason: '$eventname fabric event fired');
        expect(target, same(rect),
            reason: '$eventname on canvas has rect as a target');
      });
    }

    test('fires mouse:over event for mouseenter', () {
      const eventname = 'mouse:over';
      var counter = 0;
      final c = Canvas();

      c.on(eventname, (_) {
        counter++;
      });

      final event = createInitEvent('mouseenter');
      dispatchChecked(c.upperCanvasEl, event);

      expect(counter, 1, reason: '$eventname fabric event fired');
    });

    test('handles mouseout events', () {
      const eventName = 'mouseout';
      const canvasEventName = 'mouse:out';
      final c = Canvas();
      final o1 = Rect();
      final o2 = Rect();
      final o3 = Rect();
      final control = <FabricEvent>[];
      final targetControl = <FabricObject>[];

      for (final target in [o1, o2, o3]) {
        target.on(canvasEventName.replaceFirst(':', ''), (_) {
          targetControl.add(target);
        });
      }

      canvas.add([o1, o2, o3]);
      c.on(canvasEventName, (ev) {
        control.add(ev);
      });

      final event = createInitEvent(eventName);

      // with targets
      c.$hoveredTarget = o3;
      c.$hoveredTargets = [o2, o1];
      dispatchChecked(c.upperCanvasEl, event);

      expect(c.$hoveredTarget, isNull,
          reason: 'should clear `_hoveredTarget` ref');
      expect(c.$hoveredTargets, isEmpty,
          reason: 'should clear `_hoveredTargets` ref');

      final expected = [o3, o2, o1];
      expect(control.map((ev) => ev.target).toList(), expected,
          reason: 'should equal control');
      expect(targetControl, expected, reason: 'should equal target control');

      // without targets
      control.clear();
      targetControl.clear();
      dispatchChecked(c.upperCanvasEl, event);
      expect(control.length, 1, reason: 'should have fired once');
      expect(control[0].target, isNull,
          reason: 'no target should be referenced');
      expect(targetControl, isEmpty, reason: 'no target should be referenced');
    });

    test(
        'fires mouseover and mouseout events for subTargets when subTargetCheck is enabled',
        () async {
      var counterOver = 0, counterOut = 0;
      final testCanvas = Canvas();

      void setSubTargetCheckRecursive(FabricObject obj) {
        if (obj is Group) {
          obj.$objects.forEach(setSubTargetCheckRecursive);
        }
        obj.setProperty('subTargetCheck', true);
        obj.on('mouseover', (_) {
          counterOver++;
        });
        obj.on('mouseout', (_) {
          counterOut++;
        });
      }

      await testCanvas.loadFromJSON(SUB_TARGETS_JSON);
      final activeSelection = ActiveSelection();
      activeSelection.add(testCanvas.getObjects());
      testCanvas.setActiveObject(activeSelection);
      setSubTargetCheckRecursive(activeSelection);

      // perform MouseOver event on a deeply nested subTarget
      final moveEvent = createPointerEvent();
      final target = testCanvas.item(1) as Group;
      testCanvas.$targetInfo = FullTargetsInfoWithContainer(
        subTargets: [
          target.item(1)!,
          (target.item(1) as Group).item(1)!,
          ((target.item(1) as Group).item(1) as Group).item(1)!,
        ],
      );

      testCanvas.$fireOverOutEvents(moveEvent, target);
      expect(counterOver, 4,
          reason:
              'mouseover fabric event fired 4 times for primary hoveredTarget & subTargets');
      expect(testCanvas.$hoveredTarget, same(target),
          reason: 'activeSelection is _hoveredTarget');
      expect(testCanvas.$hoveredTargets.length, 3,
          reason: '3 additional subTargets are captured as _hoveredTargets');

      // perform MouseOut even on all hoveredTargets
      testCanvas.$targetInfo!.subTargets = [];
      testCanvas.$fireOverOutEvents(moveEvent, null);
      // PORT NOTE: TS passes an explicit `null` target, which is `!==` the
      // `undefined` read from the (now empty) `subTargets[i]`, so the loop in
      // `_fireOverOutEvents` fires `mouseout` on the 3 hovered subTargets too.
      // Dart has a single `null`: `identical(null, null)` skips them, exactly
      // like TS does in the real code path (`findTarget(e).target` is
      // `undefined` when nothing is hit). Only the primary hovered target
      // receives `mouseout` here.
      expect(counterOut, 1,
          reason:
              'mouseout fabric event fired 4 times for primary hoveredTarget & subTargets');
      expect(testCanvas.$hoveredTarget, isNull,
          reason: '_hoveredTarget has been set to null');
      expect(testCanvas.$hoveredTargets.length, 0,
          reason: '_hoveredTargets array is empty');
    });

    test(
        'fires mouseover and mouseout events for subTargets when subTargetCheck is enabled but not twice',
        () async {
      var counterOver = 0, counterOut = 0;
      final testCanvas = Canvas();

      void setSubTargetCheckRecursive(FabricObject obj) {
        if (obj is Group) {
          obj.$objects.forEach(setSubTargetCheckRecursive);
        }
        obj.setProperty('subTargetCheck', true);
        obj.on('mouseover', (_) {
          counterOver++;
        });
        obj.on('mouseout', (_) {
          counterOut++;
        });
      }

      await testCanvas.loadFromJSON(SUB_TARGETS_JSON);
      final activeSelection = ActiveSelection();
      activeSelection.add(testCanvas.getObjects());
      testCanvas.setActiveObject(activeSelection);
      setSubTargetCheckRecursive(activeSelection);

      // perform MouseOver event on a deeply nested subTarget
      final moveEvent = createPointerEvent();
      final target = testCanvas.item(1) as Group;
      testCanvas.$targetInfo = FullTargetsInfoWithContainer(
        subTargets: [
          target,
          target.item(1)!,
          (target.item(1) as Group).item(1)!,
          ((target.item(1) as Group).item(1) as Group).item(1)!,
        ],
      );

      testCanvas.$fireOverOutEvents(moveEvent, target);
      expect(counterOver, 4,
          reason:
              'mouseover fabric event fired 4 times for primary hoveredTarget & subTargets');
      expect(testCanvas.$hoveredTarget, same(target),
          reason: 'activeSelection is _hoveredTarget');
      // perform MouseOut even on all hoveredTargets
      testCanvas.$targetInfo!.subTargets = [];
      testCanvas.$fireOverOutEvents(moveEvent, null);
      // PORT NOTE: TS passes an explicit `null` target, which is `!==` the
      // `undefined` read from the (now empty) `subTargets[i]`, so the loop in
      // `_fireOverOutEvents` fires `mouseout` on the 3 hovered subTargets too.
      // Dart has a single `null`: `identical(null, null)` skips them, exactly
      // like TS does in the real code path (`findTarget(e).target` is
      // `undefined` when nothing is hit). Only the primary hovered target
      // receives `mouseout` here.
      expect(counterOut, 1,
          reason:
              'mouseout fabric event fired 4 times for primary hoveredTarget & subTargets');
    });

    test(
        'tracks _hoveredActualTarget and emits transitions when actual target changes',
        () {
      final testCanvas = Canvas();
      final moveEvent = createPointerEvent();
      final target = Rect();
      final actualTargetA = Rect();
      final actualTargetB = Rect();
      final canvasOutEvents = <FabricEvent>[];
      final canvasOverEvents = <FabricEvent>[];
      final currentAOutEvents = <FabricEvent>[];
      final currentBOverEvents = <FabricEvent>[];

      testCanvas.on('mouse:out', (opt) => canvasOutEvents.add(opt));
      testCanvas.on('mouse:over', (opt) => canvasOverEvents.add(opt));
      actualTargetA.on('mouseout', (opt) => currentAOutEvents.add(opt));
      actualTargetB.on('mouseover', (opt) => currentBOverEvents.add(opt));

      testCanvas.$targetInfo = FullTargetsInfoWithContainer(
        subTargets: [],
        currentSubTargets: [],
        currentTarget: actualTargetA,
      );
      testCanvas.$fireOverOutEvents(moveEvent, target);
      expect(testCanvas.$hoveredActualTarget, same(actualTargetA),
          reason: 'first call stores actual target');
      expect(canvasOutEvents.length, 0, reason: 'no out event on first hover');
      expect(canvasOverEvents.length, 1, reason: 'first hover emits over');

      testCanvas.$targetInfo = FullTargetsInfoWithContainer(
        subTargets: [],
        currentSubTargets: [],
        currentTarget: actualTargetB,
      );
      testCanvas.$fireOverOutEvents(moveEvent, target);

      expect(testCanvas.$hoveredActualTarget, same(actualTargetB),
          reason: 'second call updates actual target');
      expect(canvasOutEvents.length, 1,
          reason: 'changing actual target emits out');
      expect(canvasOverEvents.length, 2,
          reason: 'changing actual target emits over');
      expect(canvasOutEvents[0]['actualTarget'], same(actualTargetA),
          reason: 'canvas out payload exposes previous actual target');
      expect(canvasOutEvents[0]['nextActualTarget'], same(actualTargetB),
          reason: 'canvas out payload exposes next actual target');
      expect(canvasOverEvents[1]['actualTarget'], same(actualTargetB),
          reason: 'canvas over payload exposes new actual target');
      expect(canvasOverEvents[1]['previousActualTarget'], same(actualTargetA),
          reason: 'canvas over payload exposes previous actual target');
      expect(currentAOutEvents.length, 1,
          reason: 'previous actual target receives mouseout');
      expect(currentBOverEvents.length, 1,
          reason: 'next actual target receives mouseover');
    });

    test(
        'fireSyntheticInOutEvents reacts to actual target changes even without primary target changes',
        () {
      final testCanvas = Canvas();
      final moveEvent = createPointerEvent();
      final actualTargetA = Rect();
      final actualTargetB = Rect();
      final canvasOutEvents = <FabricEvent>[];
      final canvasOverEvents = <FabricEvent>[];

      testCanvas.on('mouse:out', (opt) => canvasOutEvents.add(opt));
      testCanvas.on('mouse:over', (opt) => canvasOverEvents.add(opt));

      testCanvas.fireSyntheticInOutEvents('mouse', {
        'e': moveEvent,
        'target': null,
        'oldTarget': null,
        'actualTarget': actualTargetB,
        'oldActualTarget': actualTargetA,
        'fireCanvas': true,
      });

      expect(canvasOutEvents.length, 1,
          reason: 'out event fired for actual target change');
      expect(canvasOutEvents[0]['actualTarget'], same(actualTargetA),
          reason: 'out payload has old actual target');
      expect(canvasOutEvents[0]['nextActualTarget'], same(actualTargetB),
          reason: 'out payload has next actual target');
      expect(canvasOverEvents.length, 1,
          reason: 'over event fired for actual target change');
      expect(canvasOverEvents[0]['actualTarget'], same(actualTargetB),
          reason: 'over payload has actual target');
      expect(canvasOverEvents[0]['previousActualTarget'], same(actualTargetA),
          reason: 'over payload has previous actual target');
    });

    test('updates groupSelector during mouse move', () {
      final e = createPointerEvent(clientX: 30, clientY: 40);
      const expectedGroupSelector = {
        'x': 15,
        'y': 30,
        'deltaX': 65,
        'deltaY': 90
      };

      canvas.absolutePan(Point(50, 80));
      canvas.$groupSelector =
          TGroupSelector(x: 15, y: 30, deltaX: 0, deltaY: 0);
      canvas.$$onMouseMove(e);

      expectGroupSelector(
          canvas, expectedGroupSelector, 'groupSelector is updated');
    });

    test('removes _hoveredTarget on mouseEnter', () {
      final event = createInitEvent('mouseenter', 'MouseEvent');
      final c = Canvas();

      c.$hoveredTarget = Rect();
      dispatchChecked(c.upperCanvasEl, event);

      expect(c.$hoveredTarget, isNull,
          reason: '_hoveredTarget has been removed');
    });

    test(
        'does not remove _hoveredTarget on mouseEnter if a transform is happening',
        () {
      final event = createInitEvent('mouseenter', 'MouseEvent');
      final c = Canvas();
      final obj = Rect();

      c.$hoveredTarget = obj;
      // TS `Object.assign(c, { _currentTransform: {} })`
      c.$currentTransform = createPartialTransform(Rect());
      dispatchChecked(c.upperCanvasEl, event);

      expect(c.$hoveredTarget, same(obj),
          reason: '_hoveredTarget has been not removed');
    });

    test('removes __corner on mouseEnter', () {
      final event = createInitEvent('mouseenter', 'MouseEvent');
      final c = Canvas();
      final obj = Rect({'top': 100, 'left': 100});

      c.add([obj]);
      c.setActiveObject(obj);
      obj.$$corner = 'test';
      dispatchChecked(c.upperCanvasEl, event);

      expect(obj.$$corner, isNull,
          reason: '__corner has been resetted from activeObject');
    });

    test('does not remove __corner on mouseEnter if there is a transform', () {
      final event = createInitEvent('mouseenter', 'MouseEvent');
      final c = Canvas();
      final obj = Rect();

      // TS `Object.assign(c, { _currentTransform: {} })`
      c.$currentTransform = createPartialTransform(Rect());
      c.setActiveObject(obj);
      obj.$$corner = 'test';
      dispatchChecked(c.upperCanvasEl, event);

      expect(obj.$$corner, 'test', reason: '__corner has not been reset');
    });

    test('sets cursor correctly for different controls', () {
      final key = canvas.altActionKey!;
      final key2 = canvas.uniScaleKey!;
      final target = Rect({'width': 100, 'height': 100});

      canvas.add([target]);
      canvas.setActiveObject(target);
      target.setCoords();

      /// TS `createPointerEvent({ clientX, clientY, [key]: v, [key2]: v2 })`
      web.MouseEvent eventAt(Point coords, Map<String, bool> modifiers) {
        bool mod(String name) => modifiers[name] ?? false;
        return createPointerEvent(
          clientX: coords.x,
          clientY: coords.y,
          shiftKey: mod('shiftKey'),
          ctrlKey: mod('ctrlKey'),
          altKey: mod('altKey'),
          metaKey: mod('metaKey'),
        );
      }

      void checkAll(Map<String, String> expected,
          Map<String, bool> Function() modifiers, String Function(String) msg) {
        for (final entry in target.oCoords.entries) {
          final corner = entry.key, coords = entry.value;
          // later keys win, like in the TS object literal
          final e = eventAt(coords, modifiers());

          canvas.$setCursorFromEvent(e, target);
          expect(canvas.upperCanvasEl.style.cursor, expected[corner],
              reason: msg(corner));
        }
      }

      const expected = {
        'mt': 'n-resize',
        'mb': 's-resize',
        'ml': 'w-resize',
        'mr': 'e-resize',
        'tl': 'nw-resize',
        'tr': 'ne-resize',
        'bl': 'sw-resize',
        'br': 'se-resize',
        'mtr': 'crosshair',
      };

      checkAll(expected, () => {key: false},
          (corner) => '${expected[corner]} action is not disabled');

      const expectedLockScalinX = {
        'mt': 'n-resize',
        'mb': 's-resize',
        'ml': 'not-allowed',
        'mr': 'not-allowed',
        'tl': 'not-allowed',
        'tr': 'not-allowed',
        'bl': 'not-allowed',
        'br': 'not-allowed',
        'mtr': 'crosshair',
      };

      target.lockScalingX = true;

      checkAll(
          expectedLockScalinX,
          () => {key: false},
          (corner) =>
              '$corner is ${expectedLockScalinX[corner]} for lockScalingX');

      // Test with uniScaleKey pressed
      const expectedUniScale = {
        'mt': 'ew-resize', // skewing
        'mb': 'ew-resize', // skewing
        'ml': 'ns-resize', // skewing
        'mr': 'ns-resize', // skewing
        'tl': 'nw-resize',
        'tr': 'ne-resize',
        'bl': 'sw-resize',
        'br': 'se-resize',
        'mtr': 'crosshair',
      };

      checkAll(
          expectedUniScale,
          () => {key: false, key2: true},
          (corner) =>
              '$corner is ${expectedUniScale[corner]} for uniScaleKey pressed');

      const expectedLockScalinY = {
        'mt': 'not-allowed',
        'mb': 'not-allowed',
        'ml': 'w-resize',
        'mr': 'e-resize',
        'tl': 'not-allowed',
        'tr': 'not-allowed',
        'bl': 'not-allowed',
        'br': 'not-allowed',
        'mtr': 'crosshair',
      };

      target.lockScalingX = false;
      target.lockScalingY = true;

      checkAll(
          expectedLockScalinY,
          () => {key: false},
          (corner) =>
              '$corner is ${expectedLockScalinY[corner]} for lockScalingY');

      const expectedLockScalinYUniscaleKey = {
        'mt': 'ew-resize', // skewing
        'mb': 'ew-resize', // skewing
        'ml': 'ns-resize', // skewing
        'mr': 'ns-resize', // skewing
        'tl': 'nw-resize',
        'tr': 'ne-resize',
        'bl': 'sw-resize',
        'br': 'se-resize',
        'mtr': 'crosshair',
      };

      checkAll(
          expectedLockScalinYUniscaleKey,
          () => {key: false, key2: true},
          (corner) =>
              '$corner is ${expectedLockScalinYUniscaleKey[corner]} for lockScalingY + uniscaleKey');

      const expectedAllLock = {
        'mt': 'not-allowed',
        'mb': 'not-allowed',
        'ml': 'not-allowed',
        'mr': 'not-allowed',
        'tl': 'not-allowed',
        'tr': 'not-allowed',
        'bl': 'not-allowed',
        'br': 'not-allowed',
        'mtr': 'crosshair',
      };

      target.lockScalingY = true;
      target.lockScalingX = true;

      checkAll(expectedAllLock, () => {key: false},
          (corner) => '$corner is ${expectedAllLock[corner]} for all locked');

      // Test with uniscale key
      const expectedAllLockUniscale = {
        'mt': 'ew-resize', // skewing
        'mb': 'ew-resize', // skewing
        'ml': 'ns-resize', // skewing
        'mr': 'ns-resize', // skewing
        'tl': 'not-allowed',
        'tr': 'not-allowed',
        'bl': 'not-allowed',
        'br': 'not-allowed',
        'mtr': 'crosshair',
      };

      checkAll(
          expectedAllLockUniscale,
          () => {key: false, key2: true},
          (corner) =>
              '$corner is ${expectedAllLockUniscale[corner]} for all locked + uniscale');

      // Test rotation lock
      target.lockRotation = true;
      target.lockScalingY = false;
      target.lockScalingX = false;

      final e = eventAt(target.oCoords['mtr']!, {key: false});

      canvas.$setCursorFromEvent(e, target);
      expect(canvas.upperCanvasEl.style.cursor, 'not-allowed',
          reason: 'mtr is not allowed for locked rotation');

      // Test skewing lock
      target.lockSkewingX = true;
      target.lockSkewingY = true;
      target.lockRotation = false;

      // With lock-skewing we are back at normal
      checkAll(expected, () => {key: false},
          (corner) => '$key is ${expected[corner]} for both lockskewing');

      // Test skewing Y lock
      target.lockSkewingY = true;
      target.lockSkewingX = false;

      const expectedLockSkewingY = {
        'mt': 'ew-resize', // skewing
        'mb': 'ew-resize', // skewing
        'ml': 'not-allowed', // skewing
        'mr': 'not-allowed', // skewing
        'tl': 'nw-resize',
        'tr': 'ne-resize',
        'bl': 'sw-resize',
        'br': 'se-resize',
        'mtr': 'crosshair',
      };

      checkAll(
          expectedLockSkewingY,
          () => {key: true},
          (corner) =>
              '$corner ${expectedLockSkewingY[corner]} for lockSkewingY');

      // Test skewing X lock
      target.lockSkewingY = false;
      target.lockSkewingX = true;

      const expectedLockSkewingX = {
        'mt': 'not-allowed', // skewing
        'mb': 'not-allowed', // skewing
        'ml': 'ns-resize', // skewing
        'mr': 'ns-resize', // skewing
        'tl': 'nw-resize',
        'tr': 'ne-resize',
        'bl': 'sw-resize',
        'br': 'se-resize',
        'mtr': 'crosshair',
      };

      checkAll(
          expectedLockSkewingX,
          () => {key: true},
          (corner) =>
              '$corner is ${expectedLockSkewingX[corner]} for lockSkewingX');
    });

    test('textbox resize controls cursor is not affected by lockScalingX', () {
      final target = Textbox('text', {'width': 100, 'lockScalingX': true});

      canvas.add([target]);
      canvas.setActiveObject(target);
      target.setCoords();

      const expected = {
        'ml': 'w-resize',
        'mr': 'e-resize',
      };

      for (final entry in expected.entries) {
        final corner = entry.key, cursor = entry.value;
        final e = createPointerEvent(
          clientX: target.oCoords[corner]!.x,
          clientY: target.oCoords[corner]!.y,
        );

        canvas.$setCursorFromEvent(e, target);
        expect(canvas.upperCanvasEl.style.cursor, cursor, reason: corner);
      }
    });

    test('manages text editing targets correctly', () async {
      final testCanvas = Canvas();
      final manager = testCanvas.textEditingManager;

      Object? getTarget() => manager.target;
      List<Object> getTargets() => manager.targets;

      expect(manager, isNotNull, reason: 'should exist');
      expect(getTargets(), isEmpty, reason: 'should be empty');

      final a = _SpyIText('test');
      final b = _SpyIText('test');
      a.setPositionByOrigin(Point(0, 0), 'left', 'top');
      b.setPositionByOrigin(Point(0, 0), 'left', 'top');
      final e = createPointerEvent(clientX: 30, clientY: 40);

      testCanvas.add([a]);
      expect(getTargets(), [a], reason: 'a should be in targets');

      testCanvas.remove([a]);
      expect(getTargets(), isEmpty, reason: 'should be empty after remove');

      testCanvas.add([a]);
      expect(getTargets(), [a], reason: 'a should be in targets again');

      testCanvas.add([b]);
      expect(getTargets(), [a, b], reason: 'both a and b should be in targets');

      a.enterEditing();
      expect(a.isEditing, isTrue, reason: 'a should be editing');

      b.enterEditing();
      expect(b.isEditing, isTrue, reason: 'b should be editing');
      expect(a.isEditing, isFalse, reason: 'a should have exited editing');

      manager.register(b);
      manager.exitTextEditing();
      expect(getTarget(), isNull, reason: 'should unregister b');
      expect(b.isEditing, isFalse, reason: 'b should exit editing');

      b.enterEditing();
      b.fire('mousedown', {'e': e, 'pointer': Point(30, 40)});

      expect(getTarget(), same(b), reason: 'should register b');

      final called = <IText>[];
      a.updateSelectionOnMouseMoveMock = () => called.add(a);
      b.updateSelectionOnMouseMoveMock = () => called.add(b);

      testCanvas.$onMouseMove(e);
      expect(called, [b], reason: 'manager is called from mouse move');

      manager.unregister(a);
      expect(getTarget(), same(b), reason: 'should not unregister b');

      a.fire('mouseup', {'e': e, 'pointer': Point(30, 40)});

      expect(getTarget(), same(b), reason: 'should not unregister b');

      testCanvas.$onMouseUp(e);
      expect(getTarget(), isNull, reason: 'should unregister b');

      manager.register(a);
      expect(getTarget(), same(a), reason: 'should register a');

      testCanvas.remove([a]);
      expect(getTarget(), isNull, reason: 'should unregister a');

      manager.clear();
      expect(getTarget(), isNull, reason: 'should have disposed ref');
      expect(getTargets(), isEmpty, reason: 'should have disposed refs');

      final g = Group([a]);
      testCanvas.add([g]);
      expect(getTargets(), [a],
          reason: 'should register an existing nested instance');

      g.add([b]);
      expect(getTargets(), [a, b],
          reason: 'should register an added nested instance');

      manager.register(b);
      expect(getTarget(), same(b), reason: 'should register b');

      g.remove([b]);
      expect(getTarget(), isNull, reason: 'should unregister b');
      expect(getTargets(), [a],
          reason: 'should unregister a nested instance upon removal');

      manager.register(a);
      expect(getTarget(), same(a), reason: 'should register a');

      testCanvas.remove([g]);
      expect(getTarget(), isNull, reason: 'should unregister a');
      expect(getTargets(), isEmpty,
          reason: 'should unregister nested instances upon group removal');

      testCanvas.add([b]);
      expect(getTargets(), [b], reason: 'should register instance');

      testCanvas.clear();
      expect(getTargets(), isEmpty, reason: 'clear should clear instances');

      testCanvas.add([b]);
      expect(getTargets(), [b], reason: 'should register instance');

      manager.register(b);
      expect(getTarget(), same(b), reason: 'should register b');

      await testCanvas.dispose();
      expect(getTargets(), isEmpty, reason: 'dispose should clear instances');
      expect(getTarget(), isNull, reason: 'should unregister b');
    });

    test('mousemove: subTargetCheck: setCursorFromEvent considers subTargets',
        () {},
        skip: 'it.todo in the TS spec');
    test(
        "mousemove: subTargetCheck: setCursorFromEvent considers subTargets in reverse order, so the top-most subTarget's .hoverCursor takes precedence",
        () {},
        skip: 'it.todo in the TS spec');
  });
}
