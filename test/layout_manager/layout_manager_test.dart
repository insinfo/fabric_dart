// Port of fabric.js `src/LayoutManager/LayoutManager.spec.ts`
// (+ `__snapshots__/LayoutManager.spec.ts.snap`).
//
// `vi.spyOn(obj, 'method')` (optionally with `mockImplementation`) is replaced
// by subclasses that record the calls and either call through (spy) or not
// (mock), switched on after construction like in the TS spec.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/common_methods.dart';
import 'package:fabric_dart/src/layout_manager/constants.dart';
import 'package:fabric_dart/src/layout_manager/index.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/util/internals/js_compat.dart' show jsRound;
import 'package:test/test.dart';

import '../support/utils.dart';

/// Records the TS lifecycle (`MockInstance[]`) by name.
typedef _Lifecycle = List<String>;

/// LayoutManager whose methods can be spied (call through) or mocked.
class _SpyLayoutManager extends LayoutManager {
  _SpyLayoutManager();

  _Lifecycle? lifecycle;

  // mocks (no call through), TS `mockImplementation`
  bool mockOnBeforeLayout = false;
  bool mockGetLayoutResult = false;
  LayoutResult? getLayoutResultReturn;
  bool mockCommitLayout = false;
  bool mockOnAfterLayout = false;
  bool mockUnsubscribe = false;
  bool mockPerformLayout = false;
  bool mockLayoutObjects = false;

  // spies (recording)
  bool spying = false;
  final List<List<Object?>> onBeforeLayoutCalls = [];
  final List<List<Object?>> getLayoutResultCalls = [];
  final List<List<Object?>> commitLayoutCalls = [];
  final List<List<Object?>> onAfterLayoutCalls = [];
  final List<List<Object?>> subscribeCalls = [];
  final List<List<Object?>> unsubscribeCalls = [];
  final List<LayoutContext> performLayoutCalls = [];
  final List<List<Object?>> layoutObjectsCalls = [];

  @override
  void performLayout(LayoutContext context) {
    if (spying || mockPerformLayout) performLayoutCalls.add(context);
    if (mockPerformLayout) {
      lifecycle?.add('parentPerformLayout');
      return;
    }
    super.performLayout(context);
  }

  @override
  void onBeforeLayout(StrictLayoutContext context) {
    if (mockOnBeforeLayout) {
      onBeforeLayoutCalls.add([context]);
      lifecycle?.add('onBeforeLayout');
      return;
    }
    super.onBeforeLayout(context);
  }

  @override
  LayoutResult? getLayoutResult(StrictLayoutContext context) {
    if (mockGetLayoutResult) {
      getLayoutResultCalls.add([context]);
      lifecycle?.add('getLayoutResult');
      return getLayoutResultReturn;
    }
    return super.getLayoutResult(context);
  }

  @override
  void commitLayout(StrictLayoutContext context, LayoutResult layoutResult) {
    if (mockCommitLayout) {
      commitLayoutCalls.add([context, layoutResult]);
      lifecycle?.add('commitLayout');
      return;
    }
    super.commitLayout(context, layoutResult);
  }

  @override
  void onAfterLayout(StrictLayoutContext context,
      [LayoutResult? layoutResult]) {
    if (mockOnAfterLayout) {
      onAfterLayoutCalls.add([context, layoutResult]);
      lifecycle?.add('onAfterLayout');
      return;
    }
    super.onAfterLayout(context, layoutResult);
  }

  @override
  void subscribe(FabricObject object, RegistrationContext context) {
    if (spying) subscribeCalls.add([object, context]);
    super.subscribe(object, context);
  }

  @override
  void unsubscribe(FabricObject object, [RegistrationContext? context]) {
    if (spying || mockUnsubscribe) unsubscribeCalls.add([object, context]);
    if (mockUnsubscribe) {
      lifecycle?.add('unsubscribe');
      return;
    }
    super.unsubscribe(object, context);
  }

