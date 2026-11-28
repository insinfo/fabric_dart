// Port of fabric.js `src/canvas/DOMManagers/StaticCanvasDOMManager.ts`.

import 'package:web/web.dart' as web;

import '../../env/index.dart';
import '../../typedefs.dart';
import '../../util/internals/console.dart';
import '../../util/misc/dom.dart';
import 'util.dart';
import 'util.dart' as util show setCSSDimensions;

/// TS: `type CanvasItem = { el: HTMLCanvasElement; ctx: CanvasRenderingContext2D; }`
class CanvasItem {
  CanvasItem({required this.el, required this.ctx});

  web.HTMLCanvasElement el;

  /// PORT NOTE: nullable because `Canvas.toCanvasElement` temporarily sets the
  /// upper context to `undefined` (TS casts it away).
  web.CanvasRenderingContext2D? ctx;
}

class StaticCanvasDOMManager {
  /// Keeps a copy of the canvas style before setting retina scaling and other potions
  /// in order to return it to original state on dispose
  /// @type string
  String? _originalCanvasStyle;

  /// PORT NOTE: TS `delete this.lower` on dispose -> nullable here.
  /// Use [lower] (non null) in normal code paths.
  CanvasItem? $lower;

  CanvasItem get lower => $lower!;

  /// [arg0] is the id (`String`) of a canvas element or a
  /// `web.HTMLCanvasElement`.
  StaticCanvasDOMManager([Object? arg0]) {
    final el = createLowerCanvas(arg0);
    $lower = CanvasItem(
      el: el,
      ctx: el.getContext('2d') as web.CanvasRenderingContext2D,
    );
  }

  web.HTMLCanvasElement createLowerCanvas([Object? arg0]) {
    // canvasEl === 'HTMLCanvasElement' does not work on jsdom/node
    web.HTMLCanvasElement? el;
    if (isHTMLCanvas(arg0)) {
      el = arg0 as web.HTMLCanvasElement;
    } else if (arg0 is String && arg0.isNotEmpty) {
      final found = getFabricDocument().getElementById(arg0);
      if (found != null && isHTMLCanvas(found)) {
        el = found as web.HTMLCanvasElement;
      }
    }
    el ??= createCanvasElement();
    if (el.hasAttribute('data-fabric')) {
      throw FabricError(
        'Trying to initialize a canvas that has already been initialized. Did you forget to dispose the canvas?',
      );
    }
    _originalCanvasStyle = el.style.cssText;
    el.setAttribute('data-fabric', 'main');
    el.classList.add('lower-canvas');
    return el;
  }

  void cleanupDOM(TSize size) {
    final width = size.width, height = size.height;
    final el = lower.el;
    // restore canvas style and attributes
    el.classList.remove('lower-canvas');
    el.removeAttribute('data-fabric');
    // restore canvas size to original size in case retina scaling was applied
    el.setAttribute('width', _jsNum(width));
    el.setAttribute('height', _jsNum(height));
    el.style.cssText = _originalCanvasStyle ?? '';
    _originalCanvasStyle = null;
  }

  void setDimensions(TSize size, double retinaScaling) {
    final item = lower;
    setCanvasDimensions(item.el, item.ctx!, size, retinaScaling);
  }

  void setCSSDimensions(CSSDimensions size) {
    util.setCSSDimensions(lower.el, size);
  }

  /// Calculates canvas element offset relative to the document
  TElementOffset calcOffset() {
    return getElementOffset(lower.el);
  }

  void dispose() {
    getEnv().dispose(lower.el);
    $lower = null;
  }
}

String _jsNum(double value) =>
    value.isFinite && value == value.truncateToDouble()
        ? value.toInt().toString()
        : value.toString();
