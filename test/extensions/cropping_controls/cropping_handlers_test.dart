// Port of fabric.js `packages/cropping-controls/src/croppingHandlers.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/controls/control.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/extensions/cropping_controls/cropping_controls.dart';
import 'package:fabric_dart/src/extensions/cropping_controls/cropping_handlers.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/image.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../../support/matchers.dart';
import '../../support/transform.dart';

void main() {
  group('croppingHandlers', () {
    late Canvas canvas;
    late FabricImage image;
    late Transform transform;
    late web.Event eventData;

    Transform prepareTransform(FabricImage target, String corner) {
      final origin = canvas.$getOriginFromCorner(target, corner);
      return createPartialTransform(target,
          corner: corner, originX: origin.x, originY: origin.y);
    }

    FabricImage createMockImage({
      double width = 100,
      double height = 100,
      double cropX = 0,
      double cropY = 0,
      int elementWidth = 200,
      int elementHeight = 200,
      bool flipX = false,
      bool flipY = false,
    }) {
      // TS `new Image(elementWidth, elementHeight)`
      final imgElement = web.HTMLImageElement()
        ..width = elementWidth
        ..height = elementHeight;
      final img = FabricImage(imgElement, {
        'left': 50,
        'top': 50,
        'width': width,
        'height': height,
        'cropX': cropX,
        'cropY': cropY,
        'flipX': flipX,
        'flipY': flipY,
      });
      img.controls = createImageCroppingControls();

      return img;
    }

    /// TS `{ transform: { target, original } as unknown as Transform }`.
    FabricEvent moveEvent(FabricImage target, Map<String, double> original) {
      final t = createPartialTransform(target)
        ..original = TransformOriginal.fromMap(
          {'left': original['left'], 'top': original['top']},
          cropX: original['cropX'],
          cropY: original['cropY'],
        );
      return FabricEvent({'transform': t});
    }

    setUp(() {
      canvas = Canvas();
      image = createMockImage();
      canvas.add([image]);
      // TS `eventData = {}`
      eventData = web.MouseEvent('mousemove');
      transform = prepareTransform(image, 'mrc');
    });

    tearDown(() {
      canvas.off();
      canvas.clear();
    });

    group('changeImageWidth', () {
      test('changes width normally when within bounds', () {
        expect(image.width, 100);
        final changed = changeImageWidth(eventData, transform, 180, 50);
        expect(changed, true);
        expect(image.width, 180);
      });

      test('constrains width to available width (upper limit)', () {
        // Image element is 200px wide, cropX is 0, so max available is 200
        image = createMockImage(width: 100, cropX: 50, elementWidth: 200);
        canvas.add([image]);
        transform = prepareTransform(image, 'mrc');

        // Try to set width beyond available (200 - 50 = 150 available)
        changeImageWidth(eventData, transform, 500, 50);
        expect(image.width, 150);
      });

      test('constrains width to minimum of 1 (lower limit)', () {
        image = createMockImage(width: 100, cropX: 50, elementWidth: 200);
        transform = prepareTransform(image, 'mrc');
        changeImageWidth(eventData, transform, 0.1, 50);
        expect(image.width, 1);
      });

      test('returns false when no modification occurred', () {
        image = createMockImage(
          width: 100,
          cropX: 50,
          elementWidth: 200,
        );
        transform = prepareTransform(image, 'mrc');
        final changed = changeImageWidth(eventData, transform, 200, 50);
        expect(changed, true);
        final changed2 = changeImageWidth(eventData, transform, 200, 50);
        expect(changed2, false);
      });
    });

    group('changeImageHeight', () {
      setUp(() {
        image = createMockImage(
          height: 100,
          cropY: 50,
          elementHeight: 200,
        );
        transform = prepareTransform(image, 'mbc');
      });

      test('changes height normally when within bounds', () {
        expect(image.height, 100);
        final changed = changeImageHeight(eventData, transform, 50, 130);
        expect(changed, true);
        expect(image.height, 130);
      });

      test('constrains height to available height (upper limit)', () {
        // Try to set height beyond available (200 - 50 = 150 available
        changeImageHeight(eventData, transform, 50, 500);
        expect(image.height, lessThanOrEqualTo(150));
      });

      test('constrains height to minimum of 1 (lower limit)', () {
        // Mock to simulate setting negative height
        changeImageHeight(eventData, transform, 50, 0.1);
        expect(image.height, 1);
      });

      test('returns false when no modification occurred', () {
        final changed = changeImageHeight(eventData, transform, 50, 200);
        expect(changed, true);
        final changed2 = changeImageHeight(eventData, transform, 50, 200);
        expect(changed2, false);
      });
    });

    group('changeImageCropX', () {
      setUp(() {
        image = createMockImage(
          width: 100,
          cropX: 50,
          elementWidth: 200,
        );
        // Use 'ml' corner for cropX - changing left side moves cropX
        transform = prepareTransform(image, 'mlc');
      });

      test('changes cropX and width together', () {
        final changed = changeImageCropX(eventData, transform, 20, 50);
        expect(image.cropX, 70);
        expect(image.width, 80);
        expect(changed, true);
      });

      test('constrains cropX to minimum of 0 and adjusts width accordingly',
          () {
        image = createMockImage(width: 100, cropX: 10, elementWidth: 200);
        transform = prepareTransform(image, 'mlc');

        changeImageCropX(eventData, transform, -10, 50);

        // newCropX is clamped to 0 (was -10)
        expect(image.cropX, 0);
        // width = 100 + 10 - 0 = 110
        expect(image.width, 110);
      });

      test(
          'constrains cropX so image stays within element bounds and adjusts width accordingly',
          () {
        changeImageCropX(eventData, transform, 50, 50);
        // newCropX = 100, but clamped to elementWidth - width = 200 - 100 = 100 (stays 100)
        expect(image.cropX, 100);
        // width = 100 + 50 - 100 = 50
        expect(image.width, 50);
        // cropX + width should not exceed element width (200)
        expect(image.cropX + image.width, lessThanOrEqualTo(200));
      });

      test('returns false when no modification occurred', () {
        final changed = changeImageCropX(eventData, transform, 0, 50);
        expect(changed, false);
      });
    });

    group('changeImageCropY', () {
      setUp(() {
        image = createMockImage(
          height: 100,
          cropY: 50,
          elementHeight: 200,
        );
        // Use 'mt' corner for cropY - changing top side moves cropY
        transform = prepareTransform(image, 'mtc');
      });

      test('changes cropY and height together', () {
        final changed = changeImageCropY(eventData, transform, 50, 20);
        // newCropY = 50 + 100 - 80 = 70
        // height = 100 + 50 - 70 = 80
        expect(image.cropY, 70);
        expect(image.height, 80);
        expect(changed, true);
      });

      test('constrains cropY to minimum of 0 and adjusts height accordingly',
          () {
        image = createMockImage(height: 100, cropY: 10, elementHeight: 200);
        canvas.add([image]);
        transform = prepareTransform(image, 'mtc');

        changeImageCropY(eventData, transform, 50, -30);

        // newCropY is clamped to 0 (was -10)
        expect(image.cropY, 0);
        // height = 100 + 10 - 0 = 110
        expect(image.height, 110);
      });

      test('returns false when no modification occurred', () {
        final changed = changeImageCropY(eventData, transform, 50, 0);
        expect(changed, false);
      });
    });

    group('cropPanMoveHandler', () {
      setUp(() {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 50,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
      });

      test('pans the image by adjusting cropX and cropY', () {
        final original = {
          'left': image.left,
          'top': image.top,
          'cropX': image.cropX,
          'cropY': image.cropY,
        };

        // Simulate moving the image 10px to the right and 10px down
        image.left = original['left']! + 10;
        image.top = original['top']! + 10;

        cropPanMoveHandler(moveEvent(image, original));

        // cropX should decrease (panning right means showing more of the left side)
        expect(image.cropX, lessThan(original['cropX']!));
        // cropY should decrease (panning down means showing more of the top)
        expect(image.cropY, lessThan(original['cropY']!));
        // Position should be restored to original
        expect(image.left, original['left']);
        expect(image.top, original['top']);
      });

      test('constrains cropX to minimum of 0', () {
        final original = {
          'left': image.left,
          'top': image.top,
          'cropX': 10.0,
          'cropY': 50.0,
        };
        image.cropX = 10;

        // Move far right to try to get negative cropX
        image.left = original['left']! + 100;
        image.top = original['top']!;

        cropPanMoveHandler(moveEvent(image, original));

        expect(image.cropX, greaterThanOrEqualTo(0));
      });

      test('constrains cropY to minimum of 0', () {
        final original = {
          'left': image.left,
          'top': image.top,
          'cropX': 50.0,
          'cropY': 10.0,
        };
        image.cropY = 10;

        // Move far down to try to get negative cropY
        image.left = original['left']!;
        image.top = original['top']! + 100;

        cropPanMoveHandler(moveEvent(image, original));

        expect(image.cropY, greaterThanOrEqualTo(0));
      });

      test('constrains cropX so crop area stays within element bounds', () {
        final original = {
          'left': image.left,
          'top': image.top,
          'cropX': 150.0, // Near the right edge (element is 300px wide)
          'cropY': 50.0,
        };
        image.cropX = 150;

        // Move far left to try to exceed element width
        image.left = original['left']! - 200;
        image.top = original['top']!;

        cropPanMoveHandler(moveEvent(image, original));

        // cropX + width should not exceed element width
        expect(image.cropX + image.width, lessThanOrEqualTo(300));
      });

      test('constrains cropY so crop area stays within element bounds', () {
        final original = {
          'left': image.left,
          'top': image.top,
          'cropX': 50.0,
          'cropY': 150.0, // Near the bottom edge (element is 300px tall)
        };
        image.cropY = 150;

        // Move far up to try to exceed element height
        image.left = original['left']!;
        image.top = original['top']! - 200;

        cropPanMoveHandler(moveEvent(image, original));

        // cropY + height should not exceed element height
        expect(image.cropY + image.height, lessThanOrEqualTo(300));
      });

      test('pans correctly when flipX is true', () {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 100,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
          flipX: true,
        );
        canvas.add([image]);

        final original = {
          'left': image.left,
          'top': image.top,
          'cropX': image.cropX,
          'cropY': image.cropY,
        };

        // Move the image 10px to the right
        image.left = original['left']! + 10;
        image.top = original['top']!;

        cropPanMoveHandler(moveEvent(image, original));

        // With flipX, moving right should increase cropX (opposite of normal)
        expect(image.cropX, greaterThan(original['cropX']!));
      });

      test('pans correctly when flipY is true', () {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 50,
          cropY: 100,
          elementWidth: 300,
          elementHeight: 300,
          flipY: true,
        );
        canvas.add([image]);

        final original = {
          'left': image.left,
          'top': image.top,
          'cropX': image.cropX,
          'cropY': image.cropY,
        };

        // Move the image 10px down
        image.left = original['left']!;
        image.top = original['top']! + 10;

        cropPanMoveHandler(moveEvent(image, original));

        // With flipY, moving down should increase cropY (opposite of normal)
        expect(image.cropY, greaterThan(original['cropY']!));
      });
    });

    group('flip-aware crop controls', () {
      test('mlc control changes width when flipX is true', () {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 50,
          cropY: 0,
          elementWidth: 200,
          elementHeight: 200,
          flipX: true,
        );
        canvas.add([image]);
        transform = prepareTransform(image, 'mlc');

        final initialCropX = image.cropX;
        final initialWidth = image.width;

        // Call the mlc action handler
        image.controls['mlc']!.actionHandler!(eventData, transform, 30, 50);

        // When flipX is true, mlc should change width, not cropX
        expect(image.cropX, initialCropX);
        expect(image.width, isNot(initialWidth));
      });

      test('mrc control changes cropX when flipX is true', () {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 50,
          cropY: 0,
          elementWidth: 200,
          elementHeight: 200,
          flipX: true,
        );
        canvas.add([image]);
        transform = prepareTransform(image, 'mrc');

        final initialCropX = image.cropX;

        // Call the mrc action handler
        image.controls['mrc']!.actionHandler!(eventData, transform, 180, 50);

        // When flipX is true, mrc should behave like mlc (change cropX)
        expect(image.cropX, isNot(initialCropX));
      });

      test('mtc control changes height when flipY is true', () {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 0,
          cropY: 50,
          elementWidth: 200,
          elementHeight: 200,
          flipY: true,
        );
        canvas.add([image]);
        transform = prepareTransform(image, 'mtc');

        final initialCropY = image.cropY;
        final initialHeight = image.height;

        // Call the mtc action handler
        image.controls['mtc']!.actionHandler!(eventData, transform, 50, 30);

        // When flipY is true, mtc should change height, not cropY
        expect(image.cropY, initialCropY);
        expect(image.height, isNot(initialHeight));
      });

      test('mbc control changes cropY when flipY is true', () {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 0,
          cropY: 50,
          elementWidth: 200,
          elementHeight: 200,
          flipY: true,
        );
        canvas.add([image]);
        transform = prepareTransform(image, 'mbc');

        final initialCropY = image.cropY;

        // Call the mbc action handler
        image.controls['mbc']!.actionHandler!(eventData, transform, 50, 180);

        // When flipY is true, mbc should behave like mtc (change cropY)
        expect(image.cropY, isNot(initialCropY));
      });
    });

    group('ghostScalePositionHandler', () {
      setUp(() {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 50,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
      });

      test('positions top-left corner control correctly', () {
        final control = Control({'x': -0.5, 'y': -0.5});
        final result = ghostScalePositionHandler(
          control,
          Point(100, 100),
          [1, 2, 3, 4, 5, 6], // this matrix is not used
          image,
        );

        expect(result, equalsPoint(-50, -50));
      });

      test('positions bottom-right corner control correctly', () {
        final control = Control({'x': 0.5, 'y': 0.5});
        final result = ghostScalePositionHandler(
          control,
          Point(100, 100),
          [1, 2, 3, 4, 5, 6], // this matrix is not used
          image,
        );

        expect(result, equalsPoint(250, 250));
      });

      test('positions top-right corner control correctly', () {
        final control = Control({'x': 0.5, 'y': -0.5});
        final result = ghostScalePositionHandler(
          control,
          Point(100, 100),
          [1, 2, 3, 4, 5, 6], // this matrix is not used
          image,
        );

        expect(result, equalsPoint(250, -50));
      });

      test('positions bottom-left corner control correctly', () {
        final control = Control({'x': -0.5, 'y': 0.5});
        final result = ghostScalePositionHandler(
          control,
          Point(100, 100),
          [1, 2, 3, 4, 5, 6], // this matrix is not used
          image,
        );

        expect(result, equalsPoint(-50, 250));
      });
    });

    group('scaleEquallyCropGenerator', () {
      setUp(() {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 50,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
      });

      test('returns a TransformActionHandler function', () {
        final handler = scaleEquallyCropGenerator(-0.5, -0.5);
        expect(handler, isA<TransformActionHandler>());
      });

      test('scales image uniformly from top-left corner', () {
        final handler = scaleEquallyCropGenerator(-0.5, -0.5);
        transform = prepareTransform(image, 'tls');
        expect(image.scaleX, 1);
        // Simulate dragging to scale up
        final result = handler(eventData, transform, -400, -400);

        // The handler should return a boolean
        expect(result, true);
        expect(image.scaleX.toStringAsFixed(2), '2.17');
        expect(image.scaleX, image.scaleY);
      });

      test('scales image uniformly from bottom-right corner', () {
        final handler = scaleEquallyCropGenerator(0.5, 0.5);
        transform = prepareTransform(image, 'brs');
        expect(image.scaleX, 1);
        final result = handler(eventData, transform, 400, 400);
        expect(result, true);
        expect(image.scaleX, 1.5);
        expect(image.scaleX, image.scaleY);
      });

      test('returns false when scaling would exceed element bounds', () {
        // Set up image near the edge of element
        image = createMockImage(
          width: 250,
          height: 250,
          cropX: 25,
          cropY: 25,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);

        final handler = scaleEquallyCropGenerator(-0.5, -0.5);
        transform = prepareTransform(image, 'tls');

        // Try to scale down significantly which might push bounds
        final result = handler(eventData, transform, 10, 10);

        expect(result, false);
      });

      test('adjusts cropX and cropY when scaling from negative corner', () {
        image = createMockImage(
          width: 90,
          height: 90,
          cropX: 25,
          cropY: 25,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
        final handler = scaleEquallyCropGenerator(-0.5, -0.5);
        transform = prepareTransform(image, 'tls');
        expect(image.cropX, 25);
        expect(image.cropY, 25);
        final result = handler(eventData, transform, 5, 5);
        expect(result, true);
        // When scaling from top-left, cropX and cropY should be recalculated
        expect(image.cropX, 0);
        expect(image.cropY, 0);
      });

      final cases = <({
        String controlName,
        String oppositeControlName,
        bool flipX,
        bool flipY,
      })>[
        (
          controlName: 'tls',
          oppositeControlName: 'brs',
          flipX: true,
          flipY: false,
        ),
        (
          controlName: 'tls',
          oppositeControlName: 'brs',
          flipX: false,
          flipY: true,
        ),
        (
          controlName: 'tls',
          oppositeControlName: 'brs',
          flipX: true,
          flipY: true,
        ),
        (
          controlName: 'trs',
          oppositeControlName: 'bls',
          flipX: true,
          flipY: false,
        ),
        (
          controlName: 'trs',
          oppositeControlName: 'bls',
          flipX: false,
          flipY: true,
        ),
        (
          controlName: 'trs',
          oppositeControlName: 'bls',
          flipX: true,
          flipY: true,
        ),
        (
          controlName: 'brs',
          oppositeControlName: 'tls',
          flipX: true,
          flipY: false,
        ),
        (
          controlName: 'brs',
          oppositeControlName: 'tls',
          flipX: false,
          flipY: true,
        ),
        (
          controlName: 'brs',
          oppositeControlName: 'tls',
          flipX: true,
          flipY: true,
        ),
        (
          controlName: 'bls',
          oppositeControlName: 'trs',
          flipX: true,
          flipY: false,
        ),
        (
          controlName: 'bls',
          oppositeControlName: 'trs',
          flipX: false,
          flipY: true,
        ),
        (
          controlName: 'bls',
          oppositeControlName: 'trs',
          flipX: true,
          flipY: true,
        ),
      ];

      for (final c in cases) {
        test(
            'keeps the opposite ghost corner fixed for ${c.controlName} when flipX=${c.flipX} flipY=${c.flipY}',
            () {
          image = createMockImage(
            width: 120,
            height: 100,
            cropX: 40,
            cropY: 50,
            elementWidth: 320,
            elementHeight: 260,
            flipX: c.flipX,
            flipY: c.flipY,
          );
          canvas.add([image]);

          Point getControlPoint(String name) => ghostScalePositionHandler(
                image.controls[name]!,
                Point(image.width, image.height),
                [1, 0, 0, 1, 0, 0],
                image,
              );

          final pointBefore = getControlPoint(c.controlName);
          final oppositePointBefore = getControlPoint(c.oppositeControlName);
          final center = image.getCenterPoint();
          final dx = pointBefore.x < center.x ? 40 : -40;
          final dy = pointBefore.y < center.y ? 30 : -30;

          final handler = image.controls[c.controlName]!.actionHandler!;
          final localTransform = prepareTransform(image, c.controlName);
          final changed = handler(
            eventData,
            localTransform,
            pointBefore.x + dx,
            pointBefore.y + dy,
          );

          expect(changed, true);

          final oppositePointAfter = getControlPoint(c.oppositeControlName);
          // TS `toBeCloseTo(value, 6)`: |diff| < 10^-6 / 2
          expect(oppositePointAfter.x, closeTo(oppositePointBefore.x, 5e-7));
          expect(oppositePointAfter.y, closeTo(oppositePointBefore.y, 5e-7));
        });
      }
    });

    group('renderGhostImage', () {
      setUp(() {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 50,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
        );
      });

      /// TS `{ globalAlpha, strokeStyle: '', lineWidth: 0, drawImage: vi.fn(),
      /// strokeRect: vi.fn() } as unknown as CanvasRenderingContext2D`.
      ({
        JSObject ctx,
        List<List<Object?>> drawImageCalls,
        List<List<double>> strokeRectCalls,
      }) createMockCtx(double globalAlpha, [void Function()? onDrawImage]) {
        final ctx = JSObject();
        final drawImageCalls = <List<Object?>>[];
        final strokeRectCalls = <List<double>>[];
        ctx['globalAlpha'] = globalAlpha.toJS;
        ctx['strokeStyle'] = ''.toJS;
        ctx['lineWidth'] = 0.toJS;
        ctx['drawImage'] = ((JSAny? img, JSNumber x, JSNumber y) {
          drawImageCalls.add([img, x.toDartDouble, y.toDartDouble]);
          onDrawImage?.call();
        }).toJS;
        ctx['strokeRect'] = ((JSNumber x, JSNumber y, JSNumber w, JSNumber h) {
          strokeRectCalls.add([
            x.toDartDouble,
            y.toDartDouble,
            w.toDartDouble,
            h.toDartDouble,
          ]);
        }).toJS;
        return (
          ctx: ctx,
          drawImageCalls: drawImageCalls,
          strokeRectCalls: strokeRectCalls,
        );
      }

      test('draws image at correct position based on crop values', () {
        final mock = createMockCtx(1);

        renderGhostImage(image, FabricEvent({'ctx': mock.ctx}));

        // Should draw at (-width/2 - cropX, -height/2 - cropY)
        // = (-50 - 50, -50 - 50) = (-100, -100)
        expect(mock.drawImageCalls, hasLength(1));
        expect(
          (mock.drawImageCalls[0][0] as JSAny?)
              .strictEquals(image.$element as JSAny?)
              .toDart,
          isTrue,
        );
        expect(mock.drawImageCalls[0].sublist(1), [-100, -100]);
      });

      test('temporarily reduces globalAlpha by 50%', () {
        double? alphaWhenDrawing;
        late JSObject ctx;
        final mock = createMockCtx(0.8, () {
          alphaWhenDrawing = (ctx['globalAlpha'] as JSNumber).toDartDouble;
        });
        ctx = mock.ctx;

        renderGhostImage(image, FabricEvent({'ctx': mock.ctx}));

        // During draw, alpha should be 0.8 * 0.5 = 0.4
        expect(alphaWhenDrawing, 0.4);
        // After render, alpha should be restored
        expect((ctx['globalAlpha'] as JSNumber).toDartDouble, 0.8);
      });

      test('draws border using borderColor', () {
        image.borderColor = 'blue';
        final mock = createMockCtx(1);

        renderGhostImage(image, FabricEvent({'ctx': mock.ctx}));

        expect((mock.ctx['strokeStyle'] as JSString).toDart, 'blue');
        expect(mock.strokeRectCalls, [
          [-100, -100, 300, 300]
        ]);
      });
    });

    group('changeImageEdgeWidth', () {
      Transform prepareEdgeTransform(
        FabricImage target,
        String originX,
        String originY, [
        String corner = 'mr',
      ]) {
        target.controls[corner] = Control({
          'x': originX == 'left'
              ? 0.5
              : originX == 'right'
                  ? -0.5
                  : 0,
          'y': originY == 'top'
              ? 0.5
              : originY == 'bottom'
                  ? -0.5
                  : 0,
        });
        return createPartialTransform(target,
            corner: corner, originX: originX, originY: originY)
          ..original = TransformOriginal.fromMap(
            {'scaleX': target.scaleX, 'scaleY': target.scaleY},
            cropX: target.cropX,
            cropY: target.cropY,
          );
      }

      test('increases width within available space (right edge)', () {
        // 100px wide, cropX=50, element=300 -> 150px available on right
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 50,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
        transform = prepareEdgeTransform(image, 'left', 'center');

        final changed = changeImageWidthWithAutoCover(
          eventData,
          transform,
          180,
          50,
        );
        expect(changed, true);
        expect(image.width, greaterThan(100));
        expect(image.scaleX, 1);
      });

      test('constrains width to element boundary (right edge)', () {
        image = createMockImage(
          width: 100,
          cropX: 50,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
        transform = prepareEdgeTransform(image, 'left', 'center');

        changeImageWidthWithAutoCover(eventData, transform, 500, 50);
        expect(image.width, lessThanOrEqualTo(250)); // 300 - 50
      });

      test('triggers cover scale when beyond element bounds', () {
        // Already at max width, no crop space left
        image = createMockImage(
          width: 300,
          height: 200,
          cropX: 0,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
        transform = prepareEdgeTransform(image, 'left', 'center');

        changeImageWidthWithAutoCover(eventData, transform, 500, 100);
        expect(image.scaleX, greaterThan(1));
        expect(image.scaleX, image.scaleY); // uniform
        expect(image.width, 300);
      });

      test('expands into cropX space (left edge)', () {
        image = createMockImage(
          width: 100,
          cropX: 100,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
        transform = prepareEdgeTransform(image, 'right', 'center');

        changeImageWidthWithAutoCover(eventData, transform, -250, 50);
        expect(image.cropX, 0);
        expect(image.width, 200); // original 100 + cropX 100
      });

      test('triggers cover scale from left edge when cropX exhausted', () {
        image = createMockImage(
          width: 200,
          height: 200,
          cropX: 0,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
        transform = prepareEdgeTransform(image, 'right', 'center');

        changeImageWidthWithAutoCover(eventData, transform, -400, 100);
        expect(image.scaleX, greaterThan(1));
        expect(image.cropX, 0);
      });
    });

    group('changeImageEdgeHeight', () {
      Transform prepareEdgeTransform(
        FabricImage target,
        String originX,
        String originY, [
        String corner = 'mb',
      ]) {
        target.controls[corner] = Control({
          'x': originX == 'left'
              ? 0.5
              : originX == 'right'
                  ? -0.5
                  : 0,
          'y': originY == 'top'
              ? 0.5
              : originY == 'bottom'
                  ? -0.5
                  : 0,
        });
        return createPartialTransform(target,
            corner: corner, originX: originX, originY: originY)
          ..original = TransformOriginal.fromMap(
            {'scaleX': target.scaleX, 'scaleY': target.scaleY},
            cropX: target.cropX,
            cropY: target.cropY,
          );
      }

      test('increases height within available space (bottom edge)', () {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 50,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
        transform = prepareEdgeTransform(image, 'center', 'top');

        changeImageHeightWithAutoCover(eventData, transform, 50, 180);
        expect(image.height, greaterThan(100));
        expect(image.scaleY, 1);
      });

      test('constrains height to element boundary (bottom edge)', () {
        image = createMockImage(
          height: 100,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
        transform = prepareEdgeTransform(image, 'center', 'top');

        changeImageHeightWithAutoCover(eventData, transform, 50, 500);
        expect(image.height, lessThanOrEqualTo(250)); // 300 - 50
      });

      test('triggers cover scale when beyond element bounds', () {
        image = createMockImage(
          width: 200,
          height: 300,
          cropX: 50,
          cropY: 0,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
        transform = prepareEdgeTransform(image, 'center', 'top');

        changeImageHeightWithAutoCover(eventData, transform, 100, 500);
        expect(image.scaleY, greaterThan(1));
        expect(image.scaleX, image.scaleY); // uniform
        expect(image.height, 300);
      });

      test('expands into cropY space (top edge)', () {
        image = createMockImage(
          height: 100,
          cropY: 100,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
        transform = prepareEdgeTransform(image, 'center', 'bottom');

        changeImageHeightWithAutoCover(eventData, transform, 50, -250);
        expect(image.cropY, 0);
        expect(image.height, 200); // original 100 + cropY 100
      });

      test('triggers cover scale from top edge when cropY exhausted', () {
        image = createMockImage(
          width: 200,
          height: 200,
          cropX: 50,
          cropY: 0,
          elementWidth: 300,
          elementHeight: 300,
        );
        canvas.add([image]);
        transform = prepareEdgeTransform(image, 'center', 'bottom');

        changeImageHeightWithAutoCover(eventData, transform, 100, -400);
        expect(image.scaleY, greaterThan(1));
        expect(image.cropY, 0);
      });
    });

    group('edge resize with flipped images', () {
      Transform prepareEdgeTransform(
        FabricImage target,
        String originX,
        String originY,
        String corner,
      ) {
        target.controls[corner] = Control({
          'x': originX == 'left'
              ? 0.5
              : originX == 'right'
                  ? -0.5
                  : 0,
          'y': originY == 'top'
              ? 0.5
              : originY == 'bottom'
                  ? -0.5
                  : 0,
        });
        return createPartialTransform(target,
            corner: corner, originX: originX, originY: originY)
          ..original = TransformOriginal.fromMap(
            {'scaleX': target.scaleX, 'scaleY': target.scaleY},
            cropX: target.cropX,
            cropY: target.cropY,
          );
      }

      test('right edge expands width when flipX is true', () {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 50,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
          flipX: true,
        );
        canvas.add([image]);
        // Right edge: originX='left' (anchor opposite side)
        transform = prepareEdgeTransform(image, 'left', 'center', 'mr');

        final initialWidth = image.width;
        // Drag outward (positive x in local coords after flip transform)
        changeImageWidthWithAutoCover(eventData, transform, 180, 50);
        expect(image.width, greaterThan(initialWidth));
        expect(image.width, 150);
        expect(image.cropX, 0); // eaten all crop
        expect(image.scaleX, 1.2); // 20% of 150 to get to 180
      });

      test('left edge expands into cropX when flipX is true', () {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 100,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
          flipX: true,
        );
        canvas.add([image]);
        // Left edge: originX='right' (anchor opposite side)
        transform = prepareEdgeTransform(image, 'right', 'center', 'ml');

        final initialCropX = image.cropX;
        // Drag outward (negative x expands left edge)
        changeImageWidthWithAutoCover(eventData, transform, -180, 50);
        expect(image.cropX, initialCropX);
        expect(image.width, 200);
        expect(image.scaleX, 1.4); // 40% of 200 to go from 100 to 280
      });

      test('bottom edge expands height when flipY is true', () {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 50,
          cropY: 50,
          elementWidth: 300,
          elementHeight: 300,
          flipY: true,
        );
        canvas.add([image]);
        transform = prepareEdgeTransform(image, 'center', 'top', 'mb');

        final initialHeight = image.height;
        changeImageHeightWithAutoCover(eventData, transform, 50, 180);
        expect(image.height, greaterThan(initialHeight));
        expect(image.height, 150);
        expect(image.cropY, 0);
        expect(image.scaleY, 1.2);
      });

      test('top edge expands into cropY when flipY is true', () {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 50,
          cropY: 100,
          elementWidth: 300,
          elementHeight: 300,
          flipY: true,
        );
        canvas.add([image]);
        transform = prepareEdgeTransform(image, 'center', 'bottom', 'mt');

        final initialCropY = image.cropY;
        changeImageHeightWithAutoCover(eventData, transform, 50, -180);
        expect(image.cropY, initialCropY);
        expect(image.height, 200);
        expect(image.scaleY, 1.4);
      });
    });

    group('changeImageSizeWithAutoCover with generated resize controls', () {
      Transform prepareGeneratedTransform(
        FabricImage target,
        String corner,
      ) {
        final origin = canvas.$getOriginFromCorner(target, corner);
        return createPartialTransform(target,
            corner: corner, originX: origin.x, originY: origin.y)
          ..original = TransformOriginal.fromMap(
            {'scaleX': target.scaleX, 'scaleY': target.scaleY},
            cropX: target.cropX,
            cropY: target.cropY,
          );
      }

      setUp(() {
        image = createMockImage(
          width: 100,
          height: 100,
          cropX: 100,
          cropY: 100,
          elementWidth: 300,
          elementHeight: 300,
        );
        image.controls = {
          ...image.controls,
          ...createImageResizeControlsWithScaleToCover(),
        };
        canvas.add([image]);
      });

      test('expands into cropX space from the left edge with a numeric origin',
          () {
        transform = prepareGeneratedTransform(image, 'mle');
        // controls with a custom name keep the numeric anchor instead of 'right'
        expect(transform.originX, 1);

        changeImageWidthWithAutoCover(eventData, transform, -250, 50);
        expect(image.cropX, 0);
        expect(image.width, 200); // original 100 + cropX 100
      });

      test('expands into cropY space from the top edge with a numeric origin',
          () {
        transform = prepareGeneratedTransform(image, 'mte');
        // controls with a custom name keep the numeric anchor instead of 'bottom'
        expect(transform.originY, 1);

        changeImageHeightWithAutoCover(eventData, transform, 50, -250);
        expect(image.cropY, 0);
        expect(image.height, 200); // original 100 + cropY 100
      });
    });
  });
}
