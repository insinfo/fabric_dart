// Port of fabric.js `src/shapes/Group.spec.ts`
// (+ `__snapshots__/Group.spec.ts.snap`).
//
// `vi.spyOn(obj, 'method')` is replaced by subclasses recording the calls.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/canvas/selectable_canvas.dart';
import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/layout_manager/index.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shadow.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/image.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:fabric_dart/src/util/internals/console.dart';
import 'package:fabric_dart/src/util/misc/is_transparent.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/matchers.dart';
import '../support/utils.dart';

({Group group, List<FabricObject> originalObjs}) makeGenericGroup(
    [Map<String, dynamic>? options]) {
  final objs = <FabricObject>[FabricObject(), FabricObject()];
  final group = Group(objs, options);
  return (group: group, originalObjs: objs);
}

Group makeGroupWith2Objects() =>
    Group(makeRects(2, {'strokeWidth': 0}), {'strokeWidth': 0});

Group makeGroupWith2ObjectsWithOpacity() {
  final g = makeGroupWith2Objects();
  final objs = g.getObjects();
  objs[0].opacity = 0.5;
  objs[1].opacity = 0.8;
  return g;
}

Group makeGroupWith2ObjectsAndNoExport() {
  final g = makeGroupWith2Objects();
  final objs = g.getObjects();
  objs[1].excludeFromExport = true;
  return g;
}

Group makeGroupWith4Objects() => Group(makeRects(4));

/// Spy on `layoutManager.performLayout` (calls through).
class _SpyLayoutManager extends LayoutManager {
  final List<LayoutContext> calls = [];

  @override
  void performLayout(LayoutContext context) {
    calls.add(context);
    super.performLayout(context);
  }
}

class _SpyObject extends FabricObject {
  bool spying = false;
  final List<List<Object?>> fireCalls = [];

  @override
  void fire(String eventName, [Object? options]) {
    if (spying) fireCalls.add([eventName, options]);
    super.fire(eventName, options);
  }
}

class _SpyGroup extends Group {
  _SpyGroup([super.objects]);

  bool spying = false;
  final List<List<FabricObject>> removeCalls = [];
  final List<List<Object?>> exitGroupCalls = [];
  final List<List<Object?>> enterGroupCalls = [];

  @override
  List<FabricObject> remove(List<FabricObject> objects) {
    if (spying) removeCalls.add(objects);
    return super.remove(objects);
  }

  @override
  void exitGroup(FabricObject object, [bool? removeParentTransform]) {
    if (spying) exitGroupCalls.add([object, removeParentTransform]);
    super.exitGroup(object, removeParentTransform);
  }

  @override
  void enterGroup(FabricObject object, [bool? removeParentTransform]) {
    if (spying) enterGroupCalls.add([object, removeParentTransform]);
    super.enterGroup(object, removeParentTransform);
  }
}

Rect _smallRect(num pos, {bool objectCaching = false}) => Rect({
      'top': pos,
      'left': pos,
      'width': 2,
      'height': 2,
      'strokeWidth': 0,
      'fill': 'red',
      'opacity': 1,
      'objectCaching': objectCaching,
    });

