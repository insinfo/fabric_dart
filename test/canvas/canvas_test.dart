// Port of fabric.js `src/canvas/Canvas.spec.ts`.
//
// Like in jsdom, the canvases are not attached to the document (unless a
// test does it), so `getBoundingClientRect` is empty: offsets are 0 and no
// css scaling applies.
@TestOn('browser')
library;

import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/canvas/dom_managers/static_canvas_dom_manager.dart';
import 'package:fabric_dart/src/canvas/selectable_canvas.dart';
import 'package:fabric_dart/src/class_registry.dart';
import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/env/index.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/circle.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:fabric_dart/src/util/internals/console.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/utils.dart';
import 'canvas_fixtures.dart';

/// Served by the test runner next to this test (`test/fixtures`).
final String TEST_IMAGE =
    Uri.base.resolve('../fixtures/test_image.gif').toString();

/// TS reassigns `rect.onSelect` / `rect.onDeselect` per instance.
class _HookRect extends Rect {
  _HookRect([super.options]);

  bool Function()? onSelectHook;
  bool Function()? onDeselectHook;

  @override
  bool onSelect([Map<String, dynamic>? options]) =>
      onSelectHook != null ? onSelectHook!() : super.onSelect(options);

  @override
  bool onDeselect([Map<String, dynamic>? options]) =>
      onDeselectHook != null ? onDeselectHook!() : super.onDeselect(options);
}

/// TS `class UpperMock` (records the values assigned to `ctx`).
class _UpperMock extends CanvasItem {
  _UpperMock(this.calls)
      : super(
          el: web.document.createElement('canvas') as web.HTMLCanvasElement,
          ctx: null,
        );

  final List<Object?> calls;

  @override
  web.CanvasRenderingContext2D? get ctx => null;

  @override
  set ctx(web.CanvasRenderingContext2D? value) => calls.add(value);
}

final FabricClassEntry _originalActiveSelection =
    classRegistry.getClass('ActiveSelection');

/// Replaces `evt.preventDefault` with a counter (TS `vi.fn()`).
List<int> _spyPreventDefault(web.Event evt) {
  final calls = <int>[0];
  (evt as JSObject).setProperty('preventDefault'.toJS, (() => calls[0]++).toJS);
  return calls;
}

web.TouchEvent _touchEvent(
  String type,
  web.EventTarget target, {
  bool withTouches = true,
}) {
  final touch = web.Touch(web.TouchInit(
    clientX: 10,
    clientY: 0,
    identifier: 1,
    target: target,
  ));
  return web.TouchEvent(
    type,
    web.TouchEventInit(
      touches: (withTouches ? [touch] : <web.Touch>[]).toJS,
      changedTouches: [touch].toJS,
    ),
  );
}

