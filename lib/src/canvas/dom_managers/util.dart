// Port of fabric.js `src/canvas/DOMManagers/util.ts`.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../../constants.dart';
import '../../typedefs.dart';
import '../../util/internals/js_compat.dart';
import '../../util/dom_misc.dart';

/// JS `parseInt(value, 10) || 0`.
double _parseIntOr0(String? value) {
  final parsed = jsParseInt(value, 10);
  return parsed.isNaN ? 0 : parsed;
}

void setCanvasDimensions(
  web.HTMLCanvasElement el,
  web.CanvasRenderingContext2D ctx,
  TSize size, [
  double retinaScaling = 1,
]) {
  final width = size.width, height = size.height;
  // JS truncates the value when assigning to `canvas.width`
  el.width = width.isFinite ? width.toInt() : 0;
  el.height = height.isFinite ? height.toInt() : 0;
  if (retinaScaling > 1) {
    el.setAttribute('width', jsNumberToString(width * retinaScaling));
    el.setAttribute('height', jsNumberToString(height * retinaScaling));
    ctx.scale(retinaScaling, retinaScaling);
  }
}

/// TS: `type CSSDimensions = { width: number | string; height: number | string; }`
///
/// Used as `Partial<CSSDimensions>`: both fields are nullable. Each field is a
/// `num` (interpreted as px) or a `String` with unit (e.g. `'100%'`).
class CSSDimensions {
  CSSDimensions({this.width, this.height});

  /// `num` or `String`
  Object? width;

  /// `num` or `String`
  Object? height;
}

String? _cssValue(Object? value) {
  // JS: `width && (...)` -> skip falsy values (undefined, null, 0, '', NaN)
  if (value == null) return null;
  if (value is num) {
    if (value == 0 || value.isNaN) return null;
    return '${jsNumberToString(value)}px';
  }
  if (value is String) {
    return value.isEmpty ? null : value;
  }
  return value.toString();
}

void setCSSDimensions(web.HTMLElement el, CSSDimensions size) {
  final width = _cssValue(size.width);
  final height = _cssValue(size.height);
  if (width != null) {
    el.style.width = width;
  }
  if (height != null) {
    el.style.height = height;
  }
}

/// The `{ left, top }` object returned by [getElementOffset]
/// (TS: anonymous `{ left: number; top: number }`).
class TElementOffset {
  TElementOffset({this.left = 0, this.top = 0});

  double left;
  double top;
}

/// Returns offset for a given element
/// @param {HTMLElement} element Element to get offset for
/// @return {Object} Object with "left" and "top" properties
TElementOffset getElementOffset(web.HTMLElement element) {
  final doc = getDocumentFromElement(element);
  final offset = TElementOffset();

  if (doc == null) {
    return offset;
  }
  final win = getWindowFromElement(element);
  final web.CSSStyleDeclaration? elemStyle = win?.getComputedStyle(element);
  offset.left += _parseIntOr0(elemStyle?.borderLeftWidth);
  offset.top += _parseIntOr0(elemStyle?.borderTopWidth);
  offset.left += _parseIntOr0(elemStyle?.paddingLeft);
  offset.top += _parseIntOr0(elemStyle?.paddingTop);

  double boxLeft = 0, boxTop = 0;

  final docElem = doc.documentElement;
  final box = element.getBoundingClientRect();
  boxLeft = box.left.toDouble();
  boxTop = box.top.toDouble();

  final scrollLeftTop = getScrollLeftTop(element);

  return TElementOffset(
    left: boxLeft +
        scrollLeftTop.left.toDouble() -
        (docElem?.clientLeft ?? 0) +
        offset.left,
    top: boxTop +
        scrollLeftTop.top.toDouble() -
        (docElem?.clientTop ?? 0) +
        offset.top,
  );
}

/// Makes element unselectable
/// @param {HTMLElement} element Element to make unselectable
/// @return {HTMLElement} Element that was passed in
T makeElementUnselectable<T extends web.HTMLElement>(T element) {
  if ((element as JSObject).has('onselectstart')) {
    element.onselectstart = ((web.Event _) => false.toJS).toJS;
  }
  element.style.setProperty('user-select', NONE);
  return element;
}
