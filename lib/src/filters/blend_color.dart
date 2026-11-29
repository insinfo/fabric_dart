// Port of fabric.js `src/filters/BlendColor.ts`.

import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../color/color.dart';
import '../common_methods.dart';
import 'base_filter.dart';
import 'shaders/blend_color.dart';
import 'typedefs.dart';
import 'utils.dart';

/// `'multiply' | 'add' | 'difference' | 'screen' | 'subtract' | 'darken' |
/// 'lighten' | 'overlay' | 'exclusion' | 'tint'`
typedef TBlendMode = String;

final Map<String, dynamic> blendColorDefaultValues = <String, dynamic>{
  'color': '#F95C63',
  'mode': 'multiply',
  'alpha': 1.0,
};

/// Color Blend filter class
/// @example
/// const filter = new BlendColor({
///  color: '#000',
///  mode: 'multiply'
/// });
///
/// const filter = new BlendImage({
///  image: fabricImageObject,
///  mode: 'multiply'
/// });
/// object.filters.push(filter);
/// object.applyFilters();
/// canvas.renderAll();
class BlendColor extends BaseFilter {
  BlendColor([super.options]);

  /// Color to make the blend operation with. default to a reddish color since black or white
  /// gives always strong result.
  /// @type String
  String color = '#F95C63';

  /// Blend mode for the filter: one of multiply, add, difference, screen, subtract,
  /// darken, lighten, overlay, exclusion, tint.
  /// @type String
  TBlendMode mode = 'multiply';

  /// alpha value. represent the strength of the blend color operation.
  /// @type Number
  double alpha = 1;

  static Map<String, dynamic> defaults = blendColorDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => BlendColor.defaults;

  static const String classType = 'BlendColor';
  @override
  String get constructorType => classType;

  static List<String> uniformLocations = <String>['uColor'];
  @override
  List<String> get constructorUniformLocations => BlendColor.uniformLocations;

  @override
  String getCacheKey() {
    return '${type}_$mode';
  }

  @override
  String getFragmentSource() {
    return '''
      precision highp float;
      uniform sampler2D uTexture;
      uniform vec4 uColor;
      varying vec2 vTexCoord;
      void main() {
        vec4 color = texture2D(uTexture, vTexCoord);
        gl_FragColor = color;
        if (color.a > 0.0) {
          ${blendColorFragmentSource[mode]}
        }
      }
      ''';
  }

  /// Apply the Blend operation to a Uint8ClampedArray representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8ClampedArray to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    final data = imageDataPixels(options.imageData);
    final source = Color(color).getSource();
    final alpha = this.alpha;
    final tr = source[0] * alpha;
    final tg = source[1] * alpha;
    final tb = source[2] * alpha;
    final alpha1 = 1 - alpha;

    for (var i = 0; i < data.length; i += 4) {
      final r = data[i];
      final g = data[i + 1];
      final b = data[i + 2];
      // PORT NOTE: `let oR, oG, oB;` -> undefined (NaN -> 0) for unknown modes.
      double oR = double.nan, oG = double.nan, oB = double.nan;
      switch (mode) {
        case 'multiply':
          oR = (r * tr) / 255;
          oG = (g * tg) / 255;
          oB = (b * tb) / 255;
          break;
        case 'screen':
          oR = 255 - ((255 - r) * (255 - tr)) / 255;
          oG = 255 - ((255 - g) * (255 - tg)) / 255;
          oB = 255 - ((255 - b) * (255 - tb)) / 255;
          break;
        case 'add':
          oR = r + tr;
          oG = g + tg;
          oB = b + tb;
          break;
        case 'difference':
          oR = (r - tr).abs();
          oG = (g - tg).abs();
          oB = (b - tb).abs();
          break;
        case 'subtract':
          oR = r - tr;
          oG = g - tg;
          oB = b - tb;
          break;
        case 'darken':
          oR = math.min(r, tr).toDouble();
          oG = math.min(g, tg).toDouble();
          oB = math.min(b, tb).toDouble();
          break;
        case 'lighten':
          oR = math.max(r, tr).toDouble();
          oG = math.max(g, tg).toDouble();
          oB = math.max(b, tb).toDouble();
          break;
        case 'overlay':
          oR = tr < 128
              ? (2 * r * tr) / 255
              : 255 - (2 * (255 - r) * (255 - tr)) / 255;
          oG = tg < 128
              ? (2 * g * tg) / 255
              : 255 - (2 * (255 - g) * (255 - tg)) / 255;
          oB = tb < 128
              ? (2 * b * tb) / 255
              : 255 - (2 * (255 - b) * (255 - tb)) / 255;
          break;
        case 'exclusion':
          oR = tr + r - (2 * tr * r) / 255;
          oG = tg + g - (2 * tg * g) / 255;
          oB = tb + b - (2 * tb * b) / 255;
          break;
        case 'tint':
          oR = tr + r * alpha1;
          oG = tg + g * alpha1;
          oB = tb + b * alpha1;
      }
      data[i] = toUint8Clamped(oR);
      data[i + 1] = toUint8Clamped(oG);
      data[i + 2] = toUint8Clamped(oB);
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
    final source = List<double>.of(Color(color).getSource());
    source[0] = (alpha * source[0]) / 255;
    source[1] = (alpha * source[1]) / 255;
    source[2] = (alpha * source[2]) / 255;
    source[3] = alpha;
    gl.uniform4fv(uniformLocations['uColor'], toFloat32JS(source));
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'color':
        return color;
      case 'mode':
        return mode;
      case 'alpha':
        return alpha;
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
      case 'mode':
        mode = value as String;
        break;
      case 'alpha':
        alpha = toDouble(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<BlendColor> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return BlendColor(object);
  }
}
