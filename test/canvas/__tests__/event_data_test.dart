// Port of fabric.js `src/canvas/__tests__/eventData.test.ts`
// (+ `__snapshots__/eventData.test.ts.snap`).
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/canvas/selectable_canvas.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/circle.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/shapes/triangle.dart';
import 'package:fabric_dart/src/typedefs.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../../support/dom_events.dart';
import '../../support/matchers.dart' show jsRound;
import '../../support/utils.dart';

final TMat2D genericVpt = [2.3, 0, 0, 2.3, 120, 80];

/// TS `object.toJSON = vi.fn(() => key)`: names used to serialize objects in
/// the snapshots.
final Map<Object, String> _names = Map.identity();

void registerTestObjects(Map<String, FabricObject> objects) {
  objects.forEach((key, object) => _names[object] = key);
}

/// Spy on `fire` / `_checkTarget` / `getRetinaScaling` / `_getPointerImpl`
/// (TS `vi.spyOn(canvas, ...)`).
class SpyCanvas extends Canvas {
  SpyCanvas([super.el, super.options]);

  bool spyingFire = false;
  final List<List<Object?>> fireCalls = [];

  bool Function(FabricObject? obj, Point pointer)? checkTargetMock;
  final List<List<Object?>> checkTargetCalls = [];

  double? retinaScalingMock;

  bool spyingPointerImpl = false;
  final List<List<Object?>> pointerImplCalls = [];

  @override
  void fire(String eventName, [Object? options]) {
    if (spyingFire) fireCalls.add([eventName, options]);
    super.fire(eventName, options);
  }

  @override
  bool $checkTarget(FabricObject? obj, Point pointer) {
    final mock = checkTargetMock;
    if (mock == null) return super.$checkTarget(obj, pointer);
    checkTargetCalls.add([obj, pointer]);
    return mock(obj, pointer);
  }

  @override
  double getRetinaScaling() => retinaScalingMock ?? super.getRetinaScaling();

  @override
  Point $getPointerImpl(TPointerEvent e, [bool fromViewport = false]) {
    if (spyingPointerImpl) pointerImplCalls.add([e, fromViewport]);
    return super.$getPointerImpl(e, fromViewport);
  }
}

/// TS `vi.spyOn(target, 'fire')`.
class SpyFabricObject extends FabricObject {
  SpyFabricObject([super.options]);

  bool spyingFire = false;
  final List<List<Object?>> fireCalls = [];

  @override
  void fire(String eventName, [Object? options]) {
    if (spyingFire) fireCalls.add([eventName, options]);
    super.fire(eventName, options);
  }
}

/// TS `vi.spyOn(dragTarget, 'onDragStart').mockReturnValue(true)` and
/// `vi.spyOn(dragTarget, 'renderDragSourceEffect').mockImplementation(vi.fn())`.
class MockDragIText extends IText {
  MockDragIText(super.text);

  @override
  bool onDragStart(web.DragEvent e) => true;

  @override
  void renderDragSourceEffect([web.DragEvent? e]) {}
}

/// Serializes recorded `fire` calls the way the vitest snapshot does, using
/// the TS `snapshotOptions` (points rounded with `Math.round`).
Object? snapshotValue(Object? value) {
  if (value == null || value is bool || value is num || value is String) {
    return value;
  }
  if (value is Point) {
    return 'Point(${jsRound(value.x)}, ${jsRound(value.y)})';
  }
  if (value is FabricObject) {
    return _names[value] ?? value;
  }
  if (value is FabricEvent) return snapshotValue(value.data);
  if (value is Map) {
    return <String, Object?>{
      for (final e in value.entries) '${e.key}': snapshotValue(e.value),
    };
  }
  if (value is List) return value.map(snapshotValue).toList();
  if (value is Transform) return value;
  if (value is JSObject) {
    if (value.isA<web.MouseEvent>()) return 'MouseEvent';
    if (value.isA<web.CanvasRenderingContext2D>()) {
      return 'CanvasRenderingContext2d';
    }
  }
  return value;
}

List<Object?> snapshotCalls(List<List<Object?>> calls) =>
    calls.map((c) => [c[0], snapshotValue(c[1])]).toList();

// ---- values of the `.snap` file -------------------------------------------
const _e = 'MouseEvent';
const _dt = 'Drag Target';
String _pt(int x, int y) => 'Point($x, $y)';

