// Port of fabric.js `packages/data-updaters/src/gradient/index.ts`.
//
// PORT NOTES:
// * `Gradient.fromObject` is a reassignable static field in Dart (TS
//   reassigns the static method).
// * A color stop in the serialized gradient may be a map
//   `{ color, offset, opacity? }` or a [ColorStop] (whose legacy `opacity`
//   lives in `ColorStop.extraProperties`).

import '../../../color/color.dart';
import '../../../common_methods.dart' show toDouble;
import '../../../gradient/gradient.dart';
import '../../../gradient/typedefs.dart';
import '../registry_sync.dart';

/// TS `(options: GradientOptions<'linear'> | GradientOptions<'radial'>) => Promise<T>`.
typedef TGradientFromObjectFn<T extends Gradient> = Future<T>
    Function(GradientOptions options, [Map<String, dynamic>? _]);

/// Updates the fromObject function of a Gradient to return a version that can restore old data
/// with opactiy in color Stops
/// Used to upgrade from fabric 6 to fabric 7
/// @param originalFn the original fromObject function of an object,
/// @returns a wrapped fromObject function for the object
TGradientFromObjectFn<T> gradientUpdaterWrapper<T extends Gradient>(
  TGradientFromObjectFn<T> originalFn,
) =>
    (GradientOptions serializedGradient,
        [Map<String, dynamic>? options]) async {
      // we default to left and top because those are defaults before deprecation
      final colorStops = serializedGradient['colorStops'] as List?;
      // and we do not want to pass those properties on the object anymore
      final newColorStops = colorStops?.map<ColorStop>((Object? stop) {
        final String color;
        final double offset;
        final Object? opacity;
        if (stop is ColorStop) {
          color = stop.color;
          offset = stop.offset;
          opacity = stop.extraProperties['opacity'];
        } else {
          final map = stop as Map;
          color = map['color'] as String;
          offset = toDouble(map['offset']);
          opacity = map['opacity'];
        }
        if (opacity == null || opacity == 1) {
          return ColorStop(
            color: color,
            offset: offset,
          );
        }
        final col = Color(color).setAlpha(opacity as num).toRgba();
        return ColorStop(
          color: col,
          offset: offset,
        );
      }).toList();
      final gradient = await originalFn({
        ...serializedGradient,
        'colorStops': newColorStops,
      }, options);
      return gradient;
    };

/// Wraps and override the current fabricJS fromObject static functions
/// Used to upgrade from fabric 7 to fabric 8
/// If you used to export with includeDefaultValues = false, you have to specify
/// which were yours default origins values
void installGradientUpdater() {
  final gradientFromObject = Gradient.fromObject;
  Gradient.fromObject = gradientUpdaterWrapper<Gradient>(gradientFromObject);
  // PORT NOTE: the Dart registry stores the function, not the class.
  replaceRegisteredFromObject(gradientFromObject, Gradient.fromObject);
}
