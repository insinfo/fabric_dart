// Port of fabric.js `src/filters/RemoveColor.ts`.

import 'package:web/web.dart' as web;

import '../color/color.dart';
import '../common_methods.dart';
import 'base_filter.dart';
import 'shaders/remove_color.dart';
import 'typedefs.dart';
import 'utils.dart';

final Map<String, dynamic> removeColorDefaultValues = <String, dynamic>{
  'color': '#FFFFFF',
  'distance': 0.02,
  'useAlpha': false,
};

/// Remove white filter class
/// @example
/// const filter = new RemoveColor({
///   threshold: 0.2,
/// });
/// object.filters.push(filter);
/// object.applyFilters();
/// canvas.renderAll();
class RemoveColor extends BaseFilter {
  RemoveColor([super.options]);

  /// Color to remove, in any format understood by {@link Color}.
  String color = '#FFFFFF';

  /// distance to actual color, as value up or down from each r,g,b
  /// between 0 and 1
  double distance = 0.02;

  /// For color to remove inside distance, use alpha channel for a smoother deletion
  /// NOT IMPLEMENTED YET
  bool useAlpha = false;

  static const String classType = 'RemoveColor';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = removeColorDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => RemoveColor.defaults;

  static List<String> uniformLocations = <String>['uLow', 'uHigh'];
  @override
  List<String> get constructorUniformLocations => RemoveColor.uniformLocations;

  @override
  String getFragmentSource() {
    return fragmentShader;
  }

  /// Applies filter to canvas element
  /// @param {Object} canvasEl Canvas element to apply filter to
  @override
  void applyTo2d(T2DPipelineState options) {
    final data = imageDataPixels(options.imageData);
    final distance = this.distance * 255,
        source = Color(color).getSource(),
        lowC = [
          source[0] - distance,
          source[1] - distance,
          source[2] - distance
        ],
        highC = [
          source[0] + distance,
          source[1] + distance,
          source[2] + distance,
        ];

    for (var i = 0; i < data.length; i += 4) {
      final r = data[i];
      final g = data[i + 1];
      final b = data[i + 2];

      if (r > lowC[0] &&
          g > lowC[1] &&
          b > lowC[2] &&
          r < highC[0] &&
          g < highC[1] &&
          b < highC[2]) {
        data[i + 3] = 0;
      }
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
    final source = Color(color).getSource(),
        distance = this.distance,
        lowC = [
          0 + source[0] / 255 - distance,
          0 + source[1] / 255 - distance,
          0 + source[2] / 255 - distance,
          1,
        ],
        highC = [
          source[0] / 255 + distance,
          source[1] / 255 + distance,
          source[2] / 255 + distance,
          1,
        ];
    gl.uniform4fv(uniformLocations['uLow'], toFloat32JS(lowC));
    gl.uniform4fv(uniformLocations['uHigh'], toFloat32JS(highC));
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'color':
        return color;
      case 'distance':
        return distance;
      case 'useAlpha':
        return useAlpha;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'color':
        color = value as String;
        break;
      case 'distance':
        distance = toDouble(value);
        break;
      case 'useAlpha':
        useAlpha = value == true;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<RemoveColor> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return RemoveColor(object);
  }
}
