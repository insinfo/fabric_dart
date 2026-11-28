// Port of fabric.js `src/util/animation/animations.spec.ts`
// (+ `__snapshots__/animations.spec.ts.snap`, see `animations_snapshots.dart`).
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/color/color.dart';
import 'package:fabric_dart/src/shadow.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/util/animation/animate.dart';
import 'package:fabric_dart/src/util/animation/animation_registry.dart';
import 'package:fabric_dart/src/util/animation/easing.dart' as ease;
import 'package:fabric_dart/src/util/internals/js_compat.dart';
import 'package:test/test.dart';

import '../../support/fake_timers.dart';
import 'animations_snapshots.dart';

/// TS `vi.useFakeTimers()` (module level: one virtual clock for the file).
final vi = FakeTimers();

List<AnimationContext> findAnimationsByTarget(Object? target) =>
    runningAnimations.where((a) => identical(a.target, target)).toList();

/// `import * as ease from './easing'` in export order.
final Map<String, Function> easingExports = {
  'defaultEasing': ease.defaultEasing,
  'easeInCubic': ease.easeInCubic,
  'easeOutCubic': ease.easeOutCubic,
  'easeInOutCubic': ease.easeInOutCubic,
  'easeInQuart': ease.easeInQuart,
  'easeOutQuart': ease.easeOutQuart,
  'easeInOutQuart': ease.easeInOutQuart,
  'easeInQuint': ease.easeInQuint,
  'easeOutQuint': ease.easeOutQuint,
  'easeInOutQuint': ease.easeInOutQuint,
  'easeInSine': ease.easeInSine,
  'easeOutSine': ease.easeOutSine,
  'easeInOutSine': ease.easeInOutSine,
  'easeInExpo': ease.easeInExpo,
  'easeOutExpo': ease.easeOutExpo,
  'easeInOutExpo': ease.easeInOutExpo,
  'easeInCirc': ease.easeInCirc,
  'easeOutCirc': ease.easeOutCirc,
  'easeInOutCirc': ease.easeInOutCirc,
  'easeInElastic': ease.easeInElastic,
  'easeOutElastic': ease.easeOutElastic,
  'easeInOutElastic': ease.easeInOutElastic,
  'easeInBack': ease.easeInBack,
  'easeOutBack': ease.easeOutBack,
  'easeInOutBack': ease.easeInOutBack,
  'easeOutBounce': ease.easeOutBounce,
  'easeInBounce': ease.easeInBounce,
  'easeInOutBounce': ease.easeInOutBounce,
  'easeInQuad': ease.easeInQuad,
  'easeOutQuad': ease.easeOutQuad,
  'easeInOutQuad': ease.easeInOutQuad,
};