  @override
  void layoutObjects(StrictLayoutContext context, LayoutResult layoutResult) {
    if (mockLayoutObjects) {
      layoutObjectsCalls.add([context, layoutResult]);
      lifecycle?.add('layoutObjects');
      return;
    }
    super.layoutObjects(context, layoutResult);
  }
}

/// Group whose `fire`, `set`, `setCoords`, `setPositionByOrigin` can be spied
/// or mocked.
class _SpyGroup extends Group {
  _SpyGroup([super.objects, super.options]);

  _Lifecycle? lifecycle;
  bool spyFire = false;
  bool mockFire = false;
  bool mockTransforms = false;
  final List<List<Object?>> fireCalls = [];
  final List<List<Object?>> setCalls = [];

  @override
  void fire(String eventName, [Object? options]) {
    if (spyFire || mockFire) fireCalls.add([eventName, options]);
    if (mockFire) {
      lifecycle?.add('targetFire');
      return;
    }
    super.fire(eventName, options);
  }

  @override
  CommonMethods set(Object key, [Object? value]) {
    if (mockTransforms) {
      setCalls.add([key, value]);
      lifecycle?.add('set');
      return this;
    }
    return super.set(key, value);
  }

  @override
  void setCoords() {
    if (mockTransforms) {
      lifecycle?.add('setCoords');
      return;
    }
    super.setCoords();
  }

  @override
  void setPositionByOrigin(Point pos, Object originX, Object originY) {
    if (mockTransforms) {
      lifecycle?.add('setPositionByOrigin');
      return;
    }
    super.setPositionByOrigin(pos, originX, originY);
  }
}

class _SpyObject extends FabricObject {
  _Lifecycle? lifecycle;
  bool mockOn = false;
  final List<String> onCalls = [];

  @override
  VoidFunction on(String eventName, TEventCallback handler) {
    if (mockOn) {
      onCalls.add(eventName);
      lifecycle?.add('on');
      return () {};
    }
    return super.on(eventName, handler);
  }
}

class _SpyCanvas extends Canvas {
  _SpyCanvas(super.el, super.options);

  bool spying = false;
  final List<List<Object?>> fireCalls = [];

  @override
  void fire(String eventName, [Object? options]) {
    if (spying) fireCalls.add([eventName, options]);
    super.fire(eventName, options);
  }
}

class _SpyStaticCanvas extends StaticCanvas {
  _SpyStaticCanvas(super.el, super.options);

  bool spying = false;
  final List<List<Object?>> fireCalls = [];

  @override
  void fire(String eventName, [Object? options]) {
    if (spying) fireCalls.add([eventName, options]);
    super.fire(eventName, options);
  }
}