void main() {
  group('Group', () {
    test('avoid mutations to passed objects array', () {
      final r = makeGenericGroup();

      r.group.add([FabricObject()]);

      expect(identical(r.group.$objects, r.originalObjs), isFalse);
      expect(r.originalObjs, hasLength(2));
      expect(r.group.$objects, hasLength(3));
    });

    test(
        'fromObject restores values as they are, ignoring specific width/height/top/left that could come from layout',
        () async {
      final objectData = <String, dynamic>{
        'width': 2,
        'height': 3,
        'left': 7,
        'top': 5.5,
        'strokeWidth': 0,
        'objects': [
          Rect({
            'width': 100,
            'height': 100,
            'top': 50,
            'left': 50,
            'strokeWidth': 0,
          }).toObject(),
        ],
      };

      final group = await Group.fromObject(objectData);
      expect(group.width, objectData['width']);
      expect(group.height, objectData['height']);
      expect(group.left, objectData['left']);
      expect(group.top, objectData['top']);
      group.triggerLayout();
      expect(group.width, 100);
      expect(group.height, 100);
    });

    test('fromObject with images', () async {
      final objs = <FabricObject>[
        FabricObject(),
        FabricObject(),
        FabricImage(web.HTMLImageElement()),
      ];
      final group = Group(objs);
      final jsonData = group.toObject();
      final abortController = web.AbortController();
      abortController.abort();
      try {
        await Group.fromObject(jsonData, {'signal': abortController.signal});
      } catch (e) {
        expect(e is SignalAbortedError, isTrue);
        expect((e as SignalAbortedError).message,
            "fabric: loadImage 'options.signal' is in 'aborted' state");
      }
    });

    group('With fit-content layout manager', () {
      test('will serialize correctly without default values', () {
        final group = makeGenericGroup({
          'clipPath': Rect({'width': 30, 'height': 30}),
          'layoutManager': LayoutManager(FitContentLayout()),
          'includeDefaultValues': false,
        }).group;
        final serialized = group.toObject();
        expect(serialized['layoutManager'], isNull);
      });

      test(
          'Group initialization will calculate correct width/height ignoring passed width and height',
          () {
        final objectOptions = {
          'width': 2,
          'height': 3,
          'left': 6,
          'top': 4,
          'strokeWidth': 0,
        };
        final group = Group([
          Rect({
            'width': 100,
            'height': 100,
            'top': 0,
            'left': 0,
            'strokeWidth': 0,
          }),
        ], objectOptions);
        expect(group.width, 100);
        expect(group.height, 100);
      });

      test(
          'Group initialization will calculate width/height ignoring the passed one',
          () {
        final objectOptions = {
          'width': 2,
          'height': 3,
          'left': 6,
          'top': 4,
          'strokeWidth': 0,
        };
        final group = Group([
          Rect({
            'width': 100,
            'height': 100,
            'top': 0,
            'left': 0,
            'strokeWidth': 0,
          }),
        ], objectOptions);
        expect(group.left, 6);
        expect(group.top, 4);
      });

      test(
          'Group initialization will calculate size and position if nothing is passed',
          () {
        final group = Group([
          Rect({
            'width': 100,
            'height': 100,
            'top': 50,
            'left': 60,
            'strokeWidth': 0,
          }),
        ], {
          'strokeWidth': 0
        });
        expect(group.left, 60);
        expect(group.top, 50);
        expect(group.width, 100);
        expect(group.height, 100);
      });

      test('fit-content layout will change position or size', () {
        final group = makeGenericGroup({
          'top': 30,
          'left': 10,
          'width': 40,
          'height': 50,
        }).group;
        expect(group.top, 30);
        expect(group.left, 10);
        expect(group.width, 1);
        expect(group.height, 1);
        group.add([
          Rect({'width': 1000, 'height': 1500, 'top': -500, 'left': -400})
        ]);
        // group position and size will not change
        expect(group.top, -500);
        expect(group.left, -400);
        expect(group.width, 1001);
        expect(group.height, 1501);
      });
    });

    group('With fixed layout', () {
      test('will serialize and deserialize correctly', () async {
        final group = makeGenericGroup({
          'width': 40,
          'height': 50,
          'layoutManager': LayoutManager(FixedLayout()),
        }).group;
        final serialized = group.toObject();
        expect(serialized['layoutManager'],
            equals({'type': 'layoutManager', 'strategy': 'fixed'}));
        final restoredGroup = await Group.fromObject(serialized);
        expect(restoredGroup.layoutManager, isA<LayoutManager>());
        expect(restoredGroup.layoutManager.strategy, isA<FixedLayout>());
      });

      test('will serialize correctly without default values', () {
        final group = makeGenericGroup({
          'width': 40,
          'height': 50,
          'layoutManager': LayoutManager(FixedLayout()),
          'includeDefaultValues': false,
        }).group;
        final serialized = group.toObject();
        expect(serialized['layoutManager'],
            equals({'type': 'layoutManager', 'strategy': 'fixed'}));
      });

      test('Fixed layout will not change position or size', () {
        final group = makeGenericGroup({
          'top': 30,
          'left': 10,
          'width': 40,
          'height': 50,
          'layoutManager': LayoutManager(FixedLayout()),
        }).group;
        expect(group.top, 30);
        expect(group.left, 10);
        expect(group.width, 40);
        expect(group.height, 50);
        group.add([
          Rect({'width': 1000, 'height': 1000, 'top': -500, 'left': -500})
        ]);
        // group position and size will not change
        expect(group.top, 30);
        expect(group.left, 10);
        expect(group.width, 40);
        expect(group.height, 50);
      });
    });

    group('With clip-path layout', () {
      test('will serialize and deserialize correctly', () async {
        final group = makeGenericGroup({
          'clipPath': Rect({'width': 30, 'height': 30}),
          'layoutManager': LayoutManager(ClipPathLayout()),
        }).group;
        final serialized = group.toObject();
        expect(serialized['layoutManager'],
            equals({'type': 'layoutManager', 'strategy': 'clip-path'}));
        final restoredGroup = await Group.fromObject(serialized);
        expect(restoredGroup.layoutManager, isA<LayoutManager>());
        expect(restoredGroup.layoutManager.strategy, isA<ClipPathLayout>());
      });

      test('will serialize correctly without default values', () {
        final group = makeGenericGroup({
          'clipPath': Rect({'width': 30, 'height': 30}),
          'layoutManager': LayoutManager(ClipPathLayout()),
          'includeDefaultValues': false,
        }).group;
        final serialized = group.toObject();
        expect(serialized['layoutManager'],
            equals({'type': 'layoutManager', 'strategy': 'clip-path'}));
      });

      test('clip-path layout will not change position or size', () {
        final group = makeGenericGroup({
          'top': 20,
          'left': 40,
          'clipPath': Rect({'width': 30, 'height': 10}),
          'layoutManager': LayoutManager(ClipPathLayout()),
        }).group;
        expect(group.top, 20);
        expect(group.left, 40);
        // TODO BUG: this should be 30
        expect(group.width, 31);
        expect(group.height, 11);
        group.add([
          Rect({'width': 1000, 'height': 1000, 'top': -500, 'left': -500})
        ]);
        // group position and size will not change
        expect(group.top, 20);
        expect(group.left, 40);
        // TODO BUG: this should be 30
        expect(group.width, 31);
        expect(group.height, 11);
      });
    });

    test('triggerLayout should preform layout, layoutManager is defined', () {
      final spy = _SpyLayoutManager();
      final group = Group([], {'layoutManager': spy});
      expect(group.layoutManager, isNotNull);
      spy.calls.clear();

      group.triggerLayout();
      final fixedLayout = FixedLayout();
      group.triggerLayout(ImperativeLayoutOptions(strategy: fixedLayout));
      expect(spy.calls, hasLength(2));
      // toHaveBeenNthCalledWith(1, { target: group, type: 'imperative' })
      expect(spy.calls[0].target, same(group));
      expect(spy.calls[0].type, 'imperative');
      expect(spy.calls[0].strategy, isNull);
      expect(spy.calls[0].bubbles, isNull);
      expect(spy.calls[0].deep, isNull);
      expect(spy.calls[0].overrides, isNull);
      // toHaveBeenNthCalledWith(2, { strategy, target: group, type: 'imperative' })
      expect(spy.calls[1].strategy, same(fixedLayout));
      expect(spy.calls[1].target, same(group));
      expect(spy.calls[1].type, 'imperative');
      expect(spy.calls[1].bubbles, isNull);
      expect(spy.calls[1].deep, isNull);
    });

    test('adding and removing an object', () {
      final object = _SpyObject();
      final group = _SpyGroup([object]);
      final group2 = _SpyGroup();
      final canvas = Canvas();

      object.spying = true;
      group.spying = true;
      group2.spying = true;

      expect(object.group, same(group));
      expect(object.parent, same(group));
      expect(object.canvas, isNull);

      canvas.add([group, group2]);
      expect(object.canvas, same(canvas));

      group2.add([object]);
      expect(object.group, same(group2));
      expect(object.parent, same(group2));
      expect(object.canvas, same(canvas));
      expect(group.removeCalls, contains(equals([object])));
      expect(group.exitGroupCalls, contains(equals([object, null])));
      expect(group2.enterGroupCalls, contains(equals([object, true])));
      expect(
          object.fireCalls[0],
          equals([
            'removed',
            {'target': group}
          ]));
      expect(
          object.fireCalls[1],
          equals([
            'added',
            {'target': group2}
          ]));

      group2.remove([object]);
      expect(
          object.fireCalls[2],
          equals([
            'removed',
            {'target': group2}
          ]));
      expect(object.group, isNull);
      expect(object.parent, isNull);
      expect(object.canvas, isNull);

      expect(object.fireCalls, hasLength(3));
    });

    final canvas = StaticCanvas(null, {
      'enableRetinaScaling': false,
      'width': 600,
      'height': 600,
    });

    tearDown(() {
      canvas.clear();
      canvas.backgroundColor =
          SelectableCanvas.getDefaults()['backgroundColor'];
      canvas.calcOffset();
    });

    test('constructor', () {
      final group = makeGroupWith2Objects();

      expect(group, isNotNull);
      expect(group, isA<Group>(), reason: 'should be instance of Group');
    });

    test('toString', () {
      final group = makeGroupWith2Objects();
      expect(group.toString(), '#<Group: (2)>',
          reason: 'should return proper representation');
    });

    test('getObjects', () {
      final rect1 = Rect(), rect2 = Rect();
      final group = Group([rect1, rect2]);

      expect(group.getObjects, isA<Function>());
      expect(group.getObjects(), isA<List>(), reason: 'should be an array');
      expect(group.getObjects().length, 2, reason: 'should have 2 items');
      expect(group.getObjects(), equals([rect1, rect2]),
          reason:
              'should return deepEqual objects as those passed to constructor');
    });

    test('add', () {
      final group = makeGroupWith2Objects();
      final rect1 = Rect(), rect2 = Rect(), rect3 = Rect();

      group.add([rect1]);
      expect(group.item(group.size() - 1), same(rect1),
          reason: 'last object should be newly added one');
      expect(group.getObjects().length, 3, reason: 'there should be 3 objects');

      group.add([rect2, rect3]);
      expect(group.item(group.size() - 1), same(rect3),
          reason: 'last object should be last added one');
      expect(group.size(), 5, reason: 'there should be 5 objects');
    });

    test('remove', () {
      final rect1 = Rect(), rect2 = Rect(), rect3 = Rect();
      final group = Group([rect1, rect2, rect3]);

      var fired = false;
      final targets = <FabricObject>[];

      expect(rect1.group, same(group), reason: 'group should be referenced');
      expect(rect1.parent, same(group), reason: 'parent should be referenced');

      group.on('object:removed', (opt) {
        targets.add(opt.target as FabricObject);
      });

      rect1.on('removed', (opt) {
        expect(opt.target, same(group),
            reason: 'group should not be referenced');
        expect(rect1.group, isNull, reason: 'group should not be referenced');
        expect(rect1.parent, isNull, reason: 'parent should not be referenced');
        fired = true;
      });

      final removed = group.remove([rect2]);
      expect(removed, equals([rect2]), reason: 'should return removed objects');
      expect(group.getObjects(), equals([rect1, rect3]),
          reason: 'should remove object properly');

      final removed2 = group.remove([rect1, rect3]);
      expect(removed2, equals([rect1, rect3]),
          reason: 'should return removed objects');
      expect(group.isEmpty(), isTrue, reason: 'group should be empty');
      expect(fired, isTrue, reason: 'should have fired removed event on rect1');
      expect(targets, equals([rect2, rect1, rect3]),
          reason: 'should contain removed objects');
    });

    test('size', () {
      final group = makeGroupWith2Objects();

      expect(group.size(), 2);
      group.add([Rect()]);
      expect(group.size(), 3);
      group.remove([group.getObjects()[0]]);
      group.remove([group.getObjects()[0]]);
      expect(group.size(), 1);
    });

    test('set', () {
      final group = makeGroupWith2Objects(),
          firstObject = group.getObjects()[0];

      group.set('opacity', 0.12345);
      expect(group.get('opacity'), 0.12345,
          reason: 'group\'s "own" property should be set properly');
      expect(firstObject.get('opacity'), 1,
          reason: "objects' value of non delegated property should stay same");

      group.set('left', 1234);
      expect(group.get('left'), 1234,
          reason: 'group\'s own "left" property should be set properly');
      expect(firstObject.get('left') != 1234, isTrue,
          reason: "objects' value should not be affected");

      group.set({'left': 888, 'top': 999});
      expect(group.get('left'), 888,
          reason:
              'group\'s own "left" property should be set properly via object');
      expect(group.get('top'), 999,
          reason:
              'group\'s own "top" property should be set properly via object');
    });

    test('contains', () {
      final rect1 = Rect(), rect2 = Rect(), notIncludedRect = Rect();
      final group = Group([rect1, rect2]);

      expect(group.contains(rect1), isTrue,
          reason: 'should contain first object');
      expect(group.contains(rect2), isTrue,
          reason: 'should contain second object');
      expect(group.contains(notIncludedRect), isFalse,
          reason: 'should report not-included one properly');
    });

    test('toObject', () {
      final group = makeGroupWith2Objects();

      final clone = group.toObject();

      final expectedObject = <String, dynamic>{
        'version': VERSION,
        'type': 'Group',
        'originX': 'center',
        'originY': 'center',
        'left': 90,
        'top': 130,
        'width': 80,
        'height': 60,
        'fill': 'rgb(0,0,0)',
        'stroke': null,
        'strokeWidth': 0,
        'strokeDashArray': null,
        'strokeLineCap': 'butt',
        'strokeDashOffset': 0,
        'strokeLineJoin': 'miter',
        'strokeMiterLimit': 4,
        'scaleX': 1,
        'scaleY': 1,
        'shadow': null,
        'visible': true,
        'backgroundColor': '',
        'angle': 0,
        'flipX': false,
        'flipY': false,
        'opacity': 1,
        'fillRule': 'nonzero',
        'paintFirst': 'fill',
        'globalCompositeOperation': 'source-over',
        'skewX': 0,
        'skewY': 0,
        'objects': clone['objects'],
        'strokeUniform': false,
        'subTargetCheck': false,
        'interactive': false,
        'layoutManager': {
          'type': 'layoutManager',
          'strategy': 'fit-content',
        },
      };

      expect(clone, equals(expectedObject));

      expect(identical(group, clone), isFalse,
          reason: 'should produce different object');
      expect(!identical(group.getObjects(), clone['objects']), isTrue,
          reason: 'should produce different object array');
      expect(!identical(group.getObjects()[0], (clone['objects'] as List)[0]),
          isTrue,
          reason: 'should produce different objects in array');
    });

    test('toObject without default values', () {
      final group = makeGroupWith2Objects();
      group.includeDefaultValues = false;
      final clone = group.toObject();
      final objects = [
        {
          'version': VERSION,
          'type': 'Rect',
          'left': 25,
          'top': -25,
          'width': 30,
          'height': 10,
          'strokeWidth': 0,
        },
        {
          'version': VERSION,
          'type': 'Rect',
          'left': -35,
          'top': 10,
          'width': 10,
          'height': 40,
          'strokeWidth': 0,
        },
      ];
      expect(
          clone,
          equals({
            'version': VERSION,
            'type': 'Group',
            'left': 90,
            'top': 130,
            'width': 80,
            'height': 60,
            'objects': objects,
          }));
    });

    test('toObject with excludeFromExport set on an object', () {
      final group = makeGroupWith2Objects();
      final group2 = makeGroupWith2ObjectsAndNoExport();
      final clone = group.toObject();
      final clone2 = group2.toObject();
      expect(
        clone2['objects'],
        equals(group2.$objects
            .where((obj) => !obj.excludeFromExport)
            .map((obj) => obj.toObject())
            .toList()),
      );
      clone.remove('objects');
      clone2.remove('objects');
      expect(clone, equals(clone2));
    });

    test('render', () {
      final group = makeGroupWith2Objects();
      expect(group.render, isA<Function>());
    });

    test('item', () {
      final group = makeGroupWith2Objects();

      expect(group.item(0), same(group.getObjects()[0]));
      expect(group.item(1), same(group.getObjects()[1]));
      expect(group.item(9999), isNull);
    });

    test('moveObjectTo', () {
      final group = makeGroupWith4Objects(),
          groupEl1 = group.getObjects()[0],
          groupEl2 = group.getObjects()[1],
          groupEl3 = group.getObjects()[2],
          groupEl4 = group.getObjects()[3];

      // [ 1, 2, 3, 4 ]
      expect(group.item(0), same(groupEl1));
      expect(group.item(1), same(groupEl2));
      expect(group.item(2), same(groupEl3));
      expect(group.item(3), same(groupEl4));
      expect(group.item(9999), isNull);

      group.moveObjectTo(group.item(0)!, 3);

      // moved 1 to level 3 — [2, 3, 4, 1]
      expect(group.item(3), same(groupEl1));
      expect(group.item(0), same(groupEl2));
      expect(group.item(1), same(groupEl3));
      expect(group.item(2), same(groupEl4));
      expect(group.item(9999), isNull);

      group.moveObjectTo(group.item(0)!, 2);

      // moved 2 to level 2 — [3, 4, 2, 1]
      expect(group.item(3), same(groupEl1));
      expect(group.item(2), same(groupEl2));
      expect(group.item(0), same(groupEl3));
      expect(group.item(1), same(groupEl4));
      expect(group.item(9999), isNull);
    });

    test('complexity', () {
      final group = makeGroupWith2Objects();
      expect(group.complexity(), 2);
    });

    test('removeAll', () {
      final group = makeGroupWith2Objects(),
          firstObject = group.item(0)!,
          initialLeftValue = 115,
          initialTopValue = 105;

      expect(initialLeftValue != firstObject.get('left'), isTrue);
      expect(initialTopValue != firstObject.get('top'), isTrue);

      final objects = group.getObjects();
      expect(group.removeAll(), equals(objects),
          reason: 'should remove all objects');
      expect(firstObject.get('left'), initialLeftValue,
          reason: 'should restore initial left value');
      expect(firstObject.get('top'), initialTopValue,
          reason: 'should restore initial top value');
    });

    test('containsPoint', () {
      final group = makeGroupWith2Objects();
      (group.set({'originX': 'center', 'originY': 'center'}) as Group)
          .setCoords();

      //  Rect #1     top: 100, left: 100, width: 30, height: 10
      //  Rect #2     top: 120, left: 50, width: 10, height: 40

      expect(group.containsPoint(Point(0, 0)), isFalse);

      group.scale(2);
      expect(group.containsPoint(Point(50, 120)), isTrue);
      expect(group.containsPoint(Point(100, 160)), isTrue);
      expect(group.containsPoint(Point(0, 0)), isFalse);

      group.scale(1);
      group.padding = 30;
      group.setCoords();
      expect(group.containsPoint(Point(50, 120)), isTrue);
      expect(group.containsPoint(Point(100, 170)), isFalse);
      expect(group.containsPoint(Point(0, 0)), isFalse);
    });

    test('forEachObject', () {
      final group = makeGroupWith2Objects();

      final iteratedObjects = <FabricObject>[];
      group.forEachObject((groupObject, index, array) {
        iteratedObjects.add(groupObject);
      });

      expect(iteratedObjects[0], same(group.getObjects()[0]),
          reason: 'iteration give back objects in same order');
      expect(iteratedObjects[1], same(group.getObjects()[1]),
          reason: 'iteration give back objects in same order');
    });

    test('fromObject', () async {
      final group = makeGroupWith2ObjectsWithOpacity();

      final groupObject = group.toObject();

      final newGroupFromObject = await Group.fromObject(groupObject);

      final objectFromOldGroup = group.toObject();
      final objectFromNewGroup = newGroupFromObject.toObject();

      expect(newGroupFromObject, isA<Group>());

      expect((objectFromOldGroup['objects'] as List)[0],
          equals((objectFromNewGroup['objects'] as List)[0]));
      expect((objectFromOldGroup['objects'] as List)[1],
          equals((objectFromNewGroup['objects'] as List)[1]));
      expect(objectFromOldGroup, equals(objectFromNewGroup));
    });

    test('fromObject with clipPath', () async {
      final clipPath = Rect({
        'width': 500,
        'height': 250,
        'top': 0,
        'left': 0,
        'absolutePositioned': true,
      });

      final groupObject = Group([
        Rect({'width': 100, 'height': 100, 'fill': 'red'}),
        Rect({'width': 100, 'height': 100, 'fill': 'yellow', 'left': 100}),
        Rect({'width': 100, 'height': 100, 'fill': 'blue', 'top': 100}),
        Rect({
          'width': 100,
          'height': 100,
          'fill': 'green',
          'left': 100,
          'top': 100
        }),
      ]);
      groupObject.clipPath = clipPath;

      final groupToObject = groupObject.toObject();

      final newGroupFromObject = await Group.fromObject(groupToObject);
      final objectFromNewGroup = newGroupFromObject.toObject();

      expect(newGroupFromObject, isA<Group>());
      expect(newGroupFromObject.clipPath, isA<Rect>(),
          reason: 'clipPath has been restored');
      expect(objectFromNewGroup, equals(groupToObject),
          reason: 'double serialization gives same results');
    });

    test('fromObject restores aCoords', () async {
      final group = makeGroupWith2ObjectsWithOpacity();

      final groupObject = group.toObject();
      groupObject['subTargetCheck'] = true;

      final newGroupFromObject = await Group.fromObject(groupObject);
      expect(newGroupFromObject.$objects[0].aCoords?.tl, isNotNull,
          reason: 'acoords 0 are restored');
      expect(newGroupFromObject.$objects[1].aCoords?.tl, isNotNull,
          reason: 'acoords 1 are restored');
    });

    test('fromObject does not delete objects from source', () async {
      final group = makeGroupWith2ObjectsWithOpacity();
      final groupObject = group.toObject();

      final newGroupFromObject = await Group.fromObject(groupObject);
      expect(newGroupFromObject.getProperty('objects'), isNull,
          reason: 'the objects array has not been pulled in');
      expect(groupObject['objects'], isNotNull,
          reason: 'the objects array has not been deleted from object source');
    });

    test('toSVG', () {
      final group = makeGroupWith2Objects();
      const expectedSVG =
          '<g transform="matrix(1 0 0 1 90 130)"  >\n<g style=""   >\n\t\t<g transform="matrix(1 0 0 1 25 -25)"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  x="-15" y="-5" rx="0" ry="0" width="30" height="10" />\n</g>\n\t\t<g transform="matrix(1 0 0 1 -35 10)"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  x="-5" y="-20" rx="0" ry="0" width="10" height="40" />\n</g>\n</g>\n</g>\n';
      expect(group.toSVG(), expectedSVG);
    });

    test('toSVG with a clipPath', () {
      final group = makeGroupWith2Objects();
      group.clipPath = Rect({'width': 100, 'height': 100});
      // snapshot `Group > toSVG with a clipPath 1`
      expect(
        group.toSVG(),
        equalsSVG(
            '<g transform="matrix(1 0 0 1 90 130)" clip-path="url(#SVGID)"  >\n<clipPath id="SVGID" >\n\t<rect transform="matrix(1 0 0 1 0 0)" x="-50" y="-50" rx="0" ry="0" width="100" height="100" />\n</clipPath>\n<g style=""   >\n\t\t<g transform="matrix(1 0 0 1 25 -25)"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  x="-15" y="-5" rx="0" ry="0" width="30" height="10" />\n</g>\n\t\t<g transform="matrix(1 0 0 1 -35 10)"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  x="-5" y="-20" rx="0" ry="0" width="10" height="40" />\n</g>\n</g>\n</g>\n'),
      );
    });

    test('toSVG with a clipPath absolutePositioned', () {
      final group = makeGroupWith2Objects();
      group.clipPath = Rect({'width': 100, 'height': 100});
      group.clipPath!.absolutePositioned = true;
      // snapshot `Group > toSVG with a clipPath absolutePositioned 1`
      expect(
        group.toSVG(),
        equalsSVG(
            '<g clip-path="url(#SVGID)"  >\n<g transform="matrix(1 0 0 1 90 130)"  >\n<clipPath id="SVGID" >\n\t<rect transform="matrix(1 0 0 1 0 0)" x="-50" y="-50" rx="0" ry="0" width="100" height="100" />\n</clipPath>\n<g style=""   >\n\t\t<g transform="matrix(1 0 0 1 25 -25)"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  x="-15" y="-5" rx="0" ry="0" width="30" height="10" />\n</g>\n\t\t<g transform="matrix(1 0 0 1 -35 10)"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  x="-5" y="-20" rx="0" ry="0" width="10" height="40" />\n</g>\n</g>\n</g>\n</g>\n'),
      );
    });

    test('toSVG with a group as a clipPath', () {
      final group = makeGroupWith2Objects();
      group.clipPath = makeGroupWith2Objects();
      const expectedSVG =
          '<g transform="matrix(1 0 0 1 90 130)" clip-path="url(#CLIPPATH_0)"  >\n<clipPath id="CLIPPATH_0" >\n\t\t<rect transform="matrix(1 0 0 1 115 105)" x="-15" y="-5" rx="0" ry="0" width="30" height="10" />\n\t\t<rect transform="matrix(1 0 0 1 55 140)" x="-5" y="-20" rx="0" ry="0" width="10" height="40" />\n</clipPath>\n<g style=""   >\n\t\t<g transform="matrix(1 0 0 1 25 -25)"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  x="-15" y="-5" rx="0" ry="0" width="30" height="10" />\n</g>\n\t\t<g transform="matrix(1 0 0 1 -35 10)"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  x="-5" y="-20" rx="0" ry="0" width="10" height="40" />\n</g>\n</g>\n</g>\n';
      expect(group.toSVG(), equalsSVG(expectedSVG));
    });

    test('cloning group with 2 objects', () async {
      final group = makeGroupWith2Objects();
      final clone = await group.clone();

      expect(identical(clone, group), isFalse,
          reason: 'should be different instance');
      expect(clone.toObject(), equals(group.toObject()),
          reason: 'should have same properties');
    });

    test('get with locked objects', () {
      final group = makeGroupWith2Objects();

      expect(group.get('lockMovementX'), false);

      // TODO acitveGroup (commented out in the TS spec)

      group.set('lockMovementX', true);
      expect(group.get('lockMovementX'), true);
    });

    test('object stacking methods with group objects', () {
      final textBg = Rect({
        'fill': '#abc',
        'width': 100,
        'height': 100,
      });

      final text = FabricText('text');
      final obj = FabricObject();
      final group = Group([textBg, text, obj]);

      canvas.add([group]);

      expect(group.getObjects(), equals([textBg, text, obj]));

      group.dirty = false;
      group.bringObjectToFront(textBg);
      expect(group.getObjects(), equals([text, obj, textBg]));
      expect(group.dirty, isTrue, reason: 'should invalidate group');

      group.dirty = false;
      group.sendObjectToBack(textBg);
      expect(group.getObjects(), equals([textBg, text, obj]));
      expect(group.dirty, isTrue, reason: 'should invalidate group');

      group.dirty = false;
      group.bringObjectToFront(textBg);
      expect(group.getObjects(), equals([text, obj, textBg]));
      expect(group.dirty, isTrue, reason: 'should invalidate group');

      group.dirty = false;
      group.bringObjectToFront(textBg);
      expect(group.getObjects(), equals([text, obj, textBg]),
          reason: 'has no effect');
      expect(group.dirty == false, isTrue,
          reason: 'should not invalidate group');

      group.dirty = false;
      group.sendObjectToBack(textBg);
      expect(group.getObjects(), equals([textBg, text, obj]));
      expect(group.dirty, isTrue, reason: 'should invalidate group');

      group.dirty = false;
      group.sendObjectToBack(textBg);
      expect(group.getObjects(), equals([textBg, text, obj]),
          reason: 'has no effect');
      expect(group.dirty == false, isTrue,
          reason: 'should not invalidate group');

      group.dirty = false;
      group.sendObjectBackwards(obj);
      expect(group.getObjects(), equals([textBg, obj, text]));
      expect(group.dirty, isTrue, reason: 'should invalidate group');

      group.dirty = false;
      group.bringObjectForward(text);
      expect(group.getObjects(), equals([textBg, obj, text]),
          reason: 'has no effect');
      expect(group.dirty == false, isTrue,
          reason: 'should not invalidate group');

      group.dirty = false;
      group.bringObjectForward(obj);
      expect(group.getObjects(), equals([textBg, text, obj]));
      expect(group.dirty, isTrue, reason: 'should invalidate group');

      group.dirty = false;
      group.bringObjectForward(textBg);
      expect(group.getObjects(), equals([text, textBg, obj]));
      expect(group.dirty, isTrue, reason: 'should invalidate group');

      group.dirty = false;
      group.moveObjectTo(obj, 2);
      expect(group.getObjects(), equals([text, textBg, obj]),
          reason: 'has no effect');
      expect(group.dirty == false, isTrue,
          reason: 'should not invalidate group');

      group.dirty = false;
      group.moveObjectTo(obj, 0);
      expect(group.getObjects(), equals([obj, text, textBg]));
    });

    test('group reference on an object', () {
      final group = makeGroupWith2Objects();
      final firstObjInGroup = group.getObjects()[0];
      final secondObjInGroup = group.getObjects()[1];

      expect(firstObjInGroup.group, same(group));
      expect(secondObjInGroup.group, same(group));
      expect(firstObjInGroup.parent, same(group));
      expect(secondObjInGroup.parent, same(group));

      group.remove([firstObjInGroup]);
      expect(firstObjInGroup.group, isNull,
          reason: 'group should be undefined');
      expect(firstObjInGroup.parent, isNull,
          reason: 'parent should be undefined');
    });

    test('insertAt', () {
      final rect1 = Rect({'id': 1}),
          rect2 = Rect({'id': 2}),
          rect3 = Rect({'id': 3}),
          rect4 = Rect({'id': 4}),
          rect5 = Rect({'id': 5}),
          rect6 = Rect({'id': 6}),
          rect7 = Rect({'id': 7}),
          rect8 = Rect({'id': 8}),
          group = Group(),
          control = <Rect>[],
          fired = <Rect>[],
          firingControl = <Rect>[];

      group.add([rect1, rect2]);
      control.addAll([rect1, rect2]);

      void equalsControl(String description) {
        expect(group.getObjects().map((o) => o.get('id')).toList(),
            equals(control.map((o) => o.get('id')).toList()),
            reason: 'should equal control array $description');
        expect(group.getObjects(), equals(control),
            reason: 'should equal control array $description');
        expect(fired.map((o) => o.get('id')).toList(),
            equals(firingControl.map((o) => o.get('id')).toList()),
            reason: 'fired events should equal control array $description');
        expect(fired, equals(firingControl),
            reason: 'fired events should equal control array $description');
      }

      expect(group.$onObjectAdded, isA<Function>(),
          reason: 'has a standard _onObjectAdded method');
      for (final obj in [
        rect1,
        rect2,
        rect3,
        rect4,
        rect5,
        rect6,
        rect7,
        rect8
      ]) {
        obj.on('added', (e) {
          expect(e.target, same(group));
          fired.add(obj);
        });
      }

      group.insertAt(1, [rect3]);
      control.insert(1, rect3);
      firingControl.add(rect3);
      equalsControl('rect3');
      group.insertAt(0, [rect4]);
      control.insert(0, rect4);
      firingControl.add(rect4);
      equalsControl('rect4');
      group.insertAt(2, [rect5]);
      control.insert(2, rect5);
      firingControl.add(rect5);
      equalsControl('rect5');
      group.insertAt(2, [rect6]);
      control.insert(2, rect6);
      firingControl.add(rect6);
      equalsControl('rect6');
      group.insertAt(3, [rect7, rect8]);
      control.insertAll(3, [rect7, rect8]);
      firingControl.addAll([rect7, rect8]);
      equalsControl('rect7');
    });

    test('dirty flag propagation from children up', () {
      final g1 = makeGroupWith4Objects();
      final obj = g1.item(0)!;
      g1.dirty = false;
      obj.dirty = false;
      g1.ownCaching = true;
      expect(g1.dirty, false, reason: 'Group has no dirty flag set');
      obj.set('fill', 'red');
      expect(obj.dirty, true, reason: 'Obj has dirty flag set');
      expect(g1.dirty, true, reason: 'Group has dirty flag set');
    });

    test(
        'dirty flag propagation from children up does not happen if value does not change really',
        () {
      final g1 = makeGroupWith4Objects();
      final obj = g1.item(0)!;
      obj.fill = 'red';
      g1.dirty = false;
      obj.dirty = false;
      g1.ownCaching = true;
      expect(obj.dirty, false, reason: 'Obj has no dirty flag set');
      expect(g1.dirty, false, reason: 'Group has no dirty flag set');
      obj.set('fill', 'red');
      expect(obj.dirty, false, reason: 'Obj has no dirty flag set');
      expect(g1.dirty, false, reason: 'Group has no dirty flag set');
    });

    test('dirty flag propagation from children up with', () {
      final g1 = makeGroupWith4Objects();
      final obj = g1.item(0)!;
      g1.dirty = false;
      obj.dirty = false;
      // specify that the group is caching or the test will fail under node since the
      // object caching is disabled by default
      g1.ownCaching = true;
      expect(g1.dirty, false, reason: 'Group has no dirty flag set');
      obj.set('angle', 5);
      expect(obj.dirty, false, reason: 'Obj has dirty flag still false');
      expect(g1.dirty, true, reason: 'Group has dirty flag set');
    });

    test(
        '_getCacheCanvasDimensions returns dimensions and zoom for cache canvas are influenced by group',
        () {
      final g1 = makeGroupWith4Objects();
      final obj = g1.item(0)!;
      final dims = obj.$getCacheCanvasDimensions();
      g1.scaleX = 2;
      final dims2 = obj.$getCacheCanvasDimensions();
      expect(dims2.width - 2, (dims.width - 2) * g1.scaleX,
          reason: 'width of cache has increased with group scale');
    });

    test('test group - pixels.', () {
      final rect1 = Rect({
            'top': 2,
            'left': 2,
            'width': 2,
            'height': 2,
            'strokeWidth': 0,
            'fill': 'red',
            'opacity': 1,
            'objectCaching': false,
          }),
          rect2 = Rect({
            'top': 6,
            'left': 6,
            'width': 2,
            'height': 2,
            'strokeWidth': 0,
            'fill': 'red',
            'opacity': 1,
            'objectCaching': false,
          }),
          group = Group([
            rect1,
            rect2
          ], {
            'opacity': 1,
            'fill': '',
            'strokeWidth': 0,
            'objectCaching': false,
          }),
          ctx = canvas.contextContainer!;

      canvas.add([group]);
      canvas.renderAll();

      expect(canvas.enableRetinaScaling, false,
          reason: 'enable retina scaling is off');
      expect(isTransparent(ctx, 0, 0, 0), true, reason: '0,0 is transparent');
      expect(isTransparent(ctx, 1, 1, 0), false, reason: '1,1 is opaque');
      expect(isTransparent(ctx, 2, 2, 0), false, reason: '2,2 is opaque');
      expect(isTransparent(ctx, 3, 3, 0), true, reason: '3,3 is transparent');
      expect(isTransparent(ctx, 4, 4, 0), true, reason: '4,4 is transparent');
      expect(isTransparent(ctx, 5, 5, 0), false, reason: '5,5 is opaque');
      expect(isTransparent(ctx, 6, 6, 0), false, reason: '6,6 is opaque');
      expect(isTransparent(ctx, 7, 7, 0), true, reason: '7,7 is transparent');
    });

    test('group add', () {
      final rect1 = _smallRect(1),
          rect2 = _smallRect(5),
          group = Group([rect1], {'layoutManager': LayoutManager()});

      final coords = group.aCoords;
      group.add([rect2]);
      final newCoords = group.aCoords;
      expect(identical(coords, newCoords), isFalse,
          reason: 'object coords have been recalculated - add');
    });

    test('group add edge cases', () {
      final rect1 = _smallRect(1),
          rect2 = _smallRect(5),
          group = Group([rect1]);

      //  duplicate
      expect(group.canEnterGroup(rect1), isFalse);
      group.add([rect1]);
      expect(group.getObjects(), equals([rect1]));
      //  duplicate on same call
      expect(group.canEnterGroup(rect2), isTrue);
      group.add([rect2, rect2]);
      expect(group.getObjects(), equals([rect1, rect2]));
      //  adding self
      expect(group.canEnterGroup(group), isFalse);
      group.insertAt(0, [group]);
      expect(group.getObjects(), equals([rect1, rect2]));
      //  nested object should be removed from group
      final nestedGroup = Group([rect1]);
      expect(group.canEnterGroup(nestedGroup), isTrue);
      group.add([nestedGroup]);
      expect(group.getObjects(), equals([rect2, nestedGroup]));
      //  circular group
      final circularGroup = Group([group]);
      expect(group.canEnterGroup(circularGroup), isFalse,
          reason: 'circular group should be denied entry');
      group.add([circularGroup]);
      expect(group.getObjects(), equals([rect2, nestedGroup]),
          reason: 'objects should not have changed');
    });

    test('group remove', () {
      final rect1 = _smallRect(1),
          rect2 = _smallRect(5),
          group = Group([rect1, rect2], {'layoutManager': LayoutManager()});

      final coords = group.aCoords;
      group.remove([rect2]);
      final newCoords = group.aCoords;
      expect(identical(coords, newCoords), isFalse,
          reason: 'object coords have been recalculated - remove');
    });

    test('willDrawShadow', () {
      final rect1 = _smallRect(1),
          rect2 = _smallRect(5),
          rect3 = _smallRect(5),
          rect4 = _smallRect(5),
          group = Group([rect1, rect2]),
          group2 = Group([rect3, rect4]),
          group3 = Group([group, group2]);

      expect(group3.willDrawShadow(), false,
          reason: 'group will not cast shadow because objects do not have it');
      group3.shadow = Shadow({'offsetX': 1, 'offsetY': 2});
      expect(group3.willDrawShadow(), true,
          reason: 'group will cast shadow because group itself has shadow');
      group3.shadow = null;
      group2.shadow = Shadow({'offsetX': 1, 'offsetY': 2});
      expect(group3.willDrawShadow(), true,
          reason: 'group will cast shadow because inner group2 has shadow');
      group2.shadow = null;
      rect1.shadow = Shadow({'offsetX': 1, 'offsetY': 2});
      expect(group3.willDrawShadow(), true,
          reason: 'group will cast shadow because inner rect1 has shadow');
      expect(group.willDrawShadow(), true,
          reason: 'group will cast shadow because inner rect1 has shadow');
      expect(group2.willDrawShadow(), false,
          reason: 'group will not cast shadow because no child has shadow');
    });

    test('willDrawShadow with no offsets', () {
      final rect1 = _smallRect(1),
          rect2 = _smallRect(5),
          rect3 = _smallRect(5),
          rect4 = _smallRect(5),
          group = Group([rect1, rect2]),
          group2 = Group([rect3, rect4]),
          group3 = Group([group, group2]);

      expect(group3.willDrawShadow(), false,
          reason: 'group will not cast shadow because objects do not have it');
      group3.shadow = Shadow({'offsetX': 0, 'offsetY': 0});
      expect(group3.willDrawShadow(), false,
          reason:
              'group will NOT cast shadow because group itself has shadow but not offsets');
      group3.shadow = Shadow({'offsetX': 2, 'offsetY': 0});
      expect(group3.willDrawShadow(), true,
          reason:
              'group will cast shadow because group itself has shadow and one offsetX different than 0');
      group3.shadow = Shadow({'offsetX': 0, 'offsetY': 2});
      expect(group3.willDrawShadow(), true,
          reason:
              'group will cast shadow because group itself has shadow and one offsetY different than 0');
      group3.shadow = Shadow({'offsetX': -2, 'offsetY': 0});
      expect(group3.willDrawShadow(), true,
          reason:
              'group will cast shadow because group itself has shadow and one offsetX different than 0');
      group3.shadow = Shadow({'offsetX': 0, 'offsetY': -2});
      expect(group3.willDrawShadow(), true,
          reason:
              'group will cast shadow because group itself has shadow and one offsetY different than 0');
      rect1.shadow = Shadow({'offsetX': 1, 'offsetY': 2});
      group3.shadow = Shadow({'offsetX': 0, 'offsetY': 0});
      expect(group3.willDrawShadow(), true,
          reason:
              'group will cast shadow because group itself will not, but rect 1 will');
    });

    test('shouldCache', () {
      final rect1 = _smallRect(1, objectCaching: true),
          rect2 = _smallRect(5, objectCaching: true),
          rect3 = _smallRect(5, objectCaching: true),
          rect4 = _smallRect(5, objectCaching: true),
          group = Group([rect1, rect2], {'objectCaching': true}),
          group2 = Group([rect3, rect4], {'objectCaching': true}),
          group3 = Group([group, group2], {'objectCaching': true});

      expect(group3.shouldCache(), true,
          reason: 'group3 will cache because no child has shadow');
      expect(group2.shouldCache(), false,
          reason:
              'group2 will not cache because is drawing on parent group3 cache');
      expect(rect3.shouldCache(), false,
          reason:
              'rect3 will not cache because is drawing on parent2 group cache');
      group2.shadow = Shadow({'offsetX': 2, 'offsetY': 0});
      rect1.shadow = Shadow({'offsetX': 0, 'offsetY': 2});

      expect(group3.shouldCache(), false,
          reason: 'group3 will cache because children have shadow');
      expect(group2.shouldCache(), true,
          reason:
              'group2 will cache because is not drawing on parent group3 cache and no children have shadow');
      expect(group.shouldCache(), false,
          reason:
              'group will not cache because even if is not drawing on parent group3 cache children have shadow');

      expect(rect1.shouldCache(), true,
          reason: 'rect1 will cache because none of its parent is caching');
      expect(rect3.shouldCache(), false,
          reason: 'rect3 will not cache because group2 is caching');
    });

    test('renders a clipped group with child shadow offsets', () {
      final canvas = StaticCanvas(null, {
        'width': 100,
        'height': 100,
      });
      final rect = Rect({
        'width': 50,
        'height': 50,
        'fill': 'red',
        'shadow': Shadow({
          'color': 'black',
          'offsetX': 10,
          'offsetY': 10,
        }),
      });
      final group = Group([
        rect
      ], {
        'clipPath': Rect({
          'width': 60,
          'height': 60,
        }),
      });

      canvas.add([group]);

      expect(() => canvas.renderAll(), returnsNormally);
    });

    test('canvas prop propagation with set', () {
      final rect1 = _smallRect(1, objectCaching: true),
          rect2 = _smallRect(5, objectCaching: true),
          group = Group([rect1, rect2]);

      // PORT NOTE: the TS spec sets the string 'a-canvas' (untyped JS); the
      // Dart `canvas` property is typed `StaticCanvas?`, so a distinct
      // StaticCanvas instance plays the role of the opaque value.
      final aCanvas = StaticCanvas();
      group.set('canvas', aCanvas);
      expect(group.canvas, same(aCanvas), reason: 'canvas has been set');
      expect(group.$objects[0].canvas, same(aCanvas),
          reason: 'canvas has been set on object 0');
      expect(group.$objects[1].canvas, same(aCanvas),
          reason: 'canvas has been set on object 1');
    });

    test('canvas prop propagation with add', () {
      final rect1 = _smallRect(1, objectCaching: true),
          rect2 = _smallRect(5, objectCaching: true),
          group = Group([rect1, rect2]);

      canvas.add([group]);
      expect(group.canvas, same(canvas), reason: 'canvas has been set');
      expect(group.$objects[0].canvas, same(canvas),
          reason: 'canvas has been set on object 0');
      expect(group.$objects[1].canvas, same(canvas),
          reason: 'canvas has been set on object 1');
    });

    test('canvas prop propagation with add to group', () {
      final rect1 = _smallRect(1, objectCaching: true),
          rect2 = _smallRect(5, objectCaching: true),
          group = Group();

      canvas.add([group]);
      expect(group.canvas, same(canvas), reason: 'canvas has been set');
      group.add([rect1]);
      expect(group.$objects[0].canvas, same(canvas),
          reason: 'canvas has been set on object 0');
      group.add([rect2]);
      expect(group.$objects[1].canvas, same(canvas),
          reason: 'canvas has been set on object 0');
    });

    test('add and coordinates', () {
      final rect1 = Rect({
            'top': 2,
            'left': 2.5,
            'width': 3,
            'height': 2,
            'strokeWidth': 0,
            'fill': 'red',
          }),
          rect2 = Rect({
            'top': 6,
            'left': 8,
            'width': 2,
            'height': 6,
            'angle': 90,
            'strokeWidth': 0,
            'fill': 'red',
          });
      final group = Group([], {'layoutManager': LayoutManager()});

      group.add([rect1]);
      group.add([rect2]);
      group.scaleX = 3;
      group.scaleY = 2;
      group.setPositionByOrigin(Point(5, 5), 'left', 'top');
      group.removeAll();

      expect(rect1.top, 7, reason: 'top has been moved');
      expect(rect1.left, 9.5, reason: 'left has been moved');
      expect(rect1.scaleX, 3, reason: 'scaleX has been scaled');
      expect(rect1.scaleY, 2, reason: 'scaleY has been scaled');
      expect(rect2.top, 15, reason: 'top has been moved');
      expect(rect2.left, 26, reason: 'left has been moved');
      expect(rect2.scaleX, 2,
          reason: 'scaleX has been scaled inverted because of angle 90');
      expect(rect2.scaleY, 3,
          reason: 'scaleY has been scaled inverted because of angle 90');
    });

    // Dart-only tests below (no TS counterpart): kept from the port phase.

    test('canEnterGroup prevents circular trees and duplicates', () {
      final rect = Rect();
      final group = Group([rect]);
      expect(group.canEnterGroup(group), isFalse);
      expect(group.canEnterGroup(rect), isFalse);
      final outer = Group([group]);
      expect(group.canEnterGroup(outer), isFalse);
      expect(outer.canEnterGroup(Rect()), isTrue);
    });

    test('layout events are fired', () {
      final group = Group([
        Rect({'width': 10, 'height': 10})
      ]);
      final events = <String>[];
      group.on('layout:before', (e) {
        expect(e['context'], isA<StrictLayoutContext>());
        events.add('before');
      });
      group.on('layout:after', (e) {
        expect(e['result'], isA<LayoutResult>());
        events.add('after');
      });
      group.add([
        Rect({'width': 20, 'height': 20, 'left': 50})
      ]);
      expect(events, ['before', 'after']);
    });

    test('nested layout bubbles to parent', () {
      final inner = Group([
        Rect({'width': 10, 'height': 10, 'left': 0, 'top': 0, 'strokeWidth': 0})
      ]);
      final outer = Group([inner]);
      expect(outer.width, inner.width);
      final paths = <List<Group>?>[];
      outer.on('layout:after', (e) {
        paths.add((e['context'] as StrictLayoutContext).path);
      });
      inner.add([
        Rect({
          'width': 10,
          'height': 10,
          'left': 100,
          'top': 0,
          'strokeWidth': 0
        })
      ]);
      expect(paths, hasLength(1));
      expect(paths.first, [inner]);
      expect(outer.width, inner.width);
    });
  });
}
