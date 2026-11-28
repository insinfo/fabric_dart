// Port of fabric.js `src/filters/Contrast.ts`.

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import 'base_filter.dart';
import 'shaders/constrast.dart';
import 'typedefs.dart';
import 'utils.dart';

final Map<String, dynamic> contrastDefaultValues = <String, dynamic>{
  'contrast': 0.0,
};

/// Contrast filter class
/// @example
/// const filter = new Contrast({
///   contrast: 0.25
/// });
/// object.filters.push(filter);
/// object.applyFilters();
class Contrast extends BaseFilter {
  Contrast([super.options]);

  /// contrast value, range from -1 to 1.
  /// @param {Number} contrast
  /// @default 0
  double contrast = 0;

  static const String classType = 'Contrast';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = contrastDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => Contrast.defaults;

  static List<String> uniformLocations = <String>['uContrast'];
  @override
  List<String> get constructorUniformLocations => Contrast.uniformLocations;

  @override
  String getFragmentSource() {
    return fragmentSource;
  }

  @override
  bool isNeutralState([Object? options]) {
    return contrast == 0;
  }

  /// Apply the Contrast operation to a Uint8Array representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8Array to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    final data = imageDataPixels(options.imageData);
    final contrast = (this.contrast * 255).floorToDouble(),
        contrastF = (259 * (contrast + 255)) / (255 * (259 - contrast));

    for (var i = 0; i < data.length; i += 4) {
      data[i] = toUint8Clamped(contrastF * (data[i] - 128) + 128);
      data[i + 1] = toUint8Clamped(contrastF * (data[i + 1] - 128) + 128);
      data[i + 2] = toUint8Clamped(contrastF * (data[i + 2] - 128) + 128);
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
    gl.uniform1f(uniformLocations['uContrast'], contrast);
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'contrast':
        return contrast;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'contrast':
        contrast = toDouble(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<Contrast> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Contrast(object);
  }
}
