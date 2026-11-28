// Port of fabric.js `src/canvas/Canvas-dispose.spec.ts`.
@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/env/index.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/util/animation/animate.dart' as util;
import 'package:fabric_dart/src/util/animation/animation_registry.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/utils.dart';

/// TS `Promise.allSettled` result.
Future<List<Map<String, Object?>>> _allSettled(List<Future<Object?>> futures) =>
    Future.wait(futures.map((f) => f.then<Map<String, Object?>>(
          (value) => {'status': 'fulfilled', 'value': value},
          onError: (Object reason) => {'status': 'rejected', 'reason': reason},
        )));

void main() {
  group('Canvas dispose', () {
    for (final entry
        in <(String, StaticCanvas Function([Object?, Map<String, dynamic>?]))>[
      ('StaticCanvas', StaticCanvas.new),
      ('Canvas', Canvas.new),
    ]) {
      final (name, CanvasClass) = entry;
      final isCanvas = name == 'Canvas';

      group('disposing $name', () {
        tearDown(() {
          config.restoreDefaults();
        });

        test('dispose', () async {
          final canvas = CanvasClass(null, {'renderOnAddRemove': false});
          expect(canvas.destroyed, isFalse,
              reason: 'should not have been destroyed yet');
          await canvas.dispose();
          expect(canvas.destroyed, isTrue,
              reason: 'should have flagged `destroyed`');
        });

        test('dispose: clear references sync', () {
          final el = getFabricDocument().createElement('canvas')
              as web.HTMLCanvasElement;
          final parentEl = getFabricDocument().createElement('div');

          el.width = 200;
          el.height = 200;
          parentEl.className = 'rootNode';
          parentEl.appendChild(el);

          config.configure({'devicePixelRatio': 1.25});

          el.style.position = 'relative';
          final elStyle = el.style.cssText;
          expect(elStyle, 'position: relative;',
              reason: 'el style should not be empty');

          final canvas = CanvasClass(el, {
            'enableRetinaScaling': true,
            'renderOnAddRemove': false,
          });
          expect(canvas.elements.$originalCanvasStyle, elStyle,
              reason: 'saved original canvas style for disposal');
          expect(el.style.cssText, isNot(canvas.elements.$originalCanvasStyle),
              reason: 'canvas el style has been changed');
          expect(el.getAttribute('data-fabric'), 'main',
              reason: 'lowerCanvasEl should be marked by fabric');
          expect(canvas.dispose, isA<Function>());
          expect(canvas.destroy, isA<Function>());
          canvas.add([makeRect(), makeRect(), makeRect()]);
          canvas.item(0)!.animate({'scaleX': 10});
          expect(runningAnimations.length, 1,
              reason: 'should have a running animation');
          canvas.dispose();
          expect(canvas.disposed, isTrue,
              reason: 'dispose should flag disposed');
          expect(el.hasAttribute('data-fabric'), isFalse,
              reason: 'dispose should clear lowerCanvasEl data-fabric attr');
          expect(canvas.elements.$originalCanvasStyle, isNull,
              reason: 'removed original canvas style');
          expect(el.style.cssText, elStyle,
              reason: 'restored original canvas style');
          expect(el.width, 200, reason: 'restored width');
          expect(el.height, 200, reason: 'restored height');
        });

        test('dispose: clear references async', () async {
          final canvas = CanvasClass(null, {'renderOnAddRemove': false});
          expect(canvas.dispose, isA<Function>());
          expect(canvas.destroy, isA<Function>());
          canvas.add([makeRect(), makeRect(), makeRect()]);
          final lowerCanvas = canvas.lowerCanvasEl!;
          expect(lowerCanvas.getAttribute('data-fabric'), 'main',
              reason: 'lowerCanvasEl should be marked by fabric');
          await canvas.dispose();
          expect(canvas.destroyed, isTrue,
              reason: 'dispose should flag destroyed');
          expect(canvas.getObjects().length, 0,
              reason: 'dispose should clear canvas');
          expect(canvas.lowerCanvasEl, isNull,
              reason: 'dispose should clear lowerCanvasEl');
          expect(lowerCanvas.hasAttribute('data-fabric'), isFalse,
              reason: 'dispose should clear lowerCanvasEl data-fabric attr');
          expect(canvas.contextContainer, isNull,
              reason: 'dispose should clear contextContainer');
        });

        test('dispose edge case: multiple calls', () async {
          final canvas = CanvasClass(null, {'renderOnAddRemove': false});
          expect(canvas.destroyed, isFalse,
              reason: 'should not have been destroyed yet');
          final res = await Future.wait([
            canvas.dispose(),
            canvas.dispose(),
            canvas.dispose(),
          ]);
          expect(canvas.disposed, isTrue,
              reason: 'should have flagged `disposed`');
          expect(canvas.destroyed, isTrue,
              reason: 'should have flagged `destroyed`');
          expect(res, [true, false, false],
              reason: 'should have disposed in the first call');
        });

        test('dispose edge case: multiple calls after `requestRenderAll`',
            () async {
          final canvas = CanvasClass(null, {'renderOnAddRemove': false});
          expect(canvas.destroyed, isFalse,
              reason: 'should not have been destroyed yet');
          canvas.requestRenderAll();
          final res = await _allSettled([
            canvas.dispose(),
            canvas.dispose(),
            canvas.dispose(),
          ]);
          expect(canvas.disposed, isTrue,
              reason: 'should have flagged `disposed`');
          expect(canvas.destroyed, isTrue,
              reason: 'should have flagged `destroyed`');
          expect(
            res,
            [
              {'status': 'rejected', 'reason': 'aborted'},
              {'status': 'rejected', 'reason': 'aborted'},
              {'status': 'fulfilled', 'value': true},
            ],
            reason:
                'should have disposed in the last call, aborting the other calls',
          );
        });

        test('dispose edge case: rendering after dispose', () async {
          final canvas = CanvasClass(null, {'renderOnAddRemove': false});
          var called = 0;
          expect(await canvas.dispose(), isTrue, reason: 'should dispose');
          canvas.on('after:render', (_) => called++);
          canvas.fire('after:render');
          expect(called, 1, reason: 'should have fired');
          // PORT NOTE: TS `undefined` handle -> `0` in Dart.
          expect(canvas.nextRenderHandle, 0);
          canvas.requestRenderAll();
          expect(canvas.nextRenderHandle, 0,
              reason: '`requestRenderAll` should have no affect');
          canvas.renderAll();
          expect(called, 1,
              reason: 'should not have rendered, should still equal 1');
        });

        test(
            'dispose edge case: `toCanvasElement` interrupting `requestRenderAll`',
            () async {
          final canvas = CanvasClass(null, {'renderOnAddRemove': false});
          expect(canvas.nextRenderHandle, 0);
          canvas.nextRenderHandle = 1;
          canvas.toCanvasElement();
          expect(canvas.nextRenderHandle, 1,
              reason: 'should request rendering');
          // PORT NOTE: avoid `cancelAnimationFrame(1)` on a frame not ours.
          canvas.nextRenderHandle = 0;
        });

        test('dispose edge case: `toCanvasElement` after dispose', () async {
          final canvas = CanvasClass(null, {'renderOnAddRemove': false});
          List<int> getAlphaValues() {
            final data = (canvas.toCanvasElement().getContext('2d')
                    as web.CanvasRenderingContext2D)
                .getImageData(10, 10, 20, 20)
                .data
                .toDart;
            return [
              for (var i = 0; i < data.length; i++)
                if (i % 4 == 3) data[i],
            ];
          }

          bool hasOpaquePixels() => getAlphaValues().any((x) => x == 255);
          bool isFullyTransparent() => getAlphaValues().every((x) => x == 0);
          canvas.add([
            makeRect({
              'fill': 'red',
              'width': 20,
              'height': 20,
              'top': 10,
              'left': 10,
            }),
          ]);
          expect(hasOpaquePixels(), isTrue, reason: 'control');
          canvas.disposed = true;
          expect(hasOpaquePixels(), isTrue, reason: 'should render canvas');
          canvas.destroyed = true;
          expect(isFullyTransparent(), isTrue,
              reason: 'should have disabled canvas rendering');
          canvas.destroyed = false;
          expect(await canvas.dispose(), isTrue, reason: 'dispose');
        });

        test('dispose edge case: during animation', () {
          final completer = Completer<void>();
          final canvas = CanvasClass(null, {'renderOnAddRemove': false});
          var called = 0;
          void animate() {
            util.animate({
              'onChange': ([_, __, ___]) {
                if (called == 1) {
                  canvas.dispose().then((_) {
                    runningAnimations.cancelAll();
                    completer.complete();
                  });
                  expect(canvas.disposed, isTrue,
                      reason: 'should flag `disposed`');
                }
                called++;
                if (canvas is Canvas) {
                  canvas.contextTopDirty = true;
                }
                canvas.hasLostContext = true;
                canvas.renderAll();
              },
              'onComplete': ([_, __, ___]) {
                animate();
              },
            });
          }

          animate();
          return completer.future;
        });

        test('disposing during animation should cancel it by target', () {
          final completer = Completer<void>();
          final canvas = CanvasClass(null, {'renderOnAddRemove': false});
          var called = 0;
          void animate() {
            util.animate({
              'target': canvas,
              'onChange': ([_, __, ___]) {
                if (called == 1) {
                  expect(runningAnimations[0].target, same(canvas),
                      reason: 'should register the animation by target');
                  canvas.dispose().then((_) {
                    expect(runningAnimations, isEmpty,
                        reason: 'should cancel the animation');
                    completer.complete();
                  });
                  expect(canvas.disposed, isTrue,
                      reason: 'should flag `disposed`');
                }
                called++;
                if (canvas is Canvas) {
                  canvas.contextTopDirty = true;
                }
                canvas.hasLostContext = true;
                canvas.renderAll();
              },
              'onComplete': ([_, __, ___]) {
                animate();
              },
            });
          }

          animate();
          return completer.future;
        });

        if (isCanvas) {
          test('dispose: clear refs sync for Canvas', () {
            final el = getFabricDocument().createElement('canvas')
                as web.HTMLCanvasElement;
            final parentEl = getFabricDocument().createElement('div');

            el.width = 200;
            el.height = 200;
            parentEl.className = 'rootNode';
            parentEl.appendChild(el);

            config.configure({'devicePixelRatio': 1.25});

            expect(parentEl.firstChild, same(el),
                reason: 'canvas should be appended at parentEl');
            expect(parentEl.childNodes.length, 1,
                reason: 'parentEl has 1 child only');

            el.style.position = 'relative';
            final elStyle = el.style.cssText;
            expect(elStyle, 'position: relative;',
                reason: 'el style should not be empty');

            final canvas = Canvas(el, {
              'enableRetinaScaling': true,
              'renderOnAddRemove': false,
            });
            final upperCanvasEl = canvas.upperCanvasEl,
                lowerCanvasEl = canvas.lowerCanvasEl,
                wrapperEl = canvas.wrapperEl;
            final activeSel = ActiveSelection();

            expect(parentEl.childNodes.length, 1,
                reason: 'parentEl has still 1 child only');
            expect(wrapperEl.childNodes.length, 2,
                reason: 'wrapper should have 2 children');
            expect(wrapperEl.tagName, 'DIV',
                reason: 'We wrapped canvas with DIV');
            expect(wrapperEl.className, canvas.containerClass,
                reason: 'DIV class should be set');
            expect(wrapperEl.childNodes.item(0), same(lowerCanvasEl),
                reason: 'First child should be lowerCanvas');
            expect(wrapperEl.childNodes.item(1), same(upperCanvasEl),
                reason: 'Second child should be upperCanvas');
            expect(canvas.elements.$originalCanvasStyle, elStyle,
                reason: 'saved original canvas style for disposal');
            expect(activeSel, isA<ActiveSelection>(),
                reason: 'active selection');
            expect(
                el.style.cssText, isNot(canvas.elements.$originalCanvasStyle),
                reason: 'canvas el style has been changed');

            expect(parentEl.childNodes.item(0), same(wrapperEl),
                reason: 'wrapperEl is appended to rootNode');

            expect(parentEl.childNodes.length, 1,
                reason: 'parent div should have 1 child');
            expect(parentEl.firstChild, isNot(same(canvas.getElement())),
                reason: 'canvas should not be parent div firstChild');
            expect(canvas.dispose, isA<Function>());
            expect(canvas.destroy, isA<Function>());

            canvas.add([makeRect(), makeRect(), makeRect()]);
            canvas.item(0)!.animate({'scaleX': 10});
            activeSel.add([canvas.item(1)!]);
            expect(runningAnimations.length, 1,
                reason: 'should have a running animation');

            canvas.dispose();
            expect(parentEl.childNodes.length, 1,
                reason: 'parent has always 1 child');

            expect(parentEl.childNodes.item(0), same(lowerCanvasEl),
                reason: 'canvas should be back to its firstChild place');

            expect(canvas.elements.$originalCanvasStyle, isNull,
                reason: 'removed original canvas style');
            expect(el.style.cssText, elStyle,
                reason: 'restored original canvas style');
            expect(el.width, 200, reason: 'restored width');
            expect(el.height, 200, reason: 'restored height');
          });

          test('dispose: clear refs async for Canvas', () async {
            final el = getFabricDocument().createElement('canvas')
                as web.HTMLCanvasElement;
            final parentEl = getFabricDocument().createElement('div');

            el.width = 200;
            el.height = 200;
            parentEl.className = 'rootNode';
            parentEl.appendChild(el);

            config.configure({'devicePixelRatio': 1.25});

            expect(parentEl.firstChild, same(el),
                reason: 'canvas should be appended at partentEl');
            expect(parentEl.childNodes.length, 1,
                reason: 'parentEl has 1 child only');

            el.style.position = 'relative';
            final elStyle = el.style.cssText;
            expect(elStyle, 'position: relative;',
                reason: 'el style should not be empty');

            final canvas = Canvas(el, {
              'enableRetinaScaling': true,
              'renderOnAddRemove': false,
            });
            final wrapperEl = canvas.wrapperEl,
                lowerCanvasEl = canvas.lowerCanvasEl,
                upperCanvasEl = canvas.upperCanvasEl;
            final activeSel = ActiveSelection();
            canvas.setActiveObject(activeSel);

            expect(parentEl.childNodes.length, 1,
                reason: 'parentEl has still 1 child only');
            expect(wrapperEl.childNodes.length, 2,
                reason: 'wrapper should have 2 children');
            expect(wrapperEl.tagName, 'DIV',
                reason: 'We wrapped canvas with DIV');
            expect(wrapperEl.className, canvas.containerClass,
                reason: 'DIV class should be set');
            expect(wrapperEl.childNodes.item(0), same(lowerCanvasEl),
                reason: 'First child should be lowerCanvas');
            expect(wrapperEl.childNodes.item(1), same(upperCanvasEl),
                reason: 'Second child should be upperCanvas');
            expect(canvas.elements.$originalCanvasStyle, elStyle,
                reason: 'saved original canvas style for disposal');
            expect(identical(canvas.getActiveObject(), activeSel), isTrue,
                reason: 'active selection');
            expect(
                el.style.cssText, isNot(canvas.elements.$originalCanvasStyle),
                reason: 'canvas el style has been changed');

            expect(parentEl.childNodes.item(0), same(wrapperEl),
                reason: 'wrapperEl is appended to rootNode');

            expect(parentEl.childNodes.length, 1,
                reason: 'parent div should have 1 child');
            expect(parentEl.firstChild, isNot(same(canvas.getElement())),
                reason: 'canvas should not be parent div firstChild');
            expect(canvas.dispose, isA<Function>());
            expect(canvas.destroy, isA<Function>());

            canvas.add([makeRect(), makeRect(), makeRect()]);
            canvas.item(0)!.animate({'scaleX': 10});
            activeSel.add([canvas.item(1)!]);
            expect(runningAnimations.length, 1,
                reason: 'should have a running animation');

            await canvas.dispose();
            expect(runningAnimations.length, 0,
                reason: 'dispose should clear running animations');
            expect(canvas.getObjects().length, 0,
                reason: 'dispose should clear canvas');
            expect(canvas.getActiveObject(), isNull,
                reason: 'dispose should dispose active selection');
            expect(activeSel.size(), 0,
                reason: 'dispose should dispose active selection');
            expect(parentEl.childNodes.length, 1,
                reason: 'parent has always 1 child');

            expect(parentEl.childNodes.item(0), same(lowerCanvasEl),
                reason: 'canvas should be back to its firstChild place');

            // PORT NOTE: the Dart getters of the deleted DOM refs are non
            // nullable; the raw (nullable) values are read via getProperty.
            expect(canvas.getProperty('wrapperEl'), isNull,
                reason: 'wrapperEl should be deleted');
            expect(canvas.getProperty('upperCanvasEl'), isNull,
                reason: 'upperCanvas should be deleted');
            expect(canvas.lowerCanvasEl, isNull,
                reason: 'lowerCanvasEl should be deleted');
            expect(canvas.pixelFindCanvasEl, isNull,
                reason: 'pixelFindCanvasEl should be deleted');
            expect(canvas.getProperty('contextTop'), isNull,
                reason: 'contextTop should be deleted');
            expect(canvas.pixelFindContext, isNull,
                reason: 'pixelFindContext should be deleted');
            expect(canvas.elements.$originalCanvasStyle, isNull,
                reason: 'removed original canvas style');
            expect(el.style.cssText, elStyle,
                reason: 'restored original canvas style');
            expect(el.width, 200, reason: 'restored width');
            expect(el.height, 200, reason: 'restored height');
          });
        }
      });
    }

    // the interactivity api needs a real browser
    group('disposing from a pointer event handler', () {
      Canvas createCanvas() {
        final el = getFabricDocument().createElement('canvas')
            as web.HTMLCanvasElement;
        getFabricDocument().body!.appendChild(el);
        addTearDown(() => el.remove());
        return Canvas(el, {'width': 200, 'height': 200});
      }

      // a handler that throws on a disposed canvas throws out of the event
      // dispatch, so it surfaces as an uncaught error and not as a rejection
      List<Object?> trackUncaughtErrors() {
        final errors = <Object?>[];
        final fabricWindow = getFabricWindow();
        final onError = ((web.Event e) => errors.add(e)).toJS;
        fabricWindow.addEventListener('error', onError);
        addTearDown(() => fabricWindow.removeEventListener('error', onError));
        return errors;
      }

      /// TS `userEvent.pointer({ keys: '[MouseLeft]', target })`: press and
      /// release the left button over the target.
      void clickLeft(web.HTMLElement target) {
        final rect = target.getBoundingClientRect();
        final x = rect.left + rect.width / 2, y = rect.top + rect.height / 2;
        for (final type in [
          'pointerdown',
          'mousedown',
          'pointerup',
          'mouseup'
        ]) {
          final init = web.PointerEventInit(
            clientX: x.round(),
            clientY: y.round(),
            button: 0,
            buttons: type.endsWith('down') ? 1 : 0,
            bubbles: true,
            cancelable: true,
            pointerType: 'mouse',
            isPrimary: true,
          );
          target.dispatchEvent(type.startsWith('pointer')
              ? web.PointerEvent(type, init)
              : web.MouseEvent(type, init));
        }
      }

      test(
          'does not read torn down DOM when a `mouse:down` subscriber disposes the canvas',
          () async {
        final canvas = createCanvas();
        final onError = trackUncaughtErrors();
        canvas.on('mouse:down', (_) => canvas.dispose());

        clickLeft(canvas.upperCanvasEl);
        await Future<void>.delayed(Duration.zero);

        expect(canvas.destroyed, isTrue,
            reason: 'should have destroyed the canvas');
        expect(onError, isEmpty, reason: 'should not have thrown');
      });

      test(
          'does not read torn down DOM when a `mouse:up` subscriber disposes the canvas',
          () async {
        final canvas = createCanvas();
        final onError = trackUncaughtErrors();
        canvas.on('mouse:up', (_) => canvas.dispose());

        clickLeft(canvas.upperCanvasEl);
        await Future<void>.delayed(Duration.zero);

        expect(canvas.destroyed, isTrue,
            reason: 'should have destroyed the canvas');
        expect(onError, isEmpty, reason: 'should not have thrown');
      });

      test(
          'does not read torn down DOM when a `mouse:down` subscriber disposes the canvas on touch start',
          () {
        final canvas = createCanvas();
        final onError = trackUncaughtErrors();
        final touch = web.Touch(web.TouchInit(
          identifier: 1,
          target: canvas.upperCanvasEl,
          clientX: 10,
          clientY: 10,
        ));
        canvas.on('mouse:down', (_) => canvas.dispose());

        canvas.upperCanvasEl.dispatchEvent(
          web.TouchEvent(
            'touchstart',
            web.TouchEventInit(
              touches: [touch].toJS,
              changedTouches: [touch].toJS,
              bubbles: true,
              cancelable: true,
            ),
          ),
        );

        expect(canvas.destroyed, isTrue,
            reason: 'should have destroyed the canvas');
        expect(onError, isEmpty, reason: 'should not have thrown');
      });
    });
  });
}
