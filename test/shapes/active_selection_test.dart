// Port of fabric.js `src/shapes/ActiveSelection.spec.ts`.
//
// `vi.spyOn(instance, 'method')` is replaced by small subclasses that record
// the calls (`_Spy*` below).
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/canvas/selectable_canvas.dart';
import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/layout_manager/index.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/util/internals/js_compat.dart' show jsRound;
import 'package:test/test.dart';

import '../support/utils.dart';

class _SpyActiveSelection extends ActiveSelection {
  _SpyActiveSelection([super.objects, super.options]);

  int removeAllCalls = 0;
  int setCoordsCalls = 0;
  final List<List<Object?>> enterGroupCalls = [];
  final List<bool> canEnterGroupReturns = [];
  bool spyCanEnterGroup = false;

  @override
  List<FabricObject> removeAll() {
    removeAllCalls++;
    return super.removeAll();
  }

  @override
  void setCoords() {
    setCoordsCalls++;
    super.setCoords();
  }

  @override
  void enterGroup(FabricObject object, [bool? removeParentTransform]) {
    enterGroupCalls.add([object, removeParentTransform]);
    super.enterGroup(object, removeParentTransform);
  }

  @override
  bool canEnterGroup(FabricObject object) {
    final result = super.canEnterGroup(object);
    if (spyCanEnterGroup) canEnterGroupReturns.add(result);
    return result;
  }
}

class _SpyGroup extends Group {
  _SpyGroup([super.objects]);

  bool spying = false;
  final List<List<FabricObject>> removeCalls = [];
  final List<FabricObject> exitGroupCalls = [];

  @override
  List<FabricObject> remove(List<FabricObject> objects) {
    if (spying) removeCalls.add(objects);
    return super.remove(objects);
  }

  @override
  void $exitGroup(FabricObject object, [bool? removeParentTransform]) {
    if (spying) exitGroupCalls.add(object);
    super.$exitGroup(object, removeParentTransform);
  }
}

class _SpyObject extends FabricObject {
  _SpyObject();

  bool spying = false;
  final List<List<Object?>> fireCalls = [];

  @override
  void fire(String eventName, [Object? options]) {
    if (spying) fireCalls.add([eventName, options]);
    super.fire(eventName, options);
  }
}

/// Counts `setCoords` calls made on any instance (TS: spy on the prototype).
int _prototypeSetCoordsCalls = 0;

class _PrototypeSpyActiveSelection extends ActiveSelection {
  _PrototypeSpyActiveSelection([super.objects]);

  @override
  void setCoords() {
    _prototypeSetCoordsCalls++;
    super.setCoords();
  }
}

ActiveSelection makeAsWith2Objects() =>
    ActiveSelection(makeRects(2, {'strokeWidth': 0}), {'strokeWidth': 0});

ActiveSelection makeAsWith4Objects() => ActiveSelection(makeRects(4));

ActiveSelection makeAsWith2ObjectsWithOpacity() {
  final rects = makeRects(2, {'strokeWidth': 0});
  rects[0].opacity = 0.5;
  rects[1].opacity = 0.8;
  return ActiveSelection(rects, {'strokeWidth': 0});
}

