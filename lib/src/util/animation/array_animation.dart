// Port of fabric.js `src/util/animation/ArrayAnimation.ts`.

import '../../common_methods.dart' show toDoubleList;
import 'animation_base.dart';
import 'types.dart';

class ArrayAnimation extends AnimationBase<List<double>> {
  ArrayAnimation([ArrayAnimationOptions? options])
      : this._(
          options ?? const <String, dynamic>{},
          options?['startValue'] != null
              ? toDoubleList(options!['startValue'])
              : <double>[0],
          options?['endValue'] != null
              ? toDoubleList(options!['endValue'])
              : <double>[100],
        );

  ArrayAnimation._(Map<String, dynamic> options, List<double> startValue,
      List<double> endValue)
      : super(
          options,
          startValue: startValue,
          byValue: [
            for (var i = 0; i < endValue.length; i++)
              endValue[i] -
                  (i < startValue.length ? startValue[i] : double.nan),
          ],
        );

  @override
  ({List<double> value, double valueProgress}) calculate(double timeElapsed) {
    final values = [
      for (var i = 0; i < startValue.length; i++)
        ease(timeElapsed, startValue[i],
            i < byValue.length ? byValue[i] : double.nan, duration, i),
    ];
    return (
      value: values,
      valueProgress: ((values[0] - startValue[0]) / byValue[0]).abs(),
    );
  }
}
