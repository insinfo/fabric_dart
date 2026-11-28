// Port of fabric.js `src/filters/Resize.ts`.

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import '../util/internals/js_compat.dart';
import '../util/misc/dom.dart';
import 'base_filter.dart';
import 'typedefs.dart';
import 'utils.dart';

/// `'bilinear' | 'hermite' | 'sliceHack' | 'lanczos'`
typedef TResizeType = String;

final Map<String, dynamic> resizeDefaultValues = <String, dynamic>{
  'resizeType': 'hermite',
  'scaleX': 1.0,
  'scaleY': 1.0,
  'lanczosLobes': 3.0,
};

/// Resize image filter class
/// @example
/// const filter = new Resize();
/// object.filters.push(filter);
/// object.applyFilters(canvas.renderAll.bind(canvas));
class Resize extends BaseFilter {
  Resize([super.options]);

  /// Resize type
  /// for webgl resizeType is just lanczos, for canvas2d can be:
  /// bilinear, hermite, sliceHack, lanczos.
  TResizeType resizeType = 'hermite';

  /// Scale factor for resizing, x axis
  /// @param {Number} scaleX
  double scaleX = 1;

  /// Scale factor for resizing, y axis
  /// @param {Number} scaleY
  double scaleY = 1;

  /// LanczosLobes parameter for lanczos filter, valid for resizeType lanczos
  /// @param {Number} lanczosLobes
  double lanczosLobes = 3;

  // ---- PORT NOTE: fields of the TS helper types `ResizeDuring2DResize` and
  // `ResizeDuringWEBGLResize` (set while the filter runs).
  double rcpScaleX = double.nan;
  double rcpScaleY = double.nan;
  bool horizontal = false;
  int width = 0;
  int height = 0;
  List<double> taps = <double>[];
  double tempScale = double.nan;
  int dH = 0;
  int dW = 0;

  static const String classType = 'Resize';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = resizeDefaultValues;
  @override
  Map<String, dynamic> get constructorDefaults => Resize.defaults;

  static List<String> uniformLocations = <String>['uDelta', 'uTaps'];
  @override
  List<String> get constructorUniformLocations => Resize.uniformLocations;

  /// Send data from this filter to its shader program's uniforms.
  ///
  /// @param {WebGLRenderingContext} gl The GL canvas context used to compile this filter's shader.
  /// @param {Object} uniformLocations A map of string uniform names to WebGLUniformLocation objects
  @override
  void sendUniformData(
    web.WebGLRenderingContext gl,
    TWebGLUniformLocationMap uniformLocations,
  ) {
    gl.uniform2fv(
      uniformLocations['uDelta'],
      toFloat32JS(
          horizontal ? <double>[1 / width, 0] : <double>[0, 1 / height]),
    );
    gl.uniform1fv(uniformLocations['uTaps'], toFloat32JS(taps));
  }

  int getFilterWindow() {
    final scale = tempScale;
    return (lanczosLobes / scale).ceil();
  }

  @override
  String getCacheKey() {
    final filterWindow = getFilterWindow();
    return '${type}_$filterWindow';
  }

  @override
  String getFragmentSource() {
    final filterWindow = getFilterWindow();
    return generateShader(filterWindow);
  }

  List<double> getTaps() {
    final lobeFunction = lanczosCreate(lanczosLobes),
        scale = tempScale,
        filterWindow = getFilterWindow(),
        taps = List<double>.filled(filterWindow, 0);
    for (var i = 1; i <= filterWindow; i++) {
      taps[i - 1] = lobeFunction(i * scale);
    }
    return taps;
  }

  /// Generate vertex and shader sources from the necessary steps numbers
  /// @param {Number} filterWindow
  String generateShader(int filterWindow) {
    final offsets = List<String>.filled(filterWindow, '');
    for (var i = 1; i <= filterWindow; i++) {
      offsets[i - 1] = '$i.0 * uDelta';
    }
    var i = -1;
    return '''
      precision highp float;
      uniform sampler2D uTexture;
      uniform vec2 uDelta;
      varying vec2 vTexCoord;
      uniform float uTaps[$filterWindow];
      void main() {
        vec4 color = texture2D(uTexture, vTexCoord);
        float sum = 1.0;
        ${offsets.map((offset) {
      i++;
      return '''

              color += texture2D(uTexture, vTexCoord + $offset) * uTaps[$i] + texture2D(uTexture, vTexCoord - $offset) * uTaps[$i];
              sum += 2.0 * uTaps[$i];
            ''';
    }).join('\n')}
        gl_FragColor = color / sum;
      }
    ''';
  }

