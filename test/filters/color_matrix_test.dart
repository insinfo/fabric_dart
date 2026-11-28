// Port of fabric.js `src/filters/ColorMatrix.spec.ts`.
//
// PORT NOTE: the TS spec feeds a plain JS array (`{ imageData: { data:
// [1, 2, 3, 4] } }`), so its results are not clamped. Here a real `ImageData`
// (Uint8ClampedArray) is used, so the same matrix saturates to 255; a second
// matrix with small coefficients checks the exact math.
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/src/filters/canvas2d_filter_backend.dart';
import 'package:fabric_dart/src/filters/color_matrix.dart';
import 'package:fabric_dart/src/filters/typedefs.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

T2DPipelineState _state(List<int> pixel) {
  final canvas = web.document.createElement('canvas') as web.HTMLCanvasElement;
  final ctx = canvas.getContext('2d')! as web.CanvasRenderingContext2D;
  final imageData = ctx.createImageData(1.toJS, 1);
  imageData.data.toDart.setAll(0, pixel);
  return T2DPipelineState(
    sourceWidth: 1,
    sourceHeight: 1,
    filterBackend: Canvas2dFilterBackend(),
    canvasEl: canvas,
    imageData: imageData,
    originalEl: canvas,
    ctx: ctx,
  );
}

const List<double> _m = [
  1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, //
];

void main() {
  group('ColorMatrix', () {
    test('apply2D colorsOnly: true', () {
      final filter = ColorMatrix({'matrix': _m, 'colorsOnly': true});
      final inputData = _state([1, 2, 3, 4]);
      filter.applyTo2d(inputData);
      // TS (unclamped): [1289, 2594, 3899, 4]
      expect(inputData.imageData.data.toDart.toList(), [255, 255, 255, 4]);
    });

    test('apply2D colorsOnly: false', () {
      final filter = ColorMatrix({'matrix': _m, 'colorsOnly': false});
      final inputData = _state([1, 2, 3, 4]);
      filter.applyTo2d(inputData);
      // TS (unclamped): [1305, 2630, 3955, 5280]
      expect(inputData.imageData.data.toDart.toList(), [255, 255, 255, 255]);
    });

    test('apply2D colorsOnly: false, exact values', () {
      final filter = ColorMatrix({
        'matrix': [
          0.5, 0, 0, 0.1, 0, //
          0, 0.5, 0, 0, 0, //
          0, 0, 0.5, 0, 0, //
          0, 0, 0, 0.5, 0, //
        ],
        'colorsOnly': false,
      });
      final inputData = _state([100, 50, 20, 200]);
      filter.applyTo2d(inputData);
      expect(inputData.imageData.data.toDart.toList(), [70, 25, 10, 100]);
    });
  });
}