void main() {
  group('Canvas', () {
    late Canvas canvas;
    late web.HTMLCanvasElement upperCanvasEl;
    late web.HTMLCanvasElement lowerCanvasEl;

    setUp(() {
      canvas = Canvas(null, {
        'enableRetinaScaling': false,
        'width': 600,
        'height': 600,
      });
      upperCanvasEl = canvas.upperCanvasEl;
      lowerCanvasEl = canvas.lowerCanvasEl!;
    });

    tearDown(() async {
      config.restoreDefaults();
      classRegistry.setClass(
          _originalActiveSelection, ActiveSelection.classType);
      await canvas.dispose();
    });

    group('touchStart', () {
      test(
          'will prevent default to not allow dom scrolling on canvas touch drag',
          () {
        final canvas = Canvas(null, {'allowTouchScrolling': false});
        final evt = _touchEvent('touchstart', canvas.upperCanvasEl);
        final preventDefault = _spyPreventDefault(evt);
        canvas.$onTouchStart(evt);
        expect(preventDefault[0], greaterThan(0));
      });

      test(
          'will not prevent default when allowTouchScrolling is true and there is no action',
          () {
        final canvas = Canvas(null, {'allowTouchScrolling': true});
        final evt = _touchEvent('touchstart', canvas.upperCanvasEl);
        final preventDefault = _spyPreventDefault(evt);
        canvas.$onTouchStart(evt);
        expect(preventDefault[0], 0);
      });

      test(
          'will prevent default when allowTouchScrolling is true but we are drawing',
          () {
        final canvas = Canvas(null, {
          'allowTouchScrolling': true,
          'isDrawingMode': true,
        });
        final evt = _touchEvent('touchstart', canvas.upperCanvasEl);
        final preventDefault = _spyPreventDefault(evt);
        canvas.$onTouchStart(evt);
        expect(preventDefault[0], greaterThan(0));
      });

      test(
          'will prevent default when allowTouchScrolling is true and we are dragging an object',
          () {
        final canvas = Canvas(null, {'allowTouchScrolling': true});
        final rect = Rect({
          'width': 2000,
          'height': 2000,
          'left': -500,
          'top': -500,
        });
        canvas.add([rect]);
        canvas.setActiveObject(rect);
        final evt = _touchEvent('touchstart', canvas.upperCanvasEl);
        final preventDefault = _spyPreventDefault(evt);
        canvas.$onTouchStart(evt);
        expect(preventDefault[0], greaterThan(0));
      });

      test(
          'will NOT prevent default when allowTouchScrolling is true and we just lost selection',
          () {
        final canvas = Canvas(null, {'allowTouchScrolling': true});
        final rect = Rect({
          'width': 200,
          'height': 200,
          'left': 1000,
          'top': 1000,
        });
        canvas.add([rect]);
        canvas.setActiveObject(rect);
        final evt = _touchEvent('touchstart', canvas.upperCanvasEl);
        final preventDefault = _spyPreventDefault(evt);
        canvas.$onTouchStart(evt);
        expect(preventDefault[0], 0);
      });

      test('dispose after _onTouchStart', () {
        final canvas = Canvas(null, {
          'allowTouchScrolling': true,
          'isDrawingMode': true,
        });
        final evtStart = _touchEvent('touchstart', canvas.upperCanvasEl);
        canvas.$onTouchStart(evtStart);
        final evtEnd =
            _touchEvent('touchend', canvas.upperCanvasEl, withTouches: false);
        canvas.$onTouchEnd(evtEnd);
        // PORT NOTE: TS spies `clearTimeout`; here the pending `Timer` must
        // be active before and cancelled by `dispose`.
        final timer = canvas.$willAddMouseDown;
        expect(timer, isNotNull);
        expect(timer!.isActive, isTrue);
        canvas.dispose();
        expect(timer.isActive, isFalse);
      });
    });

    group('handleMultiSelection', () {
      test('Selecting shapes containing text does not trigger the exit event',
          () {
        final canvas = Canvas();
        final rect = Rect({'left': 100, 'width': 100, 'height': 100});
        final iText = IText('itext');
        canvas.add([rect, iText]);
        var exitMock = 0;
        iText.on('editing:exited', (_) => exitMock++);

        final firstClick =
            web.MouseEvent('click', web.MouseEventInit(clientX: 0, clientY: 0));
        canvas.$onMouseDown(firstClick);
        canvas.$onMouseUp(firstClick);
        final secondClick = web.MouseEvent('click',
            web.MouseEventInit(shiftKey: true, clientX: 100, clientY: 0));
        canvas.$onMouseDown(secondClick);
        canvas.$onMouseUp(secondClick);

        expect(exitMock, 0);
      });
    });

    test('prevents multiple canvas initialization', () {
      final newCanvas = Canvas();
      expect(newCanvas.lowerCanvasEl, isNotNull);
      expect(() => Canvas(newCanvas.lowerCanvasEl), throwsA(anything));
    });

    test('initializes with element existing in the dom', () {
      final doc = getFabricDocument();
      final wrapper = doc.createElement('div');
      final canvasEl = doc.createElement('canvas');
      wrapper.appendChild(canvasEl);
      doc.body!.appendChild(wrapper);
      final newCanvas = Canvas(canvasEl);
      expect(wrapper.firstChild, same(newCanvas.elements.container),
          reason: 'replaced canvas el in dom');
      expect(newCanvas.elements.container.firstChild,
          same(newCanvas.elements.lower.el),
          reason: 'appended canvas el to container');
      expect(newCanvas.elements.container.lastChild,
          same(newCanvas.elements.upper.el),
          reason: 'appended upper canvas el to container');
      wrapper.remove();
    });

    test('has expected initial properties', () {
      expect(canvas.hasProperty('backgroundColor'), isTrue);
      expect(canvas.includeDefaultValues, isTrue);
    });

    test('implements getObjects method', () {
      expect(canvas.getObjects, isA<Function>());
      expect(canvas.getObjects(), isEmpty,
          reason: 'should return empty array for `getObjects` when empty');
      expect(canvas.getObjects().length, 0,
          reason: 'should have a 0 length when empty');
    });

    test('implements getElement method', () {
      expect(canvas.getElement, isA<Function>());
      expect(canvas.getElement(), same(lowerCanvasEl),
          reason: 'should return a proper element');
    });

    test('implements item method', () {
      final rect = makeRect();
      expect(canvas.item, isA<Function>());
      canvas.add([rect]);
      expect(canvas.item(0), same(rect), reason: 'should return proper item');
    });

    test('preserveObjectStacking property', () {
      expect(canvas.preserveObjectStacking, isA<bool>());
      expect(canvas.preserveObjectStacking, isTrue, reason: 'default is true');
    });

    test('uniformScaling property', () {
      expect(canvas.uniformScaling, isA<bool>());
      expect(canvas.uniformScaling, isTrue, reason: 'default is true');
    });

    test('uniScaleKey property', () {
      expect(canvas.uniScaleKey, isA<String>());
      expect(canvas.uniScaleKey, 'shiftKey', reason: 'default is shift');
    });

    test('centeredScaling property', () {
      expect(canvas.centeredScaling, isA<bool>());
      expect(canvas.centeredScaling, isFalse, reason: 'default is false');
    });

    test('centeredRotation property', () {
      expect(canvas.centeredRotation, isA<bool>());
      expect(canvas.centeredRotation, isFalse, reason: 'default is false');
    });

    test('centeredKey property', () {
      expect(canvas.centeredKey, isA<String>());
      expect(canvas.centeredKey, 'altKey', reason: 'default is alt');
    });

    test('altActionKey property', () {
      expect(canvas.altActionKey, isA<String>());
      expect(canvas.altActionKey, 'shiftKey', reason: 'default is shift');
    });

    test('selection property', () {
      expect(canvas.selection, isA<bool>());
      expect(canvas.selection, isTrue, reason: 'default is true');
    });

    test('initializes DOM elements correctly', () {
      expect(canvas.lowerCanvasEl!.getAttribute('data-fabric'), 'main',
          reason: 'el should be marked by canvas init');
      expect(canvas.upperCanvasEl.getAttribute('data-fabric'), 'top',
          reason: 'el should be marked by canvas init');
      expect(canvas.wrapperEl.getAttribute('data-fabric'), 'wrapper',
          reason: 'el should be marked by canvas init');
    });

    test('implements renderTop method', () {
      expect(canvas.renderTop, isA<Function>());
    });

    test('implements _chooseObjectsToRender method', () {
      expect(canvas.$chooseObjectsToRender, isA<Function>());
      canvas.preserveObjectStacking = false;
      final rect = makeRect(), rect2 = makeRect(), rect3 = makeRect();
      canvas.add([rect]);
      canvas.add([rect2]);
      canvas.add([rect3]);

      var objs = canvas.$chooseObjectsToRender();
      expect(objs[0], same(rect));
      expect(objs[1], same(rect2));
      expect(objs[2], same(rect3));

      canvas.setActiveObject(rect);
      objs = canvas.$chooseObjectsToRender();
      expect(objs[0], same(rect2));
      expect(objs[1], same(rect3));
      expect(objs[2], same(rect));

      canvas.setActiveObject(rect2);
      canvas.preserveObjectStacking = true;
      objs = canvas.$chooseObjectsToRender();
      expect(objs[0], same(rect));
      expect(objs[1], same(rect2));
      expect(objs[2], same(rect3));
    });

    test('implements calcOffset method', () {
      expect(canvas.calcOffset, isA<Function>(),
          reason: 'should respond to `calcOffset`');
      final offset = canvas.calcOffset();
      expect({'left': offset.left, 'top': offset.top}, {'left': 0, 'top': 0},
          reason: 'should return offset');
    });

    test('implements add method', () {
      final rect1 = makeRect(),
          rect2 = makeRect(),
          rect3 = makeRect(),
          rect4 = makeRect();

      expect(canvas.add, isA<Function>());
      expect(canvas.add([rect1]), 1,
          reason: 'should return the new length of objects array');
      expect(canvas.item(0), same(rect1));

      canvas.add([rect2, rect3, rect4]);
      expect(canvas.getObjects().length, 4,
          reason: 'should support multiple arguments');

      expect(canvas.item(1), same(rect2));
      expect(canvas.item(2), same(rect3));
      expect(canvas.item(3), same(rect4));
    });

    test('implements insertAt method', () {
      final rect1 = makeRect(), rect2 = makeRect();
      canvas.add([rect1, rect2]);
      expect(canvas.insertAt, isA<Function>(),
          reason: 'should respond to `insertAt` method');
      final rect = makeRect();
      canvas.insertAt(1, [rect]);
      expect(canvas.item(1), same(rect));
      canvas.insertAt(2, [rect]);
      expect(canvas.item(2), same(rect));
    });

    test('implements remove method', () {
      final rect1 = makeRect(),
          rect2 = makeRect(),
          rect3 = makeRect(),
          rect4 = makeRect();

      canvas.add([rect1, rect2, rect3, rect4]);

      expect(canvas.remove, isA<Function>());
      expect(canvas.remove([rect1])[0], same(rect1),
          reason: 'should return the object removed');
      expect(canvas.item(0), same(rect2), reason: 'should be second object');

      canvas.remove([rect2, rect3]);
      expect(canvas.item(0), same(rect4));

      canvas.remove([rect4]);
      expect(canvas.isEmpty(), isTrue, reason: 'canvas should be empty');
    });

    test('clears hovered target when removed', () {
      final rect1 = makeRect();
      canvas.add([rect1]);
      canvas.$hoveredTarget = rect1;
      canvas.remove([rect1]);
      expect(canvas.$hoveredTarget, isNull,
          reason: 'reference to hovered target should be removed');
    });

    test('fires before:selection:cleared only when removing active objects',
        () {
      var isFired = false;
      canvas.on('before:selection:cleared', (_) => isFired = true);

      canvas.add([Rect()]);
      canvas.remove([canvas.item(0)!]);

      expect(isFired, isFalse,
          reason:
              'removing inactive object shouldnt fire "before:selection:cleared"');

      canvas.add([Rect()]);
      canvas.setActiveObject(canvas.item(0)!);
      canvas.remove([canvas.item(0)!]);

      expect(isFired, isTrue,
          reason:
              'removing active object should fire "before:selection:cleared"');
    });

    test('provides deselected objects in before:selection:cleared event', () {
      List<dynamic> deselected = [];
      canvas.on('before:selection:cleared',
          (options) => deselected = options.deselected as List);

      final rect = Rect();
      canvas.add([rect]);
      canvas.setActiveObject(rect);
      canvas.discardActiveObject();

      expect(deselected.length, 1,
          reason: 'options.deselected was the removed object');
      expect(deselected[0], same(rect),
          reason: 'options.deselected was the removed object');

      final rect1 = Rect();
      final rect2 = Rect();
      canvas.add([rect1, rect2]);

      final activeSelection = ActiveSelection();
      activeSelection.add([rect1, rect2]);
      canvas.setActiveObject(activeSelection);
      canvas.discardActiveObject();

      expect(deselected.length, 1,
          reason: 'options.deselected was the removed object');
      expect(deselected[0], same(activeSelection),
          reason: 'removing an activeSelection pass that as a target');
    });

    test('fires selection:cleared only when removing active objects', () {
      var isFired = false;
      canvas.on('selection:cleared', (_) => isFired = true);

      canvas.add([Rect()]);
      canvas.remove([canvas.item(0)!]);

      expect(isFired, isFalse,
          reason: 'removing inactive object shouldnt fire "selection:cleared"');

      canvas.add([Rect()]);
      canvas.setActiveObject(canvas.item(0)!);
      canvas.remove([canvas.item(0)!]);

      expect(isFired, isTrue,
          reason: 'removing active object should fire "selection:cleared"');
      canvas.off('selection:cleared');
    });

    test('creating active selection fires selection:created event', () {
      var isFired = false;
      final rect1 = Rect();
      final rect2 = Rect();
      canvas.add([rect1, rect2]);
      canvas.on('selection:created', (_) => isFired = true);

      initActiveSelection(canvas, rect1, rect2, 'selection-order');

      expect(canvas.$hoveredTarget, same(canvas.getActiveObject()),
          reason: 'the created selection is also hovered');
      expect(isFired, isTrue, reason: 'selection:created fired');

      canvas.off('selection:created');
      canvas.clear();
    });

    test('creating active selection fires selected event on new objects', () {
      var isFired = false;
      final rect1 = Rect();
      final rect2 = Rect();
      canvas.add([rect1, rect2]);
      rect2.on('selected', (_) => isFired = true);

      initActiveSelection(canvas, rect1, rect2, 'selection-order');

      final activeSelection = canvas.getActiveObjects();
      expect(isFired, isTrue, reason: 'selected fired on rect2');
      expect(activeSelection[0], same(rect1), reason: 'first rec1');
      expect(activeSelection[1], same(rect2), reason: 'then rect2');

      canvas.clear();
    });

    test('starts multiselection with correct order (default)', () {
      final rect1 = Rect();
      final rect2 = Rect();
      canvas.add([rect1, rect2]);

      initActiveSelection(canvas, rect2, rect1, 'selection-order');

      final activeSelection = canvas.getActiveObjects();
      expect(activeSelection[0], same(rect2), reason: 'first rect2');
      expect(activeSelection[1], same(rect1), reason: 'then rect1');
    });

    test('starts multiselection with canvas stacking order', () {
      final rect1 = Rect();
      final rect2 = Rect();
      canvas.add([rect1, rect2]);

      initActiveSelection(canvas, rect2, rect1, 'canvas-stacking');

      final activeSelection = canvas.getActiveObjects();
      expect(activeSelection[0], same(rect1), reason: 'first rect1');
      expect(activeSelection[1], same(rect2), reason: 'then rect2');
    });

    test('fires selection:updated when updating active selection', () {
      var isFired = false;
      final rect1 = Rect();
      final rect2 = Rect();
      final rect3 = Rect();
      canvas.add([rect1, rect2, rect3]);
      canvas.on('selection:updated', (_) => isFired = true);

      updateActiveSelection(canvas, [rect1, rect2], rect3, 'selection-order');

      expect(isFired, isTrue, reason: 'selection:updated fired');
      expect(canvas.$hoveredTarget, same(canvas.getActiveObject()),
          reason: 'hovered target is updated');
    });

    test('fires deselected event when removing object from active selection',
        () {
      var isFired = false;
      final rect1 = Rect({'width': 10, 'height': 10});
      final rect2 = Rect({'width': 10, 'height': 10});
      canvas.add([rect1, rect2]);
      rect2.on('deselected', (_) => isFired = true);

      updateActiveSelection(canvas, [rect1, rect2], rect2, 'selection-order');

      expect(isFired, isTrue, reason: 'deselected on rect2 fired');
    });

    test('fires selected event when adding object to active selection', () {
      var isFired = false;
      final rect1 = Rect();
      final rect2 = Rect();
      final rect3 = Rect();
      canvas.add([rect1, rect2, rect3]);
      rect3.on('selected', (_) => isFired = true);

      updateActiveSelection(canvas, [rect1, rect2], rect3, 'selection-order');

      expect(isFired, isTrue, reason: 'selected on rect3 fired');
    });

    test('respects order of objects in continuing multiselection', () {
      final rect1 = Rect();
      final rect2 = Rect();
      final rect3 = Rect();
      canvas.add([rect1, rect2, rect3]);

      void assertObjectsInOrder(List<FabricObject> init, FabricObject added) {
        updateActiveSelection(canvas, init, added, 'canvas-stacking');
        expect(canvas.getActiveObjects(),
            orderedEquals([same(rect1), same(rect2), same(rect3)]),
            reason: 'updated selection while preserving canvas stacking order');
        canvas.discardActiveObject();

        updateActiveSelection(canvas, init, added, 'selection-order');
        expect(canvas.getActiveObjects(),
            orderedEquals([...init, added].map(same)),
            reason: 'updated selection while preserving click order');
        canvas.discardActiveObject();
      }

      void assertObjectsInOrderOnCanvas(
          List<FabricObject> init, FabricObject added) {
        expect(canvas.getObjects(),
            orderedEquals([same(rect1), same(rect2), same(rect3)]));
        assertObjectsInOrder(init, added);
        expect(canvas.getObjects(),
            orderedEquals([same(rect1), same(rect2), same(rect3)]));
      }

      assertObjectsInOrderOnCanvas([rect1, rect2], rect3);
      assertObjectsInOrderOnCanvas([rect1, rect3], rect2);
      assertObjectsInOrderOnCanvas([rect2, rect3], rect1);

      canvas.remove([rect2, rect3]);
      final group = Group([
        rect2,
        rect3
      ], {
        'subTargetCheck': true,
        'interactive': true,
      });
      canvas.add([group]);

      void assertNestedObjectsInOrder(
          List<FabricObject> init, FabricObject added) {
        expect(canvas.getObjects(), orderedEquals([same(rect1), same(group)]));
        expect(group.getObjects(), orderedEquals([same(rect2), same(rect3)]));
        assertObjectsInOrder(init, added);
        expect(canvas.getObjects(), orderedEquals([same(rect1), same(group)]));
        expect(group.getObjects(), orderedEquals([same(rect2), same(rect3)]));
      }

      assertNestedObjectsInOrder([rect1, rect2], rect3);
      assertNestedObjectsInOrder([rect1, rect3], rect2);
      assertNestedObjectsInOrder([rect2, rect3], rect1);

      canvas.remove([rect1]);
      group.insertAt(0, [rect1]);
      group.remove([rect3]);
      canvas.add([rect3]);

      void assertNestedObjectsInOrder2(
          List<FabricObject> init, FabricObject added) {
        expect(canvas.getObjects(), orderedEquals([same(group), same(rect3)]));
        expect(group.getObjects(), orderedEquals([same(rect1), same(rect2)]));
        assertObjectsInOrder(init, added);
        expect(canvas.getObjects(), orderedEquals([same(group), same(rect3)]));
        expect(group.getObjects(), orderedEquals([same(rect1), same(rect2)]));
      }

      assertNestedObjectsInOrder2([rect1, rect2], rect3);
      assertNestedObjectsInOrder2([rect1, rect3], rect2);
      assertNestedObjectsInOrder2([rect2, rect3], rect1);
    });

    test('toggles selected objects in multiselection', () {
      final rect1 = Rect();
      final rect2 = Rect();
      final rect3 = Rect();
      var isFired = false;
      rect2.on('deselected', (_) => isFired = true);
      canvas.add([rect1, rect2, rect3]);

      updateActiveSelection(
          canvas, [rect1, rect2, rect3], rect2, 'selection-order');

      expect(
          canvas.getActiveObjects(), orderedEquals([same(rect1), same(rect3)]),
          reason: 'rect2 was deselected');
      expect(isFired, isTrue, reason: 'fired deselected');
    });

    test('toggles nested target when clicking inside active selection', () {
      final rect1 = Rect({'width': 10, 'height': 10});
      final rect2 = Rect({'width': 10, 'height': 10});
      final rect3 = Rect({'width': 10, 'height': 10});
      var isFired = false;
      rect3.on('deselected', (_) => isFired = true);
      canvas.add([rect1, rect2, rect3]);

      updateActiveSelection(
          canvas, [rect1, rect2, rect3], null, 'selection-order');

      expect(
          canvas.getActiveObjects(), orderedEquals([same(rect1), same(rect2)]),
          reason: 'rect3 was deselected');
      expect(isFired, isTrue, reason: 'fired deselected');
    });

    test('does nothing when clicking active selection area', () {
      final rect1 = Rect({'left': 10, 'width': 10, 'height': 10});
      final rect2 = Rect({'left': -10, 'width': 5, 'height': 5});
      final rect3 = Rect({'top': 10, 'width': 10, 'height': 10});
      canvas.add([rect1, rect2, rect3]);

      updateActiveSelection(
          canvas, [rect1, rect2, rect3], null, 'selection-order');

      expect(canvas.getActiveObjects(),
          orderedEquals([same(rect1), same(rect2), same(rect3)]),
          reason: 'nothing happened');
      expect(
          identical(canvas.getActiveObject(), canvas.getActiveObject()), isTrue,
          reason: 'still selected');
    });

    test('selects target behind active selection when using selection key', () {
      final rect1 = Rect({'left': 15, 'top': 5, 'width': 10, 'height': 10});
      final rect2 = Rect({'width': 10, 'height': 10, 'left': 5, 'top': 5});
      final rect3 = Rect({'top': 15, 'left': 5, 'width': 10, 'height': 10});
      canvas.add([rect1, rect2, rect3]);

      initActiveSelection(canvas, rect1, rect3);

      expect(
          identical(canvas.getActiveObject(), canvas.getActiveObject()), isTrue,
          reason: 'selected');
      expect(
          canvas.getActiveObjects(), orderedEquals([same(rect1), same(rect3)]),
          reason: 'created');

      canvas.$onMouseDown(
          createPointerEvent(clientX: 7, clientY: 7, shiftKey: true));

      expect(canvas.getActiveObjects(),
          orderedEquals([same(rect1), same(rect2), same(rect3)]),
          reason: 'added from behind active selection');
      expect(
          identical(canvas.getActiveObject(), canvas.getActiveObject()), isTrue,
          reason: 'still selected');
      // release document listeners
      canvas.$onMouseUp(
          createPointerEvent(clientX: 7, clientY: 7, type: 'mouseup'));
    });

    test('fires deselected event when changing active object', () {
      var isFired = false;
      final rect1 = Rect();
      final rect2 = Rect();
      rect1.on('deselected', (_) => isFired = true);

      canvas.setActiveObject(rect1);
      canvas.setActiveObject(rect2);

      expect(isFired, isTrue,
          reason: 'switching active group fires deselected');
    });

    test('fires selected event for each object when group selecting', () {
      var fired = 0;
      final rect1 = Rect({'width': 10, 'height': 10});
      final rect2 = Rect({'width': 10, 'height': 10});
      final rect3 = Rect({'width': 10, 'height': 10});
      rect1.on('selected', (_) => fired++);
      rect2.on('selected', (_) => fired++);
      rect3.on('selected', (_) => fired++);
      canvas.add([rect1, rect2, rect3]);

      setGroupSelector(canvas, x: 1, y: 1, deltaX: 5, deltaY: 5);
      canvas.$onMouseUp(createPointerEvent(target: canvas.upperCanvasEl));

      expect(fired, 3, reason: 'event fired for each of 3 rects');
    });

    test('fires selection:created when multiple objects are selected', () {
      var isFired = false;
      final rect1 = Rect({'width': 10, 'height': 10});
      final rect2 = Rect({'width': 10, 'height': 10});
      final rect3 = Rect({'width': 10, 'height': 10});
      canvas.on('selection:created', (_) => isFired = true);
      canvas.add([rect1, rect2, rect3]);

      setGroupSelector(canvas, x: 1, y: 1, deltaX: 5, deltaY: 5);
      canvas.$onMouseUp(createPointerEvent(target: canvas.upperCanvasEl));

      expect(isFired, isTrue, reason: 'selection created fired');
      expect(canvas.getActiveObject()!.constructorType, 'ActiveSelection',
          reason: 'an active selection is created');
      expect(canvas.getActiveObjects()[0], same(rect1),
          reason: 'rect1 is first object');
      expect(canvas.getActiveObjects()[1], same(rect2),
          reason: 'rect2 is second object');
      expect(canvas.getActiveObjects()[2], same(rect3),
          reason: 'rect3 is third object');
      expect(canvas.getActiveObjects().length, 3,
          reason: 'contains exactly 3 objects');
    });

    test('fires selection:created when a single object is selected', () {
      var isFired = false;
      final rect1 = Rect({'width': 10, 'height': 10});
      canvas.on('selection:created', (_) => isFired = true);
      canvas.add([rect1]);

      setGroupSelector(canvas, x: 1, y: 1, deltaX: 5, deltaY: 5);
      canvas.$onMouseUp(createPointerEvent(target: canvas.upperCanvasEl));

      expect(isFired, isTrue, reason: 'selection:created fired');
      expect(canvas.getActiveObject(), same(rect1),
          reason: 'rect1 is set as activeObject');
    });

    test('collects topmost object when no dragging occurs', () {
      final rect1 = Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0});
      final rect2 = Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0});
      final rect3 = Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0});
      canvas.add([rect1, rect2, rect3]);

      setGroupSelector(canvas, x: 1, y: 1, deltaX: 0, deltaY: 0);

      expect(canvas.handleSelection(web.MouseEvent('mouseup')), isTrue,
          reason: 'selection occurred');
      expect(canvas.getActiveObjects().length, 1,
          reason: 'a rect that contains all objects collects them all');
      expect(canvas.getActiveObjects()[0], same(rect3),
          reason: 'rect3 is collected');
    });

    test('does not collect objects with onSelect returning true', () {
      final rect1 = _HookRect({'width': 10, 'height': 10, 'top': 2, 'left': 2});
      rect1.onSelectHook = () => true;
      final rect2 = Rect({'width': 10, 'height': 10, 'top': 2, 'left': 2});
      canvas.add([rect1, rect2]);

      setGroupSelector(canvas, x: 1, y: 1, deltaX: 20, deltaY: 20);

      expect(canvas.handleSelection(web.MouseEvent('mouseup')), isTrue,
          reason: 'selection occurred');
      expect(canvas.getActiveObjects().length, 1,
          reason:
              'objects are in the same position buy only one gets selected');
      expect(canvas.getActiveObjects()[0], same(rect2),
          reason: 'contains rect2 but not rect 1');
    });

    test('does not call onSelect on objects that are not intersected', () {
      final rect1 = _HookRect({'width': 10, 'height': 10, 'top': 5, 'left': 5});
      final rect2 =
          _HookRect({'width': 10, 'height': 10, 'top': 5, 'left': 15});
      var onSelectRect1CallCount = 0;
      var onSelectRect2CallCount = 0;

      rect1.onSelectHook = () {
        onSelectRect1CallCount++;
        return false;
      };
      rect2.onSelectHook = () {
        onSelectRect2CallCount++;
        return false;
      };
      canvas.add([rect1, rect2]);

      // Intersects none
      setGroupSelector(canvas, x: 25, y: 25, deltaX: 1, deltaY: 1);
      expect(canvas.handleSelection(web.MouseEvent('mouseup')), isTrue,
          reason: 'selection occurred');
      final onSelectCalls = onSelectRect1CallCount + onSelectRect2CallCount;
      expect(onSelectCalls, 0,
          reason: 'none of the onSelect methods was called');

      // Intersects one
      setGroupSelector(canvas, x: 0, y: 0, deltaX: 5, deltaY: 5);
      expect(canvas.handleSelection(web.MouseEvent('mouseup')), isTrue,
          reason: 'selection occurred');
      expect(canvas.getActiveObject(), same(rect1),
          reason: 'rect1 was selected');
      expect(onSelectRect1CallCount, 1,
          reason: 'rect1 onSelect was called while setting active object');
      expect(onSelectRect2CallCount, 0,
          reason: 'rect2 onSelect was not called');

      // Intersects both
      setGroupSelector(canvas, x: 0, y: 0, deltaX: 15, deltaY: 5);
      expect(canvas.handleSelection(web.MouseEvent('mouseup')), isTrue,
          reason: 'selection occurred');
      expect(
          canvas.getActiveObjects(), orderedEquals([same(rect1), same(rect2)]),
          reason: 'rect1 selected');
      expect(onSelectRect1CallCount, 2,
          reason:
              'rect1 onSelect was called once when collectiong it and once when selecting it');
      expect(onSelectRect2CallCount, 1, reason: 'rect2 onSelect was called');
    });

    test('returns false from handleMultiSelection when onSelect returns true',
        () {
      final rect = _HookRect();
      final rect2 = Rect();
      rect.onSelectHook = () => true;
      canvas.$activeObject = rect2;
      final event = createPointerEvent(shiftKey: true);
      final returned = canvas.handleMultiSelection(event, rect);

      expect(returned, isFalse,
          reason: 'if onSelect returns true, shouldGroup return false');
    });

    test(
        'returns true from handleMultiSelection when onSelect returns false and selectionKey is true',
        () {
      final rect = _HookRect();
      final rect2 = Rect();
      rect.onSelectHook = () => false;
      canvas.$activeObject = rect2;
      final event = createPointerEvent(shiftKey: true);
      final returned = canvas.handleMultiSelection(event, rect);
      expect(returned, isTrue,
          reason: 'if onSelect returns false, shouldGroup return true');
    });

    test('returns false from handleMultiSelection when selectionKey is false',
        () {
      final rect = _HookRect();
      final rect2 = Rect();
      rect.onSelectHook = () => false;
      canvas.$activeObject = rect2;
      final event = createPointerEvent(shiftKey: false);
      final returned = canvas.handleMultiSelection(event, rect);
      expect(returned, isFalse, reason: 'shouldGroup return false');
    });

    test('fires multiple events from _fireSelectionEvents', () {
      var rect1Deselected = false;
      var rect3Selected = false;
      final rect1 = Rect();
      final rect2 = Rect();
      final rect3 = Rect();
      final activeSelection = ActiveSelection();
      activeSelection.add([rect1, rect2]);
      canvas.setActiveObject(activeSelection);
      rect1.on('deselected', (_) => rect1Deselected = true);
      rect3.on('selected', (_) => rect3Selected = true);
      final currentObjects = canvas.getActiveObjects();
      activeSelection.remove([rect1]);
      activeSelection.add([rect3]);
      canvas.$fireSelectionEvents(currentObjects, web.MouseEvent('mousedown'));
      expect(rect3Selected, isTrue, reason: 'rect 3 selected');
      expect(rect1Deselected, isTrue, reason: 'rect 1 deselected');
    });

    test('implements getContext method', () {
      expect(canvas.getContext, isA<Function>());
    });

    test('implements clearContext method', () {
      expect(canvas.clearContext, isA<Function>());
      canvas.clearContext(canvas.getContext());
    });

    test('implements clear method and empties the canvas', () {
      expect(canvas.clear, isA<Function>());
      canvas.clear();
      expect(canvas.getObjects().length, 0);
    });

    test('implements renderAll method', () {
      expect(canvas.renderAll, isA<Function>());
    });

    test('implements _drawSelection method', () {
      expect(canvas.$drawSelection, isA<Function>());
    });

    test('finds target objects correctly with findTarget', () {
      expect(canvas.findTarget, isA<Function>());
      final rect = makeRect({'left': 0, 'top': 0});
      canvas.add([rect]);

      final target = canvas
          .findTarget(createPointerEvent(
              clientX: 5, clientY: 5, target: canvas.upperCanvasEl))
          .target;
      expect(target, same(rect), reason: 'Should return the rect');

      final target2 = canvas
          .findTarget(createPointerEvent(
              clientX: 30, clientY: 30, target: canvas.upperCanvasEl))
          .target;
      expect(target2, isNull, reason: 'Should not find target');

      canvas.remove([rect]);
    });

    test('implements toCanvasElement method that clears the contextTop', () {
      final canvas = Canvas();
      final mockSetCtx = <Object?>[];
      canvas.elements.$upper = _UpperMock(mockSetCtx);

      canvas.toCanvasElement();
      expect(mockSetCtx, contains(null));
      expect(mockSetCtx.length, 2);
    });

    test('restores the canvas state when toCanvasElement throws', () {
      final canvas = Canvas(null, {'width': 200, 'height': 100});
      final contextTop = canvas.contextTop;
      final vpt = canvas.viewportTransform;
      final error = FabricError('render failed');
      canvas.on('after:render', (_) {
        // PORT NOTE: `contextTop` is a non-null getter in Dart, the upper
        // item's `ctx` is what TS reads as `undefined`.
        if (canvas.elements.upper.ctx == null) {
          throw error;
        }
      });

      expect(() => canvas.toCanvasElement(2), throwsA(same(error)));
      expect(canvas.contextTop, same(contextTop));
      expect(canvas.width, 200);
      expect(canvas.height, 100);
      expect(canvas.viewportTransform, same(vpt));
      expect(canvas.skipControlsDrawing, isFalse);
      canvas.contextTopDirty = true;
      expect(() => canvas.renderAll(), returnsNormally);
    });

    test('implements toDataURL method that returns valid data URL', () {
      expect(canvas.toDataURL, isA<Function>());
      final dataURL = canvas.toDataURL();
      // don't compare actual data url, as it is often browser-dependent
      expect(dataURL, isA<String>(), reason: 'is a string');
      expect(dataURL.substring(0, 21), 'data:image/png;base64',
          reason: 'starts with correct prefix');
    });

    test('implements getCenterPoint method that returns canvas center as Point',
        () {
      expect(canvas.getCenterPoint, isA<Function>());
      final center = canvas.getCenterPoint();
      expect(center.x, upperCanvasEl.width / 2,
          reason: 'center x is half width');
      expect(center.y, upperCanvasEl.height / 2,
          reason: 'center y is half height');
    });

    test('centers objects horizontally with centerObjectH', () {
      expect(canvas.centerObjectH, isA<Function>());
      final rect = makeRect({'left': 102, 'top': 202});
      canvas.add([rect]);
      canvas.centerObjectH(rect);
      expect(rect.getCenterPoint().x, upperCanvasEl.width / 2,
          reason:
              'object\'s "left" property should correspond to canvas element\'s center');
    });

    test('centers objects vertically with centerObjectV', () {
      expect(canvas.centerObjectV, isA<Function>());
      final rect = makeRect({'left': 102, 'top': 202});
      canvas.add([rect]);
      canvas.centerObjectV(rect);
      expect(rect.getCenterPoint().y, upperCanvasEl.height / 2,
          reason:
              'object\'s "top" property should correspond to canvas element\'s center');
    });

    test('centers objects with centerObject', () {
      expect(canvas.centerObject, isA<Function>());
      final rect = makeRect({'left': 102, 'top': 202});
      canvas.add([rect]);
      canvas.centerObject(rect);

      expect(rect.getCenterPoint().y, upperCanvasEl.height / 2,
          reason:
              'object\'s "top" property should correspond to canvas element\'s center');
      expect(rect.getCenterPoint().x, upperCanvasEl.width / 2,
          reason:
              'object\'s "left" property should correspond to canvas element\'s center');
    });

    test('serializes to JSON with toJSON', () {
      expect(canvas.toJSON, isA<Function>());
      expect(jsonEncode(canvas.toJSON()), jsonEncode(EMPTY_JSON));

      canvas.backgroundColor = '#ff5555';
      canvas.overlayColor = 'rgba(0,0,0,0.2)';
      expect(
        canvas.toJSON(),
        {
          'version': VERSION,
          'objects': [],
          'background': '#ff5555',
          'overlay': 'rgba(0,0,0,0.2)',
        },
        reason:
            '`background` and `overlayColor` value should be reflected in json',
      );

      canvas.add([makeRect()]);
      expect(canvas.toJSON(), RECT_JSON);
    });

    test('serializes to JSON with active selection', () {
      final rect = Rect({'width': 50, 'height': 50, 'left': 100, 'top': 100});
      final circle = Circle({'radius': 50, 'left': 50, 'top': 50});
      canvas.add([rect, circle]);
      final json = jsonEncode(canvas);

      final activeSelection = ActiveSelection();
      activeSelection.add([rect, circle]);
      canvas.setActiveObject(activeSelection);
      final jsonWithActiveGroup = jsonEncode(canvas);

      expect(json, jsonWithActiveGroup);
    });

    test('serializes to dataless JSON with toDatalessJSON', () {
      final path = Path('M 100 100 L 300 100 L 200 300 z', {
        'sourcePath': 'http://example.com/',
      });
      canvas.add([path]);
      expect(canvas.toDatalessJSON(), PATH_DATALESS_JSON);
    });

    test('converts to object with toObject', () {
      expect(canvas.toObject, isA<Function>());
      final expectedObject = {
        'version': VERSION,
        'objects': canvas.getObjects(),
      };
      expect(canvas.toObject(), expectedObject);

      final rect = makeRect();
      canvas.add([rect]);

      expect((canvas.toObject()['objects'] as List)[0]['type'],
          rect.constructorType);
    });

    test('includes clipPath in toObject when present', () {
      final clipPath = makeRect();
      final canvasWithClipPath = Canvas(null, {'clipPath': clipPath});
      final expectedObject = {
        'version': VERSION,
        'objects': canvasWithClipPath.getObjects(),
        'clipPath': {
          'type': 'Rect',
          'version': VERSION,
          'originX': 'center',
          'originY': 'center',
          'left': 0,
          'top': 0,
          'width': 10,
          'height': 10,
          'fill': 'rgb(0,0,0)',
          'stroke': null,
          'strokeWidth': 1,
          'strokeDashArray': null,
          'strokeLineCap': 'butt',
          'strokeDashOffset': 0,
          'strokeLineJoin': 'miter',
          'strokeMiterLimit': 4,
          'scaleX': 1,
          'scaleY': 1,
          'angle': 0,
          'flipX': false,
          'flipY': false,
          'opacity': 1,
          'shadow': null,
          'visible': true,
          'backgroundColor': '',
          'fillRule': 'nonzero',
          'paintFirst': 'fill',
          'globalCompositeOperation': 'source-over',
          'skewX': 0,
          'skewY': 0,
          'rx': 0,
          'ry': 0,
          'strokeUniform': false,
        },
      };

      expect(canvasWithClipPath.toObject, isA<Function>());
      expect(canvasWithClipPath.toObject(), expectedObject);

      final rect = makeRect();
      canvasWithClipPath.add([rect]);

      expect((canvasWithClipPath.toObject()['objects'] as List)[0]['type'],
          rect.constructorType);
    });

    test('converts to dataless object with toDatalessObject', () {
      expect(canvas.toDatalessObject, isA<Function>());
      final expectedObject = {
        'version': VERSION,
        'objects': canvas.getObjects(),
      };

      expect(canvas.toDatalessObject(), expectedObject);

      final rect = makeRect();
      canvas.add([rect]);

      expect((canvas.toObject()['objects'] as List)[0]['type'],
          rect.constructorType);
      // TODO (kangax): need to test this method with fabric.Path to ensure that path is not populated
    });

    test('checks if canvas is empty with isEmpty', () {
      expect(canvas.isEmpty, isA<Function>());
      expect(canvas.isEmpty(), isTrue);
      canvas.add([makeRect()]);
      expect(canvas.isEmpty(), isFalse);
    });

    void expectPathObject(FabricObject obj) {
      expect(obj.get('left'), 268);
      expect(obj.get('top'), 266);
      expect(obj.get('width'), 49.803999999999995);
      expect(obj.get('height'), 48.027);
      expect(obj.get('fill'), 'rgb(0,0,0)');
      expect(obj.get('stroke'), null);
      expect(obj.get('strokeWidth'), 1);
      expect(obj.get('scaleX'), 1);
      expect(obj.get('scaleY'), 1);
      expect(obj.get('angle'), 0);
      expect(obj.get('flipX'), false);
      expect(obj.get('flipY'), false);
      expect(obj.get('opacity'), 1);
    }

    test('loads from JSON string with loadFromJSON', () async {
      expect(canvas.loadFromJSON, isA<Function>());
      await canvas.loadFromJSON(PATH_JSON);

      final obj = canvas.item(0)!;

      expect(canvas.isEmpty(), isFalse, reason: 'canvas is not empty');
      expect(obj.constructorType, 'Path',
          reason: 'first object is a path object');
      expect(canvas.backgroundColor, '#ff5555',
          reason: 'backgroundColor is populated properly');
      expect(canvas.overlayColor, 'rgba(0,0,0,0.2)',
          reason: 'overlayColor is populated properly');

      expectPathObject(obj);
      expect((obj.get('path') as List).isNotEmpty, isTrue);
    });

    test('loads from JSON object with loadFromJSON', () async {
      await canvas.loadFromJSON(PATH_JSON);

      final obj = canvas.item(0)!;

      expect(canvas.isEmpty(), isFalse, reason: 'canvas is not empty');
      expect(obj.constructorType, 'Path',
          reason: 'first object is a path object');
      expect(canvas.backgroundColor, '#ff5555',
          reason: 'backgroundColor is populated properly');
      expect(canvas.overlayColor, 'rgba(0,0,0,0.2)',
          reason: 'overlayColor is populated properly');

      expectPathObject(obj);
      expect((obj.get('path') as List).isNotEmpty, isTrue);
    });

    test('loads from JSON string with loadFromJSON with images not existing',
        () async {
      expect(canvas.loadFromJSON, isA<Function>());
      await canvas.loadFromJSON(ERROR_IMAGE_JSON);

      final obj = canvas.item(0)!;

      expect(canvas.isEmpty(), isFalse, reason: 'canvas is not empty');
      expect(canvas.getObjects().length, 1);
      expect(obj.constructorType, 'Text',
          reason: 'first object is a Image object');
    });

    test(
        'loads from JSON string with loadFromJSON with images not existing passing reviver',
        () async {
      expect(canvas.loadFromJSON, isA<Function>());
      await canvas.loadFromJSON(
        ERROR_IMAGE_JSON,
        (Object? serializedObject, Object? instance, Object? error) async {
          if (error != null) {
            return FabricText('text-placeholder');
          }
          return null;
        },
      );

      final obj = canvas.item(0)!;

      expect(canvas.isEmpty(), isFalse, reason: 'canvas is not empty');
      expect(canvas.getObjects().length, 2);
      expect(obj.constructorType, 'Text',
          reason: 'first object is a Image object');
      expect(obj, isA<FabricText>());
      expect((obj as FabricText).text, 'text-placeholder');
    });

    test('loads from JSON object without default values', () async {
      await canvas.loadFromJSON(PATH_WITHOUT_DEFAULTS_JSON);
      final obj = canvas.item(0)!;

      expect(canvas.isEmpty(), isFalse, reason: 'canvas is not empty');
      expect(obj.constructorType, 'Path',
          reason: 'first object is a path object');
      expect(canvas.backgroundColor, '#ff5555',
          reason: 'backgroundColor is populated properly');
      expect(canvas.overlayColor, 'rgba(0,0,0,0.2)',
          reason: 'overlayColor is populated properly');

      expect(obj.get('originX'), 'center');
      expect(obj.get('originY'), 'center');
      expectPathObject(obj);
      expect((obj.get('path') as List).isNotEmpty, isTrue);
    });

    test('loads from JSON with reviver function', () async {
      await canvas.loadFromJSON(PATH_JSON, (Object? obj, Object? instance) {
        expect(obj, PATH_OBJ_JSON);
        if ((instance as FabricObject).constructorType == 'Path') {
          instance.setProperty('customID', 'fabric_1');
        }
      });
      final obj = canvas.item(0)!;

      expect(canvas.isEmpty(), isFalse, reason: 'canvas is not empty');
      expect(obj.constructorType, 'Path',
          reason: 'first object is a path object');
      expect(canvas.backgroundColor, '#ff5555',
          reason: 'backgroundColor is populated properly');
      expect(canvas.overlayColor, 'rgba(0,0,0,0.2)',
          reason: 'overlayColor is populated properly');

      expectPathObject(obj);
      expect(obj.get('customID'), 'fabric_1');
      expect((obj.get('path') as List).isNotEmpty, isTrue);
    });

    test('loads from JSON with no objects', () async {
      final canvas1 = getFabricDocument().createElement('canvas');
      final canvas2 = getFabricDocument().createElement('canvas');
      final c1 = Canvas(canvas1, {
        'backgroundColor': 'green',
        'overlayColor': 'yellow',
      });
      final c2 = Canvas(canvas2, {
        'backgroundColor': 'red',
        'overlayColor': 'orange',
      });

      final json = c1.toJSON();
      var fired = false;

      await c2.loadFromJSON(json).then((_) => fired = true);

      expect(fired, isTrue,
          reason: 'Callback should be fired even if no objects');
      expect(c2.backgroundColor, 'green',
          reason: 'Color should be set properly');
      expect(c2.overlayColor, 'yellow', reason: 'Color should be set properly');
    });

    test('loads from JSON without "objects" property', () async {
      final canvas1 = getFabricDocument().createElement('canvas');
      final canvas2 = getFabricDocument().createElement('canvas');
      final c1 = Canvas(canvas1, {
        'backgroundColor': 'green',
        'overlayColor': 'yellow',
      });
      final c2 = Canvas(canvas2, {
        'backgroundColor': 'red',
        'overlayColor': 'orange',
      });

      final json = c1.toJSON();
      var fired = false;

      json.remove('objects');

      await c2.loadFromJSON(json).then((_) => fired = true);

      expect(fired, isTrue,
          reason:
              'Callback should be fired even if no "objects" property exists');
      expect(c2.backgroundColor, 'green',
          reason: 'Color should be set properly');
      expect(c2.overlayColor, 'yellow', reason: 'Color should be set properly');
    });

    test('loads from JSON with empty Group', () async {
      final canvas1 = getFabricDocument().createElement('canvas');
      final canvas2 = getFabricDocument().createElement('canvas');
      final c1 = Canvas(canvas1);
      final c2 = Canvas(canvas2);
      final group = Group();

      c1.add([group]);
      expect(c1.isEmpty(), isFalse, reason: 'canvas is not empty');

      final json = c1.toJSON();
      var fired = false;

      await c2.loadFromJSON(json).then((_) => fired = true);

      expect(fired, isTrue,
          reason: 'Callback should be fired even if empty fabric.Group exists');
    });

    test('loads from JSON with async content', () async {
      final group = Group([
        Rect({'width': 10, 'height': 20}),
        Circle({'radius': 10}),
      ]);
      final rect = Rect({'width': 20, 'height': 10});
      final circle = Circle({'radius': 25});

      canvas.add([group, rect, circle]);
      final json = jsonEncode(canvas);
      canvas.clear();

      expect(canvas.getObjects().length, 0);

      await canvas.loadFromJSON(json);
      expect(canvas.getObjects().length, 3);
    });

    test('loads custom properties on Canvas with no async objects', () async {
      final serialized =
          jsonDecode(jsonEncode(PATH_JSON)) as Map<String, dynamic>;
      serialized['controlsAboveOverlay'] = true;
      serialized['preserveObjectStacking'] = true;

      expect(canvas.controlsAboveOverlay,
          SelectableCanvas.getDefaults()['controlsAboveOverlay']);
      expect(canvas.preserveObjectStacking,
          SelectableCanvas.getDefaults()['preserveObjectStacking']);

      await canvas.loadFromJSON(serialized);

      expect(canvas.isEmpty(), isFalse, reason: 'canvas is not empty');
      expect(canvas.controlsAboveOverlay, isTrue);
      expect(canvas.preserveObjectStacking, isTrue);
    });

    test('loads custom properties on Canvas with image', () async {
      final serialized = <String, dynamic>{
        'objects': [
          {
            'type': 'image',
            'originX': 'left',
            'originY': 'top',
            'left': 13.6,
            'top': -1.4,
            'width': 3000,
            'height': 3351,
            'fill': 'rgb(0,0,0)',
            'stroke': null,
            'strokeWidth': 0,
            'strokeDashArray': null,
            'strokeLineCap': 'butt',
            'strokeDashOffset': 0,
            'strokeLineJoin': 'miter',
            'strokeMiterLimit': 4,
            'scaleX': 0.05,
            'scaleY': 0.05,
            'angle': 0,
            'flipX': false,
            'flipY': false,
            'opacity': 1,
            'shadow': null,
            'visible': true,
            'backgroundColor': '',
            'fillRule': 'nonzero',
            'globalCompositeOperation': 'source-over',
            'skewX': 0,
            'skewY': 0,
            'src': TEST_IMAGE,
            'filters': [],
            'crossOrigin': '',
          },
        ],
        'background': 'green',
      };

      serialized['controlsAboveOverlay'] = true;
      serialized['preserveObjectStacking'] = false;

      expect(canvas.controlsAboveOverlay,
          SelectableCanvas.getDefaults()['controlsAboveOverlay']);
      expect(canvas.preserveObjectStacking,
          SelectableCanvas.getDefaults()['preserveObjectStacking']);

      // before callback the properties are still false.
      expect(canvas.controlsAboveOverlay, isFalse);
      expect(canvas.preserveObjectStacking, isTrue);

      await canvas.loadFromJSON(serialized);

      expect(canvas.isEmpty(), isFalse, reason: 'canvas is not empty');
      expect(canvas.controlsAboveOverlay, isTrue);
      expect(canvas.preserveObjectStacking, isFalse);
    });

    test('sends objects to the back of the stack', () {
      expect(canvas.sendObjectToBack, isA<Function>());

      final rect1 = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();

      canvas.add([rect1, rect2, rect3]);

      canvas.sendObjectToBack(rect3);
      expect(canvas.item(0), same(rect3),
          reason: 'third should now be the first one');

      canvas.sendObjectToBack(rect2);
      expect(canvas.item(0), same(rect2),
          reason: 'second should now be the first one');

      canvas.sendObjectToBack(rect2);
      expect(canvas.item(0), same(rect2),
          reason: 'second should *still* be the first one');
    });

    test('brings objects to the front of the stack', () {
      expect(canvas.bringObjectToFront, isA<Function>());

      final rect1 = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();

      canvas.add([rect1, rect2, rect3]);

      canvas.bringObjectToFront(rect1);
      expect(canvas.item(2), same(rect1),
          reason: 'first should now be the last one');

      canvas.bringObjectToFront(rect2);
      expect(canvas.item(2), same(rect2),
          reason: 'second should now be the last one');

      canvas.bringObjectToFront(rect2);
      expect(canvas.item(2), same(rect2),
          reason: 'second should *still* be the last one');
    });

    test('sends objects backwards in the stack', () {
      expect(canvas.sendObjectBackwards, isA<Function>());

      final rect1 = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();

      canvas.add([rect1, rect2, rect3]);

      // [ 1, 2, 3 ]
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(1), same(rect2));
      expect(canvas.item(2), same(rect3));

      canvas.sendObjectBackwards(rect3);

      // moved 3 one level back — [1, 3, 2]
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(2), same(rect2));
      expect(canvas.item(1), same(rect3));

      canvas.sendObjectBackwards(rect3);

      // moved 3 one level back — [3, 1, 2]
      expect(canvas.item(1), same(rect1));
      expect(canvas.item(2), same(rect2));
      expect(canvas.item(0), same(rect3));

      canvas.sendObjectBackwards(rect3);

      // 3 stays at the same position — [3, 1, 2]
      expect(canvas.item(1), same(rect1));
      expect(canvas.item(2), same(rect2));
      expect(canvas.item(0), same(rect3));

      canvas.sendObjectBackwards(rect2);

      expect(canvas.item(2), same(rect1));
      expect(canvas.item(1), same(rect2));
      expect(canvas.item(0), same(rect3));

      canvas.sendObjectBackwards(rect2);

      expect(canvas.item(2), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(1), same(rect3));
    });

    test('brings objects forward in the stack', () {
      expect(canvas.bringObjectForward, isA<Function>());

      final rect1 = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();

      canvas.add([rect1, rect2, rect3]);

      // initial position — [ 1, 2, 3 ]
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(1), same(rect2));
      expect(canvas.item(2), same(rect3));

      canvas.bringObjectForward(rect1);

      // 1 moves one way up — [ 2, 1, 3 ]
      expect(canvas.item(1), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(2), same(rect3));

      canvas.bringObjectForward(rect1);

      // 1 moves one way up again — [ 2, 3, 1 ]
      expect(canvas.item(2), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(1), same(rect3));

      canvas.bringObjectForward(rect1);

      // 1 is already all the way on top and so doesn't change position — [ 2, 3, 1 ]
      expect(canvas.item(2), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(1), same(rect3));

      canvas.bringObjectForward(rect3);

      // 3 moves one way up — [ 2, 1, 3 ]
      expect(canvas.item(1), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(2), same(rect3));
    });

    test('sets active object and tracks it', () {
      expect(canvas.setActiveObject, isA<Function>());

      final rect1 = makeRect();
      final rect2 = makeRect();

      canvas.add([rect1, rect2]);

      expect(canvas.setActiveObject(rect1), isTrue, reason: 'selected');
      expect(identical(rect1, canvas.$activeObject), isTrue);

      expect(canvas.setActiveObject(rect2), isTrue, reason: 'selected');
      expect(canvas.setActiveObject(rect2), isFalse, reason: 'no effect');
      expect(identical(rect2, canvas.$activeObject), isTrue);
    });

    test('gets active object', () {
      expect(canvas.getActiveObject, isA<Function>());
      expect(canvas.getActiveObject(), isNull,
          reason: 'should initially be undefined');

      final rect1 = makeRect();
      final rect2 = makeRect();

      canvas.add([rect1, rect2]);

      canvas.setActiveObject(rect1);
      expect(canvas.getActiveObject(), same(rect1));

      canvas.setActiveObject(rect2);
      expect(canvas.getActiveObject(), same(rect2));
    });

    test('sets and gets active object with groups', () {
      expect(canvas.getActiveObject(), isNull,
          reason: 'should initially be undefined');

      final group = Group([
        makeRect({'left': 10, 'top': 10}),
        makeRect({'left': 20, 'top': 20}),
      ]);

      canvas.setActiveObject(group);
      expect(canvas.getActiveObject(), same(group));
    });

    test('retrieves objects by index with item method', () {
      expect(canvas.item, isA<Function>());

      final rect1 = makeRect();
      final rect2 = makeRect();

      canvas.add([rect1, rect2]);

      expect(canvas.item(0), same(rect1));
      expect(canvas.item(1), same(rect2));

      canvas.remove([canvas.item(0)!]);

      expect(canvas.item(0), same(rect2));
    });

    test('discards active object on ActiveSelection', () {
      final group =
          ActiveSelection([makeRect(), makeRect()], {'canvas': canvas});
      canvas.setActiveObject(group);
      canvas.discardActiveObject();
      expect(canvas.getActiveObject(), isNull,
          reason: 'removing active group sets it to undefined');
    });

    test('discards active object with internal method', () {
      canvas.add([makeRect()]);
      canvas.setActiveObject(canvas.item(0)!);

      expect(canvas.$discardActiveObject(), isTrue, reason: 'discarded');
      expect(canvas.$discardActiveObject(), isFalse, reason: 'no effect');
      expect(canvas.getActiveObject(), isNull);
    });

    test('cleans up transform when discarding active object', () {
      final e = createPointerEvent(
          clientX: 5, clientY: 5, target: canvas.upperCanvasEl);
      final target = makeRect();
      canvas.add([target]);
      canvas.setActiveObject(target);
      canvas.$setupCurrentTransform(e, target, true);
      expect(canvas.$currentTransform, isNotNull,
          reason: 'transform should be set');

      target.isMoving = true;
      canvas.$discardActiveObject();

      expect(canvas.$currentTransform, isNull,
          reason: 'transform should be cleared');
      expect(target.isMoving, isFalse,
          reason: 'moving flag should have been negated');
      expect(canvas.getActiveObject(), isNull);
    });

    test('discards active object and fires events', () {
      expect(canvas.discardActiveObject, isA<Function>());

      canvas.add([makeRect()]);
      canvas.setActiveObject(canvas.item(0)!);

      final group = Group([
        makeRect({'left': 10, 'top': 10}),
        makeRect({'left': 20, 'top': 20}),
      ]);

      canvas.setActiveObject(group);

      final eventsFired = <String, bool>{'selectionCleared': false};

      canvas.on(
          'selection:cleared', (_) => eventsFired['selectionCleared'] = true);

      expect(canvas.discardActiveObject(), isTrue, reason: 'deselected');
      expect(canvas.getActiveObject(), isNull, reason: 'no active object');
      expect(canvas.discardActiveObject(), isFalse, reason: 'no effect');
      expect(canvas.getActiveObject(), isNull);

      for (final prop in eventsFired.keys) {
        expect(eventsFired[prop], isTrue);
      }
    });

    test('refuses to discard active object when onDeselect returns true', () {
      final rect = _HookRect({'width': 10, 'height': 10});
      rect.onDeselectHook = () => true;
      canvas.setActiveObject(rect);

      expect(canvas.discardActiveObject(), isFalse, reason: 'no effect');
      expect(identical(canvas.getActiveObject(), rect), isTrue,
          reason: 'active object');

      canvas.clear();
      expect(canvas.getActiveObject(), isNull,
          reason: 'cleared the stubborn ref');
    });

    test('calculates complexity based on number of objects', () {
      expect(canvas.complexity, isA<Function>());
      expect(canvas.complexity(), 0);

      canvas.add([makeRect()]);
      expect(canvas.complexity(), 1);

      canvas.add([makeRect(), makeRect()]);
      expect(canvas.complexity(), 3);
    });

    test('converts to string representation', () {
      expect(canvas.toString, isA<Function>());

      expect(canvas.toString(), '#<Canvas (0): { objects: 0 }>');

      canvas.add([makeRect()]);
      expect(canvas.toString(), '#<Canvas (1): { objects: 1 }>');
    });

    test('produces same SVG with or without active selection', () {
      final rect = Rect({'width': 50, 'height': 50, 'left': 100, 'top': 100});
      final circle = Circle({'radius': 50, 'left': 50, 'top': 50});
      canvas.add([rect, circle]);
      final svg = canvas.toSVG();

      final activeSelection = ActiveSelection();
      activeSelection.add([rect, circle]);
      canvas.setActiveObject(activeSelection);
      final svgWithActiveGroup = canvas.toSVG();

      expect(svg, svgWithActiveGroup);
    });

    for (final enableRetinaScaling in [true, false]) {
      group('set dimensions with enableRetinaScaling=$enableRetinaScaling', () {
        test('sets and restores dimensions correctly', () async {
          final el = getFabricDocument().createElement('canvas')
              as web.HTMLCanvasElement;
          final parentEl =
              getFabricDocument().createElement('div') as web.HTMLDivElement;
          el.width = 200;
          el.height = 200;
          parentEl.className = 'rootNode';
          parentEl.appendChild(el);

          const dpr = 1.25;
          config.configure({'devicePixelRatio': dpr});

          expect(parentEl.firstChild, same(el),
              reason: 'canvas should be appended at partentEl');
          expect(parentEl.childNodes.length, 1,
              reason: 'parentEl has 1 child only');

          el.style.position = 'relative';
          final elStyle = el.style.cssText;
          expect(elStyle, 'position: relative;',
              reason: 'el style should not be empty');

          final canvasObj = Canvas(el, {
            'enableRetinaScaling': enableRetinaScaling,
            'renderOnAddRemove': false,
          });

          canvasObj.setDimensions({'width': 500, 'height': 500});
          expect(canvasObj.elements.$originalCanvasStyle, elStyle,
              reason: 'saved original canvas style for disposal');
          expect(
              el.style.cssText, isNot(canvasObj.elements.$originalCanvasStyle),
              reason: 'canvas el style has been changed');
          expect(el.width, 500 * (enableRetinaScaling ? dpr : 1),
              reason: 'expected width');
          expect(el.height, 500 * (enableRetinaScaling ? dpr : 1),
              reason: 'expected height');
          expect(canvasObj.upperCanvasEl.width,
              500 * (enableRetinaScaling ? dpr : 1),
              reason: 'expected width');
          expect(canvasObj.upperCanvasEl.height,
              500 * (enableRetinaScaling ? dpr : 1),
              reason: 'expected height');

          await canvasObj.dispose();
          expect(canvasObj.elements.$originalCanvasStyle, isNull,
              reason: 'removed original canvas style');
          expect(el.style.cssText, elStyle,
              reason: 'restored original canvas style');
          expect(el.width, 500, reason: 'restored width');
          expect(el.height, 500, reason: 'restored height');
        });
      });
    }

    test('clones the canvas and its contents', () async {
      expect(canvas.clone, isA<Function>());

      canvas.add([
        Rect({
          'width': 100,
          'height': 110,
          'top': 120,
          'left': 130,
          'fill': 'rgba(0,1,2,0.3)',
        }),
      ]);
      final canvasData = jsonEncode(canvas);

      final clone = await canvas.clone([]);
      expect(clone, isA<Canvas>());

      expect(jsonEncode(clone), canvasData,
          reason: 'data on cloned canvas should be identical');

      expect(clone.getWidth(), canvas.getWidth());
      expect(clone.getHeight(), canvas.getHeight());
      clone.renderAll();
    });

    test('clones the canvas without data', () {
      expect(canvas.cloneWithoutData, isA<Function>());

      canvas.add([
        Rect({
          'width': 100,
          'height': 110,
          'top': 120,
          'left': 130,
          'fill': 'rgba(0,1,2,0.3)',
        }),
      ]);

      final clone = canvas.cloneWithoutData();

      expect(clone, isA<Canvas>());
      expect(clone.toJSON(), EMPTY_JSON,
          reason: 'data on cloned canvas should be empty');

      expect(clone.getWidth(), canvas.getWidth());
      expect(clone.getHeight(), canvas.getHeight());
      clone.renderAll();
    });

    test('gets and sets width', () {
      expect(canvas.getWidth, isA<Function>());
      expect(canvas.getWidth(), 600);

      canvas.setDimensions({'width': 444});
      expect(canvas.getWidth(), 444);
      expect(canvas.lowerCanvasEl!.style.width, '444px');
    });

    test('gets and sets height', () {
      expect(canvas.getHeight, isA<Function>());
      expect(canvas.getHeight(), 600);

      canvas.setDimensions({'height': 765});
      expect(canvas.getHeight(), 765);
      expect(canvas.lowerCanvasEl!.style.height, '765px');
    });

    test('sets width with cssOnly option', () {
      canvas.setDimensions({'width': 123});
      canvas.setDimensions({'width': '100%'}, {'cssOnly': true});

      expect(canvas.lowerCanvasEl!.style.width, '100%',
          reason: 'Should be as the css only value');
      expect(canvas.upperCanvasEl.style.width, '100%',
          reason: 'Should be as the css only value');
      expect(canvas.wrapperEl.style.width, '100%',
          reason: 'Should be as the css only value');
      expect(canvas.getWidth(), 123,
          reason: 'Should be as the none css only value');
    });

    test('sets height with cssOnly option', () {
      canvas.setDimensions({'height': 123});
      canvas.setDimensions({'height': '100%'}, {'cssOnly': true});

      expect(canvas.lowerCanvasEl!.style.height, '100%',
          reason: 'Should be as the css only value');
      expect(canvas.upperCanvasEl.style.height, '100%',
          reason: 'Should be as the css only value');
      expect(canvas.wrapperEl.style.height, '100%',
          reason: 'Should be as the css only value');
      expect(canvas.getHeight(), 123,
          reason: 'Should be as the none css only value');
    });

    test('sets width with backstoreOnly option', () {
      canvas.setDimensions({'width': 123});
      canvas.setDimensions({'width': 500}, {'backstoreOnly': true});

      expect(canvas.lowerCanvasEl!.style.width, '123px',
          reason: 'Should be as none backstore only value + "px"');
      expect(canvas.upperCanvasEl.style.width, '123px',
          reason: 'Should be as none backstore only value + "px"');
      expect(canvas.wrapperEl.style.width, '123px',
          reason: 'Should be as none backstore only value + "px"');
      expect(canvas.getWidth(), 500,
          reason: 'Should be as the backstore only value');
    });

    test('sets height with backstoreOnly option', () {
      canvas.setDimensions({'height': 123});
      canvas.setDimensions({'height': 500}, {'backstoreOnly': true});

      expect(canvas.lowerCanvasEl!.style.height, '123px',
          reason: 'Should be as none backstore only value + "px"');
      expect(canvas.upperCanvasEl.style.height, '123px',
          reason: 'Should be as none backstore only value + "px"');
      expect(canvas.wrapperEl.style.height, '123px',
          reason: 'Should be as none backstore only value + "px"');
      expect(canvas.getHeight(), 500,
          reason: 'Should be as the backstore only value');
    });

    test('sets up current transform based on interaction point', () {
      expect(canvas.$setupCurrentTransform, isA<Function>());

      final rect = Rect({'left': 100, 'top': 100, 'width': 50, 'height': 50});
      canvas.add([rect]);
      final canvasOffset = canvas.calcOffset();
      var eventStub = createPointerEvent(
        clientX: canvasOffset.left + 100,
        clientY: canvasOffset.top + 100,
        target: canvas.upperCanvasEl,
      );
      canvas.setActiveObject(rect);
      final targetCorner = rect.findControl(canvas.getViewportPoint(eventStub));
      rect.$$corner = targetCorner?.key;
      canvas.$setupCurrentTransform(eventStub, rect, false);
      var t = canvas.$currentTransform!;
      expect(t.target, same(rect), reason: 'should have rect as a target');
      expect(t.action, 'drag',
          reason: 'should target inside rect and setup drag');
      expect(t.corner, '', reason: 'no corner selected');
      expect(t.originX, rect.originX, reason: 'no origin change for drag');
      expect(t.originY, rect.originY, reason: 'no origin change for drag');

      eventStub = createPointerEvent(
        clientX: canvasOffset.left + rect.oCoords['tl']!.corner.tl.x + 1,
        clientY: canvasOffset.top + rect.oCoords['tl']!.corner.tl.y + 1,
        target: canvas.upperCanvasEl,
      );
      rect.$$corner = rect.findControl(canvas.getViewportPoint(eventStub))!.key;
      canvas.$setupCurrentTransform(eventStub, rect, false);
      t = canvas.$currentTransform!;
      expect(t.target, same(rect), reason: 'should have rect as a target');
      expect(t.action, 'drag',
          reason: 'should setup drag since the object was not selected');
      expect(t.corner, 'tl', reason: 'tl selected');
      // PORT NOTE: TS fakes the event (no `shiftKey` -> `undefined`); a real
      // `MouseEvent` reports `false`.
      expect(t.shiftKey, isFalse, reason: 'shift was not pressed');

      const alreadySelected = true;
      rect.$$corner = rect.findControl(canvas.getViewportPoint(eventStub))!.key;
      canvas.$setupCurrentTransform(eventStub, rect, alreadySelected);
      t = canvas.$currentTransform!;
      expect(t.target, same(rect), reason: 'should have rect as a target');
      expect(t.action, 'scale',
          reason: 'should target a corner and setup scale');
      expect(t.corner, 'tl', reason: 'tl selected');
      expect(t.originX, 'right', reason: 'origin in opposite direction');
      expect(t.originY, 'bottom', reason: 'origin in opposite direction');
      expect(t.shiftKey, isFalse, reason: 'shift was not pressed');

      eventStub = createPointerEvent(
        clientX: canvasOffset.left + rect.left - 2 - rect.width / 2,
        clientY: canvasOffset.top + rect.top,
        target: canvas.upperCanvasEl,
        shiftKey: true,
      );
      rect.$$corner = rect.findControl(canvas.getViewportPoint(eventStub))!.key;
      canvas.$setupCurrentTransform(eventStub, rect, alreadySelected);
      t = canvas.$currentTransform!;
      expect(t.target, same(rect), reason: 'should have rect as a target');
      expect(t.action, 'skewY',
          reason: 'should target a corner and setup skew');
      expect(t.shiftKey, isTrue, reason: 'shift was pressed');
      expect(t.corner, 'ml', reason: 'ml selected');
      expect(t.originX, 'right', reason: 'origin in opposite direction');
    });

    for (final objectCaching in [true, false]) {
      group('isTargetTransparent with objectCaching = $objectCaching', () {
        void testPixelDetection(
          Canvas canvas,
          FabricObject target,
          List<({int start, int end, String message, bool transparent})>
              expectedHits,
        ) {
          void execute([String context = '']) {
            for (final hit in expectedHits) {
              // make less sensitive by skipping edges for firefox 110
              const round = 0;
              for (var index = hit.start + round;
                  index < hit.end - round;
                  index++) {
                expect(
                  canvas.isTargetTransparent(
                      target, index.toDouble(), index.toDouble()),
                  hit.transparent,
                  reason:
                      'checking transparency of ($index, $index), expected to be ${hit.transparent}, ${hit.message}, $context',
                );
              }
            }
          }

          execute();
          canvas.setActiveObject(target);
          execute('target is selected');
        }

        Rect makeStrokeRect() => Rect({
              'width': 10,
              'height': 10,
              'strokeWidth': 4,
              'stroke': 'red',
              'fill': '',
              'top': 7,
              'left': 7,
              'objectCaching': objectCaching,
            });

        test('detects transparent regions correctly', () {
          final rect = makeStrokeRect();
          canvas.add([rect]);
          testPixelDetection(canvas, rect, [
            (start: -5, end: 0, message: 'outside', transparent: true),
            (start: 0, end: 4, message: 'stroke', transparent: false),
            (start: 4, end: 10, message: 'fill', transparent: true),
            (start: 10, end: 14, message: 'stroke', transparent: false),
            (start: 14, end: 20, message: 'outside', transparent: true),
          ]);
        });

        test('detects transparent regions correctly with viewport transform',
            () {
          final rect = makeStrokeRect();
          canvas.add([rect]);
          canvas.setViewportTransform([2, 0, 0, 2, 0, 0]);
          testPixelDetection(canvas, rect, [
            (start: -5, end: 0, message: 'outside', transparent: true),
            (start: 0, end: 8, message: 'stroke', transparent: false),
            (start: 8, end: 20, message: 'fill', transparent: true),
            (start: 20, end: 28, message: 'stroke', transparent: false),
            (start: 28, end: 40, message: 'outside', transparent: true),
          ]);
        });

        test(
            'detects transparent regions correctly with viewport transform and tolerance',
            () {
          final rect = makeStrokeRect();
          canvas.add([rect]);
          canvas.setTargetFindTolerance(5);
          canvas.setViewportTransform([2, 0, 0, 2, 0, 0]);
          testPixelDetection(canvas, rect, [
            (start: -10, end: -5, message: 'outside', transparent: true),
            (
              start: -5,
              end: 0,
              message: 'stroke tolerance not affected by vpt',
              transparent: false
            ),
            (start: 0, end: 8, message: 'stroke', transparent: false),
            (
              start: 8,
              end: 13,
              message: 'stroke tolerance not affected by vpt',
              transparent: false
            ),
            (start: 13, end: 15, message: 'fill', transparent: true),
            (
              start: 15,
              end: 20,
              message: 'stroke tolerance not affected by vpt',
              transparent: false
            ),
            (start: 20, end: 28, message: 'stroke', transparent: false),
            (
              start: 28,
              end: 33,
              message: 'stroke tolerance not affected by vpt',
              transparent: false
            ),
            (start: 33, end: 40, message: 'outside', transparent: true),
          ]);
        });
      });
    }

    test('provides access to top context with getTopContext', () {
      expect(canvas.getTopContext, isA<Function>());
      expect(canvas.getTopContext(), same(canvas.contextTop),
          reason: 'it just returns contextTop');
    });

    test('determines when transformations should be centered', () {
      // TS passes `{}` as target: a plain object without `centeredScaling` /
      // `centeredRotation` (both falsy).
      final target =
          Rect({'centeredScaling': false, 'centeredRotation': false});
      expect(canvas.$shouldCenterTransform(target, 'someAction', false), false,
          reason: 'a non standard action does not center scale');

      expect(canvas.$shouldCenterTransform(target, 'someAction', true), true,
          reason: 'a non standard action will center scale if altKey is true');

      canvas.centeredScaling = true;

      for (final action in ['scale', 'scaleX', 'scaleY', 'resizing']) {
        expect(canvas.$shouldCenterTransform(target, action, false), true,
            reason:
                '$action standard action will center scale if canvas.centeredScaling is true and no centeredKey pressed');
      }

      for (final action in ['scale', 'scaleX', 'scaleY', 'resizing']) {
        expect(canvas.$shouldCenterTransform(target, action, true), false,
            reason:
                '$action standard action will NOT center scale if canvas.centeredScaling is true and centeredKey is pressed');
      }

      expect(canvas.$shouldCenterTransform(target, 'rotate', false), false,
          reason:
              'rotate standard action will NOT center scale if canvas.centeredScaling is true');

      canvas.centeredRotation = true;

      expect(canvas.$shouldCenterTransform(target, 'rotate', false), true,
          reason:
              'rotate standard action will center scale if canvas.centeredRotation is true');
    });

    // -----------------------------------------------------------------------
    // Extra checks written during the port phase (not in the TS spec).
    // -----------------------------------------------------------------------
    group('port extras', () {
      test('initializes DOM elements and classes', () {
        expect(canvas.wrapperEl.classList.contains('canvas-container'), isTrue);
        expect(canvas.upperCanvasEl.classList.contains('upper-canvas'), isTrue);
        expect(canvas.wrapperEl.children.length, 2);
        expect(canvas.upperCanvasEl.width, 600);
        expect(
            canvas.getProperty('selectionColor'), 'rgba(100, 100, 255, 0.3)');
      });

      test('skipTargetFind returns no target', () {
        final rect = makeRect({'left': 0, 'top': 0});
        canvas.add([rect]);
        canvas.skipTargetFind = true;
        final info =
            canvas.findTarget(createPointerEvent(clientX: 5, clientY: 5));
        expect(info.target, isNull);
        expect(info.subTargets, isEmpty);
      });

      test('toCanvasElement restores the upper context', () {
        final ctx = canvas.contextTop;
        final el = canvas.toCanvasElement();
        expect(el.width, 600);
        expect(canvas.elements.upper.ctx, isNotNull);
        expect(identical(canvas.contextTop, ctx), isTrue);
      });

      test('mouse events fire with the expected payload', () {
        final rect = makeRect({'left': 5, 'top': 5});
        canvas.add([rect]);
        final events = <String, dynamic>{};
        for (final name in [
          'mouse:down:before',
          'mouse:down',
          'mouse:up:before',
          'mouse:up',
        ]) {
          canvas.on(name, (opt) => events[name] = opt);
        }
        var objectDown = false;
        rect.on('mousedown', (_) => objectDown = true);
        canvas.upperCanvasEl
            .dispatchEvent(createPointerEvent(clientX: 5, clientY: 5));
        final down = events['mouse:down']!;
        expect(down.target, same(rect));
        expect(down.data['alreadySelected'], isFalse);
        expect((down.data as Map).containsKey('subTargets'), isTrue);
        expect(down.scenePoint.eq(Point(5, 5)), isTrue);
        expect(down.viewportPoint.eq(Point(5, 5)), isTrue);
        expect(down.e, isNotNull);
        expect(objectDown, isTrue);
        expect(canvas.getActiveObject(), same(rect));
        expect(canvas.$currentTransform, isNotNull);
        expect(canvas.$currentTransform!.target, same(rect));

        web.document.dispatchEvent(
            createPointerEvent(clientX: 5, clientY: 5, type: 'mouseup'));
        final up = events['mouse:up']!;
        expect(up.target, same(rect));
        expect(up.data['isClick'], isTrue);
        expect(canvas.$currentTransform, isNull);
      });

      test('mouse:wheel fires on wheel', () {
        var fired = false;
        canvas.on('mouse:wheel', (_) => fired = true);
        canvas.upperCanvasEl.dispatchEvent(web.WheelEvent('wheel'));
        expect(fired, isTrue);
      });

      test('dispose removes the wrapper and restores the element', () async {
        final el =
            web.document.createElement('canvas') as web.HTMLCanvasElement;
        web.document.body!.append(el);
        final c = Canvas(el);
        expect(el.parentElement!.getAttribute('data-fabric'), 'wrapper');
        expect(await c.dispose(), isTrue);
        expect(el.hasAttribute('data-fabric'), isFalse);
        expect(el.parentElement, same(web.document.body));
        el.remove();
      });
    });
  });
}

