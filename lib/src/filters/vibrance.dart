// Port of fabric.js `src/filters/Vibrance.ts`.

import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import 'base_filter.dart';
import 'shaders/vibrance.dart';
import 'typedefs.dart';
import 'utils.dart';

final Map<String, dynamic> vibranceDefaultValues = <String, dynamic>{
  'vibrance': 0.0,
};

/// Vibrance filter class
/// @example
/// const filter = new Vibrance({
///   vibrance: 1
/// });
/// object.filters.push(filter);
/// object.applyFilters();
class Vibrance extends BaseFilter {
  Vibrance([super.options]);

  /// Vibrance value, from -1 to 1.
  /// Increases/decreases the saturation of more muted colors with less effect on saturated colors.
  /// A value of 0 has no effect.
  ///
  /// @param {Number} vibrance
  double vibrance = 0;

  static const String classType = 'Vibrance';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = vibranceDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => Vibrance.defaults;

  static List<String> uniformLocations = <String>['uVibrance'];
  @override
  List<String> get constructorUniformLocations => Vibrance.uniformLocations;

  @override
  String getFragmentSource() {
    return fragmentSource;
  }

  /// Apply the Vibrance operation to a Uint8ClampedArray representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8ClampedArray to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    final data = imageDataPixels(options.imageData);
    final adjust = -vibrance;
    for (var i = 0; i < data.length; i += 4) {
      final r = data[i];
      final g = data[i + 1];
      final b = data[i + 2];
      final max = math.max(math.max(r, g), b);
      final avg = (r + g + b) / 3;
      final amt = (((max - avg).abs() * 2) / 255) * adjust;
      data[i] = toUint8Clamped(data[i] + (max == r ? 0 : (max - r) * amt));
      data[i + 1] =
          toUint8Clamped(data[i + 1] + (max == g ? 0 : (max - g) * amt));
      data[i + 2] =
          toUint8Clamped(data[i + 2] + (max == b ? 0 : (max - b) * amt));
    }
  }

  /// Send data from this filter to its shader program's uniforms.
  ///
  /// @param {WebGLRenderingContext} gl The GL canvas context used to compile this filter's shader.
  /// @param {TWebGLUniformLocationMap} uniformLocations A map of string uniform names to WebGLUniformLocation objects
  @override
  void sendUniformData(
    web.WebGLRenderingContext gl,
    TWebGLUniformLocationMap uniformLocations,
  ) {
    gl.uniform1f(uniformLocations['uVibrance'], -vibrance);
  }

  @override
  bool isNeutralState([Object? options]) {
    return vibrance == 0;
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'vibrance':
        return vibrance;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'vibrance':
        vibrance = toDouble(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<Vibrance> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Vibrance(object);
  }
}
