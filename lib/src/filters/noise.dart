// Port of fabric.js `src/filters/Noise.ts`.

import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import 'base_filter.dart';
import 'shaders/noise.dart';
import 'typedefs.dart';
import 'utils.dart';

final Map<String, dynamic> noiseDefaultValues = <String, dynamic>{
  'noise': 0.0,
};

final math.Random _random = math.Random();

/// Noise filter class
/// @example
/// const filter = new Noise({
///   noise: 700
/// });
/// object.filters.push(filter);
/// object.applyFilters();
/// canvas.renderAll();
class Noise extends BaseFilter {
  Noise([super.options]);

  /// Noise value, from
  /// @param {Number} noise
  double noise = 0;

  static const String classType = 'Noise';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = noiseDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => Noise.defaults;

  static List<String> uniformLocations = <String>['uNoise', 'uSeed'];
  @override
  List<String> get constructorUniformLocations => Noise.uniformLocations;

  @override
  String getFragmentSource() {
    return fragmentSource;
  }

  /// Apply the Brightness operation to a Uint8ClampedArray representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8ClampedArray to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    final data = imageDataPixels(options.imageData);
    final noise = this.noise;
    for (var i = 0; i < data.length; i += 4) {
      // NOSONAR: visual noise only.
      final rand = (0.5 - _random.nextDouble()) * noise;
      data[i] = toUint8Clamped(data[i] + rand);
      data[i + 1] = toUint8Clamped(data[i + 1] + rand);
      data[i + 2] = toUint8Clamped(data[i + 2] + rand);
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
    gl.uniform1f(uniformLocations['uNoise'], noise / 255);
    // NOSONAR: visual noise seed.
    gl.uniform1f(uniformLocations['uSeed'], _random.nextDouble());
  }

  @override
  bool isNeutralState([Object? options]) {
    return noise == 0;
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'noise':
        return noise;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'noise':
        noise = toDouble(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<Noise> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Noise(object);
  }
}