void main() {
  group('ActiveSelection', () {
    final canvas = Canvas(null, {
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
      final group = makeAsWith2Objects();
      expect(group, isNotNull);
      expect(group, isA<ActiveSelection>(),
          reason: 'should be instance of fabric.ActiveSelection');
      expect(group.item(0)!.parent, isNull, reason: 'parent ref is undefined');
    });

    test('toString', () {
      final group = makeAsWith2Objects();
      expect(group.toString(), '#<ActiveSelection: (2)>',
          reason: 'should return proper representation');
    });

    test('toObject', () {
      final group = makeAsWith2Objects();
      final clone = group.toObject();
      final expectedObject = {
        'version': VERSION,
        'type': 'ActiveSelection',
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
        'subTargetCheck': false,
        'interactive': false,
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
        'strokeUniform': false,
        'objects': clone['objects'],
        'layoutManager': {
          'type': 'layoutManager',
          'strategy': 'fit-content',
        },
      };

      expect(clone, equals(expectedObject));

      expect(identical(group, clone), isFalse,
          reason: 'should produce different object');
      expect(identical(group.getObjects(), clone['objects']), isFalse,
          reason: 'should produce different object array');
      expect(identical(group.getObjects()[0], (clone['objects'] as List)[0]),
          isFalse,
          reason: 'should produce different objects in array');
    });

    test('toObject without default values', () {
      final group = makeAsWith2Objects();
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
            'type': 'ActiveSelection',
            'left': 90,
            'top': 130,
            'width': 80,
            'height': 60,
            'objects': objects,
          }));
    });

    test('_renderControls', () {
      expect(ActiveSelection().$renderControls, isA<Function>());
    });

    test('fromObject', () async {
      final group = makeAsWith2ObjectsWithOpacity();
      final groupObject = group.toObject();

      final newGroupFromObject = await ActiveSelection.fromObject(groupObject);
      final objectFromOldGroup = group.toObject();
      final objectFromNewGroup = newGroupFromObject.toObject();

      expect(newGroupFromObject, isA<ActiveSelection>());
      expect((objectFromOldGroup['objects'] as List)[0],
          equals((objectFromNewGroup['objects'] as List)[0]));
      expect((objectFromOldGroup['objects'] as List)[1],
          equals((objectFromNewGroup['objects'] as List)[1]));
      expect(objectFromOldGroup, equals(objectFromNewGroup));
    });

    test('ActiveSelection shouldCache', () {
      final rect1 = Rect({
        'top': 1,
        'left': 1,
        'width': 2,
        'height': 2,
        'strokeWidth': 0,
        'fill': 'red',
        'opacity': 1,
        'objectCaching': true,
      });
      final rect2 = Rect({
        'top': 5,
        'left': 5,
        'width': 2,
        'height': 2,
        'strokeWidth': 0,
        'fill': 'red',
        'opacity': 1,
        'objectCaching': true,
      });
      final group = ActiveSelection([rect1, rect2], {'objectCaching': true});
      expect(group.shouldCache(), isFalse,
          reason: 'Active selection do not cache');
    });

    test('canvas property propagation', () {
      final g2 = makeAsWith4Objects();
      canvas.add([g2]);
      expect(g2.canvas, same(canvas));
      expect(g2.$objects[3].canvas, same(canvas));
    });

    test('should set the layoutManager in the constructor', () {
      final activeSelection = ActiveSelection();
      expect(activeSelection.layoutManager, isNotNull);
      expect(activeSelection.layoutManager.strategy, isA<FitContentLayout>());
    });

    test('deselect removes all objects', () {
      final selection = _SpyActiveSelection([], {
        'left': 200,
        'top': 100,
        'angle': 45,
      });
      selection.onDeselect();
      expect(selection.removeAllCalls, greaterThan(0));
      expect(selection.left, 200);
      expect(selection.top, 100);
      expect(selection.angle, 45);
      expect(selection.scaleX, 1);
      expect(selection.scaleY, 1);
      expect(selection.skewX, 0);
      expect(selection.skewY, 0);
      expect(selection.flipX, isFalse);
      expect(selection.flipY, isFalse);
      expect(selection.$objects, isEmpty);
      selection.add([
        FabricObject({'left': 50, 'top': 50, 'strokeWidth': 0})
      ]);
      final c = selection.item(0)!.getCenterPoint();
      expect(
          {'x': jsRound(c.x), 'y': jsRound(c.y)}, equals({'x': 50, 'y': 50}));
    });

    test('should not set coords in the constructor', () {
      _prototypeSetCoordsCalls = 0;
      _PrototypeSpyActiveSelection([
        FabricObject({
          'left': 100,
          'top': 100,
          'width': 100,
          'height': 100,
        }),
      ]);
      expect(_prototypeSetCoordsCalls, 0);
    });

    test(
        '`setActiveObject` should update the active selection ref on canvas if it changed',
        () {
      final canvas = Canvas();
      final obj1 = FabricObject();
      final obj2 = FabricObject();
      canvas.add([obj1, obj2]);
      final activeSelection = _SpyActiveSelection([obj1, obj2]);
      activeSelection.setCoordsCalls = 0;
      canvas.setActiveObject(activeSelection);
      expect(canvas.getActiveObject(), same(activeSelection));
      expect(canvas.getActiveObjects(), equals([obj1, obj2]));
      expect(activeSelection.setCoordsCalls, greaterThan(0));
      expect(activeSelection.canvas, same(canvas));

      activeSelection.setCoordsCalls = 0;
      canvas.setActiveObject(activeSelection);
      expect(activeSelection.setCoordsCalls, 0);
    });

    test('adding and removing an object belonging to a group', () {
      final object = _SpyObject();
      final group = _SpyGroup([object]);
      final activeSelection = _SpyActiveSelection();

      object.spying = true;
      group.spying = true;
      activeSelection.enterGroupCalls.clear();

      expect(object.group, same(group));
      expect(object.parent, same(group));
      expect(object.canvas, isNull);

      activeSelection.add([object]);
      expect(object.group, same(activeSelection));
      expect(object.parent, same(group));
      expect(group.removeCalls, isEmpty);
      expect(group.exitGroupCalls, [object]);
      expect(activeSelection.enterGroupCalls, [
        [object, true]
      ]);
      expect(object.fireCalls[0][0], 'added');
      expect(object.fireCalls[0][1], equals({'target': activeSelection}));

      activeSelection.remove([object]);
      expect(object.fireCalls[1][0], 'removed');
      expect(object.fireCalls[1][1], equals({'target': activeSelection}));
      expect(object.group, same(group));
      expect(object.parent, same(group));
    });

    test('transferring an object between active selections', () {
      final object = _SpyObject();
      final group = Group([object]);
      final activeSelection1 = _SpyGroupRemoveActiveSelection([object]);
      final activeSelection2 = ActiveSelection();
      expect(object.group, same(activeSelection1));
      expect(object.parent, same(group));

      object.spying = true;
      activeSelection1.spying = true;

      activeSelection2.add([object]);
      expect(object.group, same(activeSelection2));
      expect(object.parent, same(group));
      expect(activeSelection1.removeCalls, [
        [object]
      ]);
      expect(object.fireCalls[0][0], 'removed');
      expect(object.fireCalls[0][1], equals({'target': activeSelection1}));
      expect(object.fireCalls[1][0], 'added');
      expect(object.fireCalls[1][1], equals({'target': activeSelection2}));

      activeSelection2.removeAll();
      expect(object.group, same(group));
      expect(object.parent, same(group));
      expect(object.fireCalls[2][0], 'removed');
      expect(object.fireCalls[2][1], equals({'target': activeSelection2}));
      expect(object.fireCalls.length, 3);
    });

    test('should block descendants from entering selection', () {
      final object = FabricObject();
      final group = Group([object]);
      final activeSelection = _SpyActiveSelection([group]);
      activeSelection.spyCanEnterGroup = true;
      activeSelection.add([object]);
      expect(activeSelection.getObjects(), equals([group]));
      expect(activeSelection.canEnterGroupReturns.length, 1);
      expect(activeSelection.canEnterGroupReturns[0], isFalse);
    });

    test('should block ancestors from entering selection', () {
      final object = FabricObject();
      final group = Group([object]);
      final activeSelection = _SpyActiveSelection([object]);
      activeSelection.spyCanEnterGroup = true;
      activeSelection.add([group]);
      expect(activeSelection.getObjects(), equals([object]));
      expect(activeSelection.canEnterGroupReturns.length, 1);
      expect(activeSelection.canEnterGroupReturns[0], isFalse);
    });

    // Dart-only (no TS counterpart): kept from the port phase.
    test('multiSelectAdd respects canvas stacking', () {
      final canvas = Canvas();
      final objs = [FabricObject(), FabricObject(), FabricObject()];
      canvas.add(objs);
      final selection = ActiveSelection([], {'canvas': canvas});
      selection.multiSelectAdd([objs[2]]);
      selection.multiSelectAdd([objs[0]]);
      expect(selection.getObjects(), [objs[0], objs[2]]);
      selection.multiSelectionStacking = 'selection-order';
      selection.multiSelectAdd([objs[1]]);
      expect(selection.getObjects(), [objs[0], objs[2], objs[1]]);
    });
  });
}

class _SpyGroupRemoveActiveSelection extends ActiveSelection {
  _SpyGroupRemoveActiveSelection([super.objects]);

  bool spying = false;
  final List<List<FabricObject>> removeCalls = [];

  @override
  List<FabricObject> remove(List<FabricObject> objects) {
    if (spying) removeCalls.add(objects);
    return super.remove(objects);
  }
}
