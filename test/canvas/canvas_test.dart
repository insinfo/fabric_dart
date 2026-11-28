// Port of fabric.js `src/canvas/Canvas.spec.ts`,
// `src/canvas/SelectableCanvas.spec.ts` and
// `src/canvas/__tests__/SelectableCanvas.spec.ts` (viable subset: selection,
// findTarget, searchPossibleTargets, events, `_objectsToRender` invalidation).
//
// Like in jsdom, the canvases are not attached to the document, so
// `getBoundingClientRect` is empty: offsets are 0 and no css scaling applies.
@TestOn('browser')
library;

import 'dart:convert';

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/canvas/selectable_canvas.dart';
import 'package:fabric_dart/src/class_registry.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/circle.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

/// TS `makeRect` from `test/utils.ts`.
Rect makeRect([Map<String, dynamic> options = const {}]) =>
    Rect({'width': 10, 'height': 10, ...options});

/// TS `createPointerEvent` from `test/utils.ts` (a real `MouseEvent`).
web.MouseEvent createPointerEvent({
  num clientX = 0,
  num clientY = 0,
  bool shiftKey = false,
  String type = 'mousedown',
}) =>
    web.MouseEvent(
      type,
      web.MouseEventInit(
        clientX: clientX.toInt(),
        clientY: clientY.toInt(),
        shiftKey: shiftKey,
        bubbles: true,
      ),
    );

class _StubbornRect extends Rect {
  _StubbornRect([super.options]);

  @override
  bool onDeselect([Map<String, dynamic>? options]) => true;
}

final FabricClassEntry _originalActiveSelection =
    classRegistry.getClass('ActiveSelection');

void _registerActiveSelection(String? multiSelectionStacking) {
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
}