Map<String, Object?> _pointerInfo({
  Object? target,
  Object? scene,
  Object? viewport,
}) =>
    {
      'e': _e,
      'scenePoint': scene ?? _pt(-30, -13),
      'subTargets': [],
      'target': target,
      'transform': null,
      'viewportPoint': viewport ?? _pt(50, 50),
    };

final Map<String, List<Object?>> htmlEventSnapshots = {
  'mousedown': [
    ['mouse:down:before', _pointerInfo()],
    [
      'mouse:down',
      {'alreadySelected': false, ..._pointerInfo()},
    ],
  ],
  'mouseenter': [
    [
      'mouse:over',
      {'e': _e, 'scenePoint': _pt(-30, -13), 'viewportPoint': _pt(50, 50)},
    ],
  ],
  'mouseleave': [],
  'mousemove': [
    ['mouse:move:before', _pointerInfo()],
    ['mouse:move', _pointerInfo()],
  ],
  'mouseout': [
    [
      'mouse:out',
      {
        'e': _e,
        'scenePoint': _pt(-30, -13),
        'target': null,
        'viewportPoint': _pt(50, 50),
      },
    ],
  ],
  'mouseover': [],
  'dblclick': [
    ['mouse:dblclick', _pointerInfo()],
  ],
  'wheel': [
    ['mouse:wheel', _pointerInfo()],
  ],
  'contextmenu': [
    [
      'contextmenu:before',
      {'e': _e, 'subTargets': [], 'target': null},
    ],
    [
      'contextmenu',
      {'e': _e, 'subTargets': [], 'target': null},
    ],
  ],
};

final List<Object?> mouseupSnapshot = [
  [
    'mouse:up:before',
    {'isClick': true, ..._pointerInfo()},
  ],
  [
    'mouse:up',
    {'isClick': true, ..._pointerInfo()},
  ],
];

final List<Object?> _dragstart = [
  'dragstart',
  {'e': _e, 'target': _dt},
];

Map<String, Object?> _dropInfo() => {
      'didDrop': false,
      'dragSource': _dt,
      'dropTarget': null,
      'e': _e,
      'scenePoint': _pt(-30, -13),
      'subTargets': [],
      'target': _dt,
      'viewportPoint': _pt(50, 50),
    };

final Map<String, List<Object?>> dragEventSnapshots = {
  'drag': [
    _dragstart,
    [
      'drag',
      {'dragSource': _dt, 'dropTarget': null, 'e': _e, 'target': _dt},
    ],
  ],
  'dragend': [
    _dragstart,
    [
      'dragend',
      {
        'didDrop': false,
        'dragSource': _dt,
        'dropTarget': null,
        'e': _e,
        'subTargets': [],
        'target': _dt,
      },
    ],
    [
      'mouse:up:before',
      {'isClick': false, ..._pointerInfo(target: _dt)},
    ],
    [
      'mouse:up',
      {'isClick': false, ..._pointerInfo(target: _dt)},
    ],
    [
      'after:render',
      {'ctx': 'CanvasRenderingContext2d'},
    ],
  ],
  'dragenter': [
    _dragstart,
    [
      'dragenter',
      {'dragSource': _dt, 'e': _e, 'subTargets': [], 'target': _dt},
    ],
    [
      'drag:enter',
      {
        'actualTarget': null,
        'dragSource': _dt,
        'e': _e,
        'previousActualTarget': null,
        'previousTarget': null,
        'scenePoint': _pt(-30, -13),
        'subTargets': [],
        'target': _dt,
        'viewportPoint': _pt(50, 50),
      },
    ],
  ],
  'dragleave': [
    _dragstart,
    [
      'dragleave',
      {'dragSource': _dt, 'e': _e, 'subTargets': [], 'target': null},
    ],
  ],
  'dragover': [
    _dragstart,
    [
      'dragover',
      {
        'canDrop': true,
        'dragSource': _dt,
        'dropTarget': _dt,
        'e': _e,
        'subTargets': [],
        'target': _dt,
      },
    ],
    [
      'drag:enter',
      {
        'actualTarget': null,
        'canDrop': false,
        'dragSource': _dt,
        'dropTarget': null,
        'e': _e,
        'previousActualTarget': null,
        'previousTarget': null,
        'scenePoint': _pt(-30, -13),
        'subTargets': [],
        'target': _dt,
        'viewportPoint': _pt(50, 50),
      },
    ],
  ],
  'drop': [
    _dragstart,
    ['drop:before', _dropInfo()],
    ['drop', _dropInfo()],
    ['drop:after', _dropInfo()],
  ],
};

