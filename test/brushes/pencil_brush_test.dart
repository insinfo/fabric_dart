// Port of fabric.js `src/brushes/PencilBrush.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/brushes/pencil_brush.dart';
import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/util/path/index.dart';
import 'package:test/test.dart';

import '../support/utils.dart';

void main() {
  group('PencilBrush', () {
    late Canvas canvas;

    setUp(() {
      canvas = Canvas();
    });

    tearDown(() {
      canvas.cancelRequestedRender();
      canvas.off();
    });

    test('initializes constructor correctly', () {
      final brush = PencilBrush(canvas);
      expect(identical(brush.canvas, canvas), isTrue, reason: 'assigns canvas');
      expect(brush.$points, isEmpty, reason: 'points is an empty array');
    });

    test('decimates points correctly', () {
      final brush = PencilBrush(canvas);
      final points = [
        Point(1, 0),
        Point(2, 0),
        Point(3, 0),
        Point(4, 0),
        Point(5, 0),
      ];
      final newPoints = brush.decimatePoints(points, 6);
      expect(identical(newPoints[0], points[0]), isTrue,
          reason: 'first point is always present');
      expect(identical(newPoints[1], points[points.length - 1]), isTrue,
          reason: 'last point is always present');
      expect(newPoints.length, 2,
          reason: 'All points removed except first and last');
    });

    for (final retinaScaling in [true, false]) {
      group('with canvas.enableRetinaScaling = $retinaScaling', () {
        setUp(() {
          canvas.enableRetinaScaling = retinaScaling;
        });

        Point scenePoint(num x, num y) =>
            canvas.getScenePoint(createPointerEvent(clientX: x, clientY: y));

        test('draws a point correctly', () {
          final brush = PencilBrush(canvas);
          final e = createPointerEvent(clientX: 10, clientY: 10);
          final pointer = canvas.getScenePoint(e);
          brush.onMouseDown(pointer, {'e': e});
          final pathData = brush.convertPointsToSVGPath(brush.$points);
          expect(pathData, equals(parsePath('M 9.999 10 L 10.001 10')),
              reason: 'path data create a small line that looks like a point');
        });

        test('handles multiple coincident points', () {
          final brush = PencilBrush(canvas);
          final e = createPointerEvent(clientX: 10, clientY: 10);
          final pointer = canvas.getScenePoint(e);
          brush.onMouseDown(pointer, {'e': e});
          brush.onMouseMove(pointer, {'e': e});
          brush.onMouseMove(pointer, {'e': e});
          brush.onMouseMove(pointer, {'e': e});
          brush.onMouseMove(pointer, {'e': e});
          final pathData = brush.convertPointsToSVGPath(brush.$points);
          expect(pathData, equals(parsePath('M 9.999 10 L 10.001 10')));
          expect(brush.$points.length, 2,
              reason: 'concident points are discarded');
        });

        test('handles multiple non-coincident points', () {
          final brush = PencilBrush(canvas);
          final e = createPointerEvent();
          final pointer = scenePoint(10, 10),
              pointer2 = scenePoint(15, 15),
              pointer3 = scenePoint(20, 20);
          brush.onMouseDown(pointer, {'e': e});
          brush.onMouseMove(pointer2, {'e': e});
          brush.onMouseMove(pointer3, {'e': e});
          brush.onMouseMove(pointer2, {'e': e});
          brush.onMouseMove(pointer3, {'e': e});
          final pathData = brush.convertPointsToSVGPath(brush.$points);
          expect(
            pathData,
            equals(parsePath(
                'M 9.999 9.999 Q 10 10 12.5 12.5 Q 15 15 17.5 17.5 Q 20 20 17.5 17.5 Q 15 15 17.5 17.5 L 20.001 20.001')),
          );
          expect(brush.$points.length, 6);
        });

        test('handles points outside canvas', () {
          final brush = PencilBrush(canvas);
          final e = createPointerEvent();
          brush.onMouseDown(scenePoint(10, 10), {'e': e});
          brush.onMouseMove(scenePoint(15, 100), {'e': e});
          brush.onMouseMove(scenePoint(20, 160), {'e': e});
          brush.onMouseMove(scenePoint(320, 100), {'e': e});
          brush.onMouseMove(scenePoint(100, 100), {'e': e});
          final pathData = brush.convertPointsToSVGPath(brush.$points);
          expect(
            pathData,
            equals(parsePath(
                'M 9.999 9.999 Q 10 10 12.5 55 Q 15 100 17.5 130 Q 20 160 170 130 Q 320 100 210 100 L 99.999 100')),
          );
          expect(brush.$points.length, 6, reason: 'all points are available');
        });

        test('limits points to canvas size when limitedToCanvasSize is true',
            () {
          final brush = PencilBrush(canvas);
          brush.limitedToCanvasSize = true;
          final e = createPointerEvent();
          brush.onMouseDown(scenePoint(10, 10), {'e': e});
          brush.onMouseMove(scenePoint(15, 100), {'e': e});
          brush.onMouseMove(scenePoint(20, 160), {'e': e});
          brush.onMouseMove(scenePoint(320, 100), {'e': e});
          brush.onMouseMove(scenePoint(100, 100), {'e': e});
          final pathData = brush.convertPointsToSVGPath(brush.$points);
          expect(
            pathData,
            equals(parsePath(
                'M 9.999 9.999 Q 10 10 12.5 55 Q 15 100 57.5 100 L 100.001 100')),
          );
          expect(brush.$points.length, 4,
              reason: '2 points have been discarded');
        });

        test('fires events and creates path on mouse up', () {
          var fireBeforePathCreatedEvent = false;
          var firePathCreatedEvent = false;
          Object? added;

          canvas.on('before:path:created', (_) {
            fireBeforePathCreatedEvent = true;
          });
          canvas.on('path:created', (opt) {
            firePathCreatedEvent = true;
            added = opt.path;
          });

          final brush = PencilBrush(canvas);
          final e = createPointerEvent();
          final pointer = scenePoint(10, 10),
              pointer2 = scenePoint(15, 15),
              pointer3 = scenePoint(20, 20);

          brush.onMouseDown(pointer, {'e': e});
          brush.onMouseMove(pointer2, {'e': e});
          brush.onMouseMove(pointer3, {'e': e});
          brush.onMouseMove(pointer2, {'e': e});
          brush.onMouseMove(pointer3, {'e': e});
          brush.onMouseUp({'e': e});

          expect(fireBeforePathCreatedEvent, isTrue);
          expect(firePathCreatedEvent, isTrue);
          expect(added, isA<Path>(), reason: 'a path is added');
          // snapshot (identical for both retina settings)
          expect(
              (added! as Path).path.map((c) => c.toList()).toList(),
              equals([
                ['M', 9.999, 9.999],
                ['Q', 10, 10, 12.5, 12.5],
                ['Q', 15, 15, 17.5, 17.5],
                ['L', 20, 20],
              ]));
          expect((added! as Path).path.length, 4, reason: 'path has 6 steps');
        });
      });
    }
  });
}
