// Port of fabric.js `src/filters/BlendImage.ts`.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import '../shapes/image.dart';
import '../util/misc/dom.dart';
import 'base_filter.dart';
import 'shaders/blend_image.dart';
import 'typedefs.dart';
import 'utils.dart';
import 'web_gl_filter_backend.dart';

/// `'multiply' | 'mask'`
typedef TBlendImageMode = String;

final Map<String, dynamic> blendImageDefaultValues = <String, dynamic>{
  'mode': 'multiply',
  'alpha': 1.0,
};

/// Image Blend filter class
/// @example
/// const filter = new filters.BlendColor({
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
class BlendImage extends BaseFilter {
  BlendImage([super.options]);

  /// Image to make the blend operation with.
  late FabricImage image;

  /// Blend mode for the filter: either 'multiply' or 'mask'. 'multiply' will
  /// multiply the values of each channel (R, G, B, and A) of the filter image by
  /// their corresponding values in the base image. 'mask' will only look at the
  /// alpha channel of the filter image, and apply those values to the base
  /// image's alpha channel.
  /// @type String
  TBlendImageMode mode = 'multiply';

  /// alpha value. represent the strength of the blend image operation.
  /// not implemented.
  double alpha = 1;

  /// PORT NOTE: tracks whether [image] was assigned (`declare image` may be
  /// `undefined` in TS).
  bool _hasImage = false;

  static const String classType = 'BlendImage';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = blendImageDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => BlendImage.defaults;

  static List<String> uniformLocations = <String>['uTransformMatrix', 'uImage'];
  @override
  List<String> get constructorUniformLocations => BlendImage.uniformLocations;

  @override
  String getCacheKey() {
    return '${type}_$mode';
  }

  @override
  String getFragmentSource() {
    return fragmentSource[mode]!;
  }

  @override
  String getVertexSource() {
    return vertexSource;
  }

  @override
  void applyToWebGL(TWebGLPipelineState options) {
    final gl = options.context,
        texture = createTexture(options.filterBackend, image);
    bindAdditionalTexture(gl, texture!, web.WebGLRenderingContext.TEXTURE1);
    super.applyToWebGL(options);
    unbindAdditionalTexture(gl, web.WebGLRenderingContext.TEXTURE1);
  }

  web.WebGLTexture? createTexture(
    WebGLFilterBackend backend,
    FabricImage image,
  ) {
    return backend.getCachedTexture(image.cacheKey, image.getElement()!);
  }

  /// Calculate a transformMatrix to adapt the image to blend over
  /// @param {Object} options
  /// @param {WebGLRenderingContext} options.context The GL context used for rendering.
  /// @param {Object} options.programCache A map of compiled shader programs, keyed by filter type.
  List<double> calculateMatrix() {
    final image = this.image;
    final element = image.getElement()!;
    final width = _numProp(element, 'width'),
        height = _numProp(element, 'height');
    return <double>[
      1 / image.scaleX,
      0,
      0,
      0,
      1 / image.scaleY,
      0,
      -image.left / width,
      -image.top / height,
      1,
    ];
  }

  /// Apply the Blend operation to a Uint8ClampedArray representing the pixels of an image.
  ///
  /// @param {Object} options
  /// @param {ImageData} options.imageData The Uint8ClampedArray to be filtered.
  @override
  void applyTo2d(T2DPipelineState options) {
    final data = imageDataPixels(options.imageData);
    final width = options.imageData.width;
    final height = options.imageData.height;
    final resources = options.filterBackend.resources;
    final image = this.image;
    resources.blendImage ??= createCanvasElement();
    final canvas1 = resources.blendImage!;
    final context = canvas1.getContext('2d')! as web.CanvasRenderingContext2D;
    if (canvas1.width != width || canvas1.height != height) {
      canvas1.width = width;
      canvas1.height = height;
    } else {
      context.clearRect(0, 0, width, height);
    }
    context.setTransform(
      image.scaleX.toJS,
      0,
      0,
      image.scaleY,
      image.left,
      image.top,
    );
    context.drawImage(image.getElement()!, 0, 0, width, height);
    final blendData = context.getImageData(0, 0, width, height).data.toDart;
    for (var i = 0; i < data.length; i += 4) {
      final r = data[i];
      final g = data[i + 1];
      final b = data[i + 2];
      final a = data[i + 3];

      final tr = blendData[i];
      final tg = blendData[i + 1];
      final tb = blendData[i + 2];
      final ta = blendData[i + 3];

      switch (mode) {
        case 'multiply':
          data[i] = toUint8Clamped((r * tr) / 255);
          data[i + 1] = toUint8Clamped((g * tg) / 255);
          data[i + 2] = toUint8Clamped((b * tb) / 255);
          data[i + 3] = toUint8Clamped((a * ta) / 255);
          break;
        case 'mask':
          data[i + 3] = ta;
          break;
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
    final matrix = calculateMatrix();
    gl.uniform1i(uniformLocations['uImage'], 1); // texture unit 1.
    gl.uniformMatrix3fv(
        uniformLocations['uTransformMatrix'], false, toFloat32JS(matrix));
  }

  /// Returns object representation of an instance
  /// TODO: Handle the possibility of missing image better.
  /// As of now a BlendImage filter without image can't be used with fromObject
  /// @return {Object} Object representation of an instance
  @override
  Map<String, dynamic> toObject() {
    return {
      ...super.toObject(),
      'image': _hasImage ? image.toObject() : null,
    };
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'image':
        return _hasImage ? image : null;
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
      case 'image':
        if (value is FabricImage) {
          image = value;
          _hasImage = true;
        } else {
          _hasImage = false;
        }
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

  /// Create filter instance from an object representation
  /// @param {object} object Object to create an instance from
  /// @param {object} [options]
  /// @param {AbortSignal} [options.signal] handle aborting image loading, see https://developer.mozilla.org/en-US/docs/Web/API/AbortController/signal
  /// @returns {Promise<BlendImage>}
  static Future<BlendImage> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) {
    final filterOptions = Map<String, dynamic>.of(object)
      ..remove('type')
      ..remove('image');
    final image = Map<String, dynamic>.from(object['image'] as Map);
    return FabricImage.fromObject(image, options).then(
      (enlivedImage) => BlendImage({...filterOptions, 'image': enlivedImage}),
    );
  }
}

/// Reads a numeric property of a JS object (`undefined` -> NaN).
double _numProp(JSObject o, String name) {
  final v = o.getProperty<JSAny?>(name.toJS);
  if (v != null && v.typeofEquals('number')) {
    return (v as JSNumber).toDartDouble;
  }
  return double.nan;
}