final List<Object?> overOutTargetSnapshot = [
  [
    'mousemove:before',
    _pointerInfo(target: 'target', scene: _pt(5, 5), viewport: _pt(5, 5)),
  ],
  [
    'mouseover',
    {
      'actualTarget': 'target',
      'e': _e,
      'previousActualTarget': null,
      'previousTarget': null,
      'scenePoint': _pt(5, 5),
      'target': 'target',
      'viewportPoint': _pt(5, 5),
    },
  ],
  [
    'mousemove',
    _pointerInfo(target: 'target', scene: _pt(5, 5), viewport: _pt(5, 5)),
  ],
  [
    'mouseout',
    {
      'actualTarget': 'target',
      'e': _e,
      'nextActualTarget': null,
      'nextTarget': null,
      'scenePoint': _pt(20, 20),
      'target': 'target',
      'viewportPoint': _pt(20, 20),
    },
  ],
];

final List<Object?> overOutCanvasSnapshot = [
  [
    'mouse:move:before',
    _pointerInfo(target: 'target', scene: _pt(5, 5), viewport: _pt(5, 5)),
  ],
  [
    'mouse:over',
    {
      'actualTarget': 'target',
      'e': _e,
      'previousActualTarget': null,
      'previousTarget': null,
      'scenePoint': _pt(5, 5),
      'target': 'target',
      'viewportPoint': _pt(5, 5),
    },
  ],
  [
    'mouse:move',
    _pointerInfo(target: 'target', scene: _pt(5, 5), viewport: _pt(5, 5)),
  ],
  [
    'mouse:move:before',
    _pointerInfo(scene: _pt(20, 20), viewport: _pt(20, 20)),
  ],
  [
    'mouse:out',
    {
      'actualTarget': 'target',
      'e': _e,
      'nextActualTarget': null,
      'nextTarget': null,
      'scenePoint': _pt(20, 20),
      'target': 'target',
      'viewportPoint': _pt(20, 20),
    },
  ],
  [
    'mouse:move',
    _pointerInfo(scene: _pt(20, 20), viewport: _pt(20, 20)),
  ],
];

web.MouseEvent _mouse(String type, int x, int y, {int detail = 0}) =>
    web.MouseEvent(
        type, web.MouseEventInit(clientX: x, clientY: y, detail: detail));

/// TS `expect(info).toMatchObject({ target, subTargets, currentSubTargets })`.
void expectTargetInfo(
  FullTargetsInfoWithContainer info, {
  Object? target = _unset,
  List<FabricObject>? subTargets,
  List<FabricObject>? currentSubTargets,
}) {
  if (!identical(target, _unset)) {
    expect(info.target, same(target), reason: 'target');
  }
  if (subTargets != null) {
    expect(info.subTargets, orderedEquals(subTargets.map(same)),
        reason: 'subTargets');
  }
  if (currentSubTargets != null) {
    expect(info.currentSubTargets, orderedEquals(currentSubTargets.map(same)),
        reason: 'currentSubTargets');
  }
}

const Object _unset = Object();

