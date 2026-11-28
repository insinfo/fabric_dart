// Port of fabric.js `src/filters/GLProbes/GLProbe.ts`.
// ignore_for_file: non_constant_identifier_names

import 'package:web/web.dart' as web;

/// `'lowp' | 'mediump' | 'highp'`
typedef GLPrecision = String;

abstract class GLProbe {
  String? GLPrecision;
  void queryWebGL(web.HTMLCanvasElement canvas);
  bool isSupported(num textureSize);
}
