@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/vanilla_context_menu.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

// This file never imports vanilla_context_menu_css.dart: the menu must work
// without any stylesheet (and must not inject one).

final String _menuSelector = '.${style['context-menu']}';

web.HTMLElement _createScope() {
  final scope = web.document.createElement('div') as web.HTMLElement;
  scope.style.cssText =
      'position:fixed;left:50px;top:40px;width:400px;height:300px;';
  web.document.body!.append(scope);
  return scope;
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

List<web.Element> _all(String selector) {
  final list = web.document.querySelectorAll(selector);
  return [for (var i = 0; i < list.length; i++) list.item(i)! as web.Element];
}

Future<void> _nextTick() =>
    Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  late web.HTMLElement scope;
  final menus = <VanillaContextMenu>[];

  VanillaContextMenu create(ConfigurableOptions options) {
    final menu = VanillaContextMenu(options);
    menus.add(menu);
    return menu;
  }

  setUp(() {
    scope = _createScope();
  });

  tearDown(() {
    for (final m in menus) {
      m.off();
    }
    menus.clear();
    for (final el in _all(_menuSelector)) {
      el.remove();
    }
    scope.remove();
  });

  test('injects no <style> (CSS is opt-in in the port)', () {
    final stylesBefore = web.document.querySelectorAll('style').length;
    create(ConfigurableOptions(
        scope: scope, menuItems: [MenuOption(label: 'A', callback: (_) {})]));
    _contextMenuAt(scope, 100, 100);
    expect(web.document.querySelectorAll('style').length, stylesBefore);
    expect(_menu(), isNotNull);
  });

  test('opens on contextmenu of the scope and renders the items', () async {
    create(ConfigurableOptions(scope: scope, menuItems: [
      MenuOption(label: 'Copy', callback: (_) {}),
      MenuItem.hr,
      MenuOption(label: 'Paste', callback: (_) {}),
      MenuOption(label: '<b>Cut</b>', iconClass: 'fa fa-scissors'),
    ]));
    expect(_menu(), isNull);

    final event = _contextMenuAt(scope, 120, 90);
    expect(event.defaultPrevented, isTrue);

    final menu = _menu()!;
    expect(menu.parentElement, web.document.body);
    expect(menu.children.length, 4);
    expect(menu.children.item(1)!.tagName, 'HR');
    expect(menu.children.item(0)!.id, startsWith('context-menu-item-'));
    expect(menu.children.item(0)!.querySelector('span')!.textContent, 'Copy');
    // label is escaped
    final cut = menu.children.item(3)!;
    expect(cut.querySelector('b'), isNull);
    expect(cut.textContent!.trim(), '<b>Cut</b>');
    // icon
    final icon = cut.querySelector('.${style['menu-item-icon']} i')!;
    expect(icon.className, 'fa fa-scissors');

    // default options
    expect(menu.style.transitionDuration, '200ms');
    expect(
        menu.classList.contains(style['context-menu--black-theme']!), isTrue);

    // the visible class is added asynchronously (transition)
    expect(menu.classList.contains(style['visible']!), isFalse);
    await _nextTick();
    expect(menu.classList.contains(style['visible']!), isTrue);
  });

  test('ids are Date.now() + index of the options (hr skipped)', () {
    final a = MenuOption(label: 'a');
    final b = MenuOption(label: 'b');
    create(ConfigurableOptions(scope: scope, menuItems: [a, MenuItem.hr, b]));
    expect(b.$id! - a.$id!, 1);
    _contextMenuAt(scope, 100, 100);
    expect(
        web.document.getElementById('context-menu-item-${b.$id}'), isNotNull);
  });

  test('theme, customThemeClass, customClass and transitionDuration', () {
    final m = create(ConfigurableOptions(
      scope: scope,
      menuItems: [MenuOption(label: 'a')],
      theme: Theme.white,
      customClass: 'my-menu',
      transitionDuration: 50,
    ));
    _contextMenuAt(scope, 100, 100);
    var menu = _menu()!;
    expect(
        menu.classList.contains(style['context-menu--white-theme']!), isTrue);
    expect(menu.classList.contains('my-menu'), isTrue);
    expect(menu.style.transitionDuration, '50ms');

    m.updateOptions(ConfigurableOptions(
        scope: scope,
        menuItems: [MenuOption(label: 'b')],
        customThemeClass: 'my-theme'));
    _contextMenuAt(scope, 100, 100);
    menu = _menu()!;
    expect(_all(_menuSelector), hasLength(1));
    expect(menu.textContent!.trim(), 'b');
    expect(menu.classList.contains('my-theme'), isTrue);
    expect(
        menu.classList.contains(style['context-menu--white-theme']!), isFalse);
    // defaults are re-applied by updateOptions, customClass is kept
    expect(m.options.theme, Theme.black);
    expect(m.options.transitionDuration, 200);
    expect(m.options.customClass, 'my-menu');
    expect(m.options.transformOrigin, ['top', 'left']);
  });

  test('a new contextmenu replaces the open menu', () {
    create(
        ConfigurableOptions(scope: scope, menuItems: [MenuOption(label: 'a')]));
    _contextMenuAt(scope, 100, 100);
    _contextMenuAt(scope, 150, 120);
    expect(_all(_menuSelector), hasLength(1));
  });

  test('contextmenu outside of the scope does not open the menu', () {
    create(
        ConfigurableOptions(scope: scope, menuItems: [MenuOption(label: 'a')]));
    _contextMenuAt(web.document.body!, 10, 10);
    expect(_menu(), isNull);
  });

  test(
      'clicking an item calls its callback with the contextmenu event and '
      'closes the menu', () {
    web.MouseEvent? received;
    create(ConfigurableOptions(scope: scope, menuItems: [
      MenuOption(label: 'a', callback: (ev) => received = ev),
    ]));
    _contextMenuAt(scope, 130, 110);
    _click(_menu()!.children.item(0)!);
    expect(received, isNotNull);
    expect(received!.type, 'contextmenu');
    expect(received!.clientX, 130);
    expect(received!.clientY, 110);
    expect(_menu(), isNull);
  });

  test('preventCloseOnClick (item and global)', () {
    var calls = 0;
    final m = create(ConfigurableOptions(scope: scope, menuItems: [
      MenuOption(
          label: 'a', callback: (_) => calls++, preventCloseOnClick: true),
      MenuOption(label: 'b', callback: (_) => calls++),
    ]));
    _contextMenuAt(scope, 100, 100);
    _click(_menu()!.children.item(0)!);
    expect(calls, 1);
    expect(_menu(), isNotNull);
    _click(_menu()!.children.item(1)!);
    expect(calls, 2);
    expect(_menu(), isNull);

    m.updateOptions(ConfigurableOptions(
        scope: scope,
        preventCloseOnClick: true,
        menuItems: [
          MenuOption(label: 'c', callback: (_) => calls++),
          MenuOption(
              label: 'd', callback: (_) => calls++, preventCloseOnClick: false),
        ]));
    _contextMenuAt(scope, 100, 100);
    _click(_menu()!.children.item(0)!);
    expect(_menu(), isNotNull);
    _click(_menu()!.children.item(1)!);
    expect(_menu(), isNull);
    expect(calls, 4);
  });

  test('a click outside closes the menu, a click inside does not', () {
    create(ConfigurableOptions(scope: scope, menuItems: [
      MenuOption(label: 'no callback'),
      MenuItem.hr,
    ]));
    _contextMenuAt(scope, 100, 100);
    _click(_menu()!.children.item(1)!); // hr
    _click(_menu()!.children.item(0)!); // item without callback
    expect(_menu(), isNotNull);
    _click(web.document.body!);
    expect(_menu(), isNull);
  });

  test('the menu prevents the native context menu on itself', () {
    create(
        ConfigurableOptions(scope: scope, menuItems: [MenuOption(label: 'a')]));
    _contextMenuAt(scope, 100, 100);
    final menu = _menu()!;
    final ev = web.MouseEvent(
        'contextmenu', web.MouseEventInit(bubbles: false, cancelable: true));
    menu.dispatchEvent(ev);
    expect(ev.defaultPrevented, isTrue);
  });

  test('nested menu opens next to its option and closes everything on click',
      () async {
    final calls = <String>[];
    create(ConfigurableOptions(scope: scope, menuItems: [
      MenuOption(label: 'first', callback: (_) => calls.add('first')),
      MenuOption(
        label: 'more',
        preventCloseOnClick: true,
        callback: (_) => calls.add('more'),
        nestedMenu: [
          MenuOption(label: 'n1', callback: (ev) => calls.add('n1:${ev.type}')),
          MenuItem.hr,
          MenuOption(label: 'n2', callback: (_) => calls.add('n2')),
        ],
      ),
    ]));
    _contextMenuAt(scope, 100, 100);
    final root = _menu()!;
    final more = root.children.item(1)! as web.HTMLElement;
    expect(
        more.querySelector('.${style['nested-menu-arrow']}')!.textContent, '›');

    _click(more);
    expect(calls, ['more']);
    final nested =
        web.document.querySelector('$_menuSelector.nested-context-menu')!
            as web.HTMLElement;
    expect(nested.children.length, 3);
    expect(nested.style.transitionDuration, '200ms');
    expect(_menu(), root); // root still open (and first in the document)

    await _nextTick();
    expect(nested.classList.contains(style['visible']!), isTrue);

    // clicking again replaces the nested menu
    _click(more);
    expect(_all('$_menuSelector.nested-context-menu'), hasLength(1));

    _click(web.document
        .querySelector('$_menuSelector.nested-context-menu')!
        .children
        .item(0)!);
    expect(calls.last, 'n1:contextmenu');
    expect(_all(_menuSelector), isEmpty);
  });

  test('closing the root menu closes the nested menus', () {
    create(ConfigurableOptions(scope: scope, menuItems: [
      MenuOption(
          label: 'more',
          preventCloseOnClick: true,
          nestedMenu: [MenuOption(label: 'n1')]),
    ]));
    _contextMenuAt(scope, 100, 100);
    _click(_menu()!.children.item(0)!);
    expect(_all(_menuSelector), hasLength(2));
    _click(web.document.body!);
    expect(_all(_menuSelector), isEmpty);
  });

  test('off() removes the listeners', () {
    final m = create(
        ConfigurableOptions(scope: scope, menuItems: [MenuOption(label: 'a')]));
    expect((scope as JSObject)['oncontextmenu'], isNotNull);
    _contextMenuAt(scope, 100, 100);
    m.off();
    expect((scope as JSObject)['oncontextmenu'], isNull);
    _click(web.document.body!); // no longer closes it
    expect(_menu(), isNotNull);
    _menu()!.remove();
    _contextMenuAt(scope, 100, 100);
    expect(_menu(), isNull);
  });

  test('iconHTML is sanitized (DOMPurify)', () {
    final item = MenuOption(
        label: 'face',
        iconHTML: '<span class="material-icons">face</span>'
            '<img src="x" onerror="alert(1)"><script>alert(2)</script>');
    create(ConfigurableOptions(scope: scope, menuItems: [item]));
    expect(
        item.iconHTML, '<span class="material-icons">face</span><img src="x">');
    _contextMenuAt(scope, 100, 100);
    final icon = _menu()!.querySelector('.${style['menu-item-icon']}')!;
    expect(icon.querySelector('.material-icons')!.textContent, 'face');
    expect(icon.querySelector('script'), isNull);
    expect(icon.querySelector('img')!.hasAttribute('onerror'), isFalse);
  });

  group('DOMPurify.sanitize (default config)', () {
    test('plain text and empty input', () {
      expect(DOMPurify.sanitize('hello'), 'hello');
      expect(DOMPurify.sanitize(''), '');
    });

    test('removes scripts and event handlers, keeps safe markup', () {
      expect(DOMPurify.sanitize('<b onclick="x()">b</b><script>x()</script>'),
          '<b>b</b>');
      expect(
          DOMPurify.sanitize(
              '<i class="fa fa-x" data-id="1" aria-label="y"></i>'),
          '<i aria-label="y" data-id="1" class="fa fa-x"></i>');
    });

    test('unsafe URIs are removed, safe ones kept', () {
      expect(DOMPurify.sanitize('<a href="javascript:alert(1)">x</a>'),
          '<a>x</a>');
      expect(DOMPurify.sanitize('<a href="https://example.com">x</a>'),
          '<a href="https://example.com">x</a>');
      expect(DOMPurify.sanitize('<img src="data:image/png;base64,AAAA">'),
          '<img src="data:image/png;base64,AAAA">');
      expect(
          DOMPurify.sanitize('<a href="data:text/html,x">x</a>'), '<a>x</a>');
    });

    test('unknown elements keep their content, forbidden contents do not', () {
      expect(DOMPurify.sanitize('<foo><b>x</b></foo>'), '<b>x</b>');
      expect(DOMPurify.sanitize('<iframe src="x"></iframe>ok'), 'ok');
      expect(DOMPurify.sanitize('<style>*{}</style>ok'), 'ok');
    });

    test('svg icons are kept, svg scripts and foreignObject removed', () {
      expect(
          DOMPurify.sanitize(
              '<svg viewBox="0 0 10 10"><path d="M0 0L10 10"></path></svg>'),
          '<svg viewBox="0 0 10 10"><path d="M0 0L10 10"></path></svg>');
      expect(
          DOMPurify.sanitize(
              '<svg><script>alert(1)</script><foreignObject><b>x</b></foreignObject></svg>'),
          '<svg></svg>');
    });

    test('DOM clobbering ids are removed', () {
      expect(DOMPurify.sanitize('<img id="cookie"><img name="body">'),
          '<img><img>');
      expect(DOMPurify.sanitize('<span id="my-icon"></span>'),
          '<span id="my-icon"></span>');
    });
  });
}
