// Port of fabric.js `src/filters/WebGLFilterBackend.ts`.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../config.dart';
import '../util/misc/dom.dart';
import 'base_filter.dart';
import 'filter_backend.dart';
import 'typedefs.dart';

/// GPU info for debug (TS: `{ renderer: string; vendor: string }`).
class TGPUInfo {
  TGPUInfo({this.renderer = '', this.vendor = ''});

  String renderer;
  String vendor;
}

class WebGLFilterBackend implements FilterBackend {
  late int tileSize;

  /// Define ...
  Float32List aPosition = Float32List.fromList([0, 0, 0, 1, 1, 0, 1, 1]);

  /// If GLPut data is the fastest operation, or if forced, this buffer will be used
  /// to transfer the data back in the 2d logic
  JSArrayBuffer? imageBuffer;

  web.HTMLCanvasElement? canvas;

  /// The Webgl context that will execute the operations for filtering
  web.WebGLRenderingContext? gl;

  /// Keyed map for shader cache
  TProgramCache programCache = {};

  /// Keyed map for texture cache
  TTextureCache textureCache = {};

  /// Contains GPU info for debug
  TGPUInfo? gpuInfo;

  /// Experimental. This object is a sort of repository of help layers used to avoid
  /// of recreating them during frequent filtering. If you are previewing a filter with
  /// a slider you probably do not want to create help layers every filter step.
  /// in this object there will be appended some canvases, created once, resized sometimes
  /// cleared never. Clearing is left to the developer.
  @override
  TPipelineResources resources = TPipelineResources();

  /// Options: `{ tileSize = config.textureSize }`.
  WebGLFilterBackend([Map<String, dynamic>? options]) {
    final tileSize =
        ((options?['tileSize'] as num?) ?? config.textureSize).toInt();
    this.tileSize = tileSize;
    setupGLContext(tileSize, tileSize);
    captureGPUInfo();
  }

  /// PORT NOTE: instance without GL setup. Used by `isPutImageFaster`, which
  /// in TS calls the prototype methods with a fake `this`.
  WebGLFilterBackend.$bare();

  /// Setup a WebGL context suitable for filtering, and bind any needed event handlers.
  void setupGLContext(int width, int height) {
    dispose();
    createWebGLCanvas(width, height);
  }

  /// Create a canvas element and associated WebGL context and attaches them as
  /// class properties to the GLFilterBackend class.
  void createWebGLCanvas(int width, int height) {
    // PORT NOTE: `createCanvasElementFor({ width, height })`.
    final canvas = createCanvasElement()
      ..width = width
      ..height = height;
    final glOptions = web.WebGLContextAttributes(
      alpha: true,
      premultipliedAlpha: false,
      depth: false,
      stencil: false,
      antialias: false,
    );
    final gl =
        canvas.getContext('webgl', glOptions) as web.WebGLRenderingContext?;

    if (gl == null) {
      return;
    }
    gl.clearColor(0, 0, 0, 0);
    // this canvas can fire webglcontextlost and webglcontextrestored
    this.canvas = canvas;
    this.gl = gl;
  }

