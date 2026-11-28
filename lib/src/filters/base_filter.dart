// Port of fabric.js `src/filters/BaseFilter.ts`.
//
// PORT NOTE: filters do not extend FabricObject. `BaseFilter` extends
// [CommonMethods] only to reuse the dynamic property system
// (`getProperty` / `setProperty` / `assign` / `extraProperties`), which
// emulates `Object.assign(this, defaults, options)` and `this[key]`.
// The TS generics (`Name`, `OwnProps`, `SerializedProps`) are dropped.

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import '../env/index.dart';
import '../util/internals/console.dart';
import '../util/misc/dom.dart';
import 'shaders/base_filter.dart';
import 'typedefs.dart';
import 'utils.dart';

class BaseFilter extends CommonMethods {
  /// Filter type
  String get type => constructorType;

  /// The class type. Used to identify which class this is.
  /// This is used for serialization purposes and internally it can be used
  /// to identify classes. As a developer you could use `instance of Class`
  /// but to avoid importing all the code and blocking tree shaking we try
  /// to avoid doing that.
  static const String classType = 'BaseFilter';

  /// TS: `(this.constructor as typeof BaseFilter).type`
  String get constructorType => classType;

  /// Contains the uniform locations for the fragment shader.
  /// uStepW and uStepH are handled by the BaseFilter, each filter class
  /// needs to specify all the one that are needed
  static List<String> uniformLocations = <String>[];

  /// TS: `(this.constructor as typeof BaseFilter).uniformLocations`
  List<String> get constructorUniformLocations => BaseFilter.uniformLocations;

  /// TS: `declare static defaults` (undefined on BaseFilter).
  static Map<String, dynamic> defaults = <String, dynamic>{};

  /// TS: `(this.constructor as typeof BaseFilter).defaults`
  Map<String, dynamic> get constructorDefaults => BaseFilter.defaults;

  /// Constructor
  /// @param {Object} [options] Options object
  BaseFilter([Map<String, dynamic>? options]) {
    assign(constructorDefaults);
    if (options != null) {
      final rest = Map<String, dynamic>.of(options)..remove('type');
      assign(rest);
    }
  }

  String getFragmentSource() {
    return identityFragmentShader;
  }

  String getVertexSource() {
    return vertexSource;
  }

  /// Compile this filter's shader program.
  ///
  /// @param {WebGLRenderingContext} gl The GL canvas context to use for shader compilation.
  /// @param {String} fragmentSource fragmentShader source for compilation
  /// @param {String} vertexSource vertexShader source for compilation
  TWebGLProgramCacheItem createProgram(
    web.WebGLRenderingContext gl, [
    String? fragmentSource,
    String? vertexSource,
  ]) {
    fragmentSource ??= getFragmentSource();
    vertexSource ??= getVertexSource();
    final glPrecision = getEnv().WebGLProbe.GLPrecision ?? 'highp';
    if (glPrecision != 'highp') {
      fragmentSource = fragmentSource.replaceAll(
        highPsourceCode,
        highPsourceCode.replaceFirst('highp', glPrecision),
      );
    }
    final vertexShader =
        gl.createShader(web.WebGLRenderingContext.VERTEX_SHADER);
    final fragmentShader =
        gl.createShader(web.WebGLRenderingContext.FRAGMENT_SHADER);
    final program = gl.createProgram();

    if (vertexShader == null || fragmentShader == null || program == null) {
      throw FabricError('Vertex, fragment shader or program creation error');
    }
    gl.shaderSource(vertexShader, vertexSource);
    gl.compileShader(vertexShader);
    if (!jsAnyTruthy(gl.getShaderParameter(
        vertexShader, web.WebGLRenderingContext.COMPILE_STATUS))) {
      throw FabricError(
        'Vertex shader compile error for $type: ${gl.getShaderInfoLog(vertexShader)}',
      );
    }

    gl.shaderSource(fragmentShader, fragmentSource);
    gl.compileShader(fragmentShader);
    if (!jsAnyTruthy(gl.getShaderParameter(
        fragmentShader, web.WebGLRenderingContext.COMPILE_STATUS))) {
      throw FabricError(
        'Fragment shader compile error for $type: ${gl.getShaderInfoLog(fragmentShader)}',
      );
    }

    gl.attachShader(program, vertexShader);
    gl.attachShader(program, fragmentShader);
    gl.linkProgram(program);
    if (!jsAnyTruthy(gl.getProgramParameter(
        program, web.WebGLRenderingContext.LINK_STATUS))) {
      throw FabricError(
        'Shader link error for "$type" ${gl.getProgramInfoLog(program)}',
      );
    }

    final uniformLocations = getUniformLocations(gl, program);
    uniformLocations['uStepW'] = gl.getUniformLocation(program, 'uStepW');
    uniformLocations['uStepH'] = gl.getUniformLocation(program, 'uStepH');

    return TWebGLProgramCacheItem(
      program: program,
      attributeLocations: getAttributeLocations(gl, program),
      uniformLocations: uniformLocations,
    );
  }

