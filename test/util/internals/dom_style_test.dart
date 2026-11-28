// Port of fabric.js `src/util/internals/dom_style.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/env/index.dart';
import 'package:fabric_dart/src/util/internals/dom_style.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

/// Running this test in browser mode since jsdom doesn't implement `cssText` properly
void main() {
  group('dom_style', () {
    group('setStyle', () {
      test('applies styles to DOM elements from strings and objects', () {
        final el = getFabricDocument().createElement('div') as web.HTMLElement;
        setStyle(el, {'color': 'yellow', 'width': '45px'});
        expect(el.style.color, 'yellow');
        expect(el.style.width, '45px');
      });
    });
  });
}
