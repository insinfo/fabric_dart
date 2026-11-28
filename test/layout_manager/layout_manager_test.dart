// Port of fabric.js `src/LayoutManager/LayoutManager.spec.ts` and
// `ActiveSelectionLayoutManager.spec.ts` (subset; vitest spies replaced by
// small subclasses / state checks, snapshots skipped).
@TestOn('browser')
library;

import 'package:fabric_dart/src/layout_manager/constants.dart';
import 'package:fabric_dart/src/layout_manager/index.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';

const List<String> triggers = [
  'modified',
  'moving',
  'resizing',
  'rotating',
  'scaling',
  'skewing',
  'changed',
  'modifyPoly',
  'modifyPath',
];

class _RecordingLayoutManager extends LayoutManager {
  _RecordingLayoutManager();

  final List<LayoutContext> calls = [];
  bool record = true;

  @override
  void performLayout(LayoutContext context) {
    if (record) calls.add(context);
    super.performLayout(context);
  }
}

Map<String, dynamic> _createTestData(String type) => {
      'width': 2,
      'height': 3,
      'left': 6,
      'top': 4,
      'strokeWidth': 0,
      'objects': [
        Rect({
          'width': 100,
          'height': 100,
          'top': 0,
          'left': 0,
          'strokeWidth': 0
        }).toObject(),
        Rect({
          'width': 100,
          'height': 100,
          'top': 0,
          'left': 0,
          'strokeWidth': 0
        }).toObject(),
      ],
      'clipPath': Rect({
        'width': 50,
        'height': 50,
        'top': 0,
        'left': 0,
        'strokeWidth': 0
      }).toObject(),
      'layoutManager': {'type': 'layoutManager', 'strategy': type},
    };

