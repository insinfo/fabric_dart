// Port of ruler.js 1.0.1 (MIT, Maor Frankel) — `ruler.prototype.rulerConstructor`
// (with the local modifications of the copy used by rava: `drawPoints` draws a
// tick every `10 * spacing` px and a label every `100 * spacing` px).
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'ruler_options.dart';
import 'utils.dart';

/// One ruler (a canvas) — the object returned by
/// `ruler.prototype.rulerConstructor(canvas, options, dimension)`.
class RulerConstructor {
  RulerConstructor(web.HTMLCanvasElement canvas, RulerOptions options,
      [int? rulDimension])
      : canvas = canvas,
        context = canvas.getContext('2d')! as web.CanvasRenderingContext2D,
        dimension =
            (rulDimension == null || rulDimension == 0) ? 2 : rulDimension,
        _options = options {
    if (options.enableMouseTracking) _initTracker();
  }

  final web.HTMLCanvasElement canvas;
  final web.CanvasRenderingContext2D context;

  /// `Ruler.VERTICAL` (1) or `Ruler.HORIZONTAL` (2).
  final int dimension;

  /// Original position (`style.left` / `style.top`), set by the builder.
  num orgPos = 0;

  /// Set by the builder (`attachListeners`); called by [destroy].
  void Function()? clearListeners;

  final RulerOptions _options;
  num _rulThickness = 0;
  num _rulLength = 0;
  num _rulScale = 1;
  web.HTMLElement _tracker =
      web.document.createElement('div') as web.HTMLElement;

  num _spacing = 1;
  // ignore: unused_field
  num? _spacingScale = 0.5;

  num getLength() => _rulLength;

  num getThickness() => _rulThickness;

  num getScale() => _rulScale;

  num setScale(num newScale) {
    _rulScale = newScale.toDouble();
    drawPoints();
    return _rulScale;
  }

  /// int newSpacing, double newSpacingScale
  num setSpace(num newSpacing, [num? newSpacingScale]) {
    _spacing = newSpacing;
    _spacingScale = newSpacingScale;
    drawPoints();
    return _spacing;
  }

  void drawRuler(num rulerLength, num rulerThickness, [num? rulerScale]) {
    _rulLength = rulerLength * 4;
    canvas.width = _rulLength.toInt();
    _rulThickness = rulerThickness;
    canvas.height = rulerThickness.toInt();
    _rulScale =
        (rulerScale == null || rulerScale == 0) ? _rulScale : rulerScale;
    context.strokeStyle = _options.strokeStyle.toJS;
    context.font = '${_options.fontSize} ${_options.fontFamily}';
    context.lineWidth = _options.lineWidth;
    context.beginPath();
    drawPoints();
    context.stroke();
  }

  void drawPoints() {
    final zoomLevel = _spacing;
    if (zoomLevel > 0.21) {
      final width = _rulLength;
      final pointLength = _rulThickness / 2;

      for (num i = 0; i < width; i += 10 * zoomLevel) {
        context.moveTo(i + 1.5, _rulThickness + 0.5);
        context.lineTo(i + 1.5, pointLength + 0.5);
      }
      for (num i = 0; i < width; i += 100 * zoomLevel) {
        context.fillText(jsNumberToString(jsRound(i / zoomLevel)), i + 1.5,
            _rulThickness / 2 - 3);
      }
    }
  }

  late final JSFunction _mousemoveJs = ((web.MouseEvent e) {
    final posX = e.clientX;
    final posY = e.clientY;
    if (dimension == 2) {
      _tracker.style.left = RulerUtils.pixelize(
          posX - jsParseInt(_options.container.getBoundingClientRect().left));
    } else {
      _tracker.style.top = RulerUtils.pixelize(
          posY - jsParseInt(_options.container.getBoundingClientRect().top));
    }
  }).toJS;

  void destroy() {
    _options.container.removeEventListener('mousemove', _mousemoveJs);
    // PORT NOTE: the JS throws here when mouse tracking is disabled (the
    // tracker has no parent); the removal is guarded.
    _tracker.parentNode?.removeChild(_tracker);
    clearListeners?.call();
  }

  void _initTracker() {
    _tracker = _options.container.appendChild(_tracker) as web.HTMLElement;
    RulerUtils.addClasss(_tracker, 'rul_tracker');
    final height = RulerUtils.pixelize(_options.rulerHeight);
    if (dimension == 2) {
      _tracker.style.height = height;
    } else {
      _tracker.style.width = height;
    }

    _options.container.addEventListener('mousemove', _mousemoveJs);
  }
}