  /// Attempts to apply the requested filters to the source provided, drawing the filtered output
  /// to the provided target canvas.
  ///
  /// @param {Array} filters The filters to apply.
  /// @param {TexImageSource} source The source to be filtered.
  /// @param {Number} width The width of the source input.
  /// @param {Number} height The height of the source input.
  /// @param {HTMLCanvasElement} targetCanvas The destination for filtered output to be drawn.
  /// @param {String|undefined} cacheKey A key used to cache resources related to the source. If
  /// omitted, caching will be skipped.
  @override
  TWebGLPipelineState? applyFilters(
    List<BaseFilter> filters,
    web.CanvasImageSource source,
    num width,
    num height,
    web.HTMLCanvasElement targetCanvas, [
    String? cacheKey,
  ]) {
    final iWidth = width.toInt();
    final iHeight = height.toInt();
    final gl = this.gl;
    final ctx = targetCanvas.getContext('2d') as web.CanvasRenderingContext2D?;
    if (gl == null || ctx == null) {
      return null;
    }
    web.WebGLTexture? cachedTexture;
    if (cacheKey != null && cacheKey.isNotEmpty) {
      cachedTexture = getCachedTexture(cacheKey, source);
    }
    final originalWidth = _numProp(source, 'width');
    final originalHeight = _numProp(source, 'height');
    final pipelineState = TWebGLPipelineState(
      originalWidth: _truthyNum(originalWidth)
          ? originalWidth
          : (_truthyNum(_numProp(source, 'naturalWidth'))
              ? _numProp(source, 'naturalWidth')
              : 0),
      originalHeight: _truthyNum(originalHeight)
          ? originalHeight
          : (_truthyNum(_numProp(source, 'naturalHeight'))
              ? _numProp(source, 'naturalHeight')
              : 0),
      sourceWidth: iWidth,
      sourceHeight: iHeight,
      destinationWidth: iWidth,
      destinationHeight: iHeight,
      context: gl,
      sourceTexture: createTexture(
        gl,
        iWidth,
        iHeight,
        cachedTexture != null ? null : source,
      ),
      targetTexture: createTexture(gl, iWidth, iHeight),
      originalTexture: cachedTexture ??
          createTexture(
            gl,
            iWidth,
            iHeight,
            cachedTexture != null ? null : source,
          ),
      passes: filters.length,
      webgl: true,
      aPosition: aPosition,
      programCache: programCache,
      pass: 0,
      filterBackend: this,
      targetCanvas: targetCanvas,
    );
    final tempFbo = gl.createFramebuffer();
    gl.bindFramebuffer(web.WebGLRenderingContext.FRAMEBUFFER, tempFbo);
    for (final filter in filters) {
      filter.applyTo(pipelineState);
    }
    _resizeCanvasIfNeeded(pipelineState);
    copyGLTo2D(gl, pipelineState);
    gl.bindTexture(web.WebGLRenderingContext.TEXTURE_2D, null);
    gl.deleteTexture(pipelineState.sourceTexture);
    gl.deleteTexture(pipelineState.targetTexture);
    gl.deleteFramebuffer(tempFbo);
    ctx.setTransform(1.toJS, 0, 0, 1, 0, 0);
    return pipelineState;
  }

  /// Detach event listeners, remove references, and clean up caches.
  void dispose() {
    if (canvas != null) {
      // we are disposing, we don't care about the fact
      // that the canvas shouldn't be null.
      canvas = null;
      gl = null;
    }
    clearWebGLCaches();
  }

  /// Wipe out WebGL-related caches.
  void clearWebGLCaches() {
    programCache = {};
    textureCache = {};
  }

