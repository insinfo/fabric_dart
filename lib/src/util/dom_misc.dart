// Port of fabric.js `src/util/dom_misc.ts`.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// TS: `{ left, top }` returned by [getScrollLeftTop].
class TScrollLeftTop {
  TScrollLeftTop({required this.left, required this.top});

  double left;
  double top;
}

/// PERF: `isA<web.ShadowRoot>()` / `isA<web.Element>()` /
/// `isA<web.HTMLElement>()` look the constructor up by name on `globalThis`
/// on every call; these are looked up once and tested with `instanceof` (the
/// same test `isA` performs).
final JSFunction? _shadowRootCtor =
    globalContext.getProperty<JSFunction?>('ShadowRoot'.toJS);
final JSFunction? _elementCtor =
    globalContext.getProperty<JSFunction?>('Element'.toJS);
final JSFunction? _htmlElementCtor =
    globalContext.getProperty<JSFunction?>('HTMLElement'.toJS);

bool _instanceOf(JSAny value, JSFunction? ctor) =>
    ctor != null && value.instanceof(ctor);

/// Returns element scroll offsets
/// @param {HTMLElement} element Element to operate on
/// @return {Object} Object with left/top values
TScrollLeftTop getScrollLeftTop(web.Element? element) {
  final doc = element != null ? getDocumentFromElement(element) : null;
  double left = 0, top = 0;
  if (element == null || doc == null) {
    return TScrollLeftTop(left: left, top: top);
  }
  web.Node elementLoop = element;
  final docElement = doc.documentElement;
  final body = doc.body;
  // While loop checks (and then sets element to) .parentNode OR .host
  //  to account for ShadowDOM. We still want to traverse up out of ShadowDOM,
  //  but the .parentNode of a root ShadowDOM node will always be null, instead
  //  it should be accessed through .host. See http://stackoverflow.com/a/24765528/4383938
  while (true) {
    final web.Node? next = elementLoop.parentNode ??
        (_instanceOf(elementLoop, _shadowRootCtor)
            ? (elementLoop as web.ShadowRoot).host
            : null);
    if (next == null) break;
    elementLoop = next;
    if (elementLoop == doc) {
      final bodyLeft = body?.scrollLeft ?? 0, bodyTop = body?.scrollTop ?? 0;
      left =
          (bodyLeft != 0 ? bodyLeft : (docElement?.scrollLeft ?? 0)).toDouble();
      top = (bodyTop != 0 ? bodyTop : (docElement?.scrollTop ?? 0)).toDouble();
    } else if (_instanceOf(elementLoop, _elementCtor)) {
      final el = elementLoop as web.Element;
      left += el.scrollLeft;
      top += el.scrollTop;
    }

    if (elementLoop.nodeType == 1 &&
        _instanceOf(elementLoop, _htmlElementCtor) &&
        (elementLoop as web.HTMLElement).style.position == 'fixed') {
      break;
    }
  }

  return TScrollLeftTop(left: left, top: top);
}

web.Document? getDocumentFromElement(web.Element el) => el.ownerDocument;

web.Window? getWindowFromElement(web.Element el) =>
    el.ownerDocument?.defaultView;
