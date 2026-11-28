// Port of fabric.js `src/filters/ColorMatrix.ts`.

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import 'base_filter.dart';
import 'shaders/color_matrix.dart';
import 'typedefs.dart';
import 'utils.dart';

final Map<String, dynamic> colorMatrixDefaultValues = <String, dynamic>{
  'matrix': <double>[
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 1, 0, //
  ],
  'colorsOnly': true,
};

/// Color Matrix filter class
/// @see {@link http://fabric5.fabricjs.com/image-filters|ImageFilters demo}
/// @see {@link http://phoboslab.org/log/2013/11/fast-image-filters-with-webgl demo}
/// @example <caption>Kodachrome filter</caption>
/// const filter = new ColorMatrix({
///  matrix: [
///    1.1285582396593525, -0.3967382283601348, -0.03992559172921793, 0, 63.72958762196502,
///    -0.16404339962244616, 1.0835251566291304, -0.05498805115633132, 0, 24.732407896706203,
///    -0.16786010706155763, -0.5603416277695248, 1.6014850761964943, 0, 35.62982807460946,
///    0, 0, 0, 1, 0
///   ]
/// });
/// object.filters.push(filter);
/// object.applyFilters();
class ColorMatrix extends BaseFilter {
  ColorMatrix([super.options]);

  /// Colormatrix for pixels.
  /// array of 20 floats. Numbers in positions 4, 9, 14, 19 loose meaning
  /// outside the -1, 1 range.
  /// 0.0039215686 is the part of 1 that get translated to 1 in 2d
  /// @param {Array} matrix array of 20 numbers.
  TMatColorMatrix matrix = <double>[
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 1, 0, //
  ];

  /// Lock the colormatrix on the color part, skipping alpha, mainly for non webgl scenario
  /// to save some calculation
  /// @type Boolean
  /// @default true
  bool colorsOnly = true;

  static const String classType = 'ColorMatrix';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = colorMatrixDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => ColorMatrix.defaults;

  static List<String> uniformLocations = <String>['uColorMatrix', 'uConstants'];
  @override
  List<String> get constructorUniformLocations => ColorMatrix.uniformLocations;

  @override
  String getFragmentSource() {
    return fragmentSource;
  }

  /// Apply the ColorMatrix operation to a Uint8Array representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8Array to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    final imageData = options.imageData,
        data = imageDataPixels(imageData),
        m = matrix,
        colorsOnly = this.colorsOnly;

    for (var i = 0; i < data.length; i += 4) {
      final r = data[i];
      final g = data[i + 1];
      final b = data[i + 2];

      data[i] = toUint8Clamped(r * m[0] + g * m[1] + b * m[2] + m[4] * 255);
      data[i + 1] = toUint8Clamped(r * m[5] + g * m[6] + b * m[7] + m[9] * 255);
      data[i + 2] =
          toUint8Clamped(r * m[10] + g * m[11] + b * m[12] + m[14] * 255);
      if (!colorsOnly) {
        final a = data[i + 3];
        data[i] = toUint8Clamped(data[i] + a * m[3]);
        data[i + 1] = toUint8Clamped(data[i + 1] + a * m[8]);
        data[i + 2] = toUint8Clamped(data[i + 2] + a * m[13]);
        data[i + 3] = toUint8Clamped(
            r * m[15] + g * m[16] + b * m[17] + a * m[18] + m[19] * 255);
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
    final m = this.matrix,
        matrix = [
          m[0],
          m[1],
          m[2],
          m[3],
          m[5],
          m[6],
          m[7],
          m[8],
          m[10],
          m[11],
          m[12],
          m[13],
          m[15],
          m[16],
          m[17],
          m[18],
        ],
        constants = [m[4], m[9], m[14], m[19]];
    gl.uniformMatrix4fv(
        uniformLocations['uColorMatrix'], false, toFloat32JS(matrix));
    gl.uniform4fv(uniformLocations['uConstants'], toFloat32JS(constants));
  }

  @override
  Map<String, dynamic> toObject() {
    return {
      ...super.toObject(),
      'matrix': List<double>.of(matrix),
    };
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'matrix':
        return matrix;
      case 'colorsOnly':
        return colorsOnly;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'matrix':
        matrix = toDoubleList(value);
        break;
      case 'colorsOnly':
        colorsOnly = value == true;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<ColorMatrix> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return ColorMatrix(object);
  }
}
