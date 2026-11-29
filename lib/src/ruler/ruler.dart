// Port of ruler.js 1.0.1 (MIT, Maor Frankel) — `ruler` and
// `ruler.prototype.builder` (with the local modifications of the copy used by
// rava: rulers start at `left: 0px`).
//
// PORT NOTE: ruler.js uses no stylesheet of its own at runtime; ruler.css is
// opt-in (`lib/css/ruler.css` or `package:fabric_dart/ruler_css.dart`).
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'guide_line.dart';
import 'ruler_constructor.dart';
import 'ruler_options.dart';
import 'utils.dart';

/// HTML5 "photoshop like" rulers around a stage (`new ruler(options)`).
///
/// ```dart
/// final myRuler = Ruler(RulerOptions(
///   container: web.document.querySelector('#stage')! as web.HTMLElement,
///   rulerHeight: 15,
///   fontSize: '7px',
///   strokeStyle: 'black',
/// ));
/// myRuler.api.setSpace(1.5);
/// ```
class Ruler {
  Ruler(RulerOptions options) {
    api = builder();
    api.constructRulers(options);
  }

  static const int VERTICAL = 1;
  static const int HORIZONTAL = 2;

  /// The public API (`this.api`).
  late final RulerApi api;

  /// `ruler.prototype.builder`.
  RulerApi builder() => RulerApi();
}

class _Guide {
  _Guide(this.dimension, this.line);
  final int dimension;
  final GuideLine line;
}

/// Object returned by `ruler.prototype.builder()` (`ruler.api`).
class RulerApi {
  static const int VERTICAL = Ruler.VERTICAL;
  static const int HORIZONTAL = Ruler.HORIZONTAL;

  num _CUR_DELTA_X = 0;
  num _CUR_DELTA_Y = 0;
  num _CUR_SCALE = 1;

  late RulerOptions _options;
  final Map<String, RulerConstructor> _rulerz = {};
  List<_Guide> _guides = [];
  web.HTMLElement _theRulerDOM =
      web.document.createElement('div') as web.HTMLElement;
  final List<_Corner> _corners = [];

  /// The options in use (after `constructRulers`).
  RulerOptions get options => _options;

  /// The rulers by side (`'top'`, `'left'`).
  Map<String, RulerConstructor> get rulers => _rulerz;

  /// The guide lines.
  List<GuideLine> get guideLines => [for (final g in _guides) g.line];

  void _rotateRuler(RulerConstructor curRuler, num angle) {
    final rotation = 'rotate(${jsNumberToString(angle)}deg)';
    final origin =
        '${RulerUtils.pixelize(jsParseInt(curRuler.canvas.style.left).abs())} 100%';
    // PORT NOTE: the vendor prefixed properties (webkit/Moz/O/ms) are not set.
    curRuler.canvas.style.transform = rotation;
    curRuler.canvas.style.transformOrigin = origin;
  }

  void _positionRuler(RulerConstructor curRuler, String alignment) {
    curRuler.canvas.style.left = '0px';
    switch (alignment) {
      case 'top':
        curRuler.orgPos = jsParseInt(curRuler.canvas.style.left);
        break;
      case 'left':
        curRuler.canvas.style.top =
            RulerUtils.pixelize(-curRuler.canvas.height - 1);
        curRuler.orgPos = jsParseInt(curRuler.canvas.style.top);
        _rotateRuler(curRuler, 90);
        break;
    }
  }

  void _attachListeners(web.HTMLElement container, RulerConstructor curRul) {
    final mousedown = ((web.MouseEvent e) {
      _constructGuide(curRul.dimension, e.clientX, e.clientY, e);
    }).toJS;

    curRul.canvas.addEventListener('mousedown', mousedown);
    curRul.clearListeners = () {
      curRul.canvas.removeEventListener('mousedown', mousedown);
    };
  }

