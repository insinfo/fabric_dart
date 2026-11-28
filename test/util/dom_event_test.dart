// Port of fabric.js `src/util/dom_event.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/util/dom_event.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

void main() {
  group('dom_event', () {
    group('isTouchEvent', () {
      test('identifies touch events correctly', () {
        // PORT NOTE: the TS test casts plain objects (`{ type }`,
        // `{ pointerType }`) to events; Dart needs real DOM events.
        expect(isTouchEvent(web.Event('touchstart')), isTrue);
        expect(isTouchEvent(web.Event('touchend')), isTrue);
        expect(isTouchEvent(web.Event('touchmove')), isTrue);
        expect(
            isTouchEvent(web.PointerEvent(
                'pointerdown', web.PointerEventInit(pointerType: 'touch'))),
            isTrue);
        expect(isTouchEvent(web.Event('mousedown')), isFalse);
        expect(
            isTouchEvent(web.PointerEvent(
                'pointerdown', web.PointerEventInit(pointerType: 'mouse'))),
            isFalse);
      });
    });
  });
}
