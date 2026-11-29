// VM side of the e2e interaction harness: a thin Playwright-like layer over a
// puppeteer page, so the spec bodies can be ported almost line by line
// (`page.mouse.move(x, y, steps: 20)`, `page.keyboard.press('Control+KeyC')`,
// `page.locator('canvas').nth(1).click(position: ...)`).
//
// Semantics follow Playwright (not puppeteer) where they differ:
// * `keyboard.press('A+B')` presses the modifiers in order and releases them
//   in reverse; no text is sent while Control/Alt/Meta is held.
// * `mouse.dblclick` = move, down/up (clickCount 1), down/up (clickCount 2).
// * `locator.click/hover` scroll the element into view, and `position` is
//   relative to the top-left corner of the element (default: its center).
@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:puppeteer/protocol/input.dart' as pp_input;
import 'package:puppeteer/puppeteer.dart' as pp;
// not exported by package:puppeteer, only used as types
import 'package:puppeteer/src/page/keyboard.dart' as pp_keyboard;
import 'package:puppeteer/src/page/mouse.dart' as pp_mouse;
import 'package:test/test.dart';

/// Playwright `{x, y}` point (also what the browser bridge returns).
typedef XY = math.Point<num>;

/// Reads a `{x, y}` JSON value.
math.Point<double> pointFromJson(Object? json) {
  final map = json as Map;
  return math.Point((map['x'] as num).toDouble(), (map['y'] as num).toDouble());
}

/// `{x, y}` JSON value of a point.
Map<String, num> pointToJson(XY point) => {'x': point.x, 'y': point.y};

/// Playwright `boundingBox()` result.
class BoundingBox {
  BoundingBox(this.x, this.y, this.width, this.height);
  final double x;
  final double y;
  final double width;
  final double height;

  @override
  String toString() => 'BoundingBox($x, $y, $width, $height)';
}

/// A page of the e2e app (Playwright `page`).
class E2EPage {
  E2EPage(this.raw)
      : mouse = Mouse(raw),
        keyboard = Keyboard(raw);

  /// The underlying puppeteer page (escape hatch).
  final pp.Page raw;
  final Mouse mouse;
  final Keyboard keyboard;

  /// Playwright `page.evaluate(fn, arg)` for plain JS: [function] is the
  /// source of a JS function, e.g. `'(a) => a + 1'`.
  Future<T?> evaluate<T>(String function, {List<Object?>? args}) =>
      raw.evaluate<T>(function, args: args);

  /// Calls a command registered in the browser app with `registerCommand`
  /// (port of a `page.evaluate` closure that uses fabric objects). Returns
  /// the JSON-decoded result.
  Future<dynamic> call(String command, [Map<String, Object?>? args]) async {
    final result = await raw.evaluate<String>(
      '(name, args) => globalThis.__e2e.call(name, args)',
      args: [command, jsonEncode(args ?? const {})],
    );
    return jsonDecode(result);
  }

  /// Playwright `page.locator(selector)` (CSS selectors only).
  Locator locator(String selector) => Locator._(this, [_Step(selector)]);

  /// Playwright `page.screenshot()`: PNG of the viewport.
  Future<List<int>> screenshot({bool omitBackground = false}) =>
      raw.screenshot(omitBackground: omitBackground);
}

/// Playwright `page.mouse`.
///
/// [nativeDragAndDrop] (off by default) reproduces Playwright's Chromium
/// drag & drop emulation (`server/chromium/crDragDrop.ts` +
/// `crInput.ts`): every mouse move with the left button pressed enables
/// `Input.setInterceptDrags`, dispatches the `mouseMoved` and, when the page
/// started a (non prevented) native drag (`dragstart`), keeps the intercepted
/// `DragData` and dispatches `Input.dispatchDragEvent` `dragEnter` at that
/// point; while dragging, moves become `dragOver`, `down` is ignored and
/// `up` becomes `drop` (no `mouseReleased`, as in Playwright). Enable it at
/// the beginning of the test (`page.mouse.nativeDragAndDrop = true`) when the
/// spec relies on HTML5 drag & drop (`dragstart`/`dragenter`/`drop`/
/// `dragend`); in this mode every mouse event is sent through CDP directly
/// (`page.raw.mouse` is not kept in sync).
class Mouse {
  Mouse(this._page);
  final pp.Page _page;
  pp_mouse.Mouse get _mouse => _page.mouse;
  pp_input.InputApi get _input => _page.devTools.input;