void main() {
  group('Canvas event data', () {
    late SpyCanvas canvas;

    setUp(() {
      canvas = SpyCanvas();
      canvas.spyingFire = true;
    });

    tearDown(() {
      return canvas.dispose();
    });

    for (final type in [
      'mousedown',
      'mouseenter',
      'mouseleave',
      'mousemove',
      'mouseout',
      'mouseover',
      'dblclick',
      'wheel',
      'contextmenu',
    ]) {
      test('HTML event "$type" should fire a corresponding canvas event', () {
        canvas.setViewportTransform(genericVpt);
        dispatchChecked(
          canvas.getSelectionElement(),
          _mouse(type, 50, 50, detail: type == 'dblclick' ? 2 : 0),
        );
        expect(snapshotCalls(canvas.fireCalls), htmlEventSnapshots[type]);
      });
    }

    // must call mousedown for mouseup to be listened to
    test('HTML event "mouseup" should fire a corresponding canvas event', () {
      canvas.setViewportTransform(genericVpt);
      dispatchChecked(
          canvas.getSelectionElement(), _mouse('mousedown', 50, 50));
      canvas.fireCalls.clear();
      dispatchChecked(web.document, _mouse('mouseup', 50, 50));
      expect(snapshotCalls(canvas.fireCalls), mouseupSnapshot);
    });

    for (final type in [
      'drag',
      'dragend',
      'dragenter',
      'dragleave',
      'dragover',
      'drop',
    ]) {
      test('HTML event "$type" should fire a corresponding canvas event', () {
        canvas.setViewportTransform(genericVpt);
        // select target and mock some essentials for events to fire
        final dragTarget = MockDragIText('Drag Target');
        registerTestObjects({'Drag Target': dragTarget});
        canvas.add([dragTarget]);
        canvas.setActiveObject(dragTarget);
        canvas.fireCalls.clear();
        final evt = _mouse('dragstart', 50, 50);
        canvas.$cacheTransformEventData(evt);
        dispatchChecked(canvas.getSelectionElement(), evt);
        dispatchChecked(canvas.getSelectionElement(), _mouse(type, 50, 50));
        expect(snapshotCalls(canvas.fireCalls), dragEventSnapshots[type]);
      });
    }

    test('getScenePoint', () {
      final canvas = SpyCanvas(null, {
        'enableRetinaScaling': true,
        'width': 200,
        'height': 200,
      });
      canvas.retinaScalingMock = 200;
      canvas.spyingPointerImpl = true;
      // PORT NOTE: TS also mocks `upperCanvasEl.getBoundingClientRect` and the
      // `width`/`height` getters of the element; DOM getters can't be mocked
      // from Dart. They only affect the computed value, which this test does
      // not assert (it compares the result with the cached `_scenePoint`).
      final spy = canvas.pointerImplCalls;
      final ev = _mouse('mousemove', 50, 50);
      final point = canvas.getScenePoint(ev);
      expect(spy.length, 1);
      expect(spy[0][0], same(ev));
      expect(spy[0][1], isFalse);
      canvas.$cacheTransformEventData(ev);
      expect(point.eq(canvas.$scenePoint!), isTrue);
      expect(spy.length, 2);
      expect(spy[1][0], same(ev));
      expect(spy[1][1], isTrue);
    });
  });

  group('Event targets', () {
    test('A selected subtarget should not fire an event twice', () {
      final target = FabricObject();
      final group = Group([
        target
      ], {
        'subTargetCheck': true,
        'interactive': true,
      });
      final canvas = SpyCanvas();
      canvas.add([group]);
      var targetSpy = 0;
      target.on('mousedown', (_) => targetSpy++);
      canvas.checkTargetMock = (_, __) => true;
      dispatchChecked(
          canvas.getSelectionElement(), _mouse('mousedown', 50, 50));
      expect(targetSpy, 1);
    });

    test('mouseover and mouseout with subTargetCheck', () {
      final rect1 = FabricObject({
        'width': 5,
        'height': 5,
        'left': 7.5,
        'top': 2.5,
        'strokeWidth': 0,
      });
      final rect2 = FabricObject({
        'width': 5,
        'height': 5,
        'left': 7.5,
        'top': 7.5,
        'strokeWidth': 0,
      });
      final rect3 = FabricObject({
        'width': 5,
        'height': 5,
        'left': 2.5,
        'top': 7.5,
        'strokeWidth': 0,
      });
      final rect4 = FabricObject({
        'width': 5,
        'height': 5,
        'left': 2.5,
        'top': 2.5,
        'strokeWidth': 0,
      });
      final rect5 = FabricObject({
        'width': 5,
        'height': 5,
        'left': 5,
        'top': 5,
        'strokeWidth': 0,
      });
      final group1 = Group([
        rect1,
        rect2
      ], {
        'subTargetCheck': true,
      });
      final group2 = Group([
        rect3,
        rect4
      ], {
        'subTargetCheck': true,
      });
      // a group with 2 groups, with 2 rects each, one group left one group right
      // each with 2 rects vertically aligned
      final group = Group([
        group1,
        group2
      ], {
        'subTargetCheck': true,
      });

      final enter = <FabricEvent>[];
      final exit = <FabricEvent>[];

      List<Object?> getTargetsFromEventStream(List<FabricEvent> mock) =>
          mock.map((args) => args.target).toList();

      final objects = <String, FabricObject>{
        'rect1': rect1,
        'rect2': rect2,
        'rect3': rect3,
        'rect4': rect4,
        'rect5': rect5,
        'group1': group1,
        'group2': group2,
        'group': group,
      };
      registerTestObjects(objects);

      for (final object in objects.values) {
        object.on('mouseover', enter.add);
        object.on('mouseout', exit.add);
      }

      final canvas = Canvas();
      canvas.add([group, rect5]);

      void fire(int x, int y) {
        enter.clear();
        exit.clear();
        dispatchChecked(
            canvas.getSelectionElement(), _mouse('mousemove', x, y));
      }

      fire(1, 1);
      expect(getTargetsFromEventStream(enter), [group, rect4, group2]);
      expect(getTargetsFromEventStream(exit), []);

      fire(5, 5);
      expect(getTargetsFromEventStream(enter), [rect5]);
      expect(getTargetsFromEventStream(exit), [group, rect4, group2]);

      fire(9, 9);
      expect(getTargetsFromEventStream(enter), [group, rect2, group1]);
      expect(getTargetsFromEventStream(exit), [rect5]);

      fire(9, 1);
      expect(getTargetsFromEventStream(enter), [rect1]);
      expect(getTargetsFromEventStream(exit), [rect2]);
    });

    group('findTarget', () {
      test(
          'collect every hit in nested groups from top to bottom (requires search-all traversal)',
          () {},
          skip: 'test.todo in the TS spec');

      test(
          'searchPossibleTargets stops at the first hit and collects its nested targets',
          () async {
        final subTarget1 = FabricObject();
        final target1 = Group([
          subTarget1
        ], {
          'subTargetCheck': true,
          'interactive': true,
        });
        final subTarget2 = FabricObject();
        final target2 = Group([
          subTarget2
        ], {
          'subTargetCheck': true,
        });
        final parent = Group([
          target1,
          target2
        ], {
          'subTargetCheck': true,
          'interactive': true,
        });
        registerTestObjects({
          'subTarget1': subTarget1,
          'target1': target1,
          'subTarget2': subTarget2,
          'target2': target2,
          'parent': parent,
        });

        final canvas = SpyCanvas();
        try {
          canvas.add([parent]);
          canvas.checkTargetMock = (_, __) => true;
          final checkTarget = canvas.checkTargetCalls;
          final point = Point();
          final found = canvas.searchPossibleTargets([parent], point);

          expect(found.target, same(target2));
          expect(found.container, same(parent));
          expect(found.subTargets, [subTarget2, target2]);
          expect(
              checkTarget.any(
                  (c) => identical(c[0], target1) && identical(c[1], point)),
              isFalse);
          expect(
              checkTarget.any(
                  (c) => identical(c[0], subTarget1) && identical(c[1], point)),
              isFalse);
        } finally {
          await canvas.dispose();
        }
      });

      test('searchPossibleTargets', () {
        final subTarget = FabricObject();
        final target = Group([
          subTarget
        ], {
          'subTargetCheck': true,
        });
        final parent = Group([
          target
        ], {
          'subTargetCheck': true,
          'interactive': true,
        });
        registerTestObjects(
            {'subTarget': subTarget, 'target': target, 'parent': parent});

        final canvas = SpyCanvas();
        canvas.add([parent]);

        canvas.checkTargetMock = (_, __) => true;
        final found = canvas.searchPossibleTargets([parent], Point());
        expect(found.target, same(target));
        expect(found.container, same(parent));
        expect(found.subTargets, [subTarget, target]);
      });

      test('searchPossibleTargets with selection', () {
        final subTarget = FabricObject();
        final target = Group([
          subTarget
        ], {
          'subTargetCheck': true,
        });
        final other = FabricObject();
        final activeSelection = ActiveSelection();
        registerTestObjects({
          'subTarget': subTarget,
          'target': target,
          'other': other,
          'activeSelection': activeSelection,
        });

        final canvas = SpyCanvas(null, {'activeSelection': activeSelection});
        canvas.add([other, target]);
        activeSelection.add([target, other]);
        canvas.setActiveObject(activeSelection);

        canvas.checkTargetMock = (_, __) => true;
        final found =
            canvas.searchPossibleTargets([activeSelection], Point(0, 0));
        expect(found.target, same(activeSelection));
        expect(found.subTargets, isEmpty);
      });

      test('findTarget preserveObjectStacking false', () {
        final rect = FabricObject({
          'left': 5,
          'top': 5,
          'width': 10,
          'height': 10,
          'controls': <String, dynamic>{},
        });
        final rectOver = FabricObject({
          'left': 5,
          'top': 5,
          'width': 10,
          'height': 10,
          'controls': <String, dynamic>{},
        });
        registerTestObjects({'rect': rect, 'rectOver': rectOver});

        final canvas = Canvas(null, {'preserveObjectStacking': false});
        canvas.add([rect, rectOver]);
        canvas.setActiveObject(rect);

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 5, clientY: 5)),
          target: rect,
          subTargets: [],
        );
      });

      test('findTarget preserveObjectStacking true', () {
        final rect = FabricObject({
          'left': 15,
          'top': 15,
          'width': 30,
          'height': 30,
        });
        final rectOver = FabricObject({
          'left': 15,
          'top': 15,
          'width': 30,
          'height': 30,
        });
        registerTestObjects({'rect': rect, 'rectOver': rectOver});

        final canvas = Canvas(null, {'preserveObjectStacking': true});
        canvas.add([rect, rectOver]);

        final e = createPointerEvent(clientX: 15, clientY: 15, shiftKey: true);
        final e2 = createPointerEvent(clientX: 4, clientY: 4);

        expectTargetInfo(
          canvas.findTarget(e),
          target: rectOver,
          subTargets: [],
          // 'Should return the rectOver, rect is not considered'
        );

        canvas.setActiveObject(rect);
        expectTargetInfo(
          canvas.findTarget(e),
          target: rectOver,
          subTargets: [],
          // 'Should still return rectOver because is above active object'
        );

        expectTargetInfo(
          canvas.findTarget(e2),
          target: rect,
          subTargets: [],
          // 'Should rect because a corner of the activeObject has been hit'
        );

        canvas.altSelectionKey = 'shiftKey';
        expectTargetInfo(
          canvas.findTarget(e),
          target: rect,
          subTargets: [],
          // 'Should rect because active and altSelectionKey is pressed'
        );
      });

      test('findTarget with subTargetCheck', () {
        final canvas = Canvas();
        final rect =
            FabricObject({'left': 0, 'top': 0, 'width': 10, 'height': 10});
        final rect2 = FabricObject({
          'left': 30,
          'top': 30,
          'width': 10,
          'height': 10,
        });
        final group = Group([rect, rect2]);
        registerTestObjects({'rect': rect, 'rect2': rect2, 'group': group});
        canvas.add([group]);

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 5, clientY: 5)),
          target: group,
          subTargets: [],
        );

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 35, clientY: 35)),
          target: group,
          subTargets: [],
        );

        group.subTargetCheck = true;
        group.setCoords();

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 5, clientY: 5)),
          target: group,
          subTargets: [rect],
        );

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 15, clientY: 15)),
          target: group,
          subTargets: [],
        );

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 35, clientY: 35)),
          target: group,
          subTargets: [rect2],
        );
      });

      test('findTarget with subTargetCheck and canvas zoom', () {
        final nested1 = FabricObject({
          'left': 50,
          'top': 50,
          'width': 100,
          'height': 100,
          'fill': 'yellow',
        });
        final nested2 = FabricObject({
          'width': 100,
          'height': 100,
          'left': 150,
          'top': 150,
          'fill': 'purple',
        });
        final nestedGroup = Group([
          nested1,
          nested2
        ], {
          'scaleX': 0.5,
          'scaleY': 0.5,
          'subTargetCheck': true,
        });
        nestedGroup.setPositionByOrigin(Point(0, 100), 'left', 'top');
        final rect1 = FabricObject({
          'left': 50,
          'top': 50,
          'width': 100,
          'height': 100,
          'fill': 'red',
        });
        final rect2 = FabricObject({
          'width': 100,
          'height': 100,
          'left': 150,
          'top': 150,
          'fill': 'blue',
        });
        final group = Group([
          rect1,
          rect2,
          nestedGroup
        ], {
          'subTargetCheck': true,
        });
        group.setPositionByOrigin(Point(-50, -150), 'left', 'top');

        registerTestObjects({
          'rect1': rect1,
          'rect2': rect2,
          'nested1': nested1,
          'nested2': nested2,
          'nestedGroup': nestedGroup,
          'group': group,
        });

        final canvas = Canvas(null, {
          'viewportTransform': [0.1, 0, 0, 0.1, 100, 200],
        });
        canvas.add([group]);

        for (final (x, y, sub) in [
          (96, 186, rect1),
          (98, 188, rect1),
          (100, 190, rect1),
          (102, 192, rect1),
          (104, 194, rect1),
          (106, 196, rect2),
        ]) {
          expectTargetInfo(
            canvas.findTarget(createPointerEvent(clientX: x, clientY: y)),
            target: group,
            subTargets: [sub],
          );
        }
      });

      for (final preserveObjectStacking in [true, false]) {
        test(
            'findTarget on activeObject with subTargetCheck and preserveObjectStacking $preserveObjectStacking',
            () {
          final rect = FabricObject({
            'left': 5,
            'top': 5,
            'width': 10,
            'height': 10,
          });
          final rect2 = FabricObject({
            'left': 35,
            'top': 35,
            'width': 10,
            'height': 10,
          });
          final group = Group([rect, rect2], {'subTargetCheck': true});
          registerTestObjects({'rect': rect, 'rect2': rect2, 'group': group});

          final canvas =
              Canvas(null, {'preserveObjectStacking': preserveObjectStacking});
          canvas.add([group]);
          canvas.setActiveObject(group);

          expectTargetInfo(
            canvas.findTarget(createPointerEvent(clientX: 9, clientY: 9)),
            target: group,
            subTargets: [rect],
          );
        });
      }

      test('findTarget with perPixelTargetFind', () {
        final triangle = Triangle({'width': 30, 'height': 30});
        registerTestObjects({'triangle': triangle});

        final canvas = Canvas();
        canvas.add([triangle]);

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 5, clientY: 5)),
          target: triangle,
          subTargets: [],
        );

        canvas.perPixelTargetFind = true;

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 5, clientY: 5)),
          subTargets: [],
        );
        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 15, clientY: 15)),
          target: triangle,
          subTargets: [],
        );
      });

      group('findTarget with perPixelTargetFind in nested group', () {
        ({
          Canvas canvas,
          Triangle deepTriangle,
          Triangle triangle2,
          Circle deepCircle,
          Circle circle2,
          Rect rect2,
          Rect deepRect,
          Group deepGroup,
          Group group2,
          Group group3,
        }) prepareTest() {
          final deepTriangle = Triangle({
            'left': 15,
            'top': 15,
            'width': 30,
            'height': 30,
            'fill': 'yellow',
          });
          final triangle2 = Triangle({
            'width': 30,
            'height': 30,
            'angle': 100,
            'fill': 'pink',
          });
          triangle2.setPositionByOrigin(Point(100, 120), 'left', 'top');
          final deepCircle = Circle({
            'radius': 30,
            'top': 30,
            'left': 60,
            'fill': 'blue',
          });
          final circle2 = Circle({
            'scaleX': 2,
            'scaleY': 2,
            'radius': 10,
            'fill': 'purple',
          });
          circle2.setPositionByOrigin(Point(-20, 120), 'left', 'top');

          final deepRect = Rect({
            'width': 50,
            'height': 30,
            'fill': 'red',
            'skewX': 40,
            'skewY': 20,
          });
          deepRect.setPositionByOrigin(Point(110, 10), 'left', 'top');

          final rect2 = Rect({
            'width': 100,
            'height': 80,
            'top': 90,
            'left': 110,
            'fill': 'green',
          });
          final deepGroup = Group([
            deepTriangle,
            deepCircle,
            deepRect
          ], {
            'subTargetCheck': true,
          });
          final group2 = Group([
            deepGroup,
            circle2,
            rect2,
            triangle2
          ], {
            'subTargetCheck': true,
          });
          final group3 = Group([group2], {'subTargetCheck': true});

          registerTestObjects({
            'deepTriangle': deepTriangle,
            'triangle2': triangle2,
            'deepCircle': deepCircle,
            'circle2': circle2,
            'rect2': rect2,
            'deepRect': deepRect,
            'deepGroup': deepGroup,
            'group2': group2,
            'group3': group3,
          });

          final canvas = Canvas(null, {'perPixelTargetFind': true});
          canvas.add([group3]);

          return (
            canvas: canvas,
            deepTriangle: deepTriangle,
            triangle2: triangle2,
            deepCircle: deepCircle,
            circle2: circle2,
            rect2: rect2,
            deepRect: deepRect,
            deepGroup: deepGroup,
            group2: group2,
            group3: group3,
          );
        }

        for (final (clientX, clientY) in const [
          (5, 5),
          (21, 9),
          (37, 7),
          (89, 47),
          (16, 122),
          (127, 37),
          (87, 139),
        ]) {
          // vitest `%s` formatting of `{ x, y }`
          test('transparent hit on { x: $clientX, y: $clientY }', () {
            final canvas = prepareTest().canvas;
            expectTargetInfo(
              canvas.findTarget(
                  createPointerEvent(clientX: clientX, clientY: clientY)),
              subTargets: [],
            );
          });
        }

        test('findTarget with perPixelTargetFind in nested group', () {
          final t = prepareTest();
          final canvas = t.canvas;

          expectTargetInfo(
            canvas.findTarget(createPointerEvent(clientX: 15, clientY: 15)),
            target: t.group3,
            subTargets: [t.deepTriangle, t.deepGroup, t.group2],
          );

          expectTargetInfo(
            canvas.findTarget(createPointerEvent(clientX: 50, clientY: 20)),
            target: t.group3,
            subTargets: [t.deepCircle, t.deepGroup, t.group2],
          );

          expectTargetInfo(
            canvas.findTarget(createPointerEvent(clientX: 117, clientY: 16)),
            target: t.group3,
            subTargets: [t.deepRect, t.deepGroup, t.group2],
          );

          expectTargetInfo(
            canvas.findTarget(createPointerEvent(clientX: 100, clientY: 90)),
            target: t.group3,
            subTargets: [t.rect2, t.group2],
          );

          expectTargetInfo(
            canvas.findTarget(createPointerEvent(clientX: 9, clientY: 145)),
            target: t.group3,
            subTargets: [t.circle2, t.group2],
          );

          expectTargetInfo(
            canvas.findTarget(createPointerEvent(clientX: 66, clientY: 143)),
            target: t.group3,
            subTargets: [t.triangle2, t.group2],
          );
        });
      });

      test('findTarget on active selection', () {
        final rect1 = FabricObject({
          'left': 6,
          'top': 6,
          'width': 10,
          'height': 10,
        });
        final rect2 = FabricObject({
          'left': 25,
          'top': 25,
          'width': 10,
          'height': 10,
        });
        final rect3 = FabricObject({
          'left': 25,
          'top': 5,
          'width': 10,
          'height': 10,
        });
        final activeSelection = ActiveSelection([
          rect1,
          rect2
        ], {
          'subTargetCheck': true,
          'cornerSize': 2,
        });
        registerTestObjects({
          'rect1': rect1,
          'rect2': rect2,
          'rect3': rect3,
          'activeSelection': activeSelection,
        });

        final canvas = Canvas(null, {'activeSelection': activeSelection});
        canvas.add([rect1, rect2, rect3]);
        canvas.setActiveObject(activeSelection);

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 5, clientY: 5)),
          target: activeSelection,
          subTargets: [rect1],
        );

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 40, clientY: 15)),
          subTargets: [],
        );
        expect(activeSelection.$$corner, isNull);

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 1, clientY: 1)),
          target: activeSelection,
          subTargets: [rect1],
        );
        expect(activeSelection.$$corner, 'tl');

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 0, clientY: 0)),
          target: activeSelection,
          subTargets: [],
        );
        expect(activeSelection.$$corner, 'tl');

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 25, clientY: 5)),
          target: activeSelection,
          subTargets: [],
          // 'Should not return the rect behind active selection'
        );

        canvas.discardActiveObject();
        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 25, clientY: 5)),
          target: rect3,
          subTargets: [],
          // 'Should return the rect after clearing selection'
        );
      });

      test('findTarget on active selection with perPixelTargetFind', () {
        final rect1 = Rect({
          'left': 5,
          'top': 5,
          'width': 10,
          'height': 10,
        });
        final rect2 = Rect({
          'left': 25,
          'top': 25,
          'width': 10,
          'height': 10,
        });
        final activeSelection = ActiveSelection([rect1, rect2]);
        registerTestObjects({
          'rect1': rect1,
          'rect2': rect2,
          'activeSelection': activeSelection,
        });

        final canvas = Canvas(null, {
          'activeSelection': activeSelection,
          'perPixelTargetFind': true,
          'preserveObjectStacking': true,
        });
        canvas.add([rect1, rect2]);
        canvas.setActiveObject(activeSelection);

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 8, clientY: 8)),
          target: activeSelection,
          subTargets: [],
        );

        expectTargetInfo(
          canvas.findTarget(createPointerEvent(clientX: 15, clientY: 15)),
          currentSubTargets: [],
          subTargets: [],
        );
      });
    });

    test('should fire mouse over/out events on target', () {
      final target = SpyFabricObject({'width': 10, 'height': 10});
      final canvas = SpyCanvas();
      canvas.add([target]);
      registerTestObjects({'target': target});
      target.spyingFire = true;
      canvas.spyingFire = true;
      final enter = _mouse('mousemove', 5, 5);
      final exit = _mouse('mousemove', 20, 20);
      canvas.$onMouseMove(enter);
      canvas.$onMouseMove(exit);
      expect(snapshotCalls(target.fireCalls), overOutTargetSnapshot);
      expect(snapshotCalls(canvas.fireCalls), overOutCanvasSnapshot);
    });
  });
}