  void _constructGuide(int dimension, num x, num y, web.MouseEvent? e,
      [bool isSet = false]) {
    int? guideIndex;
    void moveCB(GuideLine line, num x, num y) {
      final coor = line.dimension == VERTICAL ? x : y;
      if (!line.assigned()) {
        if (coor > _options.rulerHeight) {
          line.assigned(true);
        }
        return;
      }

      if (coor < _options.rulerHeight) {
        for (var index = 0; index < _guides.length; index++) {
          if (_guides[index].line == line) {
            guideIndex = index;
            break;
          }
        }
        line.destroy();
        // JS `guides.splice(guideIndex, 1)` (undefined index → 0).
        if (_guides.isNotEmpty) _guides.removeAt(guideIndex ?? 0);
      }
    }

    var guide = web.document.createElement('div') as web.HTMLElement;
    final guideStyle = dimension == VERTICAL ? 'rul_lineVer' : 'rul_lineHor';
    final curDelta = dimension == VERTICAL ? _CUR_DELTA_X : _CUR_DELTA_Y;
    guide.title = 'Double click to delete';
    RulerUtils.addClasss(guide, ['rul_line', guideStyle]);
    guide = _theRulerDOM.appendChild(guide) as web.HTMLElement;
    if (dimension == VERTICAL) {
      guide.style.left = RulerUtils.pixelize(
          x - _options.container.getBoundingClientRect().left);
      if (isSet) {
        guide.style.left =
            RulerUtils.pixelize(jsRound(x / _CUR_SCALE) + _options.rulerHeight);
      }
    } else {
      guide.style.top = RulerUtils.pixelize(
          y - _options.container.getBoundingClientRect().top);
      if (isSet) {
        guide.style.top =
            RulerUtils.pixelize(jsRound(y / _CUR_SCALE) + _options.rulerHeight);
      }
    }
    _guides.add(_Guide(
      dimension,
      GuideLine(
        guide,
        _options.container.querySelector('.rul_wrapper') as web.HTMLElement?,
        dimension,
        _options,
        curDelta,
        moveCB,
        e,
      ),
    ));
  }

  void _constructRuler(web.HTMLElement container, String alignment) {
    final dimension =
        alignment == 'left' || alignment == 'right' ? VERTICAL : HORIZONTAL;
    final rulerStyle =
        dimension == VERTICAL ? 'rul_ruler_Vertical' : 'rul_ruler_Horizontal';
    final element =
        web.document.createElement('canvas') as web.HTMLCanvasElement;

    RulerUtils.addClasss(
        element, ['rul_ruler', rulerStyle, 'rul_align_$alignment']);
    final canvas = container.appendChild(element) as web.HTMLCanvasElement;
    final rul =
        _rulerz[alignment] = RulerConstructor(canvas, _options, dimension);
    rul.drawRuler(container.offsetWidth, _options.rulerHeight);
    _positionRuler(rul, alignment);
    _attachListeners(container, rul);
  }

  void _constructCorner(web.HTMLElement container, List<String> cornerSides) {
    for (final side in cornerSides) {
      final corner = web.document.createElement('div') as web.HTMLElement;
      final cornerStyle = 'rul_corner${side.toUpperCase()}';

      corner.title = 'Clear Guide lines';
      RulerUtils.addClasss(corner, ['rul_corner', cornerStyle]);
      corner.style.width = RulerUtils.pixelize(_options.rulerHeight + 1);
      corner.style.height = RulerUtils.pixelize(_options.rulerHeight);
      container.appendChild(corner);

      corner.addEventListener('mousedown', _cornerMousedownJs);
      _corners.add(_Corner(corner, () {
        corner.removeEventListener('mousedown', _cornerMousedownJs);
        corner.parentNode!.removeChild(corner);
      }));
    }
  }

  late final JSFunction _cornerMousedownJs = ((web.Event e) {
    e.stopPropagation();
    clearGuides();
  }).toJS;

  late final JSFunction _mouseupJs = ((web.Event e) {
    for (final guide in _guides) {
      guide.line.stopDrag();
    }
  }).toJS;

  /// Builds the rulers, corners and listeners in `options.container`.
  void constructRulers(RulerOptions curOptions) {
    _theRulerDOM = RulerUtils.addClasss(_theRulerDOM, 'rul_wrapper');
    _options = curOptions;
    _theRulerDOM =
        _options.container.appendChild(_theRulerDOM) as web.HTMLElement;
    for (final side in _options.sides) {
      _constructRuler(_theRulerDOM, side);
    }
    _constructCorner(_theRulerDOM, _options.cornerSides);
    _options.container.addEventListener('mouseup', _mouseupJs);
  }

  void _forEachRuler(void Function(RulerConstructor rul, int index) cb) {
    var index = 0;
    for (final rul in _rulerz.values) {
      cb(rul, index++);
    }
  }

  /// Changes the left/top positions of the rulers (the origin):
  /// `setPos(x: val)` / `setPos(y: val)`. Values are truncated like
  /// `parseInt`; a missing coordinate is `NaN` as in the JS.
  void setPos({num? x, num? y}) {
    String? orgX, orgY;
    num deltaX = 0, deltaY = 0;
    final valX = jsParseInt(x), valY = jsParseInt(y);
    _forEachRuler((curRul, _) {
      if (curRul.dimension == VERTICAL) {
        orgY = curRul.canvas.style.top;
        curRul.canvas.style.top = RulerUtils.pixelize(curRul.orgPos + valY);
        deltaY = jsParseInt(orgY) - jsParseInt(curRul.canvas.style.top);
      } else {
        orgX = curRul.canvas.style.left;
        curRul.canvas.style.left = RulerUtils.pixelize(curRul.orgPos + valX);
        deltaX = jsParseInt(orgX) - jsParseInt(curRul.canvas.style.left);
      }
    });
    for (final guide in _guides) {
      if (guide.dimension == HORIZONTAL) {
        guide.line.guideLine.style.top = RulerUtils.pixelize(
            jsParseInt(guide.line.guideLine.style.top) - deltaY);
        guide.line.curPosDelta(valY);
      } else {
        guide.line.guideLine.style.left = RulerUtils.pixelize(
            jsParseInt(guide.line.guideLine.style.left) - deltaX);
        guide.line.curPosDelta(valX);
      }
    }
    _CUR_DELTA_X = valX;
    _CUR_DELTA_Y = valY;
  }

