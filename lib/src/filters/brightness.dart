// Port of fabric.js `src/filters/Brightness.ts`.

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import '../util/internals/js_compat.dart';
import 'base_filter.dart';
import 'shaders/brightness.dart';
import 'typedefs.dart';
import 'utils.dart';

final Map<String, dynamic> brightnessDefaultValues = <String, dynamic>{
  'brightness': 0.0,
};

/// Brightness filter class
/// @example
/// const filter = new Brightness({
///   brightness: 0.05
/// });
/// object.filters.push(filter);
/// object.applyFilters();
class Brightness extends BaseFilter {
  Brightness([super.options]);

  /// Brightness value, from -1 to 1.
  /// translated to -255 to 255 for 2d
  /// 0.0039215686 is the part of 1 that get translated to 1 in 2d
  /// @param {Number} brightness
  double brightness = 0;

  static const String classType = 'Brightness';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = brightnessDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => Brightness.defaults;

  static List<String> uniformLocations = <String>['uBrightness'];
  @override
  List<String> get constructorUniformLocations => Brightness.uniformLocations;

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
    // PORT NOTE: stores go through the native Uint8ClampedArray conversion.
    final store = imageDataPixelStore(options.imageData);
    final brightness = jsRound(this.brightness * 255);
    for (var i = 0; i < data.length; i += 4) {
      store[i] = data[i] + brightness;
      store[i + 1] = data[i + 1] + brightness;
      store[i + 2] = data[i + 2] + brightness;
    }
  }

  @override
  bool isNeutralState([Object? options]) {
    return brightness == 0;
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
    gl.uniform1f(uniformLocations['uBrightness'], brightness);
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'brightness':
        return brightness;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'brightness':
        brightness = toDouble(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<Brightness> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Brightness(object);
  }
}