void initActiveSelection(
  Canvas canvas,
  FabricObject activeObject,
  FabricObject target, [
  String? multiSelectionStacking,
]) {
  // TS registers a `TextActiveSelection` subclass whose `ownDefaults` carry
  // `multiSelectionStacking`.
  classRegistry.setClass(
    FabricClassEntry(
      type: ActiveSelection.classType,
      fromObject: ActiveSelection.fromObject,
      create: ([List<FabricObject>? objects, Map<String, dynamic>? options]) =>
          ActiveSelection(objects, {
        if (multiSelectionStacking != null)
          'multiSelectionStacking': multiSelectionStacking,
        ...?options,
      }),
    ),
    ActiveSelection.classType,
  );
  canvas.setActiveObject(activeObject);
  canvas.handleMultiSelection(
    createPointerEvent(clientX: 0, clientY: 0, shiftKey: true),
    target,
  );
}

void updateActiveSelection(
  Canvas canvas,
  List<FabricObject> existing,
  FabricObject? target, [
  String? multiSelectionStacking,
]) {
  final activeSelection = ActiveSelection([], {'canvas': canvas});
  if (multiSelectionStacking != null) {
    activeSelection.multiSelectionStacking = multiSelectionStacking;
  }
  activeSelection.add(existing);
  canvas.setActiveObject(activeSelection);
  canvas.handleMultiSelection(
    createPointerEvent(
        clientX: 1, clientY: 1, shiftKey: true, target: canvas.upperCanvasEl),
    target ?? activeSelection,
  );
}

void setGroupSelector(
  Canvas canvas, {
  double x = 0,
  double y = 0,
  double deltaX = 0,
  double deltaY = 0,
}) {
  canvas.$groupSelector =
      TGroupSelector(x: x, y: y, deltaX: deltaX, deltaY: deltaY);
}