  /// Redraws the points with a new spacing (zoom): a tick every
  /// `10 * newSpacing` px labelled every `100 * newSpacing` px. Nothing is
  /// drawn when `newSpacing <= 0.21`.
  void setSpace(num newSpacing, [num? newSpacingScale]) {
    _forEachRuler((rul, _) {
      rul.context.clearRect(0, 0, rul.canvas.width, rul.canvas.height);
      rul.context.beginPath();
      rul.setSpace(newSpacing, newSpacingScale);
      rul.context.stroke();
    });
  }

  /// Changes the scale of the points (`setScale(1.5)`) and rescales the
  /// guides.
  void setScale(num newScale) {
    num curPos, orgDelta, curScaleFac;
    _forEachRuler((rul, _) {
      rul.context.clearRect(0, 0, rul.canvas.width, rul.canvas.height);
      rul.context.beginPath();
      rul.setScale(newScale);
      rul.context.stroke();
      _CUR_SCALE = newScale;
    });

    for (final guide in _guides) {
      if (guide.dimension == HORIZONTAL) {
        curPos = jsParseInt(guide.line.guideLine.style.top);
        orgDelta = _options.rulerHeight + 1;
        curScaleFac = newScale.toDouble() / guide.line.curScale();
        guide.line.guideLine.style.top = RulerUtils.pixelize(
            (curPos - orgDelta - _CUR_DELTA_Y) / curScaleFac +
                orgDelta +
                _CUR_DELTA_Y);
        guide.line.curScale(newScale);
      } else {
        curPos = jsParseInt(guide.line.guideLine.style.left);
        orgDelta = _options.rulerHeight + 1;
        curScaleFac = newScale.toDouble() / guide.line.curScale();
        guide.line.guideLine.style.left = RulerUtils.pixelize(
            (curPos - orgDelta - _CUR_DELTA_X) / curScaleFac +
                orgDelta +
                _CUR_DELTA_X);
        guide.line.curScale(newScale);
      }
    }
  }

  /// Removes all the guides.
  void clearGuides() {
    for (final guide in _guides) {
      guide.line.destroy();
    }
    _guides = [];
  }

  /// Hides/shows the guides.
  void toggleGuideVisibility(bool val) {
    for (final guide in _guides) {
      if (val) {
        guide.line.show();
      } else {
        guide.line.hide();
      }
    }
  }

  /// Hides/shows the rulers (and the mouse trackers).
  void toggleRulerVisibility(bool val) {
    final state = val ? 'block' : 'none';
    _theRulerDOM.style.display = state;
    final trackers = _options.container.querySelectorAll('.rul_tracker');
    if (trackers.length > 0) {
      // PORT NOTE: the JS assumes two trackers; guarded for a single one.
      for (var i = 0; i < trackers.length && i < 2; i++) {
        (trackers.item(i) as web.HTMLElement).style.display = state;
      }
    }
  }

  /// The guides, to store or copy.
  List<RulerGuide> getGuides() {
    return [
      for (final guide in _guides)
        RulerGuide(
          posX: jsRound((jsParseInt(guide.line.guideLine.style.left) -
                  _CUR_DELTA_X -
                  _options.rulerHeight) *
              _CUR_SCALE),
          posY: jsRound((jsParseInt(guide.line.guideLine.style.top) -
                  _CUR_DELTA_Y -
                  _options.rulerHeight) *
              _CUR_SCALE),
          dimension: guide.dimension,
        ),
    ];
  }

  /// Creates guides from a list returned by [getGuides].
  void setGuides(List<RulerGuide>? guides) {
    if (guides == null) return;
    for (final guide in guides) {
      _constructGuide(guide.dimension, guide.posX, guide.posY, null, true);
    }
  }

  /// Removes the rulers, the guides and every listener.
  void destroy() {
    clearGuides();
    _forEachRuler((ruler, _) => ruler.destroy());
    for (final corner in _corners) {
      corner.destroy();
    }
    _options.container.removeEventListener('mouseup', _mouseupJs);
    _theRulerDOM.parentNode!.removeChild(_theRulerDOM);
  }
}

class _Corner {
  _Corner(this.element, this.destroy);
  final web.HTMLElement element;
  final void Function() destroy;
}