  void applyToForWebgl(TWebGLPipelineState options) {
    options.passes++;
    width = options.sourceWidth;
    horizontal = true;
    dW = jsRound(width * scaleX).toInt();
    dH = options.sourceHeight;
    tempScale = dW / width;
    taps = getTaps();
    options.destinationWidth = dW;
    super.applyTo(options);
    options.sourceWidth = options.destinationWidth;

    height = options.sourceHeight;
    horizontal = false;
    dH = jsRound(height * scaleY).toInt();
    tempScale = dH / height;
    taps = getTaps();
    options.destinationHeight = dH;
    super.applyTo(options);
    options.sourceHeight = options.destinationHeight;
  }

  /// Apply the resize filter to the image
  /// Determines whether to use WebGL or Canvas2D based on the options.webgl flag.
  ///
  /// @param {Object} options
  /// @param {Number} options.passes The number of filters remaining to be executed
  /// @param {Boolean} options.webgl Whether to use webgl to render the filter.
  /// @param {WebGLTexture} options.sourceTexture The texture setup as the source to be filtered.
  /// @param {WebGLTexture} options.targetTexture The texture where filtered output should be drawn.
  /// @param {WebGLRenderingContext} options.context The GL context used for rendering.
  /// @param {Object} options.programCache A map of compiled shader programs, keyed by filter type.
  @override
  void applyTo(TPipelineState options) {
    if (options is TWebGLPipelineState) {
      applyToForWebgl(options);
    } else {
      applyTo2d(options as T2DPipelineState);
    }
  }

  @override
  bool isNeutralState([Object? options]) {
    return scaleX == 1 && scaleY == 1;
  }

  double Function(double x) lanczosCreate(double lobes) {
    return (double x) {
      if (x >= lobes || x <= -lobes) {
        return 0.0;
      }
      if (x < 1.1920929e-7 && x > -1.1920929e-7) {
        return 1.0;
      }
      x *= math.pi;
      final xx = x / lobes;
      return ((math.sin(x) / x) * math.sin(xx)) / xx;
    };
  }

  @override
  void applyTo2d(T2DPipelineState options) {
    final imageData = options.imageData,
        scaleX = this.scaleX,
        scaleY = this.scaleY;

    rcpScaleX = 1 / scaleX;
    rcpScaleY = 1 / scaleY;

    final oW = imageData.width;
    final oH = imageData.height;
    final dW = jsRound(oW * scaleX).toInt();
    final dH = jsRound(oH * scaleY).toInt();
    web.ImageData newData;

    if (resizeType == 'sliceHack') {
      newData = sliceByTwo(options, oW, oH, dW, dH);
    } else if (resizeType == 'hermite') {
      newData = hermiteFastResize(options, oW, oH, dW, dH);
    } else if (resizeType == 'bilinear') {
      newData = bilinearFiltering(options, oW, oH, dW, dH);
    } else if (resizeType == 'lanczos') {
      newData = lanczosResize(options, oW, oH, dW, dH);
    } else {
      // this should never trigger, is here just for safety net.
      newData = web.ImageData(dW.toJS, dH);
    }
    options.imageData = newData;
  }

  /// Filter sliceByTwo
  /// @param {Object} canvasEl Canvas element to apply filter to
  /// @param {Number} oW Original Width
  /// @param {Number} oH Original Height
  /// @param {Number} dW Destination Width
  /// @param {Number} dH Destination Height
  /// @returns {ImageData}
  web.ImageData sliceByTwo(
    T2DPipelineState options,
    num oW,
    num oH,
    num dW,
    num dH,
  ) {
    final imageData = options.imageData;
    const mult = 0.5;
    var doneW = false;
    var doneH = false;
    num stepW = oW * mult;
    num stepH = oH * mult;
    final resources = options.filterBackend.resources;
    num sX = 0;
    num sY = 0;
    final dX = oW;
    num dY = 0;
    resources.sliceByTwo ??= createCanvasElement();
    final tmpCanvas = resources.sliceByTwo!;
    if (tmpCanvas.width < oW * 1.5 || tmpCanvas.height < oH) {
      tmpCanvas.width = (oW * 1.5).toInt();
      tmpCanvas.height = oH.toInt();
    }
    final ctx = tmpCanvas.getContext('2d')! as web.CanvasRenderingContext2D;
    ctx.clearRect(0, 0, oW * 1.5, oH);
    ctx.putImageData(imageData, 0, 0);

    dW = dW.floor();
    dH = dH.floor();

    while (!doneW || !doneH) {
      oW = stepW;
      oH = stepH;
      if (dW < (stepW * mult).floor()) {
        stepW = (stepW * mult).floor();
      } else {
        stepW = dW;
        doneW = true;
      }
      if (dH < (stepH * mult).floor()) {
        stepH = (stepH * mult).floor();
      } else {
        stepH = dH;
        doneH = true;
      }
      ctx.drawImage(tmpCanvas, sX, sY, oW, oH, dX, dY, stepW, stepH);
      sX = dX;
      sY = dY;
      dY += stepH;
    }
    return ctx.getImageData(sX.toInt(), sY.toInt(), dW.toInt(), dH.toInt());
  }

