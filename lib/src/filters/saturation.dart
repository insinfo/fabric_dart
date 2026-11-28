// Port of fabric.js `src/filters/Saturation.ts`.

import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import 'base_filter.dart';
import 'shaders/saturation.dart';
import 'typedefs.dart';
import 'utils.dart';

final Map<String, dynamic> saturationDefaultValues = <String, dynamic>{
  'saturation': 0.0,
};

/// Saturate filter class
/// @example
/// const filter = new Saturation({
///   saturation: 1
/// });
/// object.filters.push(filter);
/// object.applyFilters();
class Saturation extends BaseFilter {
  Saturation([super.options]);

  /// Saturation value, from -1 to 1.
  /// Increases/decreases the color saturation.
  /// A value of 0 has no effect.
  ///
  /// @param {Number} saturation
  double saturation = 0;

  static const String classType = 'Saturation';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = saturationDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => Saturation.defaults;

  static List<String> uniformLocations = <String>['uSaturation'];
  @override
  List<String> get constructorUniformLocations => Saturation.uniformLocations;

  @override
  String getFragmentSource() {
    return fragmentSource;
  }

  /// Apply the Saturation operation to a Uint8ClampedArray representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8ClampedArray to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    final data = imageDataPixels(options.imageData);
    final adjust = -saturation;
    for (var i = 0; i < data.length; i += 4) {
      final r = data[i];
      final g = data[i + 1];
      final b = data[i + 2];
      final max = math.max(math.max(r, g), b);
      data[i] = toUint8Clamped(data[i] + (max == r ? 0 : (max - r) * adjust));
      data[i + 1] =
          toUint8Clamped(data[i + 1] + (max == g ? 0 : (max - g) * adjust));
      data[i + 2] =
          toUint8Clamped(data[i + 2] + (max == b ? 0 : (max - b) * adjust));
    }
  }

  /// Send data from this filter to its shader program's uniforms.
  ///
  /// @param {WebGLRenderingContext} gl The GL canvas context used to compile this filter's shader.
  /// @param {Object} uniformLocations A map of string uniform names to WebGLUniformLocation objects
  @override
  void sendUniformData(
    web.WebGLRenderingContext gl,
    TWebGLUniformLocationMap uniformLocations,
  ) {
    gl.uniform1f(uniformLocations['uSaturation'], -saturation);
  }

  @override
  bool isNeutralState([Object? options]) {
    return saturation == 0;
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'saturation':
        return saturation;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'saturation':
        saturation = toDouble(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<Saturation> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Saturation(object);
  }
}