  /// Playwright native drag & drop emulation (see [Mouse]).
  bool nativeDragAndDrop = false;

  num _x = 0;
  num _y = 0;
  pp.MouseButton _lastButton = pp.MouseButton.none;
  final Set<pp.MouseButton> _buttons = {};
  pp_input.DragData? _dragState;

  /// Whether an intercepted native drag is in progress
  /// ([nativeDragAndDrop]).
  bool get isDragging => _dragState != null;

  int get _modifiers => _page.keyboard.modifiers;

  int get _buttonsMask {
    var mask = 0;
    for (final b in _buttons) {
      mask |= switch (b) {
        pp.MouseButton.left => 1,
        pp.MouseButton.right => 2,
        pp.MouseButton.middle => 4,
        pp.MouseButton.back => 8,
        pp.MouseButton.forward => 16,
        pp.MouseButton.none => 0,
      };
    }
    return mask;
  }

  Future<void> move(num x, num y, {int steps = 1}) async {
    if (!nativeDragAndDrop) {
      _x = x;
      _y = y;
      return _mouse.move(math.Point(x, y), steps: steps);
    }
    // Playwright server/input.ts Mouse.move
    final fromX = _x, fromY = _y;
    _x = x;
    _y = y;
    for (var i = 1; i <= steps; i++) {
      await _interceptDragCausedByMove(
          fromX + (x - fromX) * (i / steps), fromY + (y - fromY) * (i / steps));
    }
  }

  Future<void> down(
      {pp.MouseButton button = pp.MouseButton.left, int clickCount = 1}) async {
    _lastButton = button;
    _buttons.add(button);
    if (!nativeDragAndDrop) {
      return _mouse.down(button: button, clickCount: clickCount);
    }
    if (isDragging) return;
    await _input.dispatchMouseEvent('mousePressed', _x, _y,
        button: button,
        buttons: _buttonsMask,
        modifiers: _modifiers,
        clickCount: clickCount,
        force: _buttons.isNotEmpty ? 0.5 : 0);
  }

  Future<void> up(
      {pp.MouseButton button = pp.MouseButton.left, int clickCount = 1}) async {
    _lastButton = pp.MouseButton.none;
    _buttons.remove(button);
    if (!nativeDragAndDrop) {
      return _mouse.up(button: button, clickCount: clickCount);
    }
    final dragState = _dragState;
    if (dragState != null) {
      await _input.dispatchDragEvent('drop', _x, _y, dragState,
          modifiers: _modifiers);
      _dragState = null;
      return;
    }
    await _input.dispatchMouseEvent('mouseReleased', _x, _y,
        button: button,
        buttons: _buttonsMask,
        modifiers: _modifiers,
        clickCount: clickCount);
  }

  Future<void> _rawMove(num x, num y) =>
      _input.dispatchMouseEvent('mouseMoved', x, y,
          button: _lastButton,
          buttons: _buttonsMask,
          modifiers: _modifiers,
          force: _buttons.isNotEmpty ? 0.5 : 0);

  // crDragDrop.ts `setupDragListeners` (Playwright runs it in its utility
  // world; the listeners only observe the events).
  static const _setupDragListenersJs = '''
() => {
  let didStartDrag = Promise.resolve(false);
  let dragEvent = null;
  const dragListener = (event) => (dragEvent = event);
  const mouseListener = () => {
    didStartDrag = new Promise((callback) => {
      window.addEventListener('dragstart', dragListener, { once: true, capture: true });
      setTimeout(() => callback(dragEvent ? !dragEvent.defaultPrevented : false), 0);
    });
  };
  window.addEventListener('mousemove', mouseListener, { once: true, capture: true });
  window.__e2eCleanupDrag = async () => {
    const val = await didStartDrag;
    window.removeEventListener('mousemove', mouseListener, { capture: true });
    window.removeEventListener('dragstart', dragListener, { capture: true });
    delete window.__e2eCleanupDrag;
    return val;
  };
}''';