  /// Filter lanczosResize
  /// @param {Object} canvasEl Canvas element to apply filter to
  /// @param {Number} oW Original Width
  /// @param {Number} oH Original Height
  /// @param {Number} dW Destination Width
  /// @param {Number} dH Destination Height
  /// @returns {ImageData}
  web.ImageData lanczosResize(
    T2DPipelineState options,
    int oW,
    int oH,
    int dW,
    int dH,
  ) {
    final srcData = imageDataPixels(options.imageData),
        destImg = options.ctx.createImageData(dW.toJS, dH),
        destData = imageDataPixels(destImg),
        lanczos = lanczosCreate(lanczosLobes),
        ratioX = rcpScaleX,
        ratioY = rcpScaleY,
        rcpRatioX = 2 / rcpScaleX,
        rcpRatioY = 2 / rcpScaleY,
        range2X = ((ratioX * lanczosLobes) / 2).ceil(),
        range2Y = ((ratioY * lanczosLobes) / 2).ceil(),
        cacheLanc = <int, Map<int, double>>{};
    // center: XY = { x: 0, y: 0 }, icenter: XY = { x: 0, y: 0 }
    double centerX = 0, centerY = 0;
    int icenterX = 0, icenterY = 0;

    // PORT NOTE: TS `process(u)` recurses once per destination column
    // (`if (++u < dW) return process(u)`); a loop keeps the same order.
    void process(int u) {
      int v, i, idx, fX, fY;
      double weight, a, red, green, blue, alpha;
      centerX = (u + 0.5) * ratioX;
      icenterX = centerX.floor();
      for (v = 0; v < dH; v++) {
        centerY = (v + 0.5) * ratioY;
        icenterY = centerY.floor();
        a = 0;
        red = 0;
        green = 0;
        blue = 0;
        alpha = 0;
        for (i = icenterX - range2X; i <= icenterX + range2X; i++) {
          if (i < 0 || i >= oW) {
            continue;
          }
          fX = (1000 * (i - centerX).abs()).floor();
          final cacheX = cacheLanc[fX] ??= <int, double>{};
          for (var j = icenterY - range2Y; j <= icenterY + range2Y; j++) {
            if (j < 0 || j >= oH) {
              continue;
            }
            fY = (1000 * (j - centerY).abs()).floor();
            final cached = cacheX[fY];
            if (cached == null || cached == 0 || cached.isNaN) {
              cacheX[fY] = lanczos(
                math.sqrt(
                      math.pow(fX * rcpRatioX, 2) + math.pow(fY * rcpRatioY, 2),
                    ) /
                    1000,
              );
            }
            weight = cacheX[fY]!;
            if (weight > 0) {
              idx = (j * oW + i) * 4;
              a += weight;
              red += weight * srcData[idx];
              green += weight * srcData[idx + 1];
              blue += weight * srcData[idx + 2];
              alpha += weight * srcData[idx + 3];
            }
          }
        }
        idx = (v * dW + u) * 4;
        destData[idx] = toUint8Clamped(red / a);
        destData[idx + 1] = toUint8Clamped(green / a);
        destData[idx + 2] = toUint8Clamped(blue / a);
        destData[idx + 3] = toUint8Clamped(alpha / a);
      }
    }

    var u = 0;
    do {
      process(u);
    } while (++u < dW);
    return destImg;
  }

  /// bilinearFiltering
  /// @param {Object} canvasEl Canvas element to apply filter to
  /// @param {Number} oW Original Width
  /// @param {Number} oH Original Height
  /// @param {Number} dW Destination Width
  /// @param {Number} dH Destination Height
  /// @returns {ImageData}
  web.ImageData bilinearFiltering(
    T2DPipelineState options,
    int oW,
    int oH,
    int dW,
    int dH,
  ) {
    double a;
    double b;
    double c;
    double d;
    int x;
    int y;
    int i;
    int j;
    double xDiff;
    double yDiff;
    int chnl;
    double color;
    var offset = 0;
    int origPix;
    final ratioX = rcpScaleX;
    final ratioY = rcpScaleY;
    final w4 = 4 * (oW - 1);
    final img = options.imageData;
    final pixels = imageDataPixels(img);
    final destImage = options.ctx.createImageData(dW.toJS, dH);
    final destPixels = imageDataPixels(destImage);
    for (i = 0; i < dH; i++) {
      for (j = 0; j < dW; j++) {
        x = (ratioX * j).floor();
        y = (ratioY * i).floor();
        xDiff = ratioX * j - x;
        yDiff = ratioY * i - y;
        origPix = 4 * (y * oW + x);

        for (chnl = 0; chnl < 4; chnl++) {
          a = pixelAt(pixels, origPix + chnl);
          b = pixelAt(pixels, origPix + 4 + chnl);
          c = pixelAt(pixels, origPix + w4 + chnl);
          d = pixelAt(pixels, origPix + w4 + 4 + chnl);
          color = a * (1 - xDiff) * (1 - yDiff) +
              b * xDiff * (1 - yDiff) +
              c * yDiff * (1 - xDiff) +
              d * xDiff * yDiff;
          setPixel(destPixels, offset++, color);
        }
      }
    }
    return destImage;
  }

