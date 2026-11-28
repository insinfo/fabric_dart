// Port of fabric.js `src/controls/Control-handlers.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/controls/index.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/transform.dart';

void main() {
  group('fabric.controlsUtils', () {
    // TS `eventData = {}` (and `eventData.shiftKey = true` in some tests).
    late web.Event eventData;
    late Transform transform;
    late Rect target;

    final canvas = Canvas(null);

    Transform prepareTransform(FabricObject target, String corner) {
      // TODO: this method is deprecated and jsdoc says that it should have disappeared before fabric 4?
      final origin = canvas.$getOriginFromCorner(target, corner);
      return createPartialTransform(
        target,
        corner: corner,
        originX: origin.x,
        originY: origin.y,
        signX: 1,
        signY: 1,
        skewX: 0,
        skewY: 0,
        scaleX: 1,
        scaleY: 1,
      );
    }

    web.Event shiftEvent() =>
        web.MouseEvent('mousemove', web.MouseEventInit(shiftKey: true));

    setUp(() {
      target = Rect({
        'left': 50,
        'top': 50,
        'width': 100,
        'height': 100,
        'strokeWidth': 0,
      });
      canvas.add([target]);
      eventData = web.MouseEvent('mousemove');
    });

    tearDown(() {
      canvas.off();
      canvas.clear();
    });

    test('scalingXOrSkewingY changes scaleX', () {
      transform = prepareTransform(target, 'mr');
      scalingXOrSkewingY(eventData, transform, 200, 300);
      expect(transform.target.scaleX.round(), 2);
    });

    test('scalingXOrSkewingY changes scaleX to flip', () {
      transform = prepareTransform(target, 'mr');
      final returned = scalingXOrSkewingY(eventData, transform, -50, 300);
      expect(transform.target.scaleX, 0.5);
      expect(transform.target.flipX, isTrue, reason: 'the object flipped X');
      expect(returned, isTrue, reason: 'action was permitted');
    });

    test('scalingXOrSkewingY blocks scaleX to flip', () {
      transform = prepareTransform(target, 'mr');
      transform.target.lockScalingFlip = true;
      final returned = scalingXOrSkewingY(eventData, transform, -50, 300);
      expect(transform.target.scaleX, 1);
      expect(transform.target.flipX, isFalse,
          reason: 'the object did not flip X');
      expect(returned, isFalse, reason: 'action was not permitted X');
    });

    test('scalingYOrSkewingX changes scaleY', () {
      transform = prepareTransform(target, 'mb');
      scalingYOrSkewingX(eventData, transform, 200, 300);
      expect(transform.target.scaleY.round(), 3);
    });

    test('scalingYOrSkewingX changes scaleY to flip', () {
      transform = prepareTransform(target, 'mb');
      final returned = scalingYOrSkewingX(eventData, transform, 200, -80);
      expect(transform.target.scaleY, 0.8);
      expect(transform.target.flipY, isTrue, reason: 'the object flipped Y');
      expect(returned, isTrue, reason: 'action was permitted Y');
    });

    test('scalingYOrSkewingX blocks scaleY to flip', () {
      transform = prepareTransform(target, 'mb');
      transform.target.lockScalingFlip = true;
      final returned = scalingYOrSkewingX(eventData, transform, 200, -80);
      expect(transform.target.scaleY, 1);
      expect(transform.target.flipY, isFalse,
          reason: 'the object did not flip Y');
      expect(returned, isFalse, reason: 'action was not permitted Y');
    });

    test('scaling with padding removes the padding from the pointer distance',
        () {
      target.padding = 20;
      // pointer 30px from the anchored edge, between padding and 2 * padding
      transform = prepareTransform(target, 'mr');
      scalingXOrSkewingY(eventData, transform, 30, 0);
      // TS `toBeCloseTo(0.1)` (2 digits)
      expect(transform.target.scaleX, closeTo(0.1, 0.005));
      transform = prepareTransform(target, 'mb');
      scalingYOrSkewingX(eventData, transform, 0, 30);
      expect(transform.target.scaleY, closeTo(0.1, 0.005));
    });

    test('scalingXOrSkewingY changes skewY if shift pressed', () {
      transform = prepareTransform(target, 'mr');
      eventData = shiftEvent();
      scalingXOrSkewingY(eventData, transform, 200, 300);
      expect(transform.target.skewY.round(), 81);
      expect(transform.target.scaleX.round(), 1);
    });

    test('scalingYOrSkewingX changes skewX if shift pressed', () {
      transform = prepareTransform(target, 'mb');
      eventData = shiftEvent();
      scalingYOrSkewingX(eventData, transform, 200, 300);
      expect(transform.target.skewX.round(), 76);
      expect(transform.target.scaleY.round(), 1);
    });

    test('skewing Y with existing skewing', () {
      transform = prepareTransform(target, 'mr');
      transform.target.skewY = 30;
      transform.target.skewY = 45;
      transform.skewX = 45;
      transform.skewY = 15;
      eventData = shiftEvent();
      scalingXOrSkewingY(eventData, transform, 200, 300);
      expect(transform.target.skewY.round(), 81);
      expect(transform.target.scaleX.round(), 1);
    });

    test('skewing X with existing skewing', () {
      transform = prepareTransform(target, 'mb');
      transform.target.skewX = 30;
      transform.target.skewY = 45;

      transform.skewX = 45;
      transform.skewY = 15;
      eventData = shiftEvent();
      scalingYOrSkewingX(eventData, transform, 200, 300);
      expect(transform.target.skewX.round(), 72);
      expect(transform.target.scaleY.round(), 1);
    });

    test('scalingXOrSkewingY will fire events on canvas and target', () {
      transform = prepareTransform(target, 'mr');
      var done = false;
      transform.target.scaleX = 1;
      transform.target.canvas!.on('object:scaling', (options) {
        expect(options.target, same(transform.target));
      });
      transform.target.on('scaling', (options) {
        expect(
            options.data.keys, unorderedEquals(['e', 'transform', 'pointer']));
        expect(options['e'], same(eventData));
        expect(options['transform'], same(transform));
        expect((options['pointer'] as Point).eq(Point(200, 300)), isTrue);
        done = true;
      });
      scalingXOrSkewingY(eventData, transform, 200, 300);
      expect(done, isTrue);
    });

    test(
        'wrapWithFireEvent dont trigger event when actionHandler doesnt change anything',
        () {
      transform = prepareTransform(target, 'mr');
      transform.target.canvas!.on('object:scaling', (_) {
        fail('Should not trigger event');
      });
      // TS `{ some: 'data' } as unknown as TPointerEvent`
      final testEventData = web.MouseEvent('some');
      const x = 15.0;
      const y = 25.0;
      bool actionHandler(web.Event eventDataIn, Transform transformIn,
          double xIn, double yIn) {
        expect(eventDataIn, same(testEventData));
        expect(transformIn, same(transform));
        expect(xIn, x);
        expect(yIn, y);
        return false;
      }

      final wrapped = wrapWithFireEvent(
        'scaling',
        wrapWithFixedAnchor(actionHandler),
      );
      wrapped(testEventData, transform, x, y);
    });

    const controlKeys = ['ml', 'mt', 'mr', 'mb'];

    for (final controlKey in controlKeys) {
      final axis = const {
        'ml': 'x',
        'mt': 'y',
        'mr': 'x',
        'mb': 'y',
      }[controlKey]!;

      final AXIS = axis.toUpperCase();
      final signKey = 'sign$AXIS';
      final scaleKey = 'scale$AXIS';
      final flipKey = 'flip$AXIS';
      final isX = axis == 'x';

      test('scaling $AXIS from $controlKey keeps the same sign when scale = 0',
          () {
        transform = prepareTransform(target, controlKey);
        final dims = transform.target.$getTransformedDimensions();
        final size = isX ? dims.x : dims.y;
        const factor = 0.5;
        // TS `controlsUtils[`scaling${AXIS}`]`
        final fn = isX ? scalingX : scalingY;
        void exec(Point point) {
          final target = transform.target;
          final origin = target.translateToGivenOrigin(
            target.getRelativeCenterPoint(),
            'center',
            'center',
            transform.originX,
            transform.originY,
          );
          final pointer = point.add(origin);
          fn(eventData, transform, pointer.x, pointer.y);
        }

        final deltaFromControl =
            Point(isX ? 1 : 0, !isX ? 1 : 0).scalarMultiply(size * factor);

        exec(Point());
        expect(transform[signKey], 1, reason: '$signKey value after scaling');
        expect(transform.target.getProperty(flipKey), false,
            reason: '$flipKey value after scaling');
        expect(transform.target.getProperty(scaleKey), lessThanOrEqualTo(0.001),
            reason: '$scaleKey value after scaling back to origin');

        exec(deltaFromControl);
        expect(transform[signKey], 1, reason: '$signKey value after scaling');
        expect(transform.target.getProperty(flipKey), false,
            reason: '$flipKey value after scaling');
        expect(transform.target.getProperty(scaleKey), factor,
            reason: '$scaleKey value after scaling');

        exec(Point());
        expect(transform[signKey], 1, reason: '$signKey value after scaling');
        expect(transform.target.getProperty(flipKey), false,
            reason: '$flipKey value after scaling');
        expect(transform.target.getProperty(scaleKey), lessThanOrEqualTo(0.001),
            reason: '$scaleKey value after scaling back to origin');

        exec(deltaFromControl.scalarMultiply(-1));
        expect(transform[signKey], -1, reason: '$signKey value after scaling');
        expect(transform.target.getProperty(flipKey), true,
            reason: '$flipKey value after scaling');
        expect(transform.target.getProperty(scaleKey), factor,
            reason: '$scaleKey value after scaling');

        exec(Point());
        expect(transform[signKey], -1, reason: '$signKey value after scaling');
        expect(transform.target.getProperty(flipKey), true,
            reason: '$flipKey value after scaling');
        expect(transform.target.getProperty(scaleKey), lessThanOrEqualTo(0.001),
            reason: '$scaleKey value after scaling back to origin');
      });
    }
  });
}
