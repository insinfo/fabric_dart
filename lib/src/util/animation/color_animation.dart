// Port of fabric.js `src/util/animation/ColorAnimation.ts`.

import 'dart:math' as math;

import '../../color/color.dart';
import '../../color/typedefs.dart';
import '../../constants.dart';
import '../internals/js_compat.dart';
import '../misc/cap_value.dart';
import 'animation_base.dart';
import 'types.dart';

double _defaultColorEasing(
    double timeElapsed, double startValue, double byValue, double duration) {
  final durationProgress = 1 - math.cos((timeElapsed / duration) * halfPI);
  return startValue + byValue * durationProgress;
}

Function? _wrapColorCallback(Function? callback) => callback == null
    ? null
    : (TRGBAColorSource rgba, double valueProgress, double durationProgress) =>
        (callback as dynamic)(
            Color(rgba).toRgba(), valueProgress, durationProgress);

class ColorAnimation extends AnimationBase<TRGBAColorSource> {
  ColorAnimation([ColorAnimationOptions? options])
      : this._(
          options ?? const <String, dynamic>{},
          Color(options?['startValue'] as Object?).getSource(),
          Color(options?['endValue'] as Object?).getSource(),
        );

  ColorAnimation._(Map<String, dynamic> options, TRGBAColorSource startColor,
      TRGBAColorSource endColor)
      : super(
          {
            ...options,
            'easing': options['easing'] ?? _defaultColorEasing,
            'onChange': _wrapColorCallback(options['onChange'] as Function?),
            'onComplete':
                _wrapColorCallback(options['onComplete'] as Function?),
            'abort': _wrapColorCallback(options['abort'] as Function?),
          },
          startValue: startColor,
          byValue: [
            for (var i = 0; i < endColor.length; i++)
              endColor[i] - startColor[i],
          ],
        );

  @override
  ({TRGBAColorSource value, double valueProgress}) calculate(
      double timeElapsed) {
    final eased = [
      for (var i = 0; i < startValue.length; i++)
        ease(timeElapsed, startValue[i], byValue[i], duration, i),
    ];
    final value = <double>[
      ...[eased[0], eased[1], eased[2]].map(jsRound),
      capValue(0, eased[3], 1),
    ];
    // to correctly calculate the change ratio we must find a changed value
    var valueProgress = 0.0;
    for (var i = 0; i < value.length; i++) {
      final p = byValue[i] == 0
          ? 0.0
          : ((value[i] - startValue[i]) / byValue[i]).abs();
      if (p != 0) {
        valueProgress = p;
        break;
      }
    }
    return (value: value, valueProgress: valueProgress);
  }
}
