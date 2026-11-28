// Port of fabric.js `src/filters/Boilerplate.ts`.
//
// Template for writing new filters. Not registered nor exported (same as TS).

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import 'base_filter.dart';
import 'typedefs.dart';
import 'utils.dart';

final Map<String, dynamic> myFilterDefaultValues = <String, dynamic>{
  'myParameter': 0.0,
};

/// MyFilter filter class
/// @example
/// const filter = new MyFilter({
///   add here an example of how to use your filter
/// });
/// object.filters.push(filter);
/// object.applyFilters();
class MyFilter extends BaseFilter {
  MyFilter([super.options]);

  /// MyFilter value, from -1 to 1.
  /// translated to -255 to 255 for 2d
  /// 0.0039215686 is the part of 1 that get translated to 1 in 2d
  /// @param {Number} myParameter
  double myParameter = 0;

  static const String classType = 'MyFilter';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = myFilterDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => MyFilter.defaults;

  static List<String> uniformLocations = <String>['uMyParameter'];
  @override
  List<String> get constructorUniformLocations => MyFilter.uniformLocations;

  @override
  String getFragmentSource() {
    return '''
      precision highp float;
        uniform sampler2D uTexture;
        uniform float uMyParameter;
        varying vec2 vTexCoord;
        void main() {
          vec4 color = texture2D(uTexture, vTexCoord);
          // add your gl code here
          gl_FragColor = color;
        }
      ''';
  }

  /// Apply the MyFilter operation to a Uint8ClampedArray representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8ClampedArray to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    if (myParameter == 0) {
      // early return if the parameter value has a neutral value
      return;
    }

    final data = imageDataPixels(options.imageData);
    for (var i = 0; i < data.length; i += 4) {
      // insert here your code to modify data[i]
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
    gl.uniform1f(uniformLocations['uMyParameter'], myParameter);
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'myParameter':
        return myParameter;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'myParameter':
        myParameter = toDouble(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<MyFilter> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    // or overide with custom logic if your filter needs to
    // deserialize something that is not a plain value
    return MyFilter(object);
  }
}
