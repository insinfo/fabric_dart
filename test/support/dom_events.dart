// DOM event helpers for the browser tests.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// `target.dispatchEvent(event)` that rethrows errors thrown by the listeners.
///
/// Errors thrown inside DOM listeners are reported to `window.onerror` and
/// would otherwise be silently lost (in jsdom/vitest they fail the test).
bool dispatchChecked(web.EventTarget target, web.Event event) {
  final errors = <String>[];
  final JSFunction onError = ((web.ErrorEvent e) {
    errors.add('${e.message}\n${e.error.dartify()}');
    e.preventDefault();
  }).toJS;
  web.window.addEventListener('error', onError);
  final bool result;
  try {
    result = target.dispatchEvent(event);
  } finally {
    web.window.removeEventListener('error', onError);
  }
  if (errors.isNotEmpty) {
    throw StateError('Uncaught error in event listener: ${errors.join('\n')}');
  }
  return result;
}

/// TS `Object.assign(event, { [name]: value })`.
void setEventProperty(web.Event event, String name, Object? value) {
  (event as JSObject).setProperty(name.toJS, value.jsify());
}

/// TS `getFabricDocument().createEvent(kind); event.initEvent(type, true, true)`.
web.Event createInitEvent(String type, [String kind = 'HTMLEvents']) =>
    web.document.createEvent(kind)..initEvent(type, true, true);