void initActiveSelection(
  Canvas canvas,
  FabricObject activeObject,
  FabricObject target, [
  String? multiSelectionStacking,
]) {
  _registerActiveSelection(multiSelectionStacking);
  canvas.setActiveObject(activeObject);
  canvas.handleMultiSelection(createPointerEvent(shiftKey: true), target);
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
    createPointerEvent(clientX: 1, clientY: 1, shiftKey: true),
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

void main() {
  late Canvas canvas;

  setUp(() {
    canvas = Canvas(null, {
      'enableRetinaScaling': false,
      'width': 600,
      'height': 600,
    });
  });

  tearDown(() async {
    classRegistry.setClass(_originalActiveSelection, ActiveSelection.classType);
    await canvas.dispose();
  });

  group('Canvas', () {
    test('prevents multiple canvas initialization', () {
      final c = Canvas();
      expect(c.lowerCanvasEl, isNotNull);
      expect(() => Canvas(c.lowerCanvasEl), throwsA(anything));
    });

    test('initializes DOM elements correctly', () {
      expect(canvas.lowerCanvasEl!.getAttribute('data-fabric'), 'main');
      expect(canvas.upperCanvasEl.getAttribute('data-fabric'), 'top');
      expect(canvas.wrapperEl.getAttribute('data-fabric'), 'wrapper');
      expect(canvas.wrapperEl.classList.contains('canvas-container'), isTrue);
      expect(canvas.upperCanvasEl.classList.contains('upper-canvas'), isTrue);
      expect(canvas.wrapperEl.children.length, 2);
      expect(canvas.upperCanvasEl.width, 600);
    });

    test('has expected default properties', () {
      expect(canvas.preserveObjectStacking, isTrue);
      expect(canvas.uniformScaling, isTrue);
      expect(canvas.uniScaleKey, 'shiftKey');
      expect(canvas.centeredScaling, isFalse);
      expect(canvas.centeredRotation, isFalse);
      expect(canvas.centeredKey, 'altKey');
      expect(canvas.altActionKey, 'shiftKey');
      expect(canvas.selection, isTrue);
      expect(canvas.getProperty('selectionColor'), 'rgba(100, 100, 255, 0.3)');
    });

    test('implements _chooseObjectsToRender method', () {
      canvas.preserveObjectStacking = false;
      final rect = makeRect(), rect2 = makeRect(), rect3 = makeRect();
      canvas.add([rect]);
      canvas.add([rect2]);
      canvas.add([rect3]);
      var objs = canvas.$chooseObjectsToRender();
      expect(objs, [same(rect), same(rect2), same(rect3)]);
      canvas.setActiveObject(rect);
      objs = canvas.$chooseObjectsToRender();
      expect(objs, [same(rect2), same(rect3), same(rect)]);
      canvas.setActiveObject(rect2);
      canvas.preserveObjectStacking = true;
      objs = canvas.$chooseObjectsToRender();
      expect(objs, [same(rect), same(rect2), same(rect3)]);
    });

    test('clears hovered target when removed', () {
      final rect1 = makeRect();
      canvas.add([rect1]);
      canvas.$hoveredTarget = rect1;
      canvas.remove([rect1]);
      expect(canvas.$hoveredTarget, isNull);
    });

    test('fires before:selection:cleared only when removing active objects',
        () {
      var isFired = false;
      canvas.on('before:selection:cleared', (_) => isFired = true);
      canvas.add([Rect()]);
      canvas.remove([canvas.item(0)!]);
      expect(isFired, isFalse);
      canvas.add([Rect()]);
      canvas.setActiveObject(canvas.item(0)!);
      canvas.remove([canvas.item(0)!]);
      expect(isFired, isTrue);
    });

    test('provides deselected objects in before:selection:cleared event', () {
      List<dynamic> deselected = [];
      canvas.on('before:selection:cleared',
          (options) => deselected = options.deselected as List);
      final rect = Rect();
      canvas.add([rect]);
      canvas.setActiveObject(rect);
      canvas.discardActiveObject();
      expect(deselected.length, 1);
      expect(deselected[0], same(rect));

      final rect1 = Rect(), rect2 = Rect();
      canvas.add([rect1, rect2]);
      final activeSelection = ActiveSelection();
      activeSelection.add([rect1, rect2]);
      canvas.setActiveObject(activeSelection);
      canvas.discardActiveObject();
      expect(deselected.length, 1);
      expect(deselected[0], same(activeSelection));
    });

    test('fires selection:cleared only when removing active objects', () {
      var isFired = false;
      canvas.on('selection:cleared', (_) => isFired = true);
      canvas.add([Rect()]);
      canvas.remove([canvas.item(0)!]);
      expect(isFired, isFalse);
      canvas.add([Rect()]);
      canvas.setActiveObject(canvas.item(0)!);
      canvas.remove([canvas.item(0)!]);
      expect(isFired, isTrue);
    });

    test('creating active selection fires selection:created event', () {
      var isFired = false;
      final rect1 = Rect(), rect2 = Rect();
      canvas.add([rect1, rect2]);
      canvas.on('selection:created', (_) => isFired = true);
      initActiveSelection(canvas, rect1, rect2, 'selection-order');
      expect(canvas.$hoveredTarget, same(canvas.getActiveObject()));
      expect(isFired, isTrue);
    });

    test('creating active selection fires selected event on new objects', () {
      var isFired = false;
      final rect1 = Rect(), rect2 = Rect();
      canvas.add([rect1, rect2]);
      rect2.on('selected', (_) => isFired = true);
      initActiveSelection(canvas, rect1, rect2, 'selection-order');
      final activeSelection = canvas.getActiveObjects();
      expect(isFired, isTrue);
      expect(activeSelection[0], same(rect1));
      expect(activeSelection[1], same(rect2));
    });

    test('starts multiselection with correct order (default)', () {
      final rect1 = Rect(), rect2 = Rect();
      canvas.add([rect1, rect2]);
      initActiveSelection(canvas, rect2, rect1, 'selection-order');
      final activeSelection = canvas.getActiveObjects();
      expect(activeSelection[0], same(rect2));
      expect(activeSelection[1], same(rect1));
    });

    test('starts multiselection with canvas stacking order', () {
      final rect1 = Rect(), rect2 = Rect();
      canvas.add([rect1, rect2]);
      initActiveSelection(canvas, rect2, rect1, 'canvas-stacking');
      final activeSelection = canvas.getActiveObjects();
      expect(activeSelection[0], same(rect1));
      expect(activeSelection[1], same(rect2));
    });

    test('fires selection:updated when updating active selection', () {
      var isFired = false;
      final rect1 = Rect(), rect2 = Rect(), rect3 = Rect();
      canvas.add([rect1, rect2, rect3]);
      canvas.on('selection:updated', (_) => isFired = true);
      updateActiveSelection(canvas, [rect1, rect2], rect3, 'selection-order');
      expect(isFired, isTrue);
      expect(canvas.$hoveredTarget, same(canvas.getActiveObject()));
    });

    test('fires deselected event when removing object from active selection',
        () {
      var isFired = false;
      final rect1 = Rect({'width': 10, 'height': 10});
      final rect2 = Rect({'width': 10, 'height': 10});
      canvas.add([rect1, rect2]);
      rect2.on('deselected', (_) => isFired = true);
      updateActiveSelection(canvas, [rect1, rect2], rect2, 'selection-order');
      expect(isFired, isTrue);
    });

    test('fires selected event when adding object to active selection', () {
      var isFired = false;
      final rect1 = Rect(), rect2 = Rect(), rect3 = Rect();
      canvas.add([rect1, rect2, rect3]);
      rect3.on('selected', (_) => isFired = true);
      updateActiveSelection(canvas, [rect1, rect2], rect3, 'selection-order');
      expect(isFired, isTrue);
    });

    test('fires deselected event when changing active object', () {
      var deselectedFired = false;
      final rect1 = makeRect(), rect2 = makeRect();
      canvas.add([rect1, rect2]);
      rect1.on('deselected', (_) => deselectedFired = true);
      canvas.setActiveObject(rect1);
      canvas.setActiveObject(rect2);
      expect(deselectedFired, isTrue);
    });

    test('fires selected event for each object when group selecting', () {
      var fired = 0;
      final rect1 = Rect({'width': 10, 'height': 10});
      final rect2 = Rect({'width': 10, 'height': 10});
      final rect3 = Rect({'width': 10, 'height': 10});
      for (final r in [rect1, rect2, rect3]) {
        r.on('selected', (_) => fired++);
      }
      canvas.add([rect1, rect2, rect3]);
      setGroupSelector(canvas, x: 1, y: 1, deltaX: 5, deltaY: 5);
      canvas.$onMouseUp(createPointerEvent(type: 'mouseup'));
      expect(fired, 3);
    });

    test('fires selection:created when multiple objects are selected', () {
      var isFired = false;
      final rect1 = Rect({'width': 10, 'height': 10});
      final rect2 = Rect({'width': 10, 'height': 10});
      final rect3 = Rect({'width': 10, 'height': 10});
      canvas.on('selection:created', (_) => isFired = true);
      canvas.add([rect1, rect2, rect3]);
      setGroupSelector(canvas, x: 1, y: 1, deltaX: 5, deltaY: 5);
      canvas.$onMouseUp(createPointerEvent(type: 'mouseup'));
      expect(isFired, isTrue);
      expect(canvas.getActiveObject()!.constructorType, 'ActiveSelection');
      expect(
          canvas.getActiveObjects(), [same(rect1), same(rect2), same(rect3)]);
    });

    test('fires selection:created when a single object is selected', () {
      var isFired = false;
      final rect1 = Rect({'width': 10, 'height': 10});
      canvas.on('selection:created', (_) => isFired = true);
      canvas.add([rect1]);
      setGroupSelector(canvas, x: 1, y: 1, deltaX: 5, deltaY: 5);
      canvas.$onMouseUp(createPointerEvent(type: 'mouseup'));
      expect(isFired, isTrue);
      expect(canvas.getActiveObject(), same(rect1));
    });

    test('collects topmost object when no dragging occurs', () {
      final rect1 = Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0});
      final rect2 = Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0});
      final rect3 = Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0});
      canvas.add([rect1, rect2, rect3]);
      setGroupSelector(canvas, x: 1, y: 1, deltaX: 0, deltaY: 0);
      expect(canvas.handleSelection(createPointerEvent()), isTrue);
      expect(canvas.getActiveObjects().length, 1);
      expect(canvas.getActiveObjects()[0], same(rect3));
    });

    test('returns false from handleMultiSelection when selectionKey is false',
        () {
      final rect = Rect(), rect2 = Rect();
      canvas.add([rect, rect2]);
      canvas.setActiveObject(rect);
      expect(canvas.handleMultiSelection(createPointerEvent(), rect2), isFalse);
    });

    test('finds target objects correctly with findTarget', () {
      final rect = makeRect({'left': 0, 'top': 0});
      canvas.add([rect]);
      final target =
          canvas.findTarget(createPointerEvent(clientX: 5, clientY: 5)).target;
      expect(target, same(rect));
      final target2 = canvas
          .findTarget(createPointerEvent(clientX: 30, clientY: 30))
          .target;
      expect(target2, isNull);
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

    test('discards active object on ActiveSelection', () {
      final group =
          ActiveSelection([makeRect(), makeRect()], {'canvas': canvas});
      canvas.setActiveObject(group);
      canvas.discardActiveObject();
      expect(canvas.getActiveObject(), isNull);
    });

    test('discards active object with internal method', () {
      canvas.add([makeRect()]);
      canvas.setActiveObject(canvas.item(0)!);
      expect(canvas.$discardActiveObject(), isTrue);
      expect(canvas.$discardActiveObject(), isFalse);
      expect(canvas.getActiveObject(), isNull);
    });

    test('cleans up transform when discarding active object', () {
      final e = createPointerEvent(clientX: 5, clientY: 5);
      final target = makeRect();
      canvas.add([target]);
      canvas.setActiveObject(target);
      canvas.$setupCurrentTransform(e, target, true);
      expect(canvas.$currentTransform, isNotNull);
      target.isMoving = true;
      canvas.$discardActiveObject();
      expect(canvas.$currentTransform, isNull);
      expect(target.isMoving, isFalse);
      expect(canvas.getActiveObject(), isNull);
    });

    test('discards active object and fires events', () {
      canvas.add([makeRect()]);
      canvas.setActiveObject(canvas.item(0)!);
      final group = Group([
        makeRect({'left': 10, 'top': 10}),
        makeRect({'left': 20, 'top': 20}),
      ]);
      canvas.setActiveObject(group);
      var selectionCleared = false;
      canvas.on('selection:cleared', (_) => selectionCleared = true);
      expect(canvas.discardActiveObject(), isTrue);
      expect(canvas.getActiveObject(), isNull);
      expect(canvas.discardActiveObject(), isFalse);
      expect(selectionCleared, isTrue);
    });

    test('refuses to discard active object when onDeselect returns true', () {
      final rect = _StubbornRect({'width': 10, 'height': 10});
      canvas.setActiveObject(rect);
      expect(canvas.discardActiveObject(), isFalse);
      expect(canvas.getActiveObject(), same(rect));
      canvas.clear();
      expect(canvas.getActiveObject(), isNull);
    });

    test('serializes to JSON with active selection', () {
      final rect = Rect({'width': 50, 'height': 50, 'left': 100, 'top': 100});
      final circle = Circle({'radius': 50, 'left': 50, 'top': 50});
      canvas.add([rect, circle]);
      final json = jsonEncode(canvas);
      final activeSelection = ActiveSelection();
      activeSelection.add([rect, circle]);
      canvas.setActiveObject(activeSelection);
      expect(jsonEncode(canvas), json);
    });

    test('produces same SVG with or without active selection', () {
      final rect = Rect({'width': 50, 'height': 50, 'left': 100, 'top': 100});
      final circle = Circle({'radius': 50, 'left': 50, 'top': 50});
      canvas.add([rect, circle]);
      final svg = canvas.toSVG();
      final activeSelection = ActiveSelection();
      activeSelection.add([rect, circle]);
      canvas.setActiveObject(activeSelection);
      expect(canvas.toSVG(), svg);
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
      final events = <String, FabricEvent>{};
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
      expect(down.data.containsKey('subTargets'), isTrue);
      expect((down.scenePoint as Point).eq(Point(5, 5)), isTrue);
      expect((down.viewportPoint as Point).eq(Point(5, 5)), isTrue);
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
      final el = web.document.createElement('canvas') as web.HTMLCanvasElement;
      web.document.body!.append(el);
      final c = Canvas(el);
      expect(el.parentElement!.getAttribute('data-fabric'), 'wrapper');
      expect(await c.dispose(), isTrue);
      expect(el.hasAttribute('data-fabric'), isFalse);
      expect(el.parentElement, same(web.document.body));
      el.remove();
    });
  });

  group('Selectable Canvas', () {
    test('_pointIsInObjectSelectionArea: points and selection area', () {
      final object = FabricObject({
        'left': 60,
        'top': 65,
        'width': 40,
        'height': 50,
        'angle': 0,
        'padding': 0,
      });
      final c = Canvas(null, {'renderOnAddRemove': false});
      c.add([object]);
      expect(c.$pointIsInObjectSelectionArea(object, Point(30, 30)), isFalse);
      expect(c.$pointIsInObjectSelectionArea(object, Point(40, 40)), isTrue);
      expect(c.$pointIsInObjectSelectionArea(object, Point(65, 50)), isTrue);
      expect(c.$pointIsInObjectSelectionArea(object, Point(45, 95)), isFalse);
      expect(c.$pointIsInObjectSelectionArea(object, Point(50, 30)), isFalse);
      expect(c.$pointIsInObjectSelectionArea(object, Point(90, 45)), isFalse);
    });

    FabricObject smallObject([double left = 0]) => FabricObject({
          'left': left,
          'top': 0,
          'width': 10,
          'height': 10,
          'padding': 0,
          'strokeWidth': 0,
        });

    test('the target returned will stop at the first non interactive container',
        () {
      final object = smallObject();
      final groupB =
          Group([object], {'interactive': true, 'subTargetCheck': true});
      final groupC =
          Group([groupB], {'interactive': false, 'subTargetCheck': true});
      final groupD =
          Group([groupC], {'interactive': true, 'subTargetCheck': true});
      final c = Canvas(null, {'renderOnAddRemove': false});
      c.add([groupD]);
      final info =
          c.searchPossibleTargets(c.getObjects(), groupD.getCenterPoint());
      expect(info.target, same(groupC));
      expect(info.subTargets, [same(object), same(groupB), same(groupC)]);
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
      final c = Canvas(null, {'renderOnAddRemove': false});
      c.add([groupE]);
      final info =
          c.searchPossibleTargets(c.getObjects(), groupD.getCenterPoint());
      expect(info.target, same(groupC));
      expect(info.subTargets,
          [same(object), same(groupB), same(groupC), same(groupD)]);
    });

    test('nested non interactive groups with subTargetCheck', () {
      final object = smallObject();
      final object2 = smallObject(20);
      final object3 = smallObject(40);
      final nestedGroup = Group(
          [object2, object3], {'interactive': false, 'subTargetCheck': true});
      final c = Canvas(null, {'renderOnAddRemove': false});
      final group = Group(
          [object, nestedGroup], {'interactive': true, 'subTargetCheck': true});
      c.add([group]);
      final object2Position = object2.getCenterPoint();
      expect(
        c.searchPossibleTargets(c.getObjects(), object2Position).target,
        same(nestedGroup),
      );
      nestedGroup.set({'interactive': true});
      expect(
        c.searchPossibleTargets(c.getObjects(), object2Position).target,
        same(object2),
      );
    });

    for (final controlKey in [
      'tl',
      'mt',
      'tr',
      'mr',
      'br',
      'mb',
      'bl',
      'ml',
      'mtr'
    ]) {
      for (final zoom in [false, true]) {
        test('should fire before:transform event $controlKey zoom: $zoom', () {
          final c = Canvas();
          final canvasOffset = c.calcOffset();
          final object = FabricObject({
            'left': 50,
            'top': 50,
            'width': 50,
            'height': 50,
          });
          c.add([object]);
          c.setActiveObject(object);
          if (zoom) {
            c.zoomToPoint(Point(25, 25), 2);
          }
          expect(c.$currentTransform, isNull);
          var fired = 0;
          c.on('before:transform', (_) => fired++);
          final corner = object.oCoords[controlKey]!.corner;
          final tl = corner.tl, tr = corner.tr, bl = corner.bl;
          c.getSelectionElement().dispatchEvent(createPointerEvent(
                clientX: canvasOffset.left + (tl.x + tr.x) / 2,
                clientY: canvasOffset.top + (tl.y + bl.y) / 2,
              ));
          expect(c.$currentTransform, isNotNull);
          expect(c.$currentTransform!.target, same(object));
          expect(c.$currentTransform!.corner, controlKey);
          expect(fired, 1);
          // release document listeners
          web.document.dispatchEvent(createPointerEvent(type: 'mouseup'));
        });
      }
    }

    test(
        '_discardActiveObject clears hovered target if it is the active selection',
        () {
      final objects = [FabricObject(), FabricObject()];
      final c = Canvas();
      c.add(objects);
      final as = ActiveSelection(objects);
      as.canvas = c;
      c.$hoveredTarget = as;
      c.setActiveObject(as);
      expect(c.$activeObject, same(as));
      expect(c.$hoveredTarget, same(as));
      c.discardActiveObject();
      expect(c.$activeObject, isNull);
      expect(c.$hoveredTarget, isNull);
    });
  });

  group('invalidating `_objectsToRender`', () {
    test('initial state', () {
      expect(Canvas().$objectsToRender, isNull);
    });

    test('mousedown', () {
      final c = Canvas();
      c.add([
        FabricObject({'width': 10, 'height': 10})
      ]);
      c.$objectsToRender = [];
      c
          .getSelectionElement()
          .dispatchEvent(createPointerEvent(clientX: 5, clientY: 5));
      expect(c.$objectsToRender, isNull);
      web.document.dispatchEvent(createPointerEvent(type: 'mouseup'));
    });

    test('object added/removed', () {
      final c = Canvas();
      c.$objectsToRender = [];
      final object = FabricObject({'width': 10, 'height': 10});
      c.add([object]);
      expect(c.$objectsToRender, isNull);
      c.$objectsToRender = [];
      c.remove([object]);
      expect(c.$objectsToRender, isNull);
    });

    test('stack change', () {
      final c = Canvas();
      final object = FabricObject({'width': 10, 'height': 10});
      final object2 =
          FabricObject({'left': 5, 'top': 5, 'width': 10, 'height': 10});
      c.add([object, object2]);
      c.$objectsToRender = [];
      c.sendObjectBackwards(object2);
      expect(c.$objectsToRender, isNull);
      c.$objectsToRender = [];
      c.bringObjectForward(object2);
      expect(c.$objectsToRender, isNull);
      c.$objectsToRender = [];
      c.bringObjectToFront(object);
      expect(c.$objectsToRender, isNull);
      c.$objectsToRender = [];
      c.sendObjectToBack(object);
      expect(c.$objectsToRender, isNull);
    });
  });
}
