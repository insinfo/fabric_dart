// Port of fabric.js `src/canvas/DOMManagers/util.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/src/canvas/dom_managers/util.dart';
import 'package:fabric_dart/src/constants.dart';
import 'package:fabric_dart/src/env/index.dart';
import 'package:fabric_dart/src/typedefs.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

void main() {
  group('DOMManagers utils', () {
    group('makeElementUnselectable', () {
      test('makes element not selectable', () {
        final el =
            getFabricDocument().createElement('p') as web.HTMLParagraphElement;
        el.appendChild(getFabricDocument().createTextNode('foo'));
        final returnedEl = makeElementUnselectable(el);
        expect(identical(returnedEl, el), isTrue);
        expect(el.style.getPropertyValue('user-select'), NONE);
      });

      test('replace onselectstart if exists', () {
        final el =
            getFabricDocument().createElement('p') as web.HTMLParagraphElement;
        el.appendChild(getFabricDocument().createTextNode('foo'));
        el.onselectstart = ((web.Event _) => 'fail'.toJS).toJS;
        expect(
          (el.onselectstart!.callAsFunction(null, web.Event('selectstart'))
                  as JSString)
              .toDart,
          'fail',
        );
        makeElementUnselectable(el);
        final handler = el.onselectstart;
        expect(handler, isNotNull);
        final result = handler!.callAsFunction(null, web.Event('selectstart'));
        expect((result as JSBoolean).toDart, isFalse);
      });
    });

    // Extra checks written during the port phase (not in the TS spec).
    test('setCSSDimensions skips falsy values and adds px to numbers', () {
      final el = getFabricDocument().createElement('div') as web.HTMLDivElement;
      setCSSDimensions(el, CSSDimensions(width: 100, height: '50%'));
      expect(el.style.width, '100px');
      expect(el.style.height, '50%');
      setCSSDimensions(el, CSSDimensions(width: 0, height: ''));
      expect(el.style.width, '100px');
      expect(el.style.height, '50%');
    });

    test('setCanvasDimensions applies retina scaling to attributes', () {
      final el =
          getFabricDocument().createElement('canvas') as web.HTMLCanvasElement;
      final ctx = el.getContext('2d') as web.CanvasRenderingContext2D;
      setCanvasDimensions(el, ctx, TSize(width: 100, height: 50), 2);
      expect(el.getAttribute('width'), '200');
      expect(el.getAttribute('height'), '100');
      setCanvasDimensions(el, ctx, TSize(width: 30, height: 20));
      expect(el.width, 30);
      expect(el.height, 20);
    });

    test('getElementOffset of a detached element', () {
      final el = getFabricDocument().createElement('div') as web.HTMLDivElement;
      final offset = getElementOffset(el);
      expect(offset.left, 0);
      expect(offset.top, 0);
    });
  });
}
