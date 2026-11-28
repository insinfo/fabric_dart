// Port of fabric.js `src/shapes/ActiveSelection.spec.ts` (subset; vitest
// spies replaced by plain event listeners / state checks).
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/layout_manager/index.dart';
import 'package:fabric_dart/src/layout_manager/active_selection_layout_manager.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';

import 'shape_test_utils.dart';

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
    test('constructor', () {
      final group = makeAsWith2Objects();
      expect(group, isA<ActiveSelection>());
      expect(group.item(0)!.parent, isNull);
      expect(group.layoutManager, isA<ActiveSelectionLayoutManager>());
    });

    test('toString', () {
      expect(makeAsWith2Objects().toString(), '#<ActiveSelection: (2)>');
    });

    test('toObject without default values', () {
      final group = makeAsWith2Objects();
      group.includeDefaultValues = false;
      final clone = group.toObject();
      expect(clone, {
        'version': VERSION,
        'type': 'ActiveSelection',
        'left': 90,
        'top': 130,
        'width': 80,
        'height': 60,
        'objects': [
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
        ],
      });
    });

    test('fromObject', () async {
      final group = makeAsWith2ObjectsWithOpacity();
      final groupObject = group.toObject();
      final newGroupFromObject = await ActiveSelection.fromObject(groupObject);
      expect(newGroupFromObject, isA<ActiveSelection>());
      expect(group.toObject(), newGroupFromObject.toObject());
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
      expect(group.shouldCache(), isFalse);
    });

    test('canvas property propagation', () {
      final canvas = Canvas(null, {
        'enableRetinaScaling': false,
        'width': 600,
        'height': 600,
      });
      final g2 = makeAsWith4Objects();
      canvas.add([g2]);
      expect(g2.canvas, same(canvas));
      expect(g2.$objects[3].canvas, same(canvas));
    });

    test('should set the layoutManager in the constructor', () {
      final activeSelection = ActiveSelection();
      expect(activeSelection.layoutManager.strategy, isA<FitContentLayout>());
    });

    test('deselect removes all objects', () {
      final selection = ActiveSelection([], {
        'left': 200,
        'top': 100,
        'angle': 45,
      });
      selection.onDeselect();
      expect(selection.isEmpty(), isTrue);
      expect(selection.left, 200);
      expect(selection.top, 100);
      expect(selection.angle, 45);
      expect(selection.scaleX, 1);
      expect(selection.scaleY, 1);
      selection.add([
        FabricObject({'left': 50, 'top': 50, 'strokeWidth': 0})
      ]);
      final c = selection.item(0)!.getCenterPoint();
      expect(c.x.round(), 50);
      expect(c.y.round(), 50);
    });

    test('adding and removing an object belonging to a group', () {
      final object = FabricObject();
      final group = Group([object]);
      final activeSelection = ActiveSelection();
      final events = <String>[];
      object.on('added', (e) {
        expect(e.target, same(activeSelection));
        events.add('added');
      });
      object.on('removed', (e) {
        expect(e.target, same(activeSelection));
        events.add('removed');
      });
      expect(object.group, same(group));
      expect(object.parent, same(group));
      expect(object.canvas, isNull);

      activeSelection.add([object]);
      expect(object.group, same(activeSelection));
      expect(object.parent, same(group));
      expect(group.getObjects(), [object]);

      activeSelection.remove([object]);
      expect(object.group, same(group));
      expect(object.parent, same(group));
      expect(events, ['added', 'removed']);
    });

    test('transferring an object between active selections', () {
      final object = FabricObject();
      final group = Group([object]);
      final activeSelection1 = ActiveSelection([object]);
      final activeSelection2 = ActiveSelection();
      expect(object.group, same(activeSelection1));
      expect(object.parent, same(group));
      final events = <List<Object?>>[];
      object.on('removed', (e) => events.add(['removed', e.target]));
      object.on('added', (e) => events.add(['added', e.target]));

      activeSelection2.add([object]);
      expect(object.group, same(activeSelection2));
      expect(object.parent, same(group));
      expect(activeSelection1.isEmpty(), isTrue);

      activeSelection2.removeAll();
      expect(object.group, same(group));
      expect(object.parent, same(group));
      expect(events, [
        ['removed', activeSelection1],
        ['added', activeSelection2],
        ['removed', activeSelection2],
      ]);
    });

    test('should block descendants from entering selection', () {
      final object = FabricObject();
      final group = Group([object]);
      final activeSelection = ActiveSelection([group]);
      expect(activeSelection.canEnterGroup(object), isFalse);
      activeSelection.add([object]);
      expect(activeSelection.getObjects(), [group]);
    });

    test('should block ancestors from entering selection', () {
      final object = FabricObject();
      final group = Group([object]);
      final activeSelection = ActiveSelection([object]);
      expect(activeSelection.canEnterGroup(group), isFalse);
      activeSelection.add([group]);
      expect(activeSelection.getObjects(), [object]);
    });

    test('multiSelectAdd respects canvas stacking', () {
      final canvas = Canvas();
      final objs = [FabricObject(), FabricObject(), FabricObject()];
      canvas.add(objs);
      // the selection must reference the canvas (as after `setActiveObject`)
      // so that `isInFrontOf` can compare canvas stacking.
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
