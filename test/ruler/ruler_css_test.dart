@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/ruler.dart';
import 'package:fabric_dart/ruler_css.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

web.HTMLElement _createContainer() {
  final container = web.document.createElement('div') as web.HTMLElement;
  container.id = 'stage';
  container.style.cssText =
      'position:fixed;left:30px;top:20px;width:500px;height:400px;';
  web.document.body!.append(container);
  return container;
}

void _mouse(web.EventTarget target, String type, {int x = 0, int y = 0}) {
  target.dispatchEvent(web.MouseEvent(
      type,
      web.MouseEventInit(
          bubbles: true, cancelable: true, clientX: x, clientY: y)));
}

Future<String> _fetchText(String url) async {
  final response = await web.window.fetch(url.toJS).toDart;
  expect(response.ok, isTrue, reason: 'GET $url -> ${response.status}');
  return (await response.text().toDart).toDart;
}

void main() {
  group('injectRulerCss', () {
    test('the const is identical to lib/css/ruler.css', () async {
      final file = await _fetchText(Uri.base
          .resolve('../../packages/fabric_dart/css/ruler.css')
          .toString());
      expect(rulerCss, file.replaceAll('\r\n', '\n'));
    });

    test('injects one <style id> with nonce, idempotent', () {
      expect(web.document.getElementById(rulerCssStyleId), isNull);
      injectRulerCss(nonce: 'n0nce');
      injectRulerCss();
      final styles = web.document.querySelectorAll('style#$rulerCssStyleId');
      expect(styles.length, 1);
      final el = styles.item(0)! as web.HTMLStyleElement;
      expect(el.parentNode, web.document.head);
      expect(el.getAttribute('nonce'), 'n0nce');
      expect(el.textContent, rulerCss);
    });
  });

  // The drag geometry relies on the rul_* rules (absolute guides spanning the
  // wrapper), as in an application that styles the rulers.
  group('with ruler.css', () {
    setUpAll(injectRulerCss);
    late web.HTMLElement container;
    late Ruler ruler;

    Ruler create({
      num rulerHeight = 15,
      List<String>? sides,
      List<String>? cornerSides,
      bool enableMouseTracking = true,
      bool enableToolTip = true,
    }) =>
        ruler = Ruler(RulerOptions(
          container: container,
          rulerHeight: rulerHeight,
          fontFamily: 'arial',
          fontSize: '7px',
          strokeStyle: 'black',
          lineWidth: 1,
          sides: sides,
          cornerSides: cornerSides,
          enableMouseTracking: enableMouseTracking,
          enableToolTip: enableToolTip,
        ));

    web.HTMLCanvasElement rulerCanvas(String side) =>
        container.querySelector('.rul_align_$side')! as web.HTMLCanvasElement;

    setUp(() {
      container = _createContainer();
    });

    tearDown(() {
      container.remove();
    });

    test('dragging a horizontal guide out of the top ruler', () {
      create();
      _mouse(rulerCanvas('top'), 'mousedown', x: 200, y: 25);
      final guide = container.querySelector('.rul_line')! as web.HTMLElement;
      expect(guide.className,
          ' rul_line rul_lineHor rul_line_dragged rul_tooltip');
      expect(guide.title, 'Double click to delete');
      expect(guide.style.top, '5px'); // 25 - 20
      expect(container.style.cursor, 'ns-resize');
      expect(ruler.api.guideLines, hasLength(1));
      expect(ruler.api.guideLines.single.dimension, Ruler.HORIZONTAL);

      // first move below the ruler assigns the guide
      _mouse(web.document, 'mousemove', x: 200, y: 140);
      expect(guide.style.top, '120px'); // 140 - (25 - 5)
      expect(guide.dataset['tip'], 'Y: 104 px'); // 120 - 15 - 1
      expect(ruler.api.guideLines.single.assigned(), isTrue);

      _mouse(container, 'mouseup');
      expect(guide.classList.contains('rul_line_dragged'), isFalse);
      expect(guide.classList.contains('rul_tooltip'), isFalse);
      expect(container.style.cursor, '');

      // no longer dragging
      _mouse(web.document, 'mousemove', x: 200, y: 300);
      expect(guide.style.top, '120px');

      final guides = ruler.api.getGuides();
      expect(guides, hasLength(1));
      expect(guides.single.dimension, Ruler.HORIZONTAL);
      expect(guides.single.posY, 105); // 120 - 0 - 15
      // move() also writes `left` (clamped to 0): (0 - 0 - 15) * 1
      expect(guides.single.posX, -15);
    });

    test(
        'dragging a vertical guide and dropping it back on the ruler removes it',
        () {
      create(enableToolTip: false);
      _mouse(rulerCanvas('left'), 'mousedown', x: 40, y: 200);
      final guide = container.querySelector('.rul_lineVer')! as web.HTMLElement;
      expect(guide.style.left, '10px'); // 40 - 30
      expect(guide.classList.contains('rul_tooltip'), isFalse);
      expect(container.style.cursor, 'ew-resize');

      _mouse(web.document, 'mousemove', x: 150, y: 200);
      expect(guide.style.left, '120px'); // 150 - (40 - 10)
      expect(guide.dataset['tip'], 'X: 104 px');
      expect(ruler.api.getGuides().single.posX, 105);

      // back over the ruler: destroyed
      _mouse(web.document, 'mousemove', x: 35, y: 200);
      expect(guide.parentNode, isNull);
      expect(ruler.api.getGuides(), isEmpty);
    });

    test('a guide can be dragged again and deleted with a double click', () {
      create();
      ruler.api.setGuides(
          [const RulerGuide(posX: 0, posY: 100, dimension: Ruler.HORIZONTAL)]);
      final guide = container.querySelector('.rul_line')! as web.HTMLElement;
      expect(guide.style.top, '115px');
      expect(guide.classList.contains('rul_line_dragged'), isFalse);

      _mouse(guide, 'mousedown', x: 100, y: 135);
      expect(guide.classList.contains('rul_line_dragged'), isTrue);
      _mouse(web.document, 'mousemove', x: 100, y: 175);
      expect(guide.style.top, '155px');
      _mouse(guide, 'mouseup');
      expect(guide.classList.contains('rul_line_dragged'), isFalse);

      guide.dispatchEvent(
          web.MouseEvent('dblclick', web.MouseEventInit(bubbles: true)));
      expect(guide.parentNode, isNull);
    });
  });
}