void main() {
  group('Layout Manager', () {
    test('should set fit content strategy by default', () {
      expect(LayoutManager().strategy, isA<FitContentLayout>());
    });

    test('toObject', () {
      expect(LayoutManager().toObject(),
          {'type': 'layoutManager', 'strategy': 'fit-content'});
      expect(LayoutManager(FixedLayout()).toJSON(),
          {'type': 'layoutManager', 'strategy': 'fixed'});
      expect(
          LayoutManager(ClipPathLayout()).toObject()['strategy'], 'clip-path');
    });

    test('a subscribed object should trigger layout', () {
      final manager = _RecordingLayoutManager();
      final object = FabricObject();
      final target = Group([object], {'layoutManager': manager});
      final context = RegistrationContext(target: target, targets: [object]);
      manager.subscribe(object, context);
      manager.calls.clear();
      final event = <String, dynamic>{'target': object};
      for (final trigger in triggers) {
        object.fire(trigger, event);
      }
      expect(manager.calls, hasLength(triggers.length));
      for (var i = 0; i < triggers.length; i++) {
        final c = manager.calls[i];
        expect(c.target, same(target));
        expect(c.trigger, triggers[i]);
        expect(
            c.type,
            i == 0
                ? LAYOUT_TYPE_OBJECT_MODIFIED
                : LAYOUT_TYPE_OBJECT_MODIFYING);
      }
      manager.calls.clear();
      expect(manager.$subscriptions[object], isNotNull);
      manager.unsubscribe(object, context);
      expect(manager.$subscriptions[object], isNull);
      for (final trigger in triggers) {
        object.fire(trigger, event);
      }
      expect(manager.calls, isEmpty);
    });

    test('passing deep should layout the entire tree', () {
      final manager = _RecordingLayoutManager();
      final grandchild = Group([], {'layoutManager': manager});
      final child =
          Group([grandchild, FabricObject()], {'layoutManager': manager});
      final target = Group([child, FabricObject()], {'layoutManager': manager});
      manager.calls.clear();
      manager.onBeforeLayout(StrictLayoutContext(
        strategy: manager.strategy,
        type: LAYOUT_TYPE_IMPERATIVE,
        deep: true,
        target: target,
      ));
      // performLayout of child recurses into grandchild (deep) and bubbles
      // are disabled.
      final first = manager.calls[0], second = manager.calls[1];
      expect(first.bubbles, false);
      expect(first.type, LAYOUT_TYPE_IMPERATIVE);
      expect(first.deep, true);
      expect(first.target, same(child));
      expect(second.bubbles, false);
      expect(second.deep, true);
      expect(second.target, same(grandchild));
      expect(manager.calls, hasLength(2));
    });

    test('getLayoutResult for imperative trigger', () {
      final manager = LayoutManager(_FixedResultStrategy());
      final rect =
          FabricObject({'left': 25, 'top': 25, 'width': 50, 'height': 50});
      final target = Group([rect], {'scaleX': 2, 'scaleY': 0.5, 'angle': 30});
      final result = manager.getLayoutResult(StrictLayoutContext(
        strategy: manager.strategy,
        target: target,
        targets: [rect],
        type: LAYOUT_TYPE_INITIALIZATION,
      ))!;
      // initialization: prevCenter is 0,0 and target matrix is not accounted for
      expect(result.prevCenter.eq(Point(0, 0)), isTrue);
      expect(result.nextCenter.eq(Point(50, 100)), isTrue);
      // offset = (0 - 50 + 10, 0 - 100 + 20) + (-30, -40)
      expect(result.offset.x, -70);
      expect(result.offset.y, -120);
    });

    test('bubbling', () {
      final inner = Group([
        FabricObject({'width': 10, 'height': 10})
      ]);
      final outerManager = _RecordingLayoutManager();
      final outer = Group([inner], {'layoutManager': outerManager});
      outerManager.calls.clear();
      inner.triggerLayout();
      expect(outerManager.calls, hasLength(1));
      expect(outerManager.calls[0].target, same(outer));
      expect(outerManager.calls[0].path, [inner]);
      expect(outerManager.calls[0].type, LAYOUT_TYPE_IMPERATIVE);
      outerManager.calls.clear();
      inner.layoutManager.performLayout(LayoutContext(
          target: inner, type: LAYOUT_TYPE_IMPERATIVE, bubbles: false));
      expect(outerManager.calls, isEmpty);
    });

    group('Group initial layout', () {
      test('fit content layout should ignore size passed in options', () {
        final child =
            FabricObject({'width': 200, 'height': 200, 'strokeWidth': 0});
        final group = Group([
          child
        ], {
          'width': 300,
          'height': 300,
          'strokeWidth': 0,
          'layoutManager': LayoutManager(),
        });
        expect(child.getRelativeCenterPoint().eq(Point(0, 0)), isTrue);
        expect(group.getCenterPoint().eq(Point(0, 0)), isTrue);
        expect(child.getCenterPoint().eq(group.getCenterPoint()), isTrue);
        expect(group.width, 200);
      });

      test('should subscribe objects on initialization', () {
        final child =
            FabricObject({'width': 200, 'height': 200, 'strokeWidth': 0});
        final group = Group([child]);
        expect(group.layoutManager.$subscriptions.keys.toList(), [child]);
      });

      for (final type in ['fit-content', 'fixed', 'clip-path']) {
        test('fromObject restore $type should subscribe objects', () async {
          final group = await Group.fromObject(_createTestData(type));
          expect(group.layoutManager.$subscriptions.keys.toList(),
              group.getObjects());
        });
      }

      test('fixed layout should respect size passed in options', () {
        final child =
            FabricObject({'width': 200, 'height': 200, 'strokeWidth': 0});
        final group = Group([
          child
        ], {
          'width': 100,
          'height': 300,
          'strokeWidth': 0,
          'layoutManager': LayoutManager(FixedLayout()),
        });
        expect(group.width, 100);
        expect(group.height, 300);
        expect(child.getCenterPoint().eq(Point(0, 0)), isTrue);
        expect(group.getCenterPoint().eq(Point(0, 0)), isTrue);
      });
    });
  });

  group('ActiveSelectionLayoutManager', () {
    test('should subscribe activeSelection that contains object', () {
      final object = FabricObject();
      final group = Group([object]);
      final activeSelection = ActiveSelection([object]);
      expect(group.layoutManager.$subscriptions.containsKey(activeSelection),
          isTrue);
      expect(activeSelection.layoutManager.$subscriptions.containsKey(object),
          isFalse);
    });

    test(
        'a subscribed activeSelection should trigger layout on the object parent once per parent',
        () {
      final child1 = FabricObject(), child2 = FabricObject();
      final manager = _RecordingLayoutManager();
      final group = Group([child1, child2], {'layoutManager': manager});
      final object = FabricObject();
      final activeSelection = ActiveSelection([child1, child2, object]);
      manager.calls.clear();
      for (final trigger in triggers) {
        activeSelection.fire(trigger, <String, dynamic>{});
      }
      expect(manager.calls, hasLength(triggers.length));
      expect(manager.calls.every((c) => identical(c.target, group)), isTrue);

      activeSelection.remove([child1]);
      manager.calls.clear();
      // still subscribed while child2 is selected
      activeSelection.fire('moving', <String, dynamic>{});
      expect(manager.calls.where((c) => c.trigger == 'moving'), hasLength(1));
      activeSelection.remove([child2]);
      manager.calls.clear();
      activeSelection.fire('moving', <String, dynamic>{});
      expect(manager.calls, isEmpty);
    });
  });
}

class _FixedResultStrategy extends LayoutStrategy {
  @override
  LayoutStrategyResult? calcLayoutResult(
          StrictLayoutContext context, List<FabricObject> objects) =>
      LayoutStrategyResult(
        center: Point(50, 100),
        size: Point(200, 250),
        correction: Point(10, 20),
        relativeCorrection: Point(-30, -40),
      );
}
