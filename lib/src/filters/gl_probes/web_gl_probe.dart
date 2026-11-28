// Port of fabric.js `src/filters/GLProbes/WebGLProbe.ts`.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../util/internals/console.dart';
import 'gl_probe.dart';

/// Lazy initialize WebGL constants
class WebGLProbe extends GLProbe {
  num? maxTextureSize;

  /// Tests if webgl supports certain precision
  /// @param {WebGL} Canvas WebGL context to test on
  /// @param {GLPrecision} Precision to test can be any of following
  /// @returns {Boolean} Whether the user's browser WebGL supports given precision.
  bool _testPrecision(web.WebGLRenderingContext gl, String precision) {
    final fragmentSource = 'precision $precision float;\nvoid main(){}';
    final fragmentShader =
        gl.createShader(web.WebGLRenderingContext.FRAGMENT_SHADER);
    if (fragmentShader == null) {
      return false;
    }
    gl.shaderSource(fragmentShader, fragmentSource);
    gl.compileShader(fragmentShader);
    final status = gl.getShaderParameter(
        fragmentShader, web.WebGLRenderingContext.COMPILE_STATUS);
    return status != null && (status as JSBoolean).toDart;
  }

  /// query browser for WebGL
  @override
  void queryWebGL(web.HTMLCanvasElement canvas) {
    final gl = canvas.getContext('webgl') as web.WebGLRenderingContext?;
    if (gl != null) {
      final max = gl.getParameter(web.WebGLRenderingContext.MAX_TEXTURE_SIZE);
      maxTextureSize = max == null ? null : (max as JSNumber).toDartDouble;
      this.GLPrecision = null;
      for (final precision in const ['highp', 'mediump', 'lowp']) {
        if (_testPrecision(gl, precision)) {
          this.GLPrecision = precision;
          break;
        }
      }
      (gl.getExtension('WEBGL_lose_context')! as web.WEBGL_lose_context)
          .loseContext();
      log('log', 'WebGL: max texture size ${maxTextureSize?.toInt()}');
    }
  }

  @override
  bool isSupported(num textureSize) {
    final max = maxTextureSize;
    return max != null && max != 0 && max >= textureSize;
  }
}
