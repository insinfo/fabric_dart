// Port of fabric.js `src/util/animation/AnimationBase.ts`.

import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import '../../common_methods.dart' show toDouble;
import '../../env/index.dart';
import '../internals/js_compat.dart';
import 'animation_frame_provider.dart';
import 'animation_registry.dart';
import 'easing.dart';
import 'types.dart';

bool _defaultAbort([Object? a, Object? b, Object? c]) => false;

void _noop([Object? a, Object? b, Object? c]) {}

/// [T] is `double` (value animations) or `List<double>` (array and color
/// animations).
///
/// The constructor receives the options map (TS `TBaseAnimationOptions`
/// minus `startValue`/`byValue`, which are passed explicitly).
abstract class AnimationBase<T extends Object> {
  AnimationBase(
    Map<String, dynamic> options, {
    required this.startValue,
    required this.byValue,
  }) {
    duration = toDouble(options['duration'], 500);
    delay = toDouble(options['delay'], 0);
    easing = (options['easing'] as Function?) ?? defaultEasing;
    $onStart = (options['onStart'] as Function?) ?? _noop;
    $onChange = (options['onChange'] as Function?) ?? _noop;
    $onComplete = (options['onComplete'] as Function?) ?? _noop;
    $abort = (options['abort'] as Function?) ?? _defaultAbort;
    target = options['target'];

    value = startValue;
    endValue = _freeze(calculate(duration).value);
  }

  final T startValue;
  late final T endValue;
  late final double duration;
  late final double delay;

  final T byValue;

  /// [TEasingFunction] (or [TArrayEasingFunction] for array/color animations).
  late final Function easing;

  late final Function $onStart;
  late final Function $onChange;
  late final Function $onComplete;
  late final Function $abort;

  /// Used to register the animation to a target object
  /// so that it can be cancelled within the object context
  late final Object? target;

  AnimationState _state = 'pending';

  /// Time %, or the ratio of `timeElapsed / duration`
  /// @see tick
  double durationProgress = 0;

  /// Value %, or the ratio of `(currentValue - startValue) / (endValue - startValue)`
  double valueProgress = 0;

  /// Current value
  late T value;

  /// Animation start time ms
  double _startTime = 0;

  int? _timeout;

  T _freeze(T value) =>
      value is List<double> ? List<double>.unmodifiable(value) as T : value;

  AnimationState get state => _state;

  bool isDone() => _state == 'aborted' || _state == 'completed';

  /// Calls the easing function. [index] is passed (TS 5th argument) only for
  /// array/color animations, when the easing accepts it.
  double ease(
      double timeElapsed, double startValue, double byValue, double duration,
      [int? index]) {
    final e = easing;
    if (index != null &&
        e is Object? Function(Never, Never, Never, Never, Never)) {
      return toDouble(
          (e as dynamic)(timeElapsed, startValue, byValue, duration, index));
    }
    return toDouble((e as dynamic)(timeElapsed, startValue, byValue, duration));
  }

  /// Calculate the current value based on the easing parameters
  /// @param timeElapsed in ms
  /// @protected
  ({T value, double valueProgress}) calculate(double timeElapsed);

  void start() {
    void firstTick(double timestamp) {
      if (_state != 'pending') return;
      _startTime = timestamp != 0
          ? timestamp
          : DateTime.now().millisecondsSinceEpoch.toDouble();
      _state = 'running';
      ($onStart as dynamic)();
      tick(_startTime);
    }

    register();

    // setTimeout(cb, 0) will run cb on the next frame, causing a delay
    // we don't want that
    if (delay > 0) {
      final zoned = Zone.current.bindCallbackGuarded(() {
        requestAnimFrame(firstTick);
      });
      _timeout = getFabricWindow().setTimeout(
        (() => zoned()).toJS,
        delay.toJS,
      );
    } else {
      requestAnimFrame(firstTick);
    }
  }

  void tick(double t) {
    final durationMs =
        (t != 0 ? t : DateTime.now().millisecondsSinceEpoch.toDouble()) -
            _startTime;
    final boundDurationMs = math.min(durationMs, duration);
    durationProgress = boundDurationMs / duration;
    final result = calculate(boundDurationMs);
    value = _freeze(result.value);
    valueProgress = result.valueProgress;

    if (_state == 'aborted') {
      return;
    } else if (jsTruthy(
        ($abort as dynamic)(value, valueProgress, durationProgress))) {
      _state = 'aborted';
      unregister();
    } else if (durationMs >= duration) {
      durationProgress = valueProgress = 1;
      ($onChange as dynamic)(endValue, valueProgress, durationProgress);
      _state = 'completed';
      ($onComplete as dynamic)(endValue, valueProgress, durationProgress);
      unregister();
      _timeout = null;
    } else {
      ($onChange as dynamic)(value, valueProgress, durationProgress);
      requestAnimFrame(tick);
    }
  }

  void register() {
    runningAnimations.push(this);
  }

  void unregister() {
    runningAnimations.remove(this);
  }

  void abort() {
    _state = 'aborted';
    unregister();

    final timeout = _timeout;
    if (timeout != null && timeout != 0) {
      getFabricWindow().clearTimeout(timeout);
    }
  }
}
