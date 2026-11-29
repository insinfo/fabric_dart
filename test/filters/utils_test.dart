// Dart-only test (no TS spec): `toUint8Clamped` / `toUint8` of
// `lib/src/filters/utils.dart` emulate the stores into JS typed arrays done by
// the Canvas2D filters; they are checked against the browser's own
// `Uint8ClampedArray` / `Uint8Array`.
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:fabric_dart/src/filters/utils.dart';
import 'package:test/test.dart';

extension type _JSTypedArray._(JSObject _) implements JSObject {
  external JSNumber operator [](int index);
  external operator []=(int index, JSNumber value);
}

@JS('Uint8ClampedArray')
extension type _Uint8ClampedArray._(_JSTypedArray _) implements _JSTypedArray {
  external _Uint8ClampedArray(int length);
}

@JS('Uint8Array')
extension type _Uint8Array._(_JSTypedArray _) implements _JSTypedArray {
  external _Uint8Array(int length);
}

void main() {
  group('typed array stores (port extra)', () {
    final values = <double>[
      double.nan,
      double.infinity,
      double.negativeInfinity,
      -0.0,
      0,
      0.5,
      1.5,
      2.5,
      3.5,
      254.5,
      253.5,
      255,
      255.5,
      256,
      300,
      -1,
      -0.5,
      -0.4,
      0.49999999999999994,
      0.5000000000000001,
      1.4999999999999998,
      127.5,
      128.5,
      1e-300,
      5e-324,
      1e300,
      -1e300,
      254.49999999999997,
      4294967296,
      4294967297.7,
      -4294967297.7,
      2147483648.5,
      -2147483649.5,
    ];
    final rnd = math.Random(5);
    for (var k = 0; k < 20000; k++) {
      values.add(rnd.nextDouble() * 300 - 20);
      values.add((rnd.nextInt(600) - 40) / 2);
      values.add((rnd.nextInt(6000) - 400) / 20);
    }

    test('toUint8Clamped matches Uint8ClampedArray', () {
      final native = _Uint8ClampedArray(1);
      for (final v in values) {
        native[0] = v.toJS;
        expect(toUint8Clamped(v), native[0].toDartInt, reason: '$v');
      }
    });

    test('toUint8 matches Uint8Array', () {
      final native = _Uint8Array(1);
      for (final v in values) {
        native[0] = v.toJS;
        expect(toUint8(v), native[0].toDartInt, reason: '$v');
      }
    });
  });
}
