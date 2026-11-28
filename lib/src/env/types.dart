// Port of fabric.js `src/env/types.ts`.
// ignore_for_file: non_constant_identifier_names

import 'package:web/web.dart' as web;

import '../filters/gl_probes/gl_probe.dart';

/// TS: `{ copiedText?: string; copiedTextStyle?: TextStyleDeclaration[] }`
///
/// `TextStyleDeclaration` (shapes/Text/StyledText) is a
/// `Map<String, dynamic>` in Dart.
class TCopyPasteData {
  TCopyPasteData({this.copiedText, this.copiedTextStyle});

  String? copiedText;
  List<Map<String, dynamic>>? copiedTextStyle;
}

/// TS: `Window & typeof globalThis`
typedef TFabricWindow = web.Window;

/// TS: `TFabricEnv`
class TFabricEnv {
  TFabricEnv({
    required this.document,
    required this.window,
    required this.isTouchSupported,
    required this.WebGLProbe,
    required void Function(web.Element element) dispose,
    required this.copyPasteData,
  }) : _dispose = dispose;

  final web.Document document;
  final TFabricWindow window;
  final bool isTouchSupported;
  GLProbe WebGLProbe;
  final void Function(web.Element element) _dispose;
  TCopyPasteData copyPasteData;

  void dispose(web.Element element) => _dispose(element);

  /// TS: `{ ...env, ...overrides }`
  TFabricEnv copyWith({
    web.Document? document,
    TFabricWindow? window,
    bool? isTouchSupported,
    GLProbe? WebGLProbe,
    void Function(web.Element element)? dispose,
    TCopyPasteData? copyPasteData,
  }) =>
      TFabricEnv(
        document: document ?? this.document,
        window: window ?? this.window,
        isTouchSupported: isTouchSupported ?? this.isTouchSupported,
        WebGLProbe: WebGLProbe ?? this.WebGLProbe,
        dispose: dispose ?? _dispose,
        copyPasteData: copyPasteData ?? this.copyPasteData,
      );
}
