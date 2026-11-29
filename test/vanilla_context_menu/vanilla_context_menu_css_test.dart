@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/vanilla_context_menu.dart';
import 'package:fabric_dart/vanilla_context_menu_css.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

final String _menuSelector = '.${style['context-menu']}';

Future<String> _fetchText(String url) async {
  final response = await web.window.fetch(url.toJS).toDart;
  expect(response.ok, isTrue, reason: 'GET $url -> ${response.status}');
  return (await response.text().toDart).toDart;
}

web.MouseEvent _contextMenuAt(web.Element target, int x, int y) {
  final event = web.MouseEvent(
      'contextmenu',
      web.MouseEventInit(
          bubbles: true, cancelable: true, clientX: x, clientY: y, button: 2));
  target.dispatchEvent(event);
  return event;
}

void _click(web.Element target) {
  target.dispatchEvent(web.MouseEvent(
      'click', web.MouseEventInit(bubbles: true, cancelable: true)));
}

web.HTMLElement? _menu() =>
    web.document.querySelector(_menuSelector) as web.HTMLElement?;

String _js(num v) =>
    v == v.truncateToDouble() ? v.toInt().toString() : v.toString();

void main() {
  group('injectVanillaContextMenuCss', () {
    test('the const is identical to lib/css/vanilla_context_menu.css',
        () async {
      final file = await _fetchText(Uri.base
          .resolve('../../packages/fabric_dart/css/vanilla_context_menu.css')
          .toString());
      expect(vanillaContextMenuCss, file.replaceAll('\r\n', '\n'));
    });

    test('injects one <style id> with nonce, idempotent', () {
      expect(web.document.getElementById(vanillaContextMenuCssStyleId), isNull);
      injectVanillaContextMenuCss(nonce: 'abc123');
      injectVanillaContextMenuCss();
      injectVanillaContextMenuCss(nonce: 'other');
      final styles =
          web.document.querySelectorAll('style#$vanillaContextMenuCssStyleId');
      expect(styles.length, 1);
      final el = styles.item(0)! as web.HTMLStyleElement;
      expect(el.parentNode, web.document.head);
      expect(el.getAttribute('nonce'), 'abc123');
      expect(el.textContent, vanillaContextMenuCss);
    });
  });

  group('with the CSS', () {
    late web.HTMLElement scope;
    late VanillaContextMenu menu;

    setUpAll(injectVanillaContextMenuCss);

    setUp(() {
      scope = web.document.createElement('div') as web.HTMLElement;
      scope.style.cssText =
          'position:fixed;left:50px;top:40px;width:400px;height:300px;';
      web.document.body!.append(scope);
      menu = VanillaContextMenu(ConfigurableOptions(scope: scope, menuItems: [
        MenuOption(label: 'one', callback: (_) {}),
        MenuItem.hr,
        MenuOption(
            label: 'more',
            preventCloseOnClick: true,
            nestedMenu: [MenuOption(label: 'n1'), MenuOption(label: 'n2')]),
      ]));
    });

    tearDown(() {
      menu.off();
      final all = web.document.querySelectorAll(_menuSelector);
      for (var i = 0; i < all.length; i++) {
        (all.item(i)! as web.Element).remove();
      }
      scope.remove();
    });

    test('styles apply: fixed, 150px wide, scale(0) then visible', () async {
      _contextMenuAt(scope, 100, 80);
      final el = _menu()!;
      final computed = web.window.getComputedStyle(el);
      expect(computed.position, 'fixed');
      expect(el.clientWidth, 150);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(el.classList.contains(style['visible']!), isTrue);
    });

    test('opens at the mouse position when it fits the scope', () {
      _contextMenuAt(scope, 100, 80);
      final el = _menu()!;
      expect(el.style.left, '100px');
      expect(el.style.top, '80px');
      expect(el.style.transformOrigin, 'left top');
    });

    test('is moved inside the scope near the right / bottom edges', () {
      // scope: x 50..450, y 40..340
      _contextMenuAt(scope, 440, 330);
      final el = _menu()!;
      final r = scope.getBoundingClientRect();
      expect(el.style.left,
          '${_js(r.left + scope.clientWidth - el.clientWidth)}px');
      expect(el.style.top,
          '${_js(r.top + scope.clientHeight - el.clientHeight)}px');
      expect(el.style.transformOrigin, 'right bottom');

      _contextMenuAt(scope, 440, 60);
      expect(_menu()!.style.transformOrigin, 'right top');
      expect(_menu()!.style.top, '60px');
    });

    test('normalizePozition', () {
      final el = web.document.createElement('div') as web.HTMLElement;
      el.style.cssText = 'position:fixed;width:150px;height:100px;';
      web.document.body!.append(el);
      var p = normalizePozition((x: 60.0, y: 50.0), el, scope);
      expect([p.normalizedX, p.normalizedY], [60, 50]);
      p = normalizePozition((x: 400.0, y: 300.0), el, scope);
      expect([p.normalizedX, p.normalizedY], [50 + 400 - 150, 40 + 300 - 100]);
      el.remove();
    });

    test('nested menu is placed next to its option (shifted by its width)', () {
      _contextMenuAt(scope, 100, 80);
      final more = _menu()!.children.item(2)! as web.HTMLElement;
      _click(more);
      final nested =
          web.document.querySelector('$_menuSelector.nested-context-menu')!
              as web.HTMLElement;
      final rect = more.getBoundingClientRect();
      expect(nested.style.top, '${_js(rect.y)}px');
      expect(nested.style.left, '${_js(rect.x + nested.clientWidth)}px');
      expect(nested.style.transformOrigin, 'left top');
      expect(nested.clientWidth, 150);
    });
  });
}
