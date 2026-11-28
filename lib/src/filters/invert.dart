// Port of fabric.js `src/filters/Invert.ts`.

import 'package:web/web.dart' as web;

import 'base_filter.dart';
import 'shaders/invert.dart';
import 'typedefs.dart';
import 'utils.dart';

final Map<String, dynamic> invertDefaultValues = <String, dynamic>{
  'alpha': false,
  'invert': true,
};

/// @example
/// const filter = new Invert();
/// object.filters.push(filter);
/// object.applyFilters(canvas.renderAll.bind(canvas));
class Invert extends BaseFilter {
  Invert([super.options]);

  /// Invert also alpha.
  /// @param {Boolean} alpha
  bool alpha = false;

  /// Filter invert. if false, does nothing
  /// @param {Boolean} invert
  bool invert = true;

  static const String classType = 'Invert';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = invertDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => Invert.defaults;

  static List<String> uniformLocations = <String>['uInvert', 'uAlpha'];
  @override
  List<String> get constructorUniformLocations => Invert.uniformLocations;

  /// Apply the Invert operation to a Uint8Array representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8Array to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    final data = imageDataPixels(options.imageData);
    for (var i = 0; i < data.length; i += 4) {
      data[i] = 255 - data[i];
      data[i + 1] = 255 - data[i + 1];
      data[i + 2] = 255 - data[i + 2];

      if (alpha) {
        data[i + 3] = 255 - data[i + 3];
      }
    }
  }

  @override
  String getFragmentSource() {
    return fragmentSource;
  }

  /// Invert filter isNeutralState implementation
  /// Used only in image applyFilters to discard filters that will not have an effect
  /// on the image
  /// @param {Object} options
  @override
  bool isNeutralState([Object? options]) {
    return !invert;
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
    gl.uniform1i(uniformLocations['uInvert'], invert ? 1 : 0);
    gl.uniform1i(uniformLocations['uAlpha'], alpha ? 1 : 0);
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'alpha':
        return alpha;
      case 'invert':
        return invert;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'alpha':
        alpha = value == true;
        break;
      case 'invert':
        invert = value == true;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<Invert> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Invert(object);
  }
}
