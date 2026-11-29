// Port of fabric.js `src/filters/Grayscale.ts`.

import 'dart:math' as math;

import 'package:web/web.dart' as web;

import 'base_filter.dart';
import 'shaders/grayscale.dart';
import 'typedefs.dart';
import 'utils.dart';

/// `'average' | 'lightness' | 'luminosity'`
typedef TGrayscaleMode = String;

final Map<String, dynamic> grayscaleDefaultValues = <String, dynamic>{
  'mode': 'average',
};

/// Grayscale image filter class
/// @example
/// const filter = new Grayscale();
/// object.filters.push(filter);
/// object.applyFilters();
class Grayscale extends BaseFilter {
  Grayscale([super.options]);

  TGrayscaleMode mode = 'average';

  static const String classType = 'Grayscale';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = grayscaleDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => Grayscale.defaults;

  static List<String> uniformLocations = <String>['uMode'];
  @override
  List<String> get constructorUniformLocations => Grayscale.uniformLocations;

  /// Apply the Grayscale operation to a Uint8Array representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8Array to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    final data = imageDataPixels(options.imageData);
    // PORT NOTE: stores go through the native Uint8ClampedArray conversion.
    final store = imageDataPixelStore(options.imageData);
    // PORT NOTE: `value` keeps its previous value (initially `undefined`,
    // i.e. NaN -> 0) when `mode` is unknown, like in JS.
    double value = double.nan;
    for (var i = 0; i < data.length; i += 4) {
      final r = data[i];
      final g = data[i + 1];
      final b = data[i + 2];
      switch (mode) {
        case 'average':
          value = (r + g + b) / 3;
          break;
        case 'lightness':
          value =
              (math.min(math.min(r, g), b) + math.max(math.max(r, g), b)) / 2;
          break;
        case 'luminosity':
          value = 0.21 * r + 0.72 * g + 0.07 * b;
          break;
      }

      store[i + 2] = store[i + 1] = store[i] = value;
    }
  }

  @override
  String getCacheKey() {
    return '${type}_$mode';
  }

  @override
  String getFragmentSource() {
    return fragmentSource[mode]!;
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
    const mode = 1;
    gl.uniform1i(uniformLocations['uMode'], mode);
  }

  /// Grayscale filter isNeutralState implementation
  /// The filter is never neutral
  /// on the image
  @override
  bool isNeutralState([Object? options]) {
    return false;
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'mode':
        return mode;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'mode':
        mode = value as String;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<Grayscale> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Grayscale(object);
  }
}
