// Port of fabric.js `src/filters/Pixelate.ts`.

import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import 'base_filter.dart';
import 'shaders/pixelate.dart';
import 'typedefs.dart';
import 'utils.dart';

final Map<String, dynamic> pixelateDefaultValues = <String, dynamic>{
  'blocksize': 4.0,
};

/// PORT NOTE: a non integer typed-array index reads `undefined` and writes
/// nothing in JS; -1 emulates that with [pixelAt] / [setPixel].
int _idx(num index) => index == index.truncate() ? index.toInt() : -1;

/// Pixelate filter class
/// @example
/// const filter = new Pixelate({
///   blocksize: 8
/// });
/// object.filters.push(filter);
/// object.applyFilters();
class Pixelate extends BaseFilter {
  Pixelate([super.options]);

  double blocksize = 4;

  static const String classType = 'Pixelate';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = pixelateDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => Pixelate.defaults;

  static List<String> uniformLocations = <String>['uBlocksize'];
  @override
  List<String> get constructorUniformLocations => Pixelate.uniformLocations;

  /// Apply the Pixelate operation to a Uint8ClampedArray representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8ClampedArray to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    final imageData = options.imageData;
    final data = imageDataPixels(imageData);
    final width = imageData.width;
    final height = imageData.height;
    for (num i = 0; i < height; i += blocksize) {
      for (num j = 0; j < width; j += blocksize) {
        final index = _idx(i * 4 * width + j * 4);
        final r = pixelAt(data, index);
        final g = pixelAt(data, index < 0 ? -1 : index + 1);
        final b = pixelAt(data, index < 0 ? -1 : index + 2);
        final a = pixelAt(data, index < 0 ? -1 : index + 3);

        for (num iI = i; iI < math.min(i + blocksize, height); iI++) {
          for (num jJ = j; jJ < math.min(j + blocksize, width); jJ++) {
            final index = _idx(iI * 4 * width + jJ * 4);
            if (index < 0) {
              continue;
            }
            setPixel(data, index, r);
            setPixel(data, index + 1, g);
            setPixel(data, index + 2, b);
            setPixel(data, index + 3, a);
          }
        }
      }
    }
  }

  /// Indicate when the filter is not gonna apply changes to the image
  @override
  bool isNeutralState([Object? options]) {
    return blocksize == 1;
  }

  @override
  String getFragmentSource() {
    return fragmentSource;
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
    gl.uniform1f(uniformLocations['uBlocksize'], blocksize);
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'blocksize':
        return blocksize;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'blocksize':
        blocksize = toDouble(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<Pixelate> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Pixelate(object);
  }
}
