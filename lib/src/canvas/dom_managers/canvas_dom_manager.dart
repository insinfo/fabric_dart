// Port of fabric.js `src/canvas/DOMManagers/CanvasDOMManager.ts`.

import 'package:web/web.dart' as web;

import '../../constants.dart';
import '../../env/index.dart';
import '../../typedefs.dart';
import '../../util/internals/dom_style.dart';
import '../../util/misc/dom.dart';
import 'static_canvas_dom_manager.dart';
import 'util.dart';
import 'util.dart' as util show setCSSDimensions;

class CanvasDOMManager extends StaticCanvasDOMManager {
  /// PORT NOTE: TS `delete this.upper` on dispose -> nullable here.
  /// Use [upper] (non null) in normal code paths.
  CanvasItem? $upper;

  CanvasItem get upper => $upper!;

  /// PORT NOTE: TS `delete this.container` on dispose -> nullable here.
  web.HTMLDivElement? $container;

  web.HTMLDivElement get container => $container!;

  /// [arg0] is the id (`String`) of a canvas element or a
  /// `web.HTMLCanvasElement`.
  ///
  /// [options] keys: `allowTouchScrolling` (bool, default `false`),
  /// `containerClass` (String, default `''`, deprecated: here only for
  /// backward compatibility).
  CanvasDOMManager([Object? arg0, Map<String, dynamic>? options])
      : super(arg0) {
    final allowTouchScrolling = options?['allowTouchScrolling'] == true;
    final containerClass = (options?['containerClass'] as String?) ?? '';
    final lowerCanvasEl = lower.el;
    final upperCanvasEl = createUpperCanvas();
    $upper = CanvasItem(
      el: upperCanvasEl,
      ctx: upperCanvasEl.getContext('2d') as web.CanvasRenderingContext2D,
    );
    applyCanvasStyle(lowerCanvasEl, allowTouchScrolling: allowTouchScrolling);
    applyCanvasStyle(
      upperCanvasEl,
      allowTouchScrolling: allowTouchScrolling,
      styles: {
        'position': 'absolute',
        'left': '0',
        'top': '0',
      },
    );
    final container = createContainerElement();
    // PORT NOTE: `DOMTokenList.add('')` throws a SyntaxError in browsers;
    // TS relies on the default `containerClass` being non empty.
    if (containerClass.isNotEmpty) {
      container.classList.add(containerClass);
    }
    final parent = lowerCanvasEl.parentNode;
    if (parent != null) {
      parent.replaceChild(container, lowerCanvasEl);
    }
    container.append(lowerCanvasEl);
    container.append(upperCanvasEl);
    $container = container;
  }

  web.HTMLCanvasElement createUpperCanvas() {
    final lowerCanvasEl = lower.el;
    final el = createCanvasElement();
    // we assign the same classname of the lowerCanvas
    el.className = lowerCanvasEl.className;
    // but then we remove the lower-canvas specific className
    el.classList.remove('lower-canvas');
    // we add the specific upper-canvas class
    el.classList.add('upper-canvas');
    el.setAttribute('data-fabric', 'top');
    el.style.cssText = lowerCanvasEl.style.cssText;
    el.setAttribute('draggable', 'true');
    return el;
  }

  web.HTMLDivElement createContainerElement() {
    final container =
        getFabricDocument().createElement('div') as web.HTMLDivElement;
    container.setAttribute('data-fabric', 'wrapper');
    setStyle(container, {
      'position': 'relative',
    });
    makeElementUnselectable(container);
    return container;
  }

  /// @private
  /// @param {HTMLCanvasElement} element canvas element to apply styles on
  void applyCanvasStyle(
    web.HTMLCanvasElement element, {
    bool? allowTouchScrolling,
    Map<String, String>? styles,
  }) {
    setStyle(element, {
      ...?styles,
      'touch-action': allowTouchScrolling == true ? 'manipulation' : NONE,
    });
    makeElementUnselectable(element);
  }

  @override
  void setDimensions(TSize size, double retinaScaling) {
    super.setDimensions(size, retinaScaling);
    final item = upper;
    setCanvasDimensions(item.el, item.ctx!, size, retinaScaling);
  }

  @override
  void setCSSDimensions(CSSDimensions size) {
    super.setCSSDimensions(size);
    util.setCSSDimensions(upper.el, size);
    util.setCSSDimensions(container, size);
  }

  @override
  void cleanupDOM(TSize size) {
    final container = this.container,
        lowerCanvasEl = lower.el,
        upperCanvasEl = upper.el;
    super.cleanupDOM(size);
    container.removeChild(upperCanvasEl);
    container.removeChild(lowerCanvasEl);
    final parent = container.parentNode;
    if (parent != null) {
      parent.replaceChild(lowerCanvasEl, container);
    }
  }

  @override
  void dispose() {
    super.dispose();
    getEnv().dispose(upper.el);
    $upper = null;
    $container = null;
  }
}
