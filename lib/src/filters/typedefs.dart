// Port of fabric.js `src/filters/typedefs.ts`.
//
// PORT NOTE: TS object-literal types become Dart classes with mutable fields
// of the same name. The TS union `TWebGLPipelineState | T2DPipelineState`
// is modelled by the common base class [TPipelineState].

import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'canvas2d_filter_backend.dart';
import 'web_gl_filter_backend.dart';

typedef TProgramCache = Map<String, TWebGLProgramCacheItem>;

typedef TTextureCache = Map<String, web.WebGLTexture>;

/// TS: `{ blendImage?, blurLayer1?, blurLayer2?, sliceByTwo? } & Record<string, unknown>`
class TPipelineResources {
  TPipelineResources({
    this.blendImage,
    this.blurLayer1,
    this.blurLayer2,
    this.sliceByTwo,
  });

  web.HTMLCanvasElement? blendImage;
  web.HTMLCanvasElement? blurLayer1;
  web.HTMLCanvasElement? blurLayer2;
  web.HTMLCanvasElement? sliceByTwo;

  /// Any other resource (TS `Record<string, unknown>` part).
  final Map<String, Object?> extra = <String, Object?>{};

  Object? operator [](String key) {
    switch (key) {
      case 'blendImage':
        return blendImage;
      case 'blurLayer1':
        return blurLayer1;
      case 'blurLayer2':
        return blurLayer2;
      case 'sliceByTwo':
        return sliceByTwo;
      default:
        return extra[key];
    }
  }

  void operator []=(String key, Object? value) {
    switch (key) {
      case 'blendImage':
        blendImage = value as web.HTMLCanvasElement?;
        break;
      case 'blurLayer1':
        blurLayer1 = value as web.HTMLCanvasElement?;
        break;
      case 'blurLayer2':
        blurLayer2 = value as web.HTMLCanvasElement?;
        break;
      case 'sliceByTwo':
        sliceByTwo = value as web.HTMLCanvasElement?;
        break;
      default:
        extra[key] = value;
    }
  }
}

/// Common base of [TWebGLPipelineState] and [T2DPipelineState]
/// (TS: `TWebGLPipelineState | T2DPipelineState`).
abstract class TPipelineState {
  TPipelineState({required this.sourceWidth, required this.sourceHeight});

  int sourceWidth;
  int sourceHeight;
}

class TWebGLPipelineState extends TPipelineState {
  TWebGLPipelineState({
    required this.filterBackend,
    required this.originalWidth,
    required this.originalHeight,
    required super.sourceWidth,
    required super.sourceHeight,
    required this.destinationWidth,
    required this.destinationHeight,
    required this.context,
    required this.sourceTexture,
    required this.targetTexture,
    required this.originalTexture,
    required this.passes,
    this.webgl = true,
    required this.aPosition,
    required this.programCache,
    required this.pass,
    required this.targetCanvas,
  });

  WebGLFilterBackend filterBackend;
  num originalWidth;
  num originalHeight;
  int destinationWidth;
  int destinationHeight;
  web.WebGLRenderingContext context;
  web.WebGLTexture? sourceTexture;
  web.WebGLTexture? targetTexture;
  web.WebGLTexture? originalTexture;
  int passes;
  bool webgl;
  Float32List aPosition;
  TProgramCache programCache;
  int pass;
  web.HTMLCanvasElement targetCanvas;
}

class T2DPipelineState extends TPipelineState {
  T2DPipelineState({
    required super.sourceWidth,
    required super.sourceHeight,
    required this.filterBackend,
    required this.canvasEl,
    required this.imageData,
    required this.originalEl,
    this.originalImageData,
    required this.ctx,
    this.helpLayer,
  });

  Canvas2dFilterBackend filterBackend;
  web.HTMLCanvasElement canvasEl;
  web.ImageData imageData;
  web.CanvasImageSource originalEl;
  web.ImageData? originalImageData;
  web.CanvasRenderingContext2D ctx;
  web.HTMLCanvasElement? helpLayer;
}

typedef TWebGLUniformLocationMap = Map<String, web.WebGLUniformLocation?>;

typedef TWebGLAttributeLocationMap = Map<String, int>;

class TWebGLProgramCacheItem {
  TWebGLProgramCacheItem({
    required this.program,
    required this.attributeLocations,
    required this.uniformLocations,
  });

  web.WebGLProgram program;
  TWebGLAttributeLocationMap attributeLocations;
  TWebGLUniformLocationMap uniformLocations;
}

/// TS: tuple of 20 numbers.
typedef TMatColorMatrix = List<double>;