class _MockedResultStrategy extends FitContentLayout {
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

/// TS `toMatchObject(context)` on a layout context.
void _expectContext(
  Object? actual, {
  required Group target,
  required String type,
  required LayoutStrategy strategy,
  required bool bubbles,
  List<FabricObject>? targets,
  bool checkPrevStrategy = false,
  LayoutStrategy? prevStrategy,
  bool? deep,
  bool checkDeep = false,
}) {
  final c = actual as StrictLayoutContext;
  expect(c.target, same(target));
  expect(c.type, type);
  expect(c.strategy, same(strategy));
  expect(c.bubbles, bubbles);
  if (targets != null) expect(c.targets, equals(targets));
  if (checkPrevStrategy) expect(c.prevStrategy, same(prevStrategy));
  if (checkDeep) expect(c.deep, deep);
}

/// TS `expect(fire).toHaveBeenCalledWith(name, payload)`.
bool _calledWith(List<List<Object?>> calls, String name,
        bool Function(Map payload) match) =>
    calls.any((c) => c[0] == name && c[1] is Map && match(c[1] as Map));

Map<String, dynamic> _point(Point p) => {'x': jsRound(p.x), 'y': jsRound(p.y)};

void main() {
  group('Layout Manager', () {
    test('should set fit content strategy by default', () {
      expect(LayoutManager().strategy, isA<FitContentLayout>());
    });

    group('Lifecycle', () {
      for (final result in [true, false]) {
        test('performLayout with result of $result', () {
          final lifecycle = <String>[];
          final layoutResult = result
              ? LayoutResult(
                  result: LayoutStrategyResult(center: Point(), size: Point()),
                  prevCenter: Point(),
                  nextCenter: Point(),
                  offset: Point(),
                )
              : null;

          final manager = _SpyLayoutManager()
            ..lifecycle = lifecycle
            ..mockOnBeforeLayout = true
            ..mockGetLayoutResult = true
            ..getLayoutResultReturn = layoutResult
            ..mockCommitLayout = true
            ..mockOnAfterLayout = true;

          final targets = <FabricObject>[
            Group([FabricObject()]),
            FabricObject()
          ];
          final target = Group(targets);
          manager.performLayout(LayoutContext(
            type: LAYOUT_TYPE_INITIALIZATION,
            target: target,
            targets: targets,
          ));

          final expectedLifecycle = [
            'onBeforeLayout',
            'getLayoutResult',
            if (result) 'commitLayout',
            'onAfterLayout',
          ];

          expect(lifecycle, equals(expectedLifecycle));
          final firstArgs = [
            manager.onBeforeLayoutCalls[0][0],
            manager.getLayoutResultCalls[0][0],
            if (result) manager.commitLayoutCalls[0][0],
            manager.onAfterLayoutCalls[0][0],
          ];
          for (final arg0 in firstArgs) {
            _expectContext(
              arg0,
              bubbles: true,
              strategy: manager.strategy,
              type: LAYOUT_TYPE_INITIALIZATION,
              target: target,
              targets: targets,
              checkPrevStrategy: true,
              prevStrategy: null,
            );
          }
          if (result) {
            expect(manager.commitLayoutCalls[0][1], same(layoutResult));
            expect(manager.onAfterLayoutCalls[0][1], same(layoutResult));
          } else {
            expect(manager.onAfterLayoutCalls[0][1], isNull);
          }
        });
      }
    });

    group('onBeforeLayout', () {
      group('triggers', () {
        const triggers = [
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

        test('should subscribe object', () {
          final lifecycle = <String>[];
          final manager = _SpyLayoutManager()
            ..lifecycle = lifecycle
            ..mockUnsubscribe = true;
          final object = _SpyObject()
            ..lifecycle = lifecycle
            ..mockOn = true;

          manager.subscribe(
            object,
            RegistrationContext(target: Group(), targets: [object]),
          );

          expect(lifecycle, [
            'unsubscribe',
            ...List.filled(triggers.length, 'on'),
          ]);
          expect(object.onCalls, equals(triggers));
        });

        test('a subscribed object should trigger layout', () {
          final manager = _SpyLayoutManager();
          final object = IText('text');
          final target = Group([object], {'layoutManager': manager});
          final context =
              RegistrationContext(target: target, targets: [object]);
          manager.subscribe(object, context);
          manager.spying = true;
          manager.performLayoutCalls.clear();
          final event = createLayoutEvent(object);
          for (final trigger in triggers) {
            object.fire(trigger, event);
          }
          final calls = manager.performLayoutCalls;
          expect(calls.length, triggers.length);
          for (var i = 0; i < triggers.length; i++) {
            expect((calls[i].e as FabricEvent).data, same(event));
            expect(calls[i].target, same(target));
            expect(calls[i].trigger, triggers[i]);
            expect(
                calls[i].type, i == 0 ? 'object_modified' : 'object_modifying');
          }

          manager.performLayoutCalls.clear();
          expect(manager.$subscriptions[object], isNotNull);
          manager.unsubscribe(object, context);
          expect(manager.$subscriptions[object], isNull);
          for (final trigger in triggers) {
            object.fire(trigger, event);
          }
          expect(manager.performLayoutCalls, isEmpty);
        });
      });

      group('triggers and event subscriptions', () {
        late _SpyLayoutManager manager;
        late List<FabricObject> targets;
        late _SpyGroup target;
        late _SpyCanvas canvas;
        late StrictLayoutContext context;

        setUp(() {
          manager = _SpyLayoutManager();
          targets = [
            Group([FabricObject()], {'layoutManager': manager}),
            FabricObject(),
          ];
          target = _SpyGroup(targets, {'layoutManager': manager});
          canvas = _SpyCanvas(null, {'renderOnAddRemove': false});
          target.canvas = canvas;

          target.spyFire = true;
          canvas.spying = true;

          context = StrictLayoutContext(
            bubbles: true,
            strategy: manager.strategy,
            type: LAYOUT_TYPE_INITIALIZATION,
            target: target,
            targets: targets,
            prevStrategy: null,
          );
        });

        tearDown(() => canvas.dispose());

        test(
            'initialization trigger should subscribe targets and call target hooks',
            () {
          manager.spying = true;
          context.type = LAYOUT_TYPE_INITIALIZATION;
          manager.onBeforeLayout(context);
          expect(manager.subscribeCalls.length, targets.length);
          expect(
              manager.subscribeCalls.any((c) =>
                  identical(c[0], targets[0]) && identical(c[1], context)),
              isTrue);
          expect(
              _calledWith(target.fireCalls, 'layout:before',
                  (p) => p.length == 1 && identical(p['context'], context)),
              isTrue);
          expect(
              _calledWith(
                  canvas.fireCalls,
                  'object:layout:before',
                  (p) =>
                      p.length == 2 &&
                      identical(p['context'], context) &&
                      identical(p['target'], target)),
              isTrue);
        });

        test(
            'object removed trigger should unsubscribe targets and call target hooks',
            () {
          manager.spying = true;
          context.type = LAYOUT_TYPE_REMOVED;
          manager.onBeforeLayout(context);
          expect(manager.unsubscribeCalls.length, targets.length);
          expect(
              manager.unsubscribeCalls.any((c) =>
                  identical(c[0], targets[0]) && identical(c[1], context)),
              isTrue);
          expect(
              _calledWith(target.fireCalls, 'layout:before',
                  (p) => p.length == 1 && identical(p['context'], context)),
              isTrue);
          expect(
              _calledWith(
                  canvas.fireCalls,
                  'object:layout:before',
                  (p) =>
                      p.length == 2 &&
                      identical(p['context'], context) &&
                      identical(p['target'], target)),
              isTrue);
        });

        test(
            'object added trigger should subscribe targets and call target hooks',
            () {
          manager.spying = true;
          context.type = LAYOUT_TYPE_ADDED;
          manager.onBeforeLayout(context);
          expect(manager.subscribeCalls.length, targets.length);
          expect(
              manager.subscribeCalls.any((c) =>
                  identical(c[0], targets[0]) && identical(c[1], context)),
              isTrue);
          expect(
              _calledWith(target.fireCalls, 'layout:before',
                  (p) => p.length == 1 && identical(p['context'], context)),
              isTrue);
          expect(
              _calledWith(
                  canvas.fireCalls,
                  'object:layout:before',
                  (p) =>
                      p.length == 2 &&
                      identical(p['context'], context) &&
                      identical(p['target'], target)),
              isTrue);
        });
      });

      test('passing deep should layout the entire tree', () {
        final manager = _SpyLayoutManager();
        final grandchild = Group([], {'layoutManager': manager});
        final child =
            Group([grandchild, FabricObject()], {'layoutManager': manager});
        final targets = <FabricObject>[child, FabricObject()];
        final target = Group(targets, {'layoutManager': manager});

        manager.spying = true;

        final context = StrictLayoutContext(
          bubbles: true,
          strategy: manager.strategy,
          type: LAYOUT_TYPE_IMPERATIVE,
          deep: true,
          target: target,
          prevStrategy: null,
        );
        manager.onBeforeLayout(context);

        final calls = manager.performLayoutCalls;
        expect(calls.length, 2);
        expect(calls[0].bubbles, false);
        expect(calls[0].type, LAYOUT_TYPE_IMPERATIVE);
        expect(calls[0].deep, true);
        expect(calls[0].target, same(child));
        expect(calls[1].bubbles, false);
        expect(calls[1].type, LAYOUT_TYPE_IMPERATIVE);
        expect(calls[1].deep, true);
        expect(calls[1].target, same(grandchild));
      });
    });

    group('getLayoutResult', () {
      // values from `__snapshots__/LayoutManager.spec.ts.snap`
      final snapshots = <String, Map<String, dynamic>>{
        LAYOUT_TYPE_INITIALIZATION: {
          'nextCenter': {'x': 50, 'y': 100},
          'offset': {'x': -70, 'y': -120},
          'prevCenter': {'x': 0, 'y': 0},
          'result': {
            'center': {'x': 50, 'y': 100},
            'correction': {'x': 10, 'y': 20},
            'relativeCorrection': {'x': -30, 'y': -40},
            'size': {'x': 200, 'y': 250},
          },
        },
        LAYOUT_TYPE_IMPERATIVE: {
          'nextCenter': {'x': 50, 'y': 100},
          'offset': {'x': -50, 'y': -120},
          'prevCenter': {'x': 25, 'y': 25},
          'result': {
            'center': {'x': 50, 'y': 100},
            'correction': {'x': 10, 'y': 20},
            'relativeCorrection': {'x': -30, 'y': -40},
            'size': {'x': 200, 'y': 250},
          },
        },
      };
      for (final options in [
        {'type': LAYOUT_TYPE_INITIALIZATION, 'targets': <FabricObject>[]},
        {'type': LAYOUT_TYPE_IMPERATIVE},
      ]) {
        final type = options['type'] as String;
        test('$type trigger', () {
          final manager = LayoutManager(_MockedResultStrategy());

          final rect = FabricObject({
            'left': 25,
            'top': 25,
            'width': 50,
            'height': 50,
          });
          final target =
              Group([rect], {'scaleX': 2, 'scaleY': 0.5, 'angle': 30});

          final context = StrictLayoutContext(
            bubbles: true,
            strategy: manager.strategy,
            target: target,
            targets: (options['targets'] as List<FabricObject>?) ?? [rect],
            type: type,
          );

          final r = manager.getLayoutResult(context)!;
          expect(
            {
              'nextCenter': _point(r.nextCenter),
              'offset': _point(r.offset),
              'prevCenter': _point(r.prevCenter),
              'result': {
                'center': _point(r.result!.center),
                'correction': _point(r.result!.correction!),
                'relativeCorrection': _point(r.result!.relativeCorrection!),
                'size': _point(r.result!.size),
              },
            },
            equals(snapshots[type]),
          );
        });
      }
    });

    group('commitLayout', () {
      ({
        _SpyLayoutManager manager,
        StrictLayoutContext context,
        _SpyGroup target,
        LayoutResult layoutResult,
        List<String> lifecycle,
      }) prepareTest(String type, {double? x, double? y}) {
        final lifecycle = <String>[];

        final targets = <FabricObject>[
          Group([FabricObject()]),
          FabricObject()
        ];
        final target = _SpyGroup(targets, {'strokeWidth': 0})
          ..lifecycle = lifecycle
          ..mockTransforms = true;

        final manager = _SpyLayoutManager()
          ..lifecycle = lifecycle
          ..mockLayoutObjects = true;

        final context = StrictLayoutContext(
          type: type,
          x: x,
          y: y,
          bubbles: true,
          strategy: manager.strategy,
          target: target,
          targets: targets,
          prevStrategy: null,
        );

        return (
          manager: manager,
          context: context,
          target: target,
          layoutResult: LayoutResult(
            result:
                LayoutStrategyResult(center: Point(5, 5), size: Point(10, 10)),
            prevCenter: Point(),
            nextCenter: Point(5, 5),
            offset: Point(-5, -5),
          ),
          lifecycle: lifecycle,
        );
      }

      final cases = <(String, double?, double?)>[
        ('{}', null, null),
        ('{ x: 10 }', 10, null),
        ('{ y: 10 }', null, 10),
        ('{ x: 10, y: 10 }', 10, 10),
      ];
      for (final (name, x, y) in cases) {
        test('initialization trigger with $name should set size and position',
            () {
          final t = prepareTest(LAYOUT_TYPE_INITIALIZATION, x: x, y: y);
          final size = t.layoutResult.result!.size;

          t.manager.commitLayout(t.context, t.layoutResult);

          expect(t.lifecycle, ['set', 'layoutObjects', 'set']);
          expect(t.target.setCalls[0][0],
              equals({'width': size.x, 'height': size.y}));
          expect(t.manager.layoutObjectsCalls[0][0], same(t.context));
          expect(t.manager.layoutObjectsCalls[0][1], same(t.layoutResult));
          expect(
            t.target.setCalls[1][0],
            equals({
              // this needs to be investigated.
              'left': x ?? 5,
              'top': y ?? 5,
            }),
          );
        });
      }

      test(
          'non initialization trigger should set size, position and invalidate target',
          () {
        final t = prepareTest(LAYOUT_TYPE_ADDED);
        final size = t.layoutResult.result!.size;

        t.manager.commitLayout(t.context, t.layoutResult);

        expect(t.lifecycle, [
          'set',
          'layoutObjects',
          'setPositionByOrigin',
          'setCoords',
          'set',
        ]);
        expect(t.target.setCalls[0][0],
            equals({'width': size.x, 'height': size.y}));
        expect(t.manager.layoutObjectsCalls[0][0], same(t.context));
        expect(t.manager.layoutObjectsCalls[0][1], same(t.layoutResult));
        expect(t.target.setCalls[1], equals(['dirty', true]));
      });
    });

    group('onAfterLayout', () {
      for (final bubbles in [true, false]) {
        test('should call target hooks with bubbling $bubbles', () async {
          final lifecycle = <String>[];
          final manager = _SpyLayoutManager()..lifecycle = lifecycle;
          final targets = <FabricObject>[
            Group([FabricObject()], {'layoutManager': manager}),
            FabricObject(),
          ];
          final target = _SpyGroup(targets, {'layoutManager': manager})
            ..lifecycle = lifecycle
            ..mockFire = true;

          final parent = Group([target], {'layoutManager': manager});
          manager.mockPerformLayout = true;
          manager.performLayoutCalls.clear();

          final canvas = _SpyCanvas(null, {'renderOnAddRemove': false});
          canvas.spying = true;
          target.canvas = canvas;

          final context = StrictLayoutContext(
            bubbles: bubbles,
            strategy: manager.strategy,
            type: LAYOUT_TYPE_ADDED,
            target: target,
            targets: targets,
            prevStrategy: null,
          );
          final layoutResult = LayoutResult(
            result: LayoutStrategyResult(center: Point(), size: Point()),
            prevCenter: Point(),
            nextCenter: Point(),
            offset: Point(),
          );
          manager.onAfterLayout(context, layoutResult);

          expect(lifecycle, [
            'targetFire',
            if (bubbles) 'parentPerformLayout',
          ]);
          expect(
              _calledWith(
                  target.fireCalls,
                  'layout:after',
                  (p) =>
                      p.length == 2 &&
                      identical(p['context'], context) &&
                      identical(p['result'], layoutResult)),
              isTrue);
          expect(
              _calledWith(
                  canvas.fireCalls,
                  'object:layout:after',
                  (p) =>
                      p.length == 3 &&
                      identical(p['context'], context) &&
                      identical(p['result'], layoutResult) &&
                      identical(p['target'], target)),
              isTrue);
          if (bubbles) {
            final call = manager.performLayoutCalls[0];
            expect(call.type, LAYOUT_TYPE_ADDED);
            expect(call.targets, equals(targets));
            expect(call.target, same(parent));
            expect(call.path, equals([target]));
          }
          await canvas.dispose();
        });
      }

      test('bubbling', () {
        final manager = LayoutManager();
        final manager2 = _SpyLayoutManager();
        final targets = <FabricObject>[
          Group([FabricObject()], {'layoutManager': manager}),
          FabricObject(),
        ];
        final target = Group(targets, {'layoutManager': manager});
        final parent = Group([target], {'layoutManager': manager});
        final grandParent = Group([parent], {'layoutManager': manager2});

        manager2.spying = true;

        final context = StrictLayoutContext(
          bubbles: true,
          strategy: manager.strategy,
          type: LAYOUT_TYPE_ADDED,
          target: target,
          targets: targets,
          prevStrategy: null,
        );
        final layoutResult = LayoutResult(
          result: LayoutStrategyResult(center: Point(), size: Point()),
          prevCenter: Point(),
          nextCenter: Point(),
          offset: Point(),
        );
        manager.onAfterLayout(context, layoutResult);

        final call = manager2.performLayoutCalls[0];
        expect(call.type, LAYOUT_TYPE_ADDED);
        expect(call.targets, equals(targets));
        expect(call.target, same(grandParent));
        expect(call.path, equals([target, parent]));
      });

      /// TS `toHaveBeenCalledWith(name, { target, context: {...}, result? })`.
      bool firedWith(
        List<List<Object?>> calls,
        String name,
        Group target,
        LayoutManager manager, {
        required bool deep,
        required bool withResult,
      }) =>
          _calledWith(calls, name, (p) {
            final ctx = p['context'];
            return p.length == (withResult ? 3 : 2) &&
                identical(p['target'], target) &&
                (!withResult || p['result'] is Object) &&
                ctx is StrictLayoutContext &&
                identical(ctx.target, target) &&
                ctx.type == 'imperative' &&
                identical(ctx.strategy, manager.strategy) &&
                identical(ctx.prevStrategy, manager.strategy) &&
                ctx.bubbles == false &&
                ctx.deep == deep;
          });

      test('fires canvas events for a perform layout', () {
        final manager = LayoutManager();
        final targets = <FabricObject>[
          Group([FabricObject()], {'layoutManager': manager}),
          FabricObject(),
        ];
        final target = Group(targets, {'layoutManager': manager});
        final parent = Group([target], {'layoutManager': manager});
        final grandParent = Group([parent], {'layoutManager': manager});
        final canvas = _SpyStaticCanvas(null, {'renderOnAddRemove': false});
        canvas.add([grandParent]);
        canvas.spying = true;
        grandParent.triggerLayout(
            ImperativeLayoutOptions(bubbles: false, deep: false));
        // first calls the event for the deep below target
        expect(
            firedWith(
                canvas.fireCalls, 'object:layout:before', grandParent, manager,
                deep: false, withResult: false),
            isTrue);
        expect(
            firedWith(
                canvas.fireCalls, 'object:layout:after', grandParent, manager,
                deep: false, withResult: true),
            isTrue);
        expect(canvas.fireCalls.length, 2);
      });

      test('fires canvas events for a perform layout deep: true', () {
        final manager = LayoutManager();
        final targets = <FabricObject>[
          Group([FabricObject()], {'layoutManager': manager}),
          FabricObject(),
        ];
        final target = Group(targets, {'layoutManager': manager});
        final parent = Group([target], {'layoutManager': manager});
        final grandParent = Group([parent], {'layoutManager': manager});
        final canvas = _SpyStaticCanvas(null, {'renderOnAddRemove': false});
        canvas.add([grandParent]);
        canvas.spying = true;
        grandParent
            .triggerLayout(ImperativeLayoutOptions(bubbles: false, deep: true));
        // first calls the event for the deep below target
        for (final g in [grandParent, parent, target, targets[0] as Group]) {
          expect(
              firedWith(canvas.fireCalls, 'object:layout:before', g, manager,
                  deep: true, withResult: false),
              isTrue);
          expect(
              firedWith(canvas.fireCalls, 'object:layout:after', g, manager,
                  deep: true, withResult: true),
              isTrue);
        }
        expect(canvas.fireCalls.length, 8);
      });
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
        expect(child.getRelativeCenterPoint().x, 0);
        expect(child.getRelativeCenterPoint().y, 0);
        expect(group.getCenterPoint().x, 0);
        expect(group.getCenterPoint().y, 0);
        expect(child.getCenterPoint().x, group.getCenterPoint().x);
        expect(child.getCenterPoint().y, group.getCenterPoint().y);
      });

      test('should subscribe objects on initialization', () {
        final child =
            FabricObject({'width': 200, 'height': 200, 'strokeWidth': 0});
        final group = Group([child]);
        expect(
            group.layoutManager.$subscriptions.keys.toList(), equals([child]));
      });

      group('fromObject restore', () {
        Map<String, dynamic> createTestData(String type) => {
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
                  'strokeWidth': 0,
                }).toObject(),
                Rect({
                  'width': 100,
                  'height': 100,
                  'top': 0,
                  'left': 0,
                  'strokeWidth': 0,
                }).toObject(),
              ],
              'clipPath': Rect({
                'width': 50,
                'height': 50,
                'top': 0,
                'left': 0,
                'strokeWidth': 0,
              }).toObject(),
              'layoutManager': {
                'type': 'layoutManager',
                'strategy': type,
              },
            };
        group('Fitcontent layout', () {
          test('should subscribe objects', () async {
            final group = await Group.fromObject(
                createTestData(FitContentLayout.classType));
            expect(group.layoutManager.$subscriptions.keys.toList(),
                equals(group.getObjects()));
          });
        });
        group('FixedLayout layout', () {
          test('should subscribe objects', () async {
            final group =
                await Group.fromObject(createTestData(FixedLayout.classType));
            expect(group.layoutManager.$subscriptions.keys.toList(),
                equals(group.getObjects()));
          });
        });
        group('ClipPathLayout layout', () {
          test('should subscribe objects', () async {
            final group = await Group.fromObject(
                createTestData(ClipPathLayout.classType));
            expect(group.layoutManager.$subscriptions.keys.toList(),
                equals(group.getObjects()));
          });
        });
      });

      for (final legacy in [true, false]) {
        test('initialization edge case, with specified layoutManager $legacy',
            () {
          final child =
              FabricObject({'width': 200, 'height': 200, 'strokeWidth': 0});
          final group = Group([
            child
          ], {
            'width': 200,
            'height': 200,
            'strokeWidth': 0,
            'layoutManager': legacy ? null : LayoutManager(),
          });
          expect(group.width, 200);
          expect(group.height, 200);
          expect(child.getRelativeCenterPoint().x, 0);
          expect(child.getRelativeCenterPoint().y, 0);
          expect(group.getCenterPoint().x, 0);
          expect(group.getCenterPoint().y, 0);
          expect(child.getCenterPoint().x, group.getCenterPoint().x);
          expect(child.getCenterPoint().y, group.getCenterPoint().y);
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
        expect(child.getCenterPoint().x, 0);
        expect(child.getCenterPoint().y, 0);
        expect(group.getCenterPoint().x, 0);
        expect(group.getCenterPoint().y, 0);
      });
    });

    // Dart-only (no TS counterpart): kept from the port phase.
    test('toObject', () {
      expect(LayoutManager().toObject(),
          {'type': 'layoutManager', 'strategy': 'fit-content'});
      expect(LayoutManager(FixedLayout()).toJSON(),
          {'type': 'layoutManager', 'strategy': 'fixed'});
      expect(
          LayoutManager(ClipPathLayout()).toObject()['strategy'], 'clip-path');
    });
  });
}