  /// crDragDrop.ts `DragManager.interceptDragCausedByMove`.
  Future<void> _interceptDragCausedByMove(num x, num y) async {
    final dragState = _dragState;
    if (dragState != null) {
      await _input.dispatchDragEvent('dragOver', x, y, dragState,
          modifiers: _modifiers);
      return;
    }
    if (_lastButton != pp.MouseButton.left) return _rawMove(x, y);

    await _page.evaluate<void>(_setupDragListenersJs);
    final intercepted = Completer<pp_input.DragData>();
    final subscription = _input.onDragIntercepted.listen((data) {
      if (!intercepted.isCompleted) intercepted.complete(data);
    });
    try {
      await _input.setInterceptDrags(true);
      await _rawMove(x, y);
      final expectingDrag = await _page.evaluate<bool>(
          '() => window.__e2eCleanupDrag ? window.__e2eCleanupDrag() : false');
      _dragState = expectingDrag
          ? await intercepted.future.timeout(const Duration(seconds: 10))
          : null;
    } finally {
      await subscription.cancel();
    }
    await _input.setInterceptDrags(false);
    final newState = _dragState;
    if (newState != null) {
      await _input.dispatchDragEvent('dragEnter', x, y, newState,
          modifiers: _modifiers);
    }
  }

  Future<void> click(num x, num y,
      {pp.MouseButton button = pp.MouseButton.left,
      int clickCount = 1,
      Duration? delay}) async {
    if (nativeDragAndDrop) {
      // Playwright `move(x, y, { forClick: true })`: no drag interception
      _x = x;
      _y = y;
      await _rawMove(x, y);
    } else {
      await move(x, y);
    }
    for (var cc = 1; cc <= clickCount; cc++) {
      await down(button: button, clickCount: cc);
      if (delay != null) await Future<void>.delayed(delay);
      await up(button: button, clickCount: cc);
      if (delay != null && cc < clickCount) {
        await Future<void>.delayed(delay);
      }
    }
  }

  Future<void> dblclick(num x, num y,
          {pp.MouseButton button = pp.MouseButton.left, Duration? delay}) =>
      click(x, y, button: button, clickCount: 2, delay: delay);

  Future<void> wheel(num deltaX, num deltaY) => nativeDragAndDrop
      ? _input.dispatchMouseEvent('mouseWheel', _x, _y,
          deltaX: deltaX, deltaY: deltaY, modifiers: _modifiers)
      : _mouse.wheel(deltaX: deltaX, deltaY: deltaY);
}

/// Playwright `page.keyboard`. Key names are Playwright/puppeteer names
/// (`'a'`, `'KeyC'`, `'Enter'`, `'Backspace'`, `'ArrowLeft'`, `'Shift'`...).
class Keyboard {
  Keyboard(this._page);
  final pp.Page _page;
  pp_keyboard.Keyboard get _keyboard => _page.keyboard;
  final Set<String> _modifiers = {};

  static const _modifierNames = {'Alt', 'Control', 'Meta', 'Shift'};

  /// Playwright also accepts single characters (`'a'`, `'A'`, `'1'`, `'!'`)
  /// as key names; puppeteer's `Key.allKeys` only has code names (`'KeyA'`).
  static final Map<String, pp.Key> _keysByChar = () {
    final keys = pp.Key.allKeys.values
        .where((k) => k.location != pp_keyboard.KeyLocation.numpad);
    final map = <String, pp.Key>{};
    for (final k in keys) {
      if (k.key != null && k.key!.length == 1) map.putIfAbsent(k.key!, () => k);
    }
    for (final k in keys) {
      final shiftKey = k.shiftKey;
      if (shiftKey != null && shiftKey.length == 1) {
        map.putIfAbsent(shiftKey, () => k);
      }
    }
    return map;
  }();

