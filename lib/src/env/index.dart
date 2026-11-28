// Port of fabric.js `src/env/index.ts`, merged with the browser env factory
// of `packages/browser/src/env.ts` (this port only targets the browser, so the
// browser factory is the default one).

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../config.dart';
import '../filters/gl_probes/web_gl_probe.dart';
import '../util/internals/console.dart';
import 'types.dart';

export 'types.dart';

TFabricEnv? _env;
TFabricEnv Function()? _envFactory = getBrowserEnv;

final TCopyPasteData _copyPasteData = TCopyPasteData();

/// Browser environment factory (TS: `packages/browser/src/env.ts#getEnv`).
TFabricEnv getBrowserEnv() {
  final window = web.window;
  final document = web.document;
  return TFabricEnv(
    document: document,
    window: window,
    isTouchSupported: (window as JSObject).has('ontouchstart') ||
        (document as JSObject).has('ontouchstart') ||
        window.navigator.maxTouchPoints > 0,
    WebGLProbe: WebGLProbe(),
    dispose: (_) {
      // noop
    },
    copyPasteData: _copyPasteData,
  );
}

/// Sets the environment variables used by fabric.\
/// This is exposed for special cases, such as configuring a test environment, and should be used with care.
///
/// **CAUTION**: Must be called before using the package.
///
/// @example
/// <caption>Passing `window` and `document` objects to fabric (in case they are mocked or something)</caption>
/// import { getEnv, setEnv } from 'fabric';
/// // we want fabric to use the `window` and `document` objects exposed by the environment we are running in.
/// setEnv({ ...getEnv(), window, document });
/// // done with setup, using fabric is now safe
void setEnv(TFabricEnv value) {
  _env = value;
}

/// Sets the environment factory used by package entrypoints.
///
/// **CAUTION**: Must be called before using APIs that access the environment.
void setEnvFactory(TFabricEnv Function() factory) {
  _envFactory = factory;
}

TFabricEnv getEnv() {
  final env = _env;
  if (env != null) {
    return env;
  }
  final factory = _envFactory;
  if (factory != null) {
    return _env = factory();
  }
  throw FabricError(
    'Fabric env was not initialized. Import fabric, fabric/node, @fabricjs/browser, or @fabricjs/node before using environment-dependent APIs, or call setEnv/setEnvFactory.',
  );
}

web.Document getFabricDocument() => getEnv().document;

TFabricWindow getFabricWindow() => getEnv().window;

/// @returns the config value if defined, fallbacks to the environment value
double getDevicePixelRatio() => math.max(
      config.devicePixelRatio ??
          // TS: `getFabricWindow().devicePixelRatio ?? 1` (the window may be
          // a mock without the property, so read it as a nullable JS value).
          ((getFabricWindow() as JSObject)['devicePixelRatio'] as JSNumber?)
              ?.toDartDouble ??
          1,
      1,
    );