  /// Return a map of attribute names to WebGLAttributeLocation objects.
  ///
  /// @param {WebGLRenderingContext} gl The canvas context used to compile the shader program.
  /// @param {WebGLShaderProgram} program The shader program from which to take attribute locations.
  /// @returns {Object} A map of attribute names to attribute locations.
  TWebGLAttributeLocationMap getAttributeLocations(
    web.WebGLRenderingContext gl,
    web.WebGLProgram program,
  ) {
    return {
      'aPosition': gl.getAttribLocation(program, 'aPosition'),
    };
  }

  /// Return a map of uniform names to WebGLUniformLocation objects.
  ///
  /// @param {WebGLRenderingContext} gl The canvas context used to compile the shader program.
  /// @param {WebGLShaderProgram} program The shader program from which to take uniform locations.
  /// @returns {Object} A map of uniform names to uniform locations.
  TWebGLUniformLocationMap getUniformLocations(
    web.WebGLRenderingContext gl,
    web.WebGLProgram program,
  ) {
    final locations = constructorUniformLocations;

    final TWebGLUniformLocationMap uniformLocations = {};
    for (var i = 0; i < locations.length; i++) {
      uniformLocations[locations[i]] =
          gl.getUniformLocation(program, locations[i]);
    }
    return uniformLocations;
  }

  /// Send attribute data from this filter to its shader program on the GPU.
  ///
  /// @param {WebGLRenderingContext} gl The canvas context used to compile the shader program.
  /// @param {Object} attributeLocations A map of shader attribute names to their locations.
  void sendAttributeData(
    web.WebGLRenderingContext gl,
    Map<String, int> attributeLocations,
    Float32List aPositionData,
  ) {
    final attributeLocation = attributeLocations['aPosition']!;
    final buffer = gl.createBuffer();
    gl.bindBuffer(web.WebGLRenderingContext.ARRAY_BUFFER, buffer);
    gl.enableVertexAttribArray(attributeLocation);
    gl.vertexAttribPointer(
        attributeLocation, 2, web.WebGLRenderingContext.FLOAT, false, 0, 0);
    gl.bufferData(web.WebGLRenderingContext.ARRAY_BUFFER, aPositionData.toJS,
        web.WebGLRenderingContext.STATIC_DRAW);
  }

  /// TS: `_setupFrameBuffer`
  void $setupFrameBuffer(TWebGLPipelineState options) {
    final gl = options.context;
    if (options.passes > 1) {
      final width = options.destinationWidth;
      final height = options.destinationHeight;
      if (options.sourceWidth != width || options.sourceHeight != height) {
        gl.deleteTexture(options.targetTexture);
        options.targetTexture =
            options.filterBackend.createTexture(gl, width, height);
      }
      gl.framebufferTexture2D(
        web.WebGLRenderingContext.FRAMEBUFFER,
        web.WebGLRenderingContext.COLOR_ATTACHMENT0,
        web.WebGLRenderingContext.TEXTURE_2D,
        options.targetTexture,
        0,
      );
    } else {
      // draw last filter on canvas and not to framebuffer.
      gl.bindFramebuffer(web.WebGLRenderingContext.FRAMEBUFFER, null);
      gl.finish();
    }
  }

  /// TS: `_swapTextures`
  void $swapTextures(TWebGLPipelineState options) {
    options.passes--;
    options.pass++;
    final temp = options.targetTexture;
    options.targetTexture = options.sourceTexture;
    options.sourceTexture = temp;
  }

  /// Generic isNeutral implementation for one parameter based filters.
  /// Used only in image applyFilters to discard filters that will not have an effect
  /// on the image
  /// Other filters may need their own version ( ColorMatrix, HueRotation, gamma, ComposedFilter )
  /// @param {Object} options
  bool isNeutralState([Object? options]) {
    return false;
  }

  /// Apply this filter to the input image data provided.
  ///
  /// Determines whether to use WebGL or Canvas2D based on the options.webgl flag.
  ///
  /// @param {Object} options
  /// @param {Number} options.passes The number of filters remaining to be executed
  /// @param {Boolean} options.webgl Whether to use webgl to render the filter.
  /// @param {WebGLTexture} options.sourceTexture The texture setup as the source to be filtered.
  /// @param {WebGLTexture} options.targetTexture The texture where filtered output should be drawn.
  /// @param {WebGLRenderingContext} options.context The GL context used for rendering.
  /// @param {Object} options.programCache A map of compiled shader programs, keyed by filter type.
  void applyTo(TPipelineState options) {
    if (options is TWebGLPipelineState) {
      $setupFrameBuffer(options);
      applyToWebGL(options);
      $swapTextures(options);
    } else {
      applyTo2d(options as T2DPipelineState);
    }
  }