  /// hermiteFastResize
  /// @param {Object} canvasEl Canvas element to apply filter to
  /// @param {Number} oW Original Width
  /// @param {Number} oH Original Height
  /// @param {Number} dW Destination Width
  /// @param {Number} dH Destination Height
  /// @returns {ImageData}
  web.ImageData hermiteFastResize(
    T2DPipelineState options,
    int oW,
    int oH,
    int dW,
    int dH,
  ) {
    final ratioW = rcpScaleX,
        ratioH = rcpScaleY,
        ratioWHalf = (ratioW / 2).ceil(),
        ratioHHalf = (ratioH / 2).ceil(),
        img = options.imageData,
        data = imageDataPixels(img),
        img2 = options.ctx.createImageData(dW.toJS, dH),
        data2 = imageDataPixels(img2);
    for (var j = 0; j < dH; j++) {
      for (var i = 0; i < dW; i++) {
        final x2 = (i + j * dW) * 4;
        double weight;
        double weights = 0;
        double weightsAlpha = 0;
        double gxR = 0;
        double gxG = 0;
        double gxB = 0;
        double gxA = 0;
        final centerY = (j + 0.5) * ratioH;
        for (var yy = (j * ratioH).floor(); yy < (j + 1) * ratioH; yy++) {
          final dy = (centerY - (yy + 0.5)).abs() / ratioHHalf,
              centerX = (i + 0.5) * ratioW,
              w0 = dy * dy;
          for (var xx = (i * ratioW).floor(); xx < (i + 1) * ratioW; xx++) {
            final dxDist = (centerX - (xx + 0.5)).abs() / ratioWHalf;
            final w = math.sqrt(w0 + dxDist * dxDist);

            if (w > 1 && w < -1) {
              continue;
            }
            //hermite filter
            weight = 2 * w * w * w - 3 * w * w + 1;
            if (weight > 0) {
              final dx = 4 * (xx + yy * oW);
              //alpha
              gxA += weight * pixelAt(data, dx + 3);
              weightsAlpha += weight;
              //colors
              if (pixelAt(data, dx + 3) < 255) {
                weight = (weight * pixelAt(data, dx + 3)) / 250;
              }
              gxR += weight * pixelAt(data, dx);
              gxG += weight * pixelAt(data, dx + 1);
              gxB += weight * pixelAt(data, dx + 2);
              weights += weight;
            }
          }
        }
        data2[x2] = toUint8Clamped(gxR / weights);
        data2[x2 + 1] = toUint8Clamped(gxG / weights);
        data2[x2 + 2] = toUint8Clamped(gxB / weights);
        data2[x2 + 3] = toUint8Clamped(gxA / weightsAlpha);
      }
    }
    return img2;
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'resizeType':
        return resizeType;
      case 'scaleX':
        return scaleX;
      case 'scaleY':
        return scaleY;
      case 'lanczosLobes':
        return lanczosLobes;
      case 'rcpScaleX':
        return rcpScaleX;
      case 'rcpScaleY':
        return rcpScaleY;
      case 'horizontal':
        return horizontal;
      case 'width':
        return width;
      case 'height':
        return height;
      case 'taps':
        return taps;
      case 'tempScale':
        return tempScale;
      case 'dH':
        return dH;
      case 'dW':
        return dW;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'resizeType':
        resizeType = value as String;
        break;
      case 'scaleX':
        scaleX = toDouble(value);
        break;
      case 'scaleY':
        scaleY = toDouble(value);
        break;
      case 'lanczosLobes':
        lanczosLobes = toDouble(value);
        break;
      case 'rcpScaleX':
        rcpScaleX = toDouble(value, double.nan);
        break;
      case 'rcpScaleY':
        rcpScaleY = toDouble(value, double.nan);
        break;
      case 'horizontal':
        horizontal = value == true;
        break;
      case 'width':
        width = toDouble(value).toInt();
        break;
      case 'height':
        height = toDouble(value).toInt();
        break;
      case 'taps':
        taps = toDoubleList(value);
        break;
      case 'tempScale':
        tempScale = toDouble(value, double.nan);
        break;
      case 'dH':
        dH = toDouble(value).toInt();
        break;
      case 'dW':
        dW = toDouble(value).toInt();
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Future<Resize> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Resize(object);
  }
}