void main() {
  setUpAll(vi.install);
  tearDownAll(vi.uninstall);

  group('animate', () {
    tearDown(() {
      // 'runningAnimations should be empty at the end of a test'
      expect(runningAnimations.length, 0);
      runningAnimations.cancelAll();
      vi.runAllTimers();
    });

    test('animateColor', () async {
      var expectRun = 0;
      animateColor({
        'startValue': 'red',
        'endValue': 'blue',
        'duration': 16,
        'onComplete': (Object? val, double changePerc, double timePerc) {
          // 'color is blue'
          expect(val, 'rgba(0,0,255,1)');
          // 'change percentage is 100%'
          expect(changePerc, 1);
          // 'time percentage is 100%'
          expect(timePerc, 1);
          expectRun += 1;
        },
        'onChange': (Object? val, double complete, [double? _]) {
          if (complete == 1) {
            // 'color is blue'
            expectRun += 1;
            expect(val, 'rgba(0,0,255,1)');
          } else {
            //  'color is not blue'
            expectRun += 1;
            expect(val, isNot('rgba(0,0,255,1)'));
          }
          // 'expected type is String'
          expect(val is String, true);
        },
      });
      vi.advanceTimersByTime(32);
      expect(expectRun, 3);
    });

    test('animateColor change percentage is calculated from a changed value',
        () async {
      const duration = 96;
      final changePercSnap = <double>[];
      animateColor({
        'startValue': 'red',
        'endValue': 'blue',
        'duration': duration,
        'onChange': (Object? val, double changePerc, [double? _]) {
          changePercSnap.add(changePerc);
        },
        'onComplete': (Object? val, double changePerc, double timePerc) {
          // 'color is blue'
          expect(val, 'rgba(0,0,255,1)');
          // 'change percentage is 100%'
          expect(changePerc, 1);
          // 'time percentage is 100%'
          expect(timePerc, 1);
        },
      });
      vi.advanceTimersByTime(duration + 16);
      expect(changePercSnap, animateColorChangePercSnapshot);
    });

    test('animateColor with opacity', () async {
      const duration = 16;
      animateColor({
        'startValue': 'rgba(255, 0, 0, 0.9)',
        'endValue': 'rgba(0, 0, 255, 0.7)',
        'duration': 16,
        'onComplete': (Object? val, double changePerc, double timePerc) {
          // 'color is animated on all 4 values'
          expect(val, 'rgba(0,0,255,0.7)');
        },
      });
      vi.advanceTimersByTime(duration + 16);
    });

    test('animateColor, opacity out of bounds value are ignored', () async {
      const duration = 16;
      animateColor({
        'startValue': 'red',
        'endValue': [255, 255, 255, 3],
        'duration': duration,
        'onChange': (Object? val, [double? _, double? __]) {
          // 'alpha diff should be ignored'
          expect(Color(val).getAlpha(), 1);
        },
        'onComplete': (Object? val, [double? _, double? __]) {
          // 'color is normalized to max values';
          expect(val, 'rgba(255,255,255,1)');
        },
      });
      vi.advanceTimersByTime(duration + 16);
    });

    test('animateColor opacity only', () async {
      var called = false;
      const duration = 96;
      animateColor({
        'startValue': 'rgba(255, 0, 0, 0.9)',
        'endValue': 'rgba(255, 0, 0, 0.7)',
        'duration': 96,
        'onChange': (Object? val, double changePerc, [double? _]) {
          final alpha = Color(val).getAlpha();
          // 'valueProgress should match'
          expect(changePerc, (0.9 - alpha) / (0.9 - 0.7));
          called = true;
        },
        'onComplete': (Object? val, [double? _, double? __]) {
          // 'color is animated on all 4 values';
          expect(val, 'rgba(255,0,0,0.7)');
        },
      });
      vi.advanceTimersByTime(duration + 16);
      expect(called, true);
    });

    test('endValue', () async {
      const duration = 16;
      animate({
        'startValue': 2,
        'endValue': 5,
        'duration': duration,
        'onComplete': (Object? val, double changePerc, double timePerc) {
          //  'endValue is respected')
          expect(val, 5);
          // , 'change percentage is 100%')
          expect(changePerc, 1);
          // , 'time percentage is 100%'
          expect(timePerc, 1);
        },
      });
      vi.advanceTimersByTime(duration + 16);
    });

    test('animation context', () async {
      final context = animate({});
      expect(context.state, 'pending');
      expect(context.abort, isA<Function>());
      expect(context.duration, 500);
      expect(runningAnimations.length, 1);
      vi.advanceTimersByTime(32);
      expect(context.state, 'running');
      vi.advanceTimersByTime(1000);
      expect(context.state, 'completed');
      // 'animation should not exist in registry'
      expect(runningAnimations.length, 0);
    });

    test('runningAnimations', () async {
      // ignore: unnecessary_type_check
      expect(runningAnimations is List, true);
      expect(runningAnimations.cancelAll, isA<Function>());
      expect(runningAnimations.cancelByTarget, isA<Function>());
      expect(runningAnimations.cancelByCanvas, isA<Function>());
      expect(runningAnimations.length, 0);
      final target = <String, dynamic>{'foo': 'bar'};
      final context = animate({'target': target});
      vi.advanceTimersByTime(32);
      // 'should have registered animation'
      expect(runningAnimations.length, 1);
      expect(context.state, 'running');
      // 'animation should exist in registry'
      expect(runningAnimations.indexOf(context), 0);
      final byTarget = findAnimationsByTarget(target);
      //  'should have found registered animation by target'
      expect(byTarget.length, 1);
      //  'should have found registered animation by target'
      expect(byTarget[0], context);
      vi.advanceTimersByTime(1000);
      expect(context.state, 'completed');
      expect(runningAnimations.length, 0);
    });

    test('runningAnimations with abort', () async {
      var abort = false;
      final options = <String, dynamic>{
        'abort': ([Object? a, Object? b, Object? c]) => abort,
      };
      final context = animate(options);
      vi.advanceTimersByTime(100);
      expect(runningAnimations.length, 1);
      expect(runningAnimations.indexOf(context), 0);
      expect(context.state, 'running');
      abort = true;
      vi.advanceTimersByTime(100);
      expect(runningAnimations.length, 0);
      expect(runningAnimations.indexOf(context), -1);
      expect(context.state, 'aborted');
    });

    test('runningAnimations with imperative abort', () async {
      final context = animate({});
      expect(context.state, 'pending');
      vi.advanceTimersByTime(32);
      expect(context.state, 'running');
      context.abort();
      vi.advanceTimersByTime(32);
      expect(context.state, 'aborted');
    });

    test('runningAnimations cancelAll', () async {
      animate({});
      animate({});
      animate({});
      animate({});
      expect(runningAnimations.length, 4);
      final cancelledAnimations = runningAnimations.cancelAll();
      expect(cancelledAnimations.length, 4);
      expect(runningAnimations.length, 0);
      //  make sure splice didn't destroy instance
      // ignore: unnecessary_type_check
      expect(runningAnimations is List, true);
    });

    test('runningAnimations accepts value, array, and color animations', () {
      final animations = [
        animate({'startValue': 0, 'endValue': 1}),
        animate({
          'startValue': [0, 1],
          'endValue': [1, 2],
        }),
        animateColor({'startValue': 'red', 'endValue': 'blue'}),
      ];

      // `expectTypeOf` (compile-time TS check) has no runtime counterpart.
      for (var index = 0; index < animations.length; index++) {
        expect(runningAnimations.indexOf(animations[index]), index);
      }
      expect(runningAnimations.cancelAll(), animations);
      expect(runningAnimations, hasLength(0));
      for (final animation in animations) {
        expect(animation.state, 'aborted');
      }
    });

    test('runningAnimations cancelByCanvas', () async {
      final canvas = StaticCanvas(null, {'renderOnAddRemove': false});
      final target = <String, dynamic>{'canvas': canvas};
      animate({'target': 'pip'});
      animate({
        'target': <String, dynamic>{'canvas': 'pip'},
      });
      animate({});
      animate({'target': target});
      // 'should have registered animations'
      expect(runningAnimations.length, 4);
      var cancelledAnimations = runningAnimations.cancelByCanvas();
      // 'should return empty array'
      expect(cancelledAnimations.length, 0);
      // animations are still all there
      expect(runningAnimations.length, 4);
      cancelledAnimations = runningAnimations.cancelByCanvas(canvas);
      // 'should return cancelled animations'
      expect(cancelledAnimations.length, 1);
      expect(identical(cancelledAnimations[0].target, target), isTrue);
      // 'should have left registered animation'
      expect(runningAnimations.length, 3);
      vi.advanceTimersByTime(1000);
      await canvas.dispose();
    });

    test('runningAnimations cancelByTarget', () async {
      final options = <String, dynamic>{'target': 'pip'};
      animate(options);
      animate(options);
      animate(options);
      final baz = animate({});
      expect(runningAnimations.length, 4);
      var cancelledAnimations = runningAnimations.cancelByTarget();
      expect(cancelledAnimations.length, 0);
      expect(runningAnimations.length, 4);
      cancelledAnimations = runningAnimations.cancelByTarget('pip');
      expect(cancelledAnimations.length, 3);
      expect(runningAnimations.length, 1);
      expect(identical(runningAnimations[0], baz), isTrue);
      vi.advanceTimersByTime(1000);
    });

    test('animate', () async {
      final object = FabricObject({
        'left': 20,
        'top': 30,
        'width': 40,
        'height': 50,
        'angle': 43,
      });
      final context = object.animate({'left': 40});
      expect(context.keys.toList(), ['left']);
      expect(context['left'] is ValueAnimation, true);
      expect(runningAnimations.length, 1);
      expect(identical(runningAnimations[0].target, object), isTrue);
      vi.advanceTimersByTime(1000);
      expect(jsRound(object.left), 40);
    });

    test('animate with increment and without options', () async {
      final object = FabricObject({
        'left': 20,
        'top': 30,
        'width': 40,
        'height': 50,
        'angle': 43,
      });
      object.animate({'left': object.left + 40});
      vi.advanceTimersByTime(1000);
      expect(jsRound(object.left), 60);
    });

    test('animate with keypath', () async {
      final object = FabricObject({
        'left': 20,
        'top': 30,
        'width': 40,
        'height': 50,
        'angle': 43,
        'shadow': Shadow({'offsetX': 20}),
      });
      object.animate({'shadow.offsetX': 100});
      vi.advanceTimersByTime(1000);
      expect(jsRound(object.shadow!.offsetX), 100);
    });

    test('animate with color', () async {
      final object = FabricObject(), properties = FabricObject.colorProperties;
      for (var index = 0; index < properties.length; index++) {
        final prop = properties[index];
        object.set(prop, 'red');
        object.animate({prop: 'blue'});
        expect(runningAnimations.length, index + 1);
        expect(findAnimationsByTarget(object).length, index + 1);
      }
      vi.advanceTimersByTime(1000);
      for (final prop in properties) {
        expect(object.get(prop), 'rgba(0,0,255,1)');
      }
    });

    test('animate with decrement', () async {
      final object = FabricObject({
        'left': 20,
        'top': 30,
        'width': 40,
        'height': 50,
        'angle': 43,
      });

      object.animate({'left': object.left - 40});
      vi.advanceTimersByTime(1000);
      expect(jsRound(object.left), -20);
    });

    test('animate multiple properties', () async {
      final object = FabricObject({'left': 123, 'top': 124});
      final context = object.animate({'left': 223, 'top': 224});
      expect(context.keys.toList(), ['left', 'top']);
      expect(context['left'] is ValueAnimation, true);
      expect(context['top'] is ValueAnimation, true);
      vi.advanceTimersByTime(1000);
      expect(jsRound(object.get('left') as num), 223);
      expect(jsRound(object.get('top') as num), 224);
    });

    test('animate multiple properties with callback', () async {
      final object = FabricObject({'left': 0, 'top': 0});

      var changedInvocations = 0;
      var completeInvocations = 0;

      object.animate({
        'left': 1,
        'top': 1,
      }, {
        'duration': 10,
        'onChange': ([Object? a, Object? b, Object? c]) {
          changedInvocations++;
        },
        'onComplete': ([Object? a, Object? b, Object? c]) {
          completeInvocations++;
        },
      });
      vi.advanceTimersByTime(32);
      expect(jsRound(object.get('left') as num), 1);
      expect(jsRound(object.get('top') as num), 1);
      expect(changedInvocations, 4);
      expect(completeInvocations, 2);
    });

    test('animate with list of values', () async {
      var run = 0;
      const duration = 96;
      animate({
        'startValue': [1, 2, 3],
        'endValue': [2, 4, 6],
        'duration': duration,
        'onChange': (List<double> currentValue, [double? _, double? __]) {
          expect(runningAnimations.length, 1);
          // ignore: unnecessary_type_check
          expect(currentValue is List, true);
          // TS `Object.isFrozen` → unmodifiable list
          expect(() => (runningAnimations[0].value as List<double>)[0] = 0,
              throwsUnsupportedError);
          expect(runningAnimations[0].value, currentValue);
          expect(currentValue.length, 3);
          expect(currentValue[0], lessThanOrEqualTo(2));
          try {
            currentValue[0] = 200;
            // catch the frozen status
            expect(true, false);
          } on UnsupportedError catch (e) {
            expect(e, isA<Error>());
          }
          run++;
        },
        'onComplete': (List<double> endValue, [double? _, double? __]) {
          expect(() => endValue[0] = 0, throwsUnsupportedError);
          expect(endValue.length, 3);
          expect(endValue, [2, 4, 6]);
        },
      });
      vi.advanceTimersByTime(duration + 20);
      expect(run, greaterThanOrEqualTo(3));
      vi.advanceTimersByTime(duration + 20);
    });

    test('abort function is called with object as context', () async {
      final object = FabricObject({'left': 123, 'top': 124});
      Object? context;
      final animations = object.animate({
        'left': 223,
        'top': 224,
      }, {
        // PORT NOTE: TS checks `this` inside `abort` (bound to the object by
        // `_animate`). Dart closures have no dynamic `this`; the port checks
        // that `abort` is called for an animation whose target is the object.
        'abort': ([Object? a, Object? b, Object? c]) {
          context = object;
          return true;
        },
      });
      vi.advanceTimersByTime(100);
      expect(jsRound(object.get('left') as num), 123);
      expect(jsRound(object.get('top') as num), 124);
      expect(identical(context, object), isTrue);
      expect(identical(animations['left']!.target, object), isTrue);
      vi.advanceTimersByTime(500);
    });

    test('animate with imperative abort', () async {
      final object = FabricObject({'left': 123, 'top': 124});

      var called = 0;
      final context = object.$animate('left', 223, {
        'abort': ([Object? a, Object? b, Object? c]) {
          called++;
          return false;
        },
      });

      expect(context.abort, isA<Function>());
      expect(context.state, 'pending');
      context.abort();
      expect(context.state, 'aborted');
      vi.advanceTimersByTime(100);
      expect(jsRound(object.get('left') as num), 123);
      expect(called, 0);
    });

    test('animate with delay', () async {
      final object = FabricObject({'left': 123, 'top': 124});
      const delay = 500;
      const offset = 20;
      const duration = 200;
      final context = object.$animate('left', 223, {
        'delay': delay,
        'duration': duration,
      });
      expect(context.state, 'pending');
      vi.advanceTimersByTime(delay - offset);
      expect(context.state, 'pending');
      vi.advanceTimersByTime(offset * 2);
      expect(context.state, 'running');
      vi.advanceTimersByTime(duration + offset);
      expect(context.state, 'completed');
    });

    test(
        'aborting animation with delay should clear the timeout and not call requestAnimFrame',
        () async {
      // TS `vi.spyOn(getFabricWindow(), 'requestAnimationFrame')`.
      final callsBefore = vi.requestAnimationFrameCalls;

      const delay = 500;
      final context = animate({
        'startValue': 0,
        'endValue': 100,
        'delay': delay,
        'duration': 200,
      });

      expect(context.state, 'pending');
      // requestAnimationFrame should not have been called yet (still in delay period)
      expect(vi.requestAnimationFrameCalls, callsBefore);

      // Abort during the delay period, before requestAnimationFrame is called
      context.abort();
      expect(context.state, 'aborted');

      // Advance time past the delay - the timeout should have been cleared
      vi.advanceTimersByTime(delay + 100);

      // requestAnimationFrame should never have been called since we aborted during delay
      expect(vi.requestAnimationFrameCalls, callsBefore);
    });
  });

  group('easing', () {
    tearDown(() {
      vi.clearAllTimers();
      vi.runAllTimers();
    });
    easingExports.forEach((easingName, easingFunction) {
      test(easingName, () async {
        const duration = 320;
        final snapshot = <Map<String, String>>[];
        final object = FabricObject({'left': 0});
        object.animate({
          'left': 100,
        }, {
          'onComplete': ([Object? a, Object? b, Object? c]) {
            // 'animation ended correctly'
            expect(jsRound(object.left), 100);
          },
          'duration': duration,
          'onChange': (Object? val, double percentage, [double? _]) {
            snapshot.add({
              'val': jsToFixed(val as num, 4),
              'percentage': jsToFixed(percentage, 4),
            });
          },
          'easing': easingFunction,
        });
        vi.advanceTimersByTime(duration + 16);
        expect(snapshot, easingSnapshots[easingName]);
      });
    });

    // Extra (port phase) case kept from the former
    // `test/util/animation/animation_test.dart`.
    test('easing functions boundaries (port extra)', () {
      // easeOutExpo / easeInOutExpo are excluded: upstream writes
      // `c * -(2 ** (-10 * t / d) + 1) + b` (sic), so they do not start at
      // `b` (the snapshot above pins that upstream behaviour).
      for (final e in easingExports.entries
          .where((e) => !e.key.endsWith('OutExpo'))
          .map((e) => e.value)) {
        expect((e as dynamic)(0.0, 10.0, 90.0, 500.0), closeTo(10, 1e-6));
        expect((e as dynamic)(500.0, 10.0, 90.0, 500.0), closeTo(100, 1e-6));
      }
      expect(ease.easeInQuad(250, 0, 100, 500), 25);
      expect(ease.easeOutQuad(250, 0, 100, 500), 75);
    });
  });
}
