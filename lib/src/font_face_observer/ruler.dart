// Port of Font Face Observer 2.3.0 (BSD-2-Clause, Bram Stein) — src/ruler.js.
import 'package:web/web.dart' as web;

import 'dom.dart' as dom;

/// Measures the width of a piece of text and notifies size changes through
/// scroll events of two overflowing spans (used by the fallback, non-native,
/// detection path of [FontFaceObserver]).
class Ruler {
  /// @param text
  Ruler(String text) {
    element.setAttribute('aria-hidden', 'true');
    element.append(web.document.createTextNode(text));

    collapsible.style.cssText =
        'max-width:none;display:inline-block;position:absolute;height:100%;width:100%;overflow:scroll;font-size:16px;';
    expandable.style.cssText =
        'max-width:none;display:inline-block;position:absolute;height:100%;width:100%;overflow:scroll;font-size:16px;';
    expandableInner.style.cssText =
        'max-width:none;display:inline-block;position:absolute;height:100%;width:100%;overflow:scroll;font-size:16px;';
    collapsibleInner.style.cssText =
        'display:inline-block;width:200%;height:200%;font-size:16px;max-width:none;';

    collapsible.append(collapsibleInner);
    expandable.append(expandableInner);

    element.append(collapsible);
    element.append(expandable);
  }

  final web.HTMLElement element =
      web.document.createElement('div') as web.HTMLElement;
  final web.HTMLElement collapsible =
      web.document.createElement('span') as web.HTMLElement;
  final web.HTMLElement expandable =
      web.document.createElement('span') as web.HTMLElement;
  final web.HTMLElement collapsibleInner =
      web.document.createElement('span') as web.HTMLElement;
  final web.HTMLElement expandableInner =
      web.document.createElement('span') as web.HTMLElement;

  int lastOffsetWidth = -1;

  /// @return
  web.HTMLElement getElement() => element;

  /// @param font
  void setFont(String font) {
    element.style.cssText =
        'max-width:none;min-width:20px;min-height:20px;display:inline-block;overflow:hidden;position:absolute;width:auto;margin:0;padding:0;top:-999px;white-space:nowrap;font-synthesis:none;font:$font;';
  }

  /// @return
  int getWidth() => element.offsetWidth;

  /// @return true if the width changed since the last reset.
  bool reset() {
    final offsetWidth = getWidth();
    final width = offsetWidth + 100;

    expandableInner.style.width = '${width}px';
    expandable.scrollLeft = width;
    collapsible.scrollLeft = collapsible.scrollWidth + 100;

    if (lastOffsetWidth != offsetWidth) {
      lastOffsetWidth = offsetWidth;
      return true;
    } else {
      return false;
    }
  }

  /// @param callback
  void onScroll(void Function(int width) callback) {
    if (reset() && element.parentNode != null) {
      callback(lastOffsetWidth);
    }
  }

  /// @param callback
  void onResize(void Function(int width) callback) {
    void onScrollCb() => onScroll(callback);
    dom.addListener(collapsible, onScrollCb);
    dom.addListener(expandable, onScrollCb);
    reset();
  }
}
