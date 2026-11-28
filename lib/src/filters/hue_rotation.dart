// Port of fabric.js `src/filters/HueRotation.ts`.

import 'dart:math' as math;

import '../common_methods.dart';
import '../util/misc/cos.dart';
import '../util/misc/sin.dart';
import 'color_matrix.dart';
import 'typedefs.dart';

final Map<String, dynamic> hueRotationDefaultValues = <String, dynamic>{
  ...colorMatrixDefaultValues,
  'rotation': 0.0,
};

/// HueRotation filter class
/// @example
/// const filter = new HueRotation({
///   rotation: -0.5
/// });
/// object.filters.push(filter);
/// object.applyFilters();
class HueRotation extends ColorMatrix {
  HueRotation([super.options]);

  /// HueRotation value, from -1 to 1.
  double rotation = 0;

  static const String classType = 'HueRotation';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = hueRotationDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => HueRotation.defaults;

  void calculateMatrix() {
    final rad = rotation * math.pi,
        cosine = cos(rad),
        sine = sin(rad),
        aThird = 1 / 3,
        aThirdSqtSin = math.sqrt(aThird) * sine,
        OneMinusCos = 1 - cosine;
    matrix = <double>[
      cosine + OneMinusCos / 3,
      aThird * OneMinusCos - aThirdSqtSin,
      aThird * OneMinusCos + aThirdSqtSin,
      0,
      0,
      aThird * OneMinusCos + aThirdSqtSin,
      cosine + aThird * OneMinusCos,
      aThird * OneMinusCos - aThirdSqtSin,
      0,
      0,
      aThird * OneMinusCos - aThirdSqtSin,
      aThird * OneMinusCos + aThirdSqtSin,
      cosine + aThird * OneMinusCos,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
    ];
  }

  @override
  bool isNeutralState([Object? options]) {
    return rotation == 0;
  }

  @override
  void applyTo(TPipelineState options) {
    calculateMatrix();
    super.applyTo(options);
  }

  @override
  Map<String, dynamic> toObject() {
    return {
      'type': type,
      'rotation': rotation,
    };
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'rotation':
        return rotation;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'rotation':
        rotation = toDouble(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<HueRotation> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return HueRotation(object);
  }
}
