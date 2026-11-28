// Port of fabric.js `src/util/animation/ValueAnimation.ts`.

import '../../common_methods.dart' show toDouble;
import 'animation_base.dart';
import 'types.dart';

class ValueAnimation extends AnimationBase<double> {
  ValueAnimation([ValueAnimationOptions? options])
      : this._(
          options ?? const <String, dynamic>{},
          toDouble(options?['startValue'], 0),
          toDouble(options?['endValue'], 100),
        );

  ValueAnimation._(
      Map<String, dynamic> options, double startValue, double endValue)
      : super(
          options,
          startValue: startValue,
          byValue: endValue - startValue,
        );

  @override
  ({double value, double valueProgress}) calculate(double timeElapsed) {
    final value = ease(timeElapsed, startValue, byValue, duration);
    return (
      value: value,
      valueProgress: ((value - startValue) / byValue).abs(),
    );
  }
}
