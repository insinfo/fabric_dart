// Port of ruler.js 1.0.1 (MIT, Maor Frankel) — `ruler.prototype.guideLine`.
// Created by maor.frankel on 5/23/15.
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'ruler_options.dart';
import 'utils.dart';

/// `moveCB(line, x, y)` of a guide line.
typedef GuideLineMoveCallback = void Function(GuideLine line, num x, num y);

/// The `draggable` helper of a guide line (`setAsDraggable`).
class GuideLineDraggable {
  GuideLineDraggable._(this._line);

  final GuideLine _line;

  void move(num xpos, num ypos) {
    final guideLine = _line.guideLine;
    guideLine.style.left = RulerUtils.pixelize(xpos);
    guideLine.style.top = RulerUtils.pixelize(ypos);
    _line._updateToolTip(xpos, ypos);
    _line._moveCB?.call(_line, xpos, ypos);
  }

  /// Starts dragging. Without [evt] uses `window.event` (as the JS).
  void startMoving([web.MouseEvent? evt]) {
    final line = _line;
    final guideLine = line.guideLine;
    RulerUtils.addClasss(guideLine, ['rul_line_dragged']);
    final event = evt ?? _windowMouseEvent();
    final posX = event != null ? event.clientX : 0,
        posY = event != null ? event.clientY : 0,
        divTop =
            jsParseInt(guideLine.style.top.isEmpty ? 0 : guideLine.style.top),
        divLeft =
            jsParseInt(guideLine.style.left.isEmpty ? 0 : guideLine.style.left),
        eWi = guideLine.offsetWidth,
        eHe = guideLine.offsetHeight,
        cWi = line._dragContainer?.offsetWidth ?? 0,
        cHe = line._dragContainer?.offsetHeight ?? 0,
        cursor = line.dimension == 2 ? 'ns-resize' : 'ew-resize';

    line._options.container.style.cursor = cursor;
    guideLine.style.cursor = cursor;
    final diffX = posX - divLeft, diffY = posY - divTop;
    web.document.onmousemove = ((web.MouseEvent evt) {
      final posX = evt.clientX, posY = evt.clientY;
      num aX = posX - diffX, aY = posY - diffY;

      if (aX < 0) aX = 0;
      if (aY < 0) aY = 0;

      if (aX + eWi > cWi) aX = cWi - eWi;
      if (aY + eHe > cHe) aY = cHe - eHe;

      move(aX, aY);
    }).toJS;
    line._showToolTip();
  }

  void stopMoving() {
    final line = _line;
    line._options.container.style.cursor = '';
    line.guideLine.style.cursor = '';
    web.document.onmousemove = (() {}).toJS;
    line._hideToolTip();
    RulerUtils.removeClasss(line.guideLine, ['rul_line_dragged']);
  }

  static web.MouseEvent? _windowMouseEvent() {
    final e = web.window.event;
    if (e != null && (e as JSObject).instanceOfString('MouseEvent')) {
      return e as web.MouseEvent;
    }
    return null;
  }
}

/// A draggable guide line (`ruler.prototype.guideLine(...)`).
class GuideLine {
  GuideLine(
    web.HTMLElement line,
    web.HTMLElement? dragContainer,
    int? lineDimension,
    RulerOptions options,
    num? curDelta,
    GuideLineMoveCallback? moveCB,
    web.MouseEvent? event,
  )   : guideLine = line,
        _dragContainer = dragContainer,
        dimension =
            (lineDimension == null || lineDimension == 0) ? 2 : lineDimension,
        _options = options,
        _curPosDelta = (curDelta == null || curDelta == 0) ? 0 : curDelta,
        _moveCB = moveCB ?? ((_, __, ___) {}) {
    guideLine.addEventListener('mousedown', _mousedownJs);
    guideLine.addEventListener('mouseup', _mouseupJs);
    guideLine.addEventListener('dblclick', _dblclickJs);
    if (event != null) setAsDraggable.startMoving(event);
  }

  /// The guide element.
  final web.HTMLElement guideLine;
  final web.HTMLElement? _dragContainer;

  /// `Ruler.VERTICAL` (1) or `Ruler.HORIZONTAL` (2).
  final int dimension;
  final RulerOptions _options;
  GuideLineMoveCallback? _moveCB;

  num _curScale = 1;
  bool _assigned = false;
  num _curPosDelta;

  late final GuideLineDraggable setAsDraggable = GuideLineDraggable._(this);

  late final JSFunction _mousedownJs = ((web.MouseEvent e) {
    e.stopPropagation();
    setAsDraggable.startMoving(e);
  }).toJS;

  late final JSFunction _mouseupJs =
      ((web.Event e) => setAsDraggable.stopMoving()).toJS;

  late final JSFunction _dblclickJs = ((web.Event e) {
    e.stopPropagation();
    destroy();
  }).toJS;

  /// Getter (no argument) / setter of the position delta.
  num curPosDelta([num? val]) {
    if (val == null) return _curPosDelta;
    return _curPosDelta = val;
  }

  /// Getter (no argument) / setter of the "assigned" flag (the guide left
  /// the ruler at least once).
  bool assigned([bool? val]) {
    if (val == null) return _assigned;
    return _assigned = val;
  }

  /// Getter (no argument) / setter of the scale.
  num curScale([num? val]) {
    if (val == null) return _curScale;
    return _curScale = val;
  }

  void startDrag([web.MouseEvent? evt]) => setAsDraggable.startMoving(evt);

  void stopDrag() => setAsDraggable.stopMoving();

  void _showToolTip() {
    if (!_options.enableToolTip) return;
    RulerUtils.addClasss(guideLine, 'rul_tooltip');
  }

  void _updateToolTip(num x, num y) {
    if (y != 0 && !y.isNaN) {
      guideLine.dataset['tip'] =
          'Y: ${jsNumberToString(jsRound((y - _options.rulerHeight - 1 - _curPosDelta) * _curScale))} px';
    } else {
      guideLine.dataset['tip'] =
          'X: ${jsNumberToString(jsRound((x - _options.rulerHeight - 1 - _curPosDelta) * _curScale))} px';
    }
  }

  void _hideToolTip() {
    RulerUtils.removeClasss(guideLine, 'rul_tooltip');
  }

  void destroy() {
    setAsDraggable.stopMoving();
    _moveCB = null;
    guideLine.removeEventListener('mousedown', _mousedownJs);
    guideLine.removeEventListener('mouseup', _mouseupJs);
    guideLine.removeEventListener('dblclick', _dblclickJs);
    guideLine.parentNode?.removeChild(guideLine);
  }

  void hide() {
    guideLine.style.display = 'none';
  }

  void show() {
    guideLine.style.display = 'block';
  }
}