  static pp.Key _key(String name) {
    final key = pp.Key.allKeys[name] ?? _keysByChar[name];
    if (key == null) throw ArgumentError('Unknown key "$name"');
    return key;
  }

  bool get _suppressText => _modifiers.any((m) => m != 'Shift');

  /// Playwright `text` of a key press: the produced character for printable
  /// keys (puppeteer's `Key.keyA` has no text and would type nothing).
  String? _textFor(String name, pp.Key key) {
    // Playwright: no text while Control/Alt/Meta is pressed
    if (_suppressText) return '';
    if (key.text != null) return null; // puppeteer default (e.g. Enter '\r')
    if (name.length == 1) return name;
    final shift = _modifiers.contains('Shift');
    final char = shift && key.shiftKey != null ? key.shiftKey : key.key;
    return char != null && char.length == 1 ? char : null;
  }

  Future<void> down(String key) async {
    if (_modifierNames.contains(key)) _modifiers.add(key);
    final k = _key(key);
    await _keyboard.down(k, text: _textFor(key, k));
  }

  Future<void> up(String key) async {
    _modifiers.remove(key);
    await _keyboard.up(_key(key));
  }

  /// Playwright `keyboard.press('Control+Shift+KeyA', {delay})`.
  Future<void> press(String key, {Duration? delay}) async {
    final tokens = _split(key);
    final main = tokens.removeLast();
    for (final modifier in tokens) {
      await down(modifier);
    }
    await down(main);
    if (delay != null) await Future<void>.delayed(delay);
    await up(main);
    for (final modifier in tokens.reversed) {
      await up(modifier);
    }
  }

  /// Playwright `keyboard.type(text)`.
  Future<void> type(String text, {Duration? delay}) =>
      _keyboard.type(text, delay: delay);

  /// Playwright `keyboard.insertText(text)`.
  Future<void> insertText(String text) => _keyboard.sendCharacter(text);

  static List<String> _split(String key) {
    // same as Playwright: 'Shift++' → ['Shift', '+']
    final tokens = <String>[];
    var rest = key;
    while (rest.isNotEmpty) {
      final i = rest.indexOf('+', 1);
      if (i == -1) {
        tokens.add(rest);
        break;
      }
      tokens.add(rest.substring(0, i));
      rest = rest.substring(i + 1);
    }
    return tokens;
  }
}

class _Step {
  _Step(this.selector, {this.nth, this.has});
  final String selector;
  final int? nth;
  final String? has;

  Map<String, Object?> toJson() =>
      {'selector': selector, 'nth': nth, 'has': has};
}

/// Minimal Playwright `Locator` (CSS selectors, `nth`, `first`, `last`,
/// `filter(has:)`, descendant `locator`). It is resolved lazily on every
/// action; when several elements match, the first one is used.
class Locator {
  Locator._(this.page, this._steps);

  final E2EPage page;
  final List<_Step> _steps;

  static const _resolveJs = '''
(steps) => {
  let found = [document];
  for (const step of steps) {
    let next = [];
    for (const root of found) {
      for (const el of root.querySelectorAll(step.selector)) {
        if (!next.includes(el)) next.push(el);
      }
    }
    if (step.has) next = next.filter((el) => el.querySelector(step.has));
    if (step.nth !== null) {
      const i = step.nth < 0 ? next.length + step.nth : step.nth;
      next = next[i] ? [next[i]] : [];
    }
    found = next;
  }
  return found[0] || null;
}''';

  /// Playwright `locator.locator(selector)` (descendants).
  Locator locator(String selector) =>
      Locator._(page, [..._steps, _Step(selector)]);

  Locator _replaceLast(_Step Function(_Step last) change) => Locator._(page, [
        ..._steps.sublist(0, _steps.length - 1),
        change(_steps.last),
      ]);

  /// Playwright `locator.nth(index)`.
  Locator nth(int index) =>
      _replaceLast((last) => _Step(last.selector, nth: index, has: last.has));

  Locator get first => nth(0);
  Locator get last => nth(-1);

  /// Playwright `locator.filter({ has: page.locator(selector) })`.
  Locator filter({required String has}) =>
      _replaceLast((last) => _Step(last.selector, nth: last.nth, has: has));

