// Port of fabric.js `src/filters/Blur.ts`.

import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import 'base_filter.dart';
import 'shaders/blur.dart';
import 'typedefs.dart';
import 'utils.dart';

final Map<String, dynamic> blurDefaultValues = <String, dynamic>{
  'blur': 0.0,
};

/// Blur filter class
/// @example
/// const filter = new Blur({
///   blur: 0.5
/// });
/// object.filters.push(filter);
/// object.applyFilters();
/// canvas.renderAll();
class Blur extends BaseFilter {
  Blur([super.options]);

  /// blur value, in percentage of image dimensions.
  /// specific to keep the image blur constant at different resolutions
  /// range between 0 and 1.
  /// @type Number
  double blur = 0;

  /// PORT NOTE: `declare horizontal: boolean` (undefined -> false).
  bool horizontal = false;

  /// PORT NOTE: `declare aspectRatio: number` (undefined -> NaN).
  double aspectRatio = double.nan;

  static const String classType = 'Blur';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = blurDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => Blur.defaults;

  static List<String> uniformLocations = <String>['uDelta'];
  @override
  List<String> get constructorUniformLocations => Blur.uniformLocations;

  @override
  String getFragmentSource() {
    return fragmentSource;
  }

  @override
  void applyTo(TPipelineState options) {
    if (options is TWebGLPipelineState) {
      // this aspectRatio is used to give the same blur to vertical and horizontal
      aspectRatio = options.sourceWidth / options.sourceHeight;
      options.passes++;
      $setupFrameBuffer(options);
      horizontal = true;
      applyToWebGL(options);
      $swapTextures(options);
      $setupFrameBuffer(options);
      horizontal = false;
      applyToWebGL(options);
      $swapTextures(options);
    } else {
      applyTo2d(options as T2DPipelineState);
    }
  }

  @override
  void applyTo2d(T2DPipelineState options) {
    final data = imageDataPixels(options.imageData);
    final width = options.imageData.width;
    final height = options.imageData.height;
    // this code mimic the shader for output consistency
    // it samples 31 pixels across the image over a distance that depends from the blur value.
    aspectRatio = width / height;
    horizontal = true;
    var blurValue = getBlurValue() * width;
    final imageData = Uint8ClampedList.fromList(data);
    const samples = 15;
    final bytesInRow = 4 * width;
    for (var i = 0; i < data.length; i += 4) {
      double r = 0.0, g = 0.0, b = 0.0, a = 0.0, totalA = 0;
      final minIRow = i - (i % bytesInRow);
      final maxIRow = minIRow + bytesInRow;
      // for now let's keep noise out of the way
      // let pixelOffset = 0;
      // const offset = Math.random() * 3;
      // if (offset > 2) {
      //   pixelOffset = 4;
      // } else if (offset < 1) {
      //   pixelOffset = -4;
      // }
      for (var j = -samples + 1; j < samples; j++) {
        final percent = j / samples;
        final distance = (blurValue * percent).floor() * 4;
        final weight = 1 - percent.abs();
        var sampledPixel = i + distance; // + pixelOffset;
        // try to implement edge mirroring
        if (sampledPixel < minIRow) {
          sampledPixel = minIRow;
        } else if (sampledPixel > maxIRow) {
          sampledPixel = maxIRow;
        }
        final localAlpha = pixelAt(data, sampledPixel + 3) * weight;
        r += pixelAt(data, sampledPixel) * localAlpha;
        g += pixelAt(data, sampledPixel + 1) * localAlpha;
        b += pixelAt(data, sampledPixel + 2) * localAlpha;
        a += localAlpha;
        totalA += weight;
      }
      imageData[i] = toUint8Clamped(r / a);
      imageData[i + 1] = toUint8Clamped(g / a);
      imageData[i + 2] = toUint8Clamped(b / a);
      imageData[i + 3] = toUint8Clamped(a / totalA);
    }
    horizontal = false;
    blurValue = getBlurValue() * height;
    for (var i = 0; i < imageData.length; i += 4) {
      double r = 0.0, g = 0.0, b = 0.0, a = 0.0, totalA = 0;
      final minIRow = i % bytesInRow;
      final maxIRow = imageData.length - bytesInRow + minIRow;
      // for now let's keep noise out of the way
      // let pixelOffset = 0;
      // const offset = Math.random() * 3;
      // if (offset > 2) {
      //   pixelOffset = bytesInRow;
      // } else if (offset < 1) {
      //   pixelOffset = -bytesInRow;
      // }
      for (var j = -samples + 1; j < samples; j++) {
        final percent = j / samples;
        final distance = (blurValue * percent).floor() * bytesInRow;
        final weight = 1 - percent.abs();
        var sampledPixel = i + distance; // + pixelOffset;
        // try to implement edge mirroring
        if (sampledPixel < minIRow) {
          sampledPixel = minIRow;
        } else if (sampledPixel > maxIRow) {
          sampledPixel = maxIRow;
        }
        final localAlpha = pixelAt(imageData, sampledPixel + 3) * weight;
        r += pixelAt(imageData, sampledPixel) * localAlpha;
        g += pixelAt(imageData, sampledPixel + 1) * localAlpha;
        b += pixelAt(imageData, sampledPixel + 2) * localAlpha;
        a += localAlpha;
        totalA += weight;
      }
      data[i] = toUint8Clamped(r / a);
      data[i + 1] = toUint8Clamped(g / a);
      data[i + 2] = toUint8Clamped(b / a);
      data[i + 3] = toUint8Clamped(a / totalA);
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
    final delta = chooseRightDelta();
    gl.uniform2fv(uniformLocations['uDelta'], toFloat32JS(delta));
  }

  @override
  bool isNeutralState([Object? options]) {
    return blur == 0;
  }

  double getBlurValue() {
    double blurScale = 1;
    final horizontal = this.horizontal, aspectRatio = this.aspectRatio;
    if (horizontal) {
      if (aspectRatio > 1) {
        // image is wide, i want to shrink radius horizontal
        blurScale = 1 / aspectRatio;
      }
    } else if (aspectRatio < 1) {
      // image is tall, i want to shrink radius vertical
      blurScale = aspectRatio;
    }
    return blurScale * blur * 0.12;
  }

  /// choose right value of image percentage to blur with
  /// @returns {Array} a numeric array with delta values
  List<double> chooseRightDelta() {
    final blur = getBlurValue();
    return horizontal ? <double>[blur, 0] : <double>[0, blur];
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'blur':
        return blur;
      case 'horizontal':
        return horizontal;
      case 'aspectRatio':
        return aspectRatio;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'blur':
        blur = toDouble(value);
        break;
      case 'horizontal':
        horizontal = value == true;
        break;
      case 'aspectRatio':
        aspectRatio = toDouble(value, double.nan);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<Blur> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Blur(object);
  }
}
