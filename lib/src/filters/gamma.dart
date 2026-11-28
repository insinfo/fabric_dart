// Port of fabric.js `src/filters/Gamma.ts`.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import 'base_filter.dart';
import 'shaders/gamma.dart';
import 'typedefs.dart';
import 'utils.dart';

const String _GAMMA = 'Gamma';

/// TS: `[number, number, number]`
typedef GammaInput = List<double>;

final Map<String, dynamic> gammaDefaultValues = <String, dynamic>{
  'gamma': <double>[1, 1, 1],
};

/// TS: `{ r: Uint8Array; g: Uint8Array; b: Uint8Array }`
class TGammaRgbValues {
  TGammaRgbValues({required this.r, required this.g, required this.b});

  Uint8List r;
  Uint8List g;
  Uint8List b;
}

/// Gamma filter class
/// @example
/// const filter = new Gamma({
///   gamma: [1, 0.5, 2.1]
/// });
/// object.filters.push(filter);
/// object.applyFilters();
class Gamma extends BaseFilter {
  /// Gamma array value, from 0.01 to 2.2.
  /// @param {Array} gamma
  GammaInput gamma = <double>[1, 1, 1];

  TGammaRgbValues? rgbValues;

  static const String classType = _GAMMA;
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = gammaDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => Gamma.defaults;

  static List<String> uniformLocations = <String>['uGamma'];
  @override
  List<String> get constructorUniformLocations => Gamma.uniformLocations;

  @override
  String getFragmentSource() {
    return fragmentSource;
  }

  Gamma([Map<String, dynamic>? options]) : super(options) {
    final optGamma = options?['gamma'];
    gamma = optGamma != null
        ? toDoubleList(optGamma)
        : List<double>.of(toDoubleList(constructorDefaults['gamma']));
  }

  /// Apply the Gamma operation to a Uint8Array representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8Array to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    final data = imageDataPixels(options.imageData);
    final gamma = this.gamma,
        rInv = 1 / gamma[0],
        gInv = 1 / gamma[1],
        bInv = 1 / gamma[2];

    rgbValues ??= TGammaRgbValues(
      r: Uint8List(256),
      g: Uint8List(256),
      b: Uint8List(256),
    );

    // This is an optimization - pre-compute a look-up table for each color channel
    // instead of performing these pow calls for each pixel in the image.
    final rgb = rgbValues!;
    for (var i = 0; i < 256; i++) {
      rgb.r[i] = toUint8(math.pow(i / 255, rInv) * 255);
      rgb.g[i] = toUint8(math.pow(i / 255, gInv) * 255);
      rgb.b[i] = toUint8(math.pow(i / 255, bInv) * 255);
    }
    for (var i = 0; i < data.length; i += 4) {
      data[i] = rgb.r[data[i]];
      data[i + 1] = rgb.g[data[i + 1]];
      data[i + 2] = rgb.b[data[i + 2]];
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
    gl.uniform3fv(uniformLocations['uGamma'], toFloat32JS(gamma));
  }

  @override
  bool isNeutralState([Object? options]) {
    final gamma = this.gamma;
    return gamma[0] == 1 && gamma[1] == 1 && gamma[2] == 1;
  }

  @override
  Map<String, dynamic> toObject() {
    return {
      'type': _GAMMA,
      'gamma': List<double>.of(gamma),
    };
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'gamma':
        return gamma;
      case 'rgbValues':
        return rgbValues;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'gamma':
        gamma = toDoubleList(value);
        break;
      case 'rgbValues':
        rgbValues = value as TGammaRgbValues?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<Gamma> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Gamma(object);
  }
}