  /// Create a WebGL texture object.
  ///
  /// Accepts specific dimensions to initialize the texture to or a source image.
  ///
  /// @param {WebGLRenderingContext} gl The GL context to use for creating the texture.
  /// @param {number} width The width to initialize the texture at.
  /// @param {number} height The height to initialize the texture.
  /// @param {TexImageSource} textureImageSource A source for the texture data.
  /// @param {number} filter gl.NEAREST default or gl.LINEAR filters for the texture.
  /// This filter is very useful for LUTs filters. If you need interpolation use gl.LINEAR
  /// @returns {WebGLTexture}
  web.WebGLTexture createTexture(
    web.WebGLRenderingContext gl,
    int width,
    int height, [
    web.TexImageSource? textureImageSource,
    int? filter,
  ]) {
    const NEAREST = web.WebGLRenderingContext.NEAREST;
    const TEXTURE_2D = web.WebGLRenderingContext.TEXTURE_2D;
    const RGBA = web.WebGLRenderingContext.RGBA;
    const UNSIGNED_BYTE = web.WebGLRenderingContext.UNSIGNED_BYTE;
    const CLAMP_TO_EDGE = web.WebGLRenderingContext.CLAMP_TO_EDGE;
    const TEXTURE_MAG_FILTER = web.WebGLRenderingContext.TEXTURE_MAG_FILTER;
    const TEXTURE_MIN_FILTER = web.WebGLRenderingContext.TEXTURE_MIN_FILTER;
    const TEXTURE_WRAP_S = web.WebGLRenderingContext.TEXTURE_WRAP_S;
    const TEXTURE_WRAP_T = web.WebGLRenderingContext.TEXTURE_WRAP_T;
    final texture = gl.createTexture();
    gl.bindTexture(TEXTURE_2D, texture);
    gl.texParameteri(TEXTURE_2D, TEXTURE_MAG_FILTER,
        filter != null && filter != 0 ? filter : NEAREST);
    gl.texParameteri(TEXTURE_2D, TEXTURE_MIN_FILTER,
        filter != null && filter != 0 ? filter : NEAREST);
    gl.texParameteri(TEXTURE_2D, TEXTURE_WRAP_S, CLAMP_TO_EDGE);
    gl.texParameteri(TEXTURE_2D, TEXTURE_WRAP_T, CLAMP_TO_EDGE);
    if (textureImageSource != null) {
      gl.texImage2D(
        TEXTURE_2D,
        0,
        RGBA,
        RGBA.toJS,
        UNSIGNED_BYTE.toJS,
        textureImageSource,
      );
    } else {
      gl.texImage2D(
        TEXTURE_2D,
        0,
        RGBA,
        width.toJS,
        height.toJS,
        0.toJS,
        RGBA,
        UNSIGNED_BYTE,
        null,
      );
    }
    return texture!;
  }

  /// Can be optionally used to get a texture from the cache array
  ///
  /// If an existing texture is not found, a new texture is created and cached.
  ///
  /// @param {String} uniqueId A cache key to use to find an existing texture.
  /// @param {HTMLImageElement|HTMLCanvasElement} textureImageSource A source to use to create the
  /// texture cache entry if one does not already exist.
  web.WebGLTexture? getCachedTexture(
    String uniqueId,
    web.TexImageSource textureImageSource, [
    int? filter,
  ]) {
    final textureCache = this.textureCache;
    if (textureCache[uniqueId] != null) {
      return textureCache[uniqueId];
    } else {
      final texture = createTexture(
        gl!,
        _numProp(textureImageSource, 'width').toInt(),
        _numProp(textureImageSource, 'height').toInt(),
        textureImageSource,
        filter,
      );
      textureCache[uniqueId] = texture;
      return texture;
    }
  }

  /// Clear out cached resources related to a source image that has been
  /// filtered previously.
  ///
  /// @param {String} cacheKey The cache key provided when the source image was filtered.
  void evictCachesForKey(String cacheKey) {
    if (textureCache[cacheKey] != null) {
      gl?.deleteTexture(textureCache[cacheKey]);
      textureCache.remove(cacheKey);
    }
  }

  /// Copy an input WebGL canvas on to an output 2D canvas.
  ///
  /// The WebGL canvas is assumed to be upside down, with the top-left pixel of the
  /// desired output image appearing in the bottom-left corner of the WebGL canvas.
  ///
  /// @param {WebGLRenderingContext} sourceContext The WebGL context to copy from.
  /// @param {Object} pipelineState The 2D target canvas to copy on to.
  void copyGLTo2D(
    web.WebGLRenderingContext gl,
    TWebGLPipelineState pipelineState,
  ) {
    final glCanvas = gl.canvas as web.HTMLCanvasElement,
        targetCanvas = pipelineState.targetCanvas,
        ctx = targetCanvas.getContext('2d') as web.CanvasRenderingContext2D?;
    if (ctx == null) {
      return;
    }
    ctx.translate(0, targetCanvas.height); // move it down again
    ctx.scale(1, -1); // vertical flip
    // where is my image on the big glcanvas?
    final sourceY = glCanvas.height - targetCanvas.height;
    ctx.drawImage(
      glCanvas,
      0,
      sourceY,
      targetCanvas.width,
      targetCanvas.height,
      0,
      0,
      targetCanvas.width,
      targetCanvas.height,
    );
  }

