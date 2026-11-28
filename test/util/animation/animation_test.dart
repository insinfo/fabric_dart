// Port of fabric.js `src/util/animation/animations.spec.ts` (main cases).
@TestOn('browser')
library;

import 'dart:async';

import 'package:fabric_dart/src/util/animation/animate.dart';
import 'package:fabric_dart/src/util/animation/animation_registry.dart';
import 'package:fabric_dart/src/util/animation/easing.dart' as ease;
import 'package:test/test.dart';

void main() {
  tearDown(() {
    runningAnimations.cancelAll();
  });

  test('easing functions boundaries', () {
    final easings = <double Function(double, double, double, double)>[
      ease.defaultEasing,
      ease.easeInCubic,
      ease.easeOutCubic,
      ease.easeInOutCubic,
      ease.easeInQuart,
      ease.easeOutQuart,
      ease.easeInOutQuart,
      ease.easeInQuint,
      ease.easeOutQuint,
      ease.easeInOutQuint,
      ease.easeInSine,
      ease.easeOutSine,
      ease.easeInOutSine,
      ease.easeInExpo,
      ease.easeInCirc,
      ease.easeOutCirc,
      ease.easeInOutCirc,
      ease.easeInElastic,
      ease.easeOutElastic,
      ease.easeInOutElastic,
      ease.easeInBack,
      ease.easeOutBack,
      ease.easeInOutBack,
      ease.easeOutBounce,
      ease.easeInBounce,
      ease.easeInOutBounce,
      ease.easeInQuad,
      ease.easeOutQuad,
      ease.easeInOutQuad,
    ];
    for (final e in easings) {
      expect(e(0, 10, 90, 500), closeTo(10, 1e-6));
      expect(e(500, 10, 90, 500), closeTo(100, 1e-6));
    }
    expect(ease.easeInQuad(250, 0, 100, 500), 25);
    expect(ease.easeOutQuad(250, 0, 100, 500), 75);
  });

  test('animate value', () async {
    final completer = Completer<void>();
    final changes = <double>[];
    final animation = animate({
      'startValue': 0,
      'endValue': 10,
      'duration': 50,
      'onChange': (double value, double vp, double dp) => changes.add(value),
      'onComplete': (double value, double vp, double dp) {
        expect(value, 10);
        expect(vp, 1);
        expect(dp, 1);
        completer.complete();
      },
    });
    expect(animation, isA<ValueAnimation>());
    expect(runningAnimations.length, 1);
    expect(animation.endValue, 10);
    await completer.future.timeout(const Duration(seconds: 5));
    expect(animation.state, 'completed');
    expect(changes.last, 10);
    expect(runningAnimations.length, 0);
  });

  test('animate array', () async {
    final completer = Completer<void>();
    final animation = animate({
      'startValue': [1, 2, 3],
      'endValue': [2, 4, 6],
      'duration': 30,
      'onComplete': (List<double> value, double vp, double dp) {
        expect(value, [2, 4, 6]);
        completer.complete();
      },
    });
    expect(animation, isA<ArrayAnimation>());
    await completer.future.timeout(const Duration(seconds: 5));
  });

  test('animateColor', () async {
    final completer = Completer<void>();
    var runs = 0;
    animateColor({
      'startValue': 'red',
      'endValue': 'rgba(0, 0, 255, 1)',
      'duration': 30,
      'onComplete': (String val, double changePerc, double timePerc) {
        expect(val, 'rgba(0,0,255,1)');
        expect(changePerc, 1);
        expect(timePerc, 1);
        runs++;
        completer.complete();
      },
      'onChange': (String val, double changePerc, double timePerc) {
        expect(val, startsWith('rgba('));
      },
    });
    await completer.future.timeout(const Duration(seconds: 5));
    expect(runs, 1);
  });

  test('abort', () async {
    final completer = Completer<void>();
    final animation = animate({
      'startValue': 0,
      'endValue': 100,
      'duration': 1000,
      'abort': (double value, double vp, double dp) {
        if (!completer.isCompleted) completer.complete();
        return true;
      },
    });
    await completer.future.timeout(const Duration(seconds: 5));
    expect(animation.state, 'aborted');
    expect(runningAnimations, isEmpty);
  });

  test('cancelByTarget / cancelAll', () {
    final target = Object();
    animate({'target': target, 'duration': 1000});
    animate({'duration': 1000});
    expect(runningAnimations.length, 2);
    final cancelled = runningAnimations.cancelByTarget(target);
    expect(cancelled.length, 1);
    expect(cancelled.first.state, 'aborted');
    expect(runningAnimations.length, 1);
    expect(runningAnimations.cancelAll().length, 1);
    expect(runningAnimations, isEmpty);
  });

  test('delay', () async {
    final completer = Completer<void>();
    final started = DateTime.now();
    animate({
      'delay': 50,
      'duration': 10,
      'onStart': () {
        expect(DateTime.now().difference(started).inMilliseconds,
            greaterThanOrEqualTo(40));
        completer.complete();
      },
    });
    await completer.future.timeout(const Duration(seconds: 5));
  });
}