  /// Resolves the element now.
  Future<pp.ElementHandle> elementHandle() async {
    final handle = await page.raw.evaluateHandle<pp.JsHandle>(_resolveJs,
        args: [_steps.map((s) => s.toJson()).toList()]);
    final element = handle.asElement;
    if (element == null) {
      throw StateError('No element matches locator $this');
    }
    return element;
  }

  /// Playwright `locator.boundingBox()`.
  Future<BoundingBox?> boundingBox() async {
    final box = await (await elementHandle()).boundingBox;
    if (box == null) return null;
    return BoundingBox(box.left.toDouble(), box.top.toDouble(),
        box.width.toDouble(), box.height.toDouble());
  }

  Future<math.Point<double>> _pointFor(XY? position) async {
    final element = await elementHandle();
    await element.evaluate(
        '(el) => el.scrollIntoViewIfNeeded ? el.scrollIntoViewIfNeeded(true) '
        ': el.scrollIntoView({block: "center", inline: "center"})');
    final box = (await boundingBox())!;
    return position == null
        ? math.Point(box.x + box.width / 2, box.y + box.height / 2)
        : math.Point(box.x + position.x, box.y + position.y);
  }

  Future<void> _withModifiers(
      List<String> modifiers, Future<void> Function() action) async {
    for (final m in modifiers) {
      await page.keyboard.down(m);
    }
    try {
      await action();
    } finally {
      for (final m in modifiers.reversed) {
        await page.keyboard.up(m);
      }
    }
  }

  /// Playwright `locator.click({ position, modifiers, button, clickCount,
  /// delay })`.
  Future<void> click({
    XY? position,
    List<String> modifiers = const [],
    pp.MouseButton button = pp.MouseButton.left,
    int clickCount = 1,
    Duration? delay,
  }) async {
    final point = await _pointFor(position);
    await _withModifiers(
        modifiers,
        () => page.mouse.click(point.x, point.y,
            button: button, clickCount: clickCount, delay: delay));
  }

  /// Playwright `locator.dblclick({ position, modifiers })`.
  Future<void> dblclick(
          {XY? position, List<String> modifiers = const [], Duration? delay}) =>
      click(
          position: position,
          modifiers: modifiers,
          clickCount: 2,
          delay: delay);

  /// Playwright `locator.hover({ position, modifiers })`.
  Future<void> hover({XY? position, List<String> modifiers = const []}) async {
    final point = await _pointFor(position);
    await _withModifiers(modifiers, () => page.mouse.move(point.x, point.y));
  }

  /// Playwright `locator.dragTo(target, { sourcePosition, targetPosition,
  /// steps })`: hover source, mouse down, move to target, mouse up.
  ///
  /// PORT NOTE: Playwright also drives native HTML5 drag & drop events
  /// (`dragstart`/`dragenter`/`drop`) through CDP drag interception; set
  /// `page.mouse.nativeDragAndDrop = true` (see [Mouse]) when the test relies
  /// on DnD events.
  Future<void> dragTo(Locator target,
      {XY? sourcePosition, XY? targetPosition, int steps = 1}) async {
    await hover(position: sourcePosition);
    await page.mouse.down();
    final to = await target._pointFor(targetPosition);
    await page.mouse.move(to.x, to.y, steps: steps);
    await page.mouse.up();
  }

  /// Playwright `locator.pressSequentially(text, { delay })`: focuses the
  /// element and types [text] one key at a time.
  Future<void> pressSequentially(String text, {Duration? delay}) async {
    await (await elementHandle()).focus();
    await page.keyboard.type(text, delay: delay);
  }

  /// Playwright `locator.screenshot({ omitBackground })`: PNG bytes.
  Future<List<int>> screenshot({bool omitBackground = false}) async =>
      (await elementHandle()).screenshot(omitBackground: omitBackground);

  @override
  String toString() => _steps
      .map((s) => '${s.selector}${s.has != null ? ' >> has=${s.has}' : ''}'
          '${s.nth != null ? ' >> nth=${s.nth}' : ''}')
      .join(' >> ');
}