  /// Copy an input WebGL canvas on to an output 2D canvas using 2d canvas' putImageData
  /// API. Measurably faster than using ctx.drawImage in Firefox (version 54 on OSX Sierra).
  ///
  /// @param {WebGLRenderingContext} sourceContext The WebGL context to copy from.
  /// @param {HTMLCanvasElement} targetCanvas The 2D target canvas to copy on to.
  /// @param {Object} pipelineState The 2D target canvas to copy on to.
  void copyGLTo2DPutImageData(
    web.WebGLRenderingContext gl,
    TWebGLPipelineState pipelineState,
  ) {
    final targetCanvas = pipelineState.targetCanvas,
        ctx = targetCanvas.getContext('2d') as web.CanvasRenderingContext2D?,
        dWidth = pipelineState.destinationWidth,
        dHeight = pipelineState.destinationHeight,
        numBytes = dWidth * dHeight * 4;
    if (ctx == null) {
      return;
    }
    final u8 = JSUint8Array(imageBuffer!, 0, numBytes);
    final u8Clamped = JSUint8ClampedArray(imageBuffer!, 0, numBytes);

    gl.readPixels(0, 0, dWidth, dHeight, web.WebGLRenderingContext.RGBA,
        web.WebGLRenderingContext.UNSIGNED_BYTE, u8);
    final imgData = web.ImageData(u8Clamped, dWidth, dHeight.toJS);
    ctx.putImageData(imgData, 0, 0);
  }

  /// Attempt to extract GPU information strings from a WebGL context.
  ///
  /// Useful information when debugging or blacklisting specific GPUs.
  ///
  /// @returns {Object} A GPU info object with renderer and vendor strings.
  TGPUInfo captureGPUInfo() {
    final cached = this.gpuInfo;
    if (cached != null) {
      return cached;
    }
    final gl = this.gl;
    final gpuInfo = TGPUInfo();
    if (gl == null) {
      return gpuInfo;
    }
    final ext = gl.getExtension('WEBGL_debug_renderer_info');
    if (ext != null) {
      final renderer = gl
          .getParameter(web.WEBGL_debug_renderer_info.UNMASKED_RENDERER_WEBGL);
      final vendor =
          gl.getParameter(web.WEBGL_debug_renderer_info.UNMASKED_VENDOR_WEBGL);
      if (renderer != null && renderer.typeofEquals('string')) {
        final s = (renderer as JSString).toDart;
        if (s.isNotEmpty) gpuInfo.renderer = s.toLowerCase();
      }
      if (vendor != null && vendor.typeofEquals('string')) {
        final s = (vendor as JSString).toDart;
        if (s.isNotEmpty) gpuInfo.vendor = s.toLowerCase();
      }
    }
    this.gpuInfo = gpuInfo;
    return gpuInfo;
  }
}

void _resizeCanvasIfNeeded(TWebGLPipelineState pipelineState) {
  final targetCanvas = pipelineState.targetCanvas,
      width = targetCanvas.width,
      height = targetCanvas.height,
      dWidth = pipelineState.destinationWidth,
      dHeight = pipelineState.destinationHeight;

  if (width != dWidth || height != dHeight) {
    targetCanvas.width = dWidth;
    targetCanvas.height = dHeight;
  }
}

/// Reads a numeric property of a JS object (`undefined` -> NaN).
num _numProp(JSObject o, String name) {
  final v = o.getProperty<JSAny?>(name.toJS);
  if (v != null && v.typeofEquals('number')) {
    return (v as JSNumber).toDartDouble;
  }
  return double.nan;
}

/// JS truthiness of a number (0 and NaN are falsy).
bool _truthyNum(num v) => v != 0 && !v.isNaN;
