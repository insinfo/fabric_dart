// Port of fabric.js `src/shapes/Group.spec.ts` (subset: tests that do not
// depend on vitest spies/snapshots or pixel comparisons).
@TestOn('browser')
library;

import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/layout_manager/index.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';

import 'shape_test_utils.dart';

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
      expect(group.width, 2);
      expect(group.height, 3);
      expect(group.left, 7);
      expect(group.top, 5.5);
      group.triggerLayout();
      expect(group.width, 100);
      expect(group.height, 100);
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
        final group = Group([
          Rect({
            'width': 100,
            'height': 100,
            'top': 0,
            'left': 0,
            'strokeWidth': 0,
          }),
        ], {
          'width': 2,
          'height': 3,
          'left': 6,
          'top': 4,
          'strokeWidth': 0,
        });
        expect(group.width, 100);
        expect(group.height, 100);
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
            {'type': 'layoutManager', 'strategy': 'fixed'});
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
        expect(group.toObject()['layoutManager'],
            {'type': 'layoutManager', 'strategy': 'fixed'});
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
            {'type': 'layoutManager', 'strategy': 'clip-path'});
        final restoredGroup = await Group.fromObject(serialized);
        expect(restoredGroup.layoutManager, isA<LayoutManager>());
        expect(restoredGroup.layoutManager.strategy, isA<ClipPathLayout>());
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
        expect(group.top, 20);
        expect(group.left, 40);
        expect(group.width, 31);
        expect(group.height, 11);
      });
    });

    test('triggerLayout should preform layout, layoutManager is defined', () {
      final group = Group();
      final calls = <LayoutContext>[];
      group.layoutManager = _SpyLayoutManager(calls);
      group.triggerLayout();
      final fixedLayout = FixedLayout();
      group.triggerLayout(ImperativeLayoutOptions(strategy: fixedLayout));
      expect(calls, hasLength(2));
      expect(calls[0].target, same(group));
      expect(calls[0].type, 'imperative');
      expect(calls[0].strategy, isNull);
      expect(calls[1].strategy, same(fixedLayout));
      expect(calls[1].type, 'imperative');
    });

    test('constructor', () {
      final group = makeGroupWith2Objects();
      expect(group, isA<Group>());
      expect(Group.classType, 'Group');
      expect(group.constructorType, 'Group');
    });

    test('toString', () {
      expect(makeGroupWith2Objects().toString(), '#<Group: (2)>');
    });

    test('getObjects', () {
      final rect1 = Rect(), rect2 = Rect();
      final group = Group([rect1, rect2]);
      expect(group.getObjects(), hasLength(2));
      expect(group.getObjects(), [rect1, rect2]);
    });

    test('add', () {
      final group = makeGroupWith2Objects();
      final rect1 = Rect(), rect2 = Rect(), rect3 = Rect();
      group.add([rect1]);
      expect(group.item(group.size() - 1), same(rect1));
      expect(group.getObjects(), hasLength(3));
      group.add([rect2, rect3]);
      expect(group.item(group.size() - 1), same(rect3));
      expect(group.size(), 5);
    });

    test('remove', () {
      final rect1 = Rect(), rect2 = Rect(), rect3 = Rect();
      final group = Group([rect1, rect2, rect3]);
      var fired = false;
      final targets = <FabricObject>[];
      expect(rect1.group, same(group));
      expect(rect1.parent, same(group));

      group.on('object:removed', (opt) {
        targets.add(opt.target as FabricObject);
      });
      rect1.on('removed', (opt) {
        expect(opt.target, same(group));
        expect(rect1.group, isNull);
        expect(rect1.parent, isNull);
        fired = true;
      });

      final removed = group.remove([rect2]);
      expect(removed, [rect2]);
      expect(group.getObjects(), [rect1, rect3]);
      final removed2 = group.remove([rect1, rect3]);
      expect(removed2, [rect1, rect3]);
      expect(group.isEmpty(), isTrue);
      expect(fired, isTrue);
      expect(targets, [rect2, rect1, rect3]);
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
      expect(group.get('opacity'), 0.12345);
      expect(firstObject.get('opacity'), 1);
      group.set('left', 1234);
      expect(group.get('left'), 1234);
      expect(firstObject.get('left') != 1234, isTrue);
      group.set({'left': 888, 'top': 999});
      expect(group.get('left'), 888);
      expect(group.get('top'), 999);
    });

    test('contains', () {
      final rect1 = Rect(), rect2 = Rect(), notIncludedRect = Rect();
      final group = Group([rect1, rect2]);
      expect(group.contains(rect1), isTrue);
      expect(group.contains(rect2), isTrue);
      expect(group.contains(notIncludedRect), isFalse);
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
      expect(clone, expectedObject);
      expect(identical(group.getObjects(), clone['objects']), isFalse);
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
      expect(clone, {
        'version': VERSION,
        'type': 'Group',
        'left': 90,
        'top': 130,
        'width': 80,
        'height': 60,
        'objects': objects,
      });
    });

    test('toObject with excludeFromExport set on an object', () {
      final group = makeGroupWith2Objects();
      final group2 = makeGroupWith2ObjectsAndNoExport();
      final clone = group.toObject();
      final clone2 = group2.toObject();
      expect(
        clone2['objects'],
        group2.$objects
            .where((obj) => !obj.excludeFromExport)
            .map((obj) => obj.toObject())
            .toList(),
      );
      clone.remove('objects');
      clone2.remove('objects');
      expect(clone, clone2);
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
      group.moveObjectTo(group.item(0)!, 3);
      expect(group.item(3), same(groupEl1));
      expect(group.item(0), same(groupEl2));
      expect(group.item(1), same(groupEl3));
      expect(group.item(2), same(groupEl4));
      group.moveObjectTo(group.item(0)!, 2);
      expect(group.item(3), same(groupEl1));
      expect(group.item(2), same(groupEl2));
      expect(group.item(0), same(groupEl3));
      expect(group.item(1), same(groupEl4));
    });

    test('complexity', () {
      expect(makeGroupWith2Objects().complexity(), 2);
    });

    test('removeAll', () {
      final group = makeGroupWith2Objects(), firstObject = group.item(0)!;
      expect(firstObject.get('left') != 115, isTrue);
      expect(firstObject.get('top') != 105, isTrue);
      final objects = group.getObjects();
      expect(group.removeAll(), objects);
      expect(firstObject.get('left'), 115);
      expect(firstObject.get('top'), 105);
    });

    test('containsPoint', () {
      final group = makeGroupWith2Objects();
      group.set({'originX': 'center', 'originY': 'center'});
      group.setCoords();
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
      final iterated = <FabricObject>[];
      group.forEachObject((o, i, a) => iterated.add(o));
      expect(iterated[0], same(group.getObjects()[0]));
      expect(iterated[1], same(group.getObjects()[1]));
    });

    test('fromObject', () async {
      final group = makeGroupWith2ObjectsWithOpacity();
      final groupObject = group.toObject();
      final newGroupFromObject = await Group.fromObject(groupObject);
      final objectFromOldGroup = group.toObject();
      final objectFromNewGroup = newGroupFromObject.toObject();
      expect(newGroupFromObject, isA<Group>());
      expect((objectFromOldGroup['objects'] as List)[0],
          (objectFromNewGroup['objects'] as List)[0]);
      expect((objectFromOldGroup['objects'] as List)[1],
          (objectFromNewGroup['objects'] as List)[1]);
      expect(objectFromOldGroup, objectFromNewGroup);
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
      expect(newGroupFromObject, isA<Group>());
      expect(newGroupFromObject.clipPath, isA<Rect>());
      expect(newGroupFromObject.toObject(), groupToObject);
    });

    test('fromObject does not delete objects from source', () async {
      final group = makeGroupWith2ObjectsWithOpacity();
      final groupObject = group.toObject();
      final newGroupFromObject = await Group.fromObject(groupObject);
      expect(newGroupFromObject.getProperty('objects'), isNull);
      expect(groupObject['objects'], isNotNull);
    });

    test('toSVG', () {
      final group = makeGroupWith2Objects();
      const expectedSVG =
          '<g transform="matrix(1 0 0 1 90 130)"  >\n<g style=""   >\n\t\t<g transform="matrix(1 0 0 1 25 -25)"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  x="-15" y="-5" rx="0" ry="0" width="30" height="10" />\n</g>\n\t\t<g transform="matrix(1 0 0 1 -35 10)"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  x="-5" y="-20" rx="0" ry="0" width="10" height="40" />\n</g>\n</g>\n</g>\n';
      expect(group.toSVG(), expectedSVG);
    });

    test('get with locked objects', () {
      final group = makeGroupWith2Objects();
      expect(group.get('lockMovementX'), false);
      group.set('lockMovementX', true);
      expect(group.get('lockMovementX'), true);
    });

    test('group reference on an object', () {
      final group = makeGroupWith2Objects();
      final first = group.getObjects()[0];
      final second = group.getObjects()[1];
      expect(first.group, same(group));
      expect(second.group, same(group));
      expect(first.parent, same(group));
      expect(second.parent, same(group));
      group.remove([first]);
      expect(first.group, isNull);
      expect(first.parent, isNull);
    });

    test('insertAt', () {
      final rects = List.generate(8, (i) => Rect({'id': i + 1}));
      final group = Group();
      final control = <Rect>[], fired = <Rect>[], firingControl = <Rect>[];
      group.add([rects[0], rects[1]]);
      control.addAll([rects[0], rects[1]]);

      void equalsControl() {
        expect(group.getObjects().map((o) => o.get('id')).toList(),
            control.map((o) => o.get('id')).toList());
        expect(group.getObjects(), control);
        expect(fired, firingControl);
      }

      for (final obj in rects) {
        obj.on('added', (e) {
          expect(e.target, same(group));
          fired.add(obj);
        });
      }

      group.insertAt(1, [rects[2]]);
      control.insert(1, rects[2]);
      firingControl.add(rects[2]);
      equalsControl();
      group.insertAt(0, [rects[3]]);
      control.insert(0, rects[3]);
      firingControl.add(rects[3]);
      equalsControl();
      group.insertAt(2, [rects[4]]);
      control.insert(2, rects[4]);
      firingControl.add(rects[4]);
      equalsControl();
      group.insertAt(2, [rects[5]]);
      control.insert(2, rects[5]);
      firingControl.add(rects[5]);
      equalsControl();
      group.insertAt(3, [rects[6], rects[7]]);
      control.insertAll(3, [rects[6], rects[7]]);
      firingControl.addAll([rects[6], rects[7]]);
      equalsControl();
    });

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

class _SpyLayoutManager extends LayoutManager {
  _SpyLayoutManager(this.calls);

  final List<LayoutContext> calls;

  @override
  void performLayout(LayoutContext context) {
    calls.add(context);
  }
}
