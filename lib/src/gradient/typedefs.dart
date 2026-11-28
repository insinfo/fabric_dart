// Port of fabric.js `src/gradient/typedefs.ts`.
//
// PORT NOTE:
// * `GradientCoords<T>` / `LinearGradientCoords` / `RadialGradientCoords` are
//   represented as a `Map<String, dynamic>` with the keys `x1`, `y1`, `x2`,
//   `y2` (+ `r1`, `r2` for radial). Values are numbers (`double`) but, exactly
//   like in JS at runtime, anything can be stored there (the SVG export
//   sanitizes them). Access: `gradient.coords['x1']`.
// * `GradientOptions`, `SVGOptions`, `SerializedGradientProps` are option
//   bags -> `Map<String, dynamic>` (same keys as TS).
// * `ColorStop` is an object literal type -> class.

import '../common_methods.dart' show toDouble;

/// TS: `'pixels' | 'percentage'`
typedef GradientUnits = String;

/// TS: `'linear' | 'radial'`
typedef GradientType = String;

/// TS: `number | Percent | string`
typedef GradientCoordValue = Object;

/// TS: `{ color: string; offset: number }`
class ColorStop {
  ColorStop({required this.color, required this.offset});

  /// Accepts a `ColorStop` or a map `{ color, offset }`.
  factory ColorStop.from(Object stop) {
    if (stop is ColorStop) return stop.clone();
    final map = stop as Map;
    return ColorStop(
      color: map['color'].toString(),
      offset: toDouble(map['offset']),
    );
  }

  String color;
  double offset;

  /// TS: `{ ...colorStop }`
  ColorStop clone() => ColorStop(color: color, offset: offset);

  Map<String, dynamic> toMap() => {'offset': offset, 'color': color};

  @override
  bool operator ==(Object other) =>
      other is ColorStop && other.color == color && other.offset == offset;

  @override
  int get hashCode => Object.hash(color, offset);

  @override
  String toString() => 'ColorStop(offset: $offset, color: $color)';
}

/// TS: `GradientCoords<T>` (see file header).
typedef GradientCoords = Map<String, dynamic>;

/// TS: `GradientOptions<T>` (keys: type, gradientUnits, colorStops, coords,
/// gradientTransform, id, offsetX, offsetY).
typedef GradientOptions = Map<String, dynamic>;

/// TS: `SVGOptions` (keys: viewBoxWidth, viewBoxHeight, width, height, opacity).
typedef SVGOptions = Map<String, dynamic>;

/// TS: `SerializedGradientProps<T>`.
typedef SerializedGradientProps = Map<String, dynamic>;
