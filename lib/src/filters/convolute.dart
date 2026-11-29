// Port of fabric.js `src/filters/Convolute.ts`.

import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import '../util/internals/js_compat.dart';
import 'base_filter.dart';
import 'shaders/convolute.dart';
import 'typedefs.dart';
import 'utils.dart';

final Map<String, dynamic> convoluteDefaultValues = <String, dynamic>{
  'opaque': false,
  'matrix': <double>[0, 0, 0, 0, 1, 0, 0, 0, 0],
};

/// Adapted from <a href="http://www.html5rocks.com/en/tutorials/canvas/imagefilters/">html5rocks article</a>
/// @example <caption>Sharpen filter</caption>
/// const filter = new Convolute({
///   matrix: [ 0, -1,  0,
///            -1,  5, -1,
///             0, -1,  0 ]
/// });
/// object.filters.push(filter);
/// object.applyFilters();
/// canvas.renderAll();
/// @example <caption>Blur filter</caption>
/// const filter = new Convolute({
///   matrix: [ 1/9, 1/9, 1/9,
///             1/9, 1/9, 1/9,
///             1/9, 1/9, 1/9 ]
/// });
/// object.filters.push(filter);
/// object.applyFilters();
/// canvas.renderAll();
/// @example <caption>Emboss filter</caption>
/// const filter = new Convolute({
///   matrix: [ 1,   1,  1,
///             1, 0.7, -1,
///            -1,  -1, -1 ]
/// });
/// object.filters.push(filter);
/// object.applyFilters();
/// canvas.renderAll();
/// @example <caption>Emboss filter with opaqueness</caption>
/// const filter = new Convolute({
///   opaque: true,
///   matrix: [ 1,   1,  1,
///             1, 0.7, -1,
///            -1,  -1, -1 ]
/// });
/// object.filters.push(filter);
/// object.applyFilters();
/// canvas.renderAll();
class Convolute extends BaseFilter {
  Convolute([super.options]);

  /// Opaque value (true/false)
  bool opaque = false;

  /// matrix for the filter, max 9x9
  List<double> matrix = <double>[0, 0, 0, 0, 1, 0, 0, 0, 0];

  static const String classType = 'Convolute';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = convoluteDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => Convolute.defaults;

  static List<String> uniformLocations = <String>[
    'uMatrix',
    'uOpaque',
    'uHalfSize',
    'uSize',
  ];
  @override
  List<String> get constructorUniformLocations => Convolute.uniformLocations;

  @override
  String getCacheKey() {
    return '${type}_${jsNumberToString(math.sqrt(matrix.length))}_${opaque ? 1 : 0}';
  }

  @override
  String getFragmentSource() {
    // PORT NOTE: unknown sizes yield `undefined` in TS; '' here.
    return fragmentSource[getCacheKey()] ?? '';
  }

  /// Apply the Brightness operation to a Uint8ClampedArray representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8ClampedArray to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    final imageData = options.imageData,
        data = imageDataPixels(imageData),
        // PORT NOTE: concrete typed copy of `matrix` (same values) so that the
        // inner loop indexes it without dynamic dispatch.
        weights = Float64List.fromList(matrix),
        weightsLength = weights.length,
        side = jsRound(math.sqrt(weightsLength)).toInt(),
        halfSide = (side / 2).floor(),
        sw = imageData.width,
        sh = imageData.height,
        output = options.ctx.createImageData(sw.toJS, sh),
        dst = imageDataPixels(output),
        // PORT NOTE: stores go through the native Uint8ClampedArray
        // conversion.
        dstStore = imageDataPixelStore(output),
        // go through the destination image pixels
        alphaFac = opaque ? 1 : 0;
    double r, g, b, a;
    int dstOff, scx, scy, srcOff, x, y, cx, cy;
    double wt;

    for (y = 0; y < sh; y++) {
      for (x = 0; x < sw; x++) {
        dstOff = (y * sw + x) * 4;
        // calculate the weighed sum of the source image pixels that
        // fall under the convolution matrix
        r = 0;
        g = 0;
        b = 0;
        a = 0;

        for (cy = 0; cy < side; cy++) {
          for (cx = 0; cx < side; cx++) {
            scy = y + cy - halfSide;
            scx = x + cx - halfSide;

            if (scy < 0 || scy >= sh || scx < 0 || scx >= sw) {
              continue;
            }

            srcOff = (scy * sw + scx) * 4;
            final wIndex = cy * side + cx;
            // PORT NOTE: out of range weight is `undefined` (NaN) in JS.
            wt = wIndex < weightsLength ? weights[wIndex] : double.nan;

            r += data[srcOff] * wt;
            g += data[srcOff + 1] * wt;
            b += data[srcOff + 2] * wt;

            if (alphaFac == 0) {
              a += data[srcOff + 3] * wt;
            }
          }
        }
        dstStore[dstOff] = r;
        dstStore[dstOff + 1] = g;
        dstStore[dstOff + 2] = b;
        if (alphaFac != 0) {
          dst[dstOff + 3] = data[dstOff + 3];
        } else {
          dstStore[dstOff + 3] = a;
        }
      }
    }
    options.imageData = output;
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
    gl.uniform1fv(uniformLocations['uMatrix'], toFloat32JS(matrix));
  }

  /// Returns object representation of an instance
  /// @return {Object} Object representation of an instance
  @override
  Map<String, dynamic> toObject() {
    return {
      ...super.toObject(),
      'opaque': opaque,
      'matrix': List<double>.of(matrix),
    };
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'opaque':
        return opaque;
      case 'matrix':
        return matrix;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'opaque':
        // TS keeps any value and only reads it as truthy (`opaque ? 1 : 0`).
        opaque = value is num
            ? value != 0 && !value.isNaN
            : value is String
                ? value.isNotEmpty
                : value != null && value != false;
        break;
      case 'matrix':
        matrix = toDoubleList(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<Convolute> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Convolute(object);
  }
}