  void applyTo2d(T2DPipelineState options) {
    // override by subclass
  }

  /// Returns a string that represent the current selected shader code for the filter.
  /// Used to force recompilation when parameters change or to retrieve the shader from cache
  /// @type string
  String getCacheKey() {
    return type;
  }

  /// Retrieves the cached shader.
  /// @param {Object} options
  /// @param {WebGLRenderingContext} options.context The GL context used for rendering.
  /// @param {Object} options.programCache A map of compiled shader programs, keyed by filter type.
  /// @return {WebGLProgram} the compiled program shader
  TWebGLProgramCacheItem retrieveShader(TWebGLPipelineState options) {
    final key = getCacheKey();
    if (options.programCache[key] == null) {
      options.programCache[key] = createProgram(options.context);
    }
    return options.programCache[key]!;
  }

  /// Apply this filter using webgl.
  ///
  /// @param {Object} options
  /// @param {Number} options.passes The number of filters remaining to be executed
  /// @param {Boolean} options.webgl Whether to use webgl to render the filter.
  /// @param {WebGLTexture} options.originalTexture The texture of the original input image.
  /// @param {WebGLTexture} options.sourceTexture The texture setup as the source to be filtered.
  /// @param {WebGLTexture} options.targetTexture The texture where filtered output should be drawn.
  /// @param {WebGLRenderingContext} options.context The GL context used for rendering.
  /// @param {Object} options.programCache A map of compiled shader programs, keyed by filter type.
  void applyToWebGL(TWebGLPipelineState options) {
    final gl = options.context;
    final shader = retrieveShader(options);
    if (options.pass == 0 && options.originalTexture != null) {
      gl.bindTexture(
          web.WebGLRenderingContext.TEXTURE_2D, options.originalTexture);
    } else {
      gl.bindTexture(
          web.WebGLRenderingContext.TEXTURE_2D, options.sourceTexture);
    }
    gl.useProgram(shader.program);
    sendAttributeData(gl, shader.attributeLocations, options.aPosition);

    gl.uniform1f(shader.uniformLocations['uStepW'], 1 / options.sourceWidth);
    gl.uniform1f(shader.uniformLocations['uStepH'], 1 / options.sourceHeight);

    sendUniformData(gl, shader.uniformLocations);
    gl.viewport(0, 0, options.destinationWidth, options.destinationHeight);
    gl.drawArrays(web.WebGLRenderingContext.TRIANGLE_STRIP, 0, 4);
  }

  void bindAdditionalTexture(
    web.WebGLRenderingContext gl,
    web.WebGLTexture texture,
    int textureUnit,
  ) {
    gl.activeTexture(textureUnit);
    gl.bindTexture(web.WebGLRenderingContext.TEXTURE_2D, texture);
    // reset active texture to 0 as usual
    gl.activeTexture(web.WebGLRenderingContext.TEXTURE0);
  }

  void unbindAdditionalTexture(web.WebGLRenderingContext gl, int textureUnit) {
    gl.activeTexture(textureUnit);
    gl.bindTexture(web.WebGLRenderingContext.TEXTURE_2D, null);
    gl.activeTexture(web.WebGLRenderingContext.TEXTURE0);
  }

  /// Send uniform data from this filter to its shader program on the GPU.
  ///
  /// Intended to be overridden by subclasses.
  ///
  /// @param {WebGLRenderingContext} _gl The canvas context used to compile the shader program.
  /// @param {Object} _uniformLocations A map of shader uniform names to their locations.
  void sendUniformData(
    web.WebGLRenderingContext gl,
    TWebGLUniformLocationMap uniformLocations,
  ) {
    // override by subclass
  }

  /// If needed by a 2d filter, this functions can create an helper canvas to be used
  /// remember that options.targetCanvas is available for use till end of chain.
  void createHelpLayer(T2DPipelineState options) {
    if (options.helpLayer == null) {
      final sourceWidth = options.sourceWidth;
      final sourceHeight = options.sourceHeight;
      // PORT NOTE: `createCanvasElementFor({ width, height })`.
      final helpLayer = createCanvasElement()
        ..width = sourceWidth
        ..height = sourceHeight;
      options.helpLayer = helpLayer;
    }
  }

  /// Returns object representation of an instance
  /// It will automatically export the default values of a filter,
  /// stored in the static defaults property.
  /// @return {Object} Object representation of an instance
  Map<String, dynamic> toObject() {
    final defaultKeys = constructorDefaults.keys;

    return {
      'type': type,
      for (final key in defaultKeys) key: getProperty(key),
    };
  }

  /// Returns a JSON representation of an instance
  /// @return {Object} JSON
  Map<String, dynamic> toJSON() {
    // delegate, not alias
    return toObject();
  }

  static Future<BaseFilter> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return BaseFilter(object);
  }
}
