// Port of Font Face Observer 2.3.0 (BSD-2-Clause, Bram Stein) — src/dom.js.
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Adds a `scroll` listener to [element] (`dom.addListener`).
///
/// PORT NOTE: the `attachEvent` fallback for old IE is not ported (only
/// browsers with `addEventListener` are supported by `package:web`).
void addListener(web.Element element, void Function() listener) {
  element.addEventListener(
      'scroll', ((web.Event _) => listener()).toJS, false.toJS);
}

/// Calls [callback] as soon as `document.body` exists (`dom.waitForBody`).
void waitForBody(void Function() callback) {
  if (web.document.body != null) {
    callback();
  } else {
    late final JSFunction listener;
    listener = ((web.Event _) {
      web.document.removeEventListener('DOMContentLoaded', listener);
      callback();
    }).toJS;
    web.document.addEventListener('DOMContentLoaded', listener);
  }
}
