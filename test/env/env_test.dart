// Port of fabric.js `src/env/env.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/env/index.dart';
import 'package:test/test.dart';

@JS('Object.create')
external JSObject _objectCreate(JSObject proto, JSObject props);

void main() {
  group('env', () {
    tearDown(() {
      config.restoreDefaults();
    });

    TFabricEnv setDevicePixelRatioEnv([double? devicePixelRatio]) {
      final env = getEnv();
      final descriptor = JSObject()
        ..setProperty('configurable'.toJS, true.toJS)
        ..setProperty('value'.toJS, devicePixelRatio?.toJS);
      final props = JSObject()
        ..setProperty('devicePixelRatio'.toJS, descriptor);
      final fabricWindow =
          _objectCreate(env.window as JSObject, props) as TFabricWindow;
      setEnv(env.copyWith(window: fabricWindow));
      return env;
    }

    test('uses configured device pixel ratio', () {
      final env = setDevicePixelRatioEnv(2);
      try {
        config.configure({'devicePixelRatio': 3});
        expect(getDevicePixelRatio(), 3);
      } finally {
        setEnv(env);
      }
    });

    test('falls back to the environment device pixel ratio', () {
      final env = setDevicePixelRatioEnv(2.5);
      try {
        expect(getDevicePixelRatio(), 2.5);
      } finally {
        setEnv(env);
      }
    });

    test(
        'falls back to 1 without a configured or environment device pixel ratio',
        () {
      final env = setDevicePixelRatioEnv();
      try {
        expect(getDevicePixelRatio(), 1);
      } finally {
        setEnv(env);
      }
    });
  });
}
