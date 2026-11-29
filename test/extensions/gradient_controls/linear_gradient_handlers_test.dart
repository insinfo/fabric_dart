// Port of fabric.js `packages/gradient-controls/src/linearGradientHandlers.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/constants.dart';
import 'package:fabric_dart/src/controls/control.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/extensions/gradient_controls/linear_gradient_handlers.dart';
import 'package:fabric_dart/src/gradient/gradient.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../../support/transform.dart';

/// TS `toEqual({ x, y })` on points (`Point` has no `==` in the port).
Map<String, double> _xy(Point p) => {'x': p.x, 'y': p.y};

Transform prepareTransform(Rect target) {
  return createPartialTransform(
    target,
    corner: 'xxx',
    originX: 'center',
    originY: 'center',
  );
}

({Rect rect, Gradient gradient}) prepareRectWithGradient() {
  final canvas = Canvas(null, {'renderOnAddRemove': false});

  canvas.setDimensions({'width': 900, 'height': 700});
  canvas.viewportTransform = [0.5, 0, 0, 0.5, 100, 100];
  final gradient = Gradient({
    'type': 'linear',
    // gradientTransform: [1, 0, 0, 2, 50, 40], <-- unsupported yet
    'coords': {
      'x1': 20,
      'x2': 380,
      'y1': 20,
      'y2': 230,
    },
    'colorStops': [
      {
        'offset': 0.2,
        'color': 'red',
      },
      {
        'offset': 0.4,
        'color': 'green',
      },
      {
        'offset': 0.6,
        'color': 'blue',
      },
      {
        'offset': 0.8,
        'color': 'yellow',
      },
    ],
  });
  final rect = Rect({
    'width': 400,
    'height': 250,
    'flipY': true,
    'fill': gradient,
    'left': 200,
    'top': 200,
  });
  canvas.add([rect]);
  canvas.centerObject(rect);

  return (
    rect: rect,
    gradient: gradient,
  );
}

void main() {
  group('position generators', () {
    late Point p1, p2, color;
    group('linearGradientCoordPositionHandlerGenerator', () {
      test('places the controls correctly on the first coord point', () {
        final prepared = prepareRectWithGradient();
        final gradientCoordPositionHandler =
            linearGradientCoordPositionHandlerGenerator(prepared.gradient, 1);
        p1 = gradientCoordPositionHandler(
          Point(),
          iMatrix,
          prepared.rect,
          Control(),
        );
        expect(_xy(p1), {'x': 235, 'y': 327.5});
      });
      test('places the controls correctly on the second coord point', () {
        final prepared = prepareRectWithGradient();
        final gradientCoordPositionHandler =
            linearGradientCoordPositionHandlerGenerator(prepared.gradient, 2);
        p2 = gradientCoordPositionHandler(
          Point(),
          iMatrix,
          prepared.rect,
          Control(),
        );
        expect(_xy(p2), {'x': 415, 'y': 222.5});
      });
    });
    group('linearGradientColorPositionHandlerGenerator', () {
      test('places the controls correctly along the 2 coords of the gradient',
          () {
        final prepared = prepareRectWithGradient();
        final gradientColorPositionHandler =
            linearGradientColorPositionHandlerGenerator(prepared.gradient, 2);
        color = gradientColorPositionHandler(
          Point(),
          iMatrix,
          prepared.rect,
          Control(),
        );
        expect(_xy(color), {'x': 343, 'y': 264.5});
        // CHECK RESULTS OF BEFORE TESTS
        expect(_xy(p1.lerp(p2, 0.6)), _xy(color));
      });
    });
  });

  group('action generator', () {
    final eventData = web.MouseEvent('mousemove');
    group('color handling', () {
      test('moves the color point data', () {
        final prepared = prepareRectWithGradient();
        final rect = prepared.rect, gradient = prepared.gradient;
        final transform = prepareTransform(rect);
        final actionHandler =
            linearGradientColorActionHandlerGenerator(gradient, 0);
        rect.dirty = false;
        expect(rect.dirty, false);
        expect(gradient.colorStops[0].offset, 0.2);
        final returned = actionHandler(eventData, transform, 289, 441);
        expect(rect.dirty, true);
        expect(returned, true);
        expect(gradient.colorStops[0].offset, lessThan(0.06));
      });
      test('moves the color point data caps to 0', () {
        final prepared = prepareRectWithGradient();
        final rect = prepared.rect, gradient = prepared.gradient;
        final transform = prepareTransform(rect);
        final actionHandler =
            linearGradientColorActionHandlerGenerator(gradient, 0);
        rect.dirty = false;
        expect(rect.dirty, false);
        expect(gradient.colorStops[0].offset, 0.2);
        final returned = actionHandler(eventData, transform, 197, 507);
        expect(rect.dirty, true);
        expect(returned, true);
        expect(gradient.colorStops[0].offset, 0);
      });
      test('moves the color point data caps to 1', () {
        final prepared = prepareRectWithGradient();
        final rect = prepared.rect, gradient = prepared.gradient;
        final transform = prepareTransform(rect);
        final actionHandler =
            linearGradientColorActionHandlerGenerator(gradient, 0);
        rect.dirty = false;
        expect(rect.dirty, false);
        expect(gradient.colorStops[0].offset, 0.2);
        final returned = actionHandler(eventData, transform, 719, 204);
        expect(rect.dirty, true);
        expect(returned, true);
        expect(gradient.colorStops[0].offset, 1);
      });
    });
    group('linearGradientCoordsActionHandlerGenerator', () {
      test('can reloacate x1 and y1', () {
        final prepared = prepareRectWithGradient();
        final rect = prepared.rect, gradient = prepared.gradient;
        final transform = prepareTransform(rect);
        final coordActionHandler =
            linearGradientCoordsActionHandlerGenerator(gradient, 1);
        rect.dirty = false;
        expect(rect.dirty, false);
        expect(gradient.coords['x1'], 20);
        expect(gradient.coords['y1'], 20);
        final returned = coordActionHandler(eventData, transform, 600, 400);
        expect(rect.dirty, true);
        expect(returned, true);
        expect(gradient.coords['x1'], 350);
        expect(gradient.coords['y1'], 75);
      });
      test('can reloacate x2 and y2', () {
        final prepared = prepareRectWithGradient();
        final rect = prepared.rect, gradient = prepared.gradient;
        final transform = prepareTransform(rect);
        final coordActionHandler =
            linearGradientCoordsActionHandlerGenerator(gradient, 2);
        rect.dirty = false;
        expect(rect.dirty, false);
        expect(gradient.coords['x2'], 380);
        expect(gradient.coords['y2'], 230);
        final returned = coordActionHandler(eventData, transform, 600, 400);
        expect(rect.dirty, true);
        expect(returned, true);
        expect(gradient.coords['x2'], 350);
        expect(gradient.coords['y2'], 75);
      });
    });
  });
}
