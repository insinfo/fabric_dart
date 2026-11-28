// Port of fabric.js `src/canvas/StaticCanvas.ts`.

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../collection.dart';
import '../common_methods.dart';
import '../config.dart';
import '../constants.dart';
import '../env/index.dart';
import '../gradient/gradient.dart';
import '../pattern/pattern.dart';
import '../point.dart';
import '../shapes/object/fabric_object.dart';
import '../shapes/text/text.dart';
import '../typedefs.dart';
import '../util/animation/animation_frame_provider.dart';
import '../util/animation/animation_registry.dart';
import '../util/internals/console.dart';
import '../util/internals/js_compat.dart';
import '../util/internals/uid.dart';
import '../util/lang_string.dart';
import '../util/misc/dom.dart' as dom;
import '../util/misc/matrix.dart';
import '../util/misc/object_enlive.dart';
import '../util/misc/pick.dart';
import '../util/misc/svg_export.dart';
import '../util/misc/to_fixed.dart';
import '../util/type_assertions.dart';
import 'dom_managers/static_canvas_dom_manager.dart';
import 'dom_managers/util.dart';
import 'static_canvas_options.dart';

/// Having both options in TCanvasSizeOptions set to true transform the call in a calcOffset
/// Better try to restrict with types to avoid confusion.
///
/// TS: `{ backstoreOnly?: boolean; cssOnly?: boolean }`
class TCanvasSizeOptions {
  const TCanvasSizeOptions({this.backstoreOnly = false, this.cssOnly = false});

  /// Builds the options from a JS-like map (`{'cssOnly': true}`).
  factory TCanvasSizeOptions.fromMap(Map<String, dynamic>? map) =>
      TCanvasSizeOptions(
        backstoreOnly: map?['backstoreOnly'] == true,
        cssOnly: map?['cssOnly'] == true,
      );

  final bool backstoreOnly;
  final bool cssOnly;
}

/// TS: `type PatternQuality = 'fast' | 'good' | 'best' | 'nearest' | 'bilinear';`
typedef PatternQuality = String;

/// TS: the `__cleanupTask` function with its `kill` property.
class _CleanupTask {
  _CleanupTask(this.run, this.kill);

  final void Function() run;
  final void Function([Object? reason]) kill;

  void call() => run();
}

/// Static canvas class
/// @see {@link http://fabric5.fabricjs.com/static_canvas|StaticCanvas demo}
/// @fires before:render
/// @fires after:render
/// @fires canvas:cleared
/// @fires object:added
/// @fires object:removed
///
/// Constructor: [el] is the id (`String`) of a canvas element or a
/// `web.HTMLCanvasElement` (when omitted a new canvas element is created);
/// [options] is a `Map` of [StaticCanvas] properties (TS `StaticCanvasOptions`).
class StaticCanvas extends CommonMethods with Collection {
  double width = 0;
  double height = 0;

  // background
  bool backgroundVpt = true;

  /// `String` or `TFiller` (Gradient / Pattern)
  Object? backgroundColor = '';
  FabricObject? backgroundImage;

  // overlay
  bool overlayVpt = true;

  /// `String` or `TFiller` (Gradient / Pattern)
  Object? overlayColor = '';
  FabricObject? overlayImage;

  FabricObject? clipPath;

  bool includeDefaultValues = true;

  // rendering config
  bool renderOnAddRemove = true;
  bool skipOffscreen = true;
  bool enableRetinaScaling = true;
  bool imageSmoothingEnabled = true;

  /// @todo move to Canvas
  bool controlsAboveOverlay = false;

  /// @todo move to Canvas
  bool allowTouchScrolling = false;

  TMat2D viewportTransform = <double>[...iMatrix];

  /// The viewport bounding box in scene plane coordinates, see {@link calcViewportBoundaries}
  late TCornerPoint vptCoords;

  /// A reference to the canvas actual HTMLCanvasElement.
  /// Can be use to read the raw pixels, but never write or manipulate
  /// @type HTMLCanvasElement
  web.HTMLCanvasElement? get lowerCanvasEl => elements.$lower?.el;

  web.CanvasRenderingContext2D? get contextContainer => elements.$lower?.ctx;

  /// If true the Canvas is in the process or has been disposed/destroyed.
  /// No more rendering operation will be executed on this canvas.
  /// @type boolean
  bool destroyed = false;

  /// Started the process of disposing but not done yet.
  /// WIll likely complete the render cycle already scheduled but stopping adding more.
  /// @type boolean
  bool disposed = false;

  /// TS: `_offset: { left: number; top: number }`
  TElementOffset $offset = TElementOffset();

  bool hasLostContext = false;

  int nextRenderHandle = 0;

  late StaticCanvasDOMManager elements;

  /// When true control drawing is skipped.
  /// This boolean is used to avoid toDataURL to export controls.
  /// Usage of this boolean to build up other flows and features is not supported
  /// @type Boolean
  /// @default false
  bool skipControlsDrawing = false;

  /// Controls the rendering of images under node-canvas.
  /// Has no effects on the browser context.
  PatternQuality patternQuality = 'best';

  static Map<String, dynamic> ownDefaults = staticCanvasDefaults;

  /// Polymorphic `this.constructor.ownDefaults`.
  Map<String, dynamic> get constructorOwnDefaults => StaticCanvas.ownDefaults;

  // reference to
  _CleanupTask? $$cleanupTask;

  static Map<String, dynamic> getDefaults() {
    return StaticCanvas.ownDefaults;
  }

  /// Polymorphic `(this.constructor as typeof StaticCanvas).getDefaults()`.
  Map<String, dynamic> constructorGetDefaults() => StaticCanvas.getDefaults();

  /// Polymorphic `new (this.constructor)(el, options)`, used by
  /// [cloneWithoutData]. Subclasses override it returning their own type.
  StaticCanvas constructorCreate([Object? el, Map<String, dynamic>? options]) =>
      StaticCanvas(el, options);

  StaticCanvas([Object? el, Map<String, dynamic>? options]) : super() {
    assign(constructorGetDefaults());
    set(options ?? <String, dynamic>{});
    initElements(el);
    $setDimensionsImpl(CSSDimensions(
      width: _orIfFalsy(width, elements.lower.el.width),
      height: _orIfFalsy(height, elements.lower.el.height),
    ));
    skipControlsDrawing = false;
    viewportTransform = <double>[...viewportTransform];
    calcViewportBoundaries();
  }

  /// JS `a || b || 0` for numbers.
  static double _orIfFalsy(double a, num b) {
    if (a != 0 && !a.isNaN) return a;
    if (b != 0 && !b.isNaN) return b.toDouble();
    return 0;
  }

  void initElements([Object? el]) {
    elements = StaticCanvasDOMManager(el);
  }

  // ---------------------------------------------------------------------------
  // dynamic properties

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'width':
        return width;
      case 'height':
        return height;
      case 'backgroundVpt':
        return backgroundVpt;
      case 'backgroundColor':
        return backgroundColor;
      case 'backgroundImage':
        return backgroundImage;
      case 'overlayVpt':
        return overlayVpt;
      case 'overlayColor':
        return overlayColor;
      case 'overlayImage':
        return overlayImage;
      case 'clipPath':
        return clipPath;
      case 'includeDefaultValues':
        return includeDefaultValues;
      case 'renderOnAddRemove':
        return renderOnAddRemove;
      case 'skipOffscreen':
        return skipOffscreen;
      case 'enableRetinaScaling':
        return enableRetinaScaling;
      case 'imageSmoothingEnabled':
        return imageSmoothingEnabled;
      case 'controlsAboveOverlay':
        return controlsAboveOverlay;
      case 'allowTouchScrolling':
        return allowTouchScrolling;
      case 'viewportTransform':
        return viewportTransform;
      case 'vptCoords':
        return vptCoords;
      case 'lowerCanvasEl':
        return lowerCanvasEl;
      case 'contextContainer':
        return contextContainer;
      case 'destroyed':
        return destroyed;
      case 'disposed':
        return disposed;
      case '_offset':
        return $offset;
      case 'hasLostContext':
        return hasLostContext;
      case 'nextRenderHandle':
        return nextRenderHandle;
      case 'elements':
        return elements;
      case 'skipControlsDrawing':
        return skipControlsDrawing;
      case 'patternQuality':
        return patternQuality;
      case 'svgViewportTransformation':
        return svgViewportTransformation;
      case '__cleanupTask':
        return $$cleanupTask;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'width':
        width = toDouble(value);
        break;
      case 'height':
        height = toDouble(value);
        break;
      case 'backgroundVpt':
        backgroundVpt = value == true;
        break;
      case 'backgroundColor':
        backgroundColor = value;
        break;
      case 'backgroundImage':
        backgroundImage = value as FabricObject?;
        break;
      case 'overlayVpt':
        overlayVpt = value == true;
        break;
      case 'overlayColor':
        overlayColor = value;
        break;
      case 'overlayImage':
        overlayImage = value as FabricObject?;
        break;
      case 'clipPath':
        clipPath = value as FabricObject?;
        break;
      case 'includeDefaultValues':
        includeDefaultValues = value == true;
        break;
      case 'renderOnAddRemove':
        renderOnAddRemove = value == true;
        break;
      case 'skipOffscreen':
        skipOffscreen = value == true;
        break;
      case 'enableRetinaScaling':
        enableRetinaScaling = value == true;
        break;
      case 'imageSmoothingEnabled':
        imageSmoothingEnabled = value == true;
        break;
      case 'controlsAboveOverlay':
        controlsAboveOverlay = value == true;
        break;
      case 'allowTouchScrolling':
        allowTouchScrolling = value == true;
        break;
      case 'viewportTransform':
        viewportTransform = toDoubleList(value);
        break;
      case 'vptCoords':
        vptCoords = value as TCornerPoint;
        break;
      case 'destroyed':
        destroyed = value == true;
        break;
      case 'disposed':
        disposed = value == true;
        break;
      case '_offset':
        $offset = value as TElementOffset;
        break;
      case 'hasLostContext':
        hasLostContext = value == true;
        break;
      case 'nextRenderHandle':
        nextRenderHandle = (value as num?)?.toInt() ?? 0;
        break;
      case 'elements':
        elements = value as StaticCanvasDOMManager;
        break;
      case 'skipControlsDrawing':
        skipControlsDrawing = value == true;
        break;
      case 'patternQuality':
        patternQuality = value as String;
        break;
      case 'svgViewportTransformation':
        svgViewportTransformation = value == true;
        break;
      case '__cleanupTask':
        $$cleanupTask = value as _CleanupTask?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  bool hasProperty(String key) {
    switch (key) {
      case 'width':
      case 'height':
      case 'backgroundVpt':
      case 'backgroundColor':
      case 'overlayVpt':
      case 'overlayColor':
      case 'includeDefaultValues':
      case 'renderOnAddRemove':
      case 'skipOffscreen':
      case 'enableRetinaScaling':
      case 'imageSmoothingEnabled':
      case 'controlsAboveOverlay':
      case 'allowTouchScrolling':
      case 'viewportTransform':
      case 'vptCoords':
      case 'lowerCanvasEl':
      case 'contextContainer':
      case '_offset':
      case 'hasLostContext':
      case 'nextRenderHandle':
      case 'elements':
      case 'skipControlsDrawing':
      case 'patternQuality':
      case 'svgViewportTransformation':
        return true;
      // optional TS properties: `key in this` only once assigned
      case 'backgroundImage':
        return backgroundImage != null;
      case 'overlayImage':
        return overlayImage != null;
      case 'clipPath':
        return clipPath != null;
      case 'destroyed':
      case 'disposed':
        return getProperty(key) == true;
      default:
        return super.hasProperty(key);
    }
  }

  // ---------------------------------------------------------------------------
  // collection

  @override
  int add(List<FabricObject> objects) {
    final size = super.add(objects);
    if (objects.isNotEmpty && renderOnAddRemove) {
      requestRenderAll();
    }
    return size;
  }

  @override
  int insertAt(int index, List<FabricObject> objects) {
    final size = super.insertAt(index, objects);
    if (objects.isNotEmpty && renderOnAddRemove) {
      requestRenderAll();
    }
    return size;
  }

  @override
  List<FabricObject> remove(List<FabricObject> objects) {
    final removed = super.remove(objects);
    if (removed.isNotEmpty && renderOnAddRemove) {
      requestRenderAll();
    }
    return removed;
  }

  @override
  void $onObjectAdded(FabricObject obj) {
    final objCanvas = obj.canvas;
    if (objCanvas != null && !identical(objCanvas, this)) {
      log(
        'warn',
        'Canvas is trying to add an object that belongs to a different canvas.\n'
            'Resulting to default behavior: removing object from previous canvas and adding to new canvas',
      );
      objCanvas.remove([obj]);
    }
    obj.$set('canvas', this);
    obj.setCoords();
    fire('object:added', {'target': obj});
    obj.fire('added', {'target': this});
  }

  @override
  void $onObjectRemoved(FabricObject obj) {
    obj.$set('canvas', null);
    fire('object:removed', {'target': obj});
    obj.fire('removed', {'target': this});
  }

  @override
  void $onStackOrderChanged([FabricObject? object]) {
    if (renderOnAddRemove) {
      requestRenderAll();
    }
  }

  /// @private
  /// @see https://developer.apple.com/library/safari/documentation/AudioVideo/Conceptual/HTML-canvas-guide/SettingUptheCanvas/SettingUptheCanvas.html
  /// @return {Number} retinaScaling if applied, otherwise 1;
  double getRetinaScaling() {
    return enableRetinaScaling ? getDevicePixelRatio().toDouble() : 1;
  }

  /// Calculates canvas element offset relative to the document
  /// This method is also attached as "resize" event handler of window
  TElementOffset calcOffset() {
    return $offset = elements.calcOffset();
  }

  /// Returns canvas width (in px)
  /// @return {Number}
  double getWidth() {
    return width;
  }

  /// Returns canvas height (in px)
  /// @return {Number}
  double getHeight() {
    return height;
  }

  /// Internal use only
  /// @protected
  ///
  /// [dimensions] is a `Partial<TSize | CSSDimensions>`: each value is a
  /// `num` (px) or, for css only changes, a `String` with unit.
  void $setDimensionsImpl(
    CSSDimensions dimensions, [
    TCanvasSizeOptions options = const TCanvasSizeOptions(),
  ]) {
    if (!options.cssOnly) {
      final dw = dimensions.width, dh = dimensions.height;
      // TS: `{ width: this.width, height: this.height, ...dimensions }`
      final size = TSize(
        width: dw == null ? width : _dimensionToDouble(dw),
        height: dh == null ? height : _dimensionToDouble(dh),
      );
      elements.setDimensions(size, getRetinaScaling());
      hasLostContext = true;
      width = size.width;
      height = size.height;
    }
    if (!options.backstoreOnly) {
      elements.setCSSDimensions(dimensions);
    }

    calcOffset();
  }

  static double _dimensionToDouble(Object value) {
    if (value is num) return value.toDouble();
    // PORT NOTE: a css string ('100%') reaching the backstore is coerced
    // by the DOM in JS; parseFloat is the closest equivalent.
    final parsed = jsParseFloat(value);
    return parsed.isNaN ? 0 : parsed;
  }

  /// Converts the user facing `dimensions` argument ([Map], [TSize] or
  /// [CSSDimensions]) to [CSSDimensions].
  static CSSDimensions _toCSSDimensions(Object dimensions) {
    if (dimensions is CSSDimensions) return dimensions;
    if (dimensions is TSize) {
      return CSSDimensions(width: dimensions.width, height: dimensions.height);
    }
    if (dimensions is Map) {
      return CSSDimensions(
        width: dimensions['width'],
        height: dimensions['height'],
      );
    }
    throw ArgumentError.value(dimensions, 'dimensions');
  }

  /// Sets dimensions (width, height) of this canvas instance. when options.cssOnly flag active you should also supply the unit of measure (px/%/em)
  /// @param {Object}        dimensions                    Object with width/height properties
  /// @param {Number|String} [dimensions.width]            Width of canvas element
  /// @param {Number|String} [dimensions.height]           Height of canvas element
  /// @param {Object}        [options]                     Options object
  /// @param {Boolean}       [options.backstoreOnly=false] Set the given dimensions only as canvas backstore dimensions
  /// @param {Boolean}       [options.cssOnly=false]       Set the given dimensions only as css dimensions
  ///
  /// PORT NOTE: [dimensions] may be a `Map` (`{'width': 100}`), a [TSize] or
  /// a [CSSDimensions]; [options] is a `Map` (`{'cssOnly': true}`) or a
  /// [TCanvasSizeOptions].
  void setDimensions(Object dimensions, [Object? options]) {
    final opts = options is TCanvasSizeOptions
        ? options
        : TCanvasSizeOptions.fromMap(options as Map<String, dynamic>?);
    $setDimensionsImpl(_toCSSDimensions(dimensions), opts);
    if (options == null || !opts.cssOnly) {
      requestRenderAll();
    }
  }

  /// Returns the canvas zoom level as the magnitude of the viewport scale.
  /// @return {Number}
  double getZoom() {
    return calcPlaneZoom(viewportTransform);
  }

  /// Sets viewport transformation of this canvas instance
  /// @param {Array} vpt a Canvas 2D API transform matrix
  void setViewportTransform(TMat2D vpt) {
    viewportTransform = vpt;
    calcViewportBoundaries();
    if (renderOnAddRemove) {
      requestRenderAll();
    }
  }

  /// Sets zoom level of this canvas instance, the zoom centered around point
  /// meaning that following zoom to point with the same point will have the visual
  /// effect of the zoom originating from that point. The point won't move.
  /// It has nothing to do with canvas center or visual center of the viewport.
  /// @param {Point} point to zoom with respect to
  /// @param {Number} value to set zoom to, less than 1 zooms out
  void zoomToPoint(Point point, double value) {
    // TODO: just change the scale, preserve other transformations
    final before = point;
    final TMat2D vpt = <double>[...viewportTransform];
    final newPoint = transformPoint(point, invertTransform(vpt));
    vpt[0] = value;
    vpt[3] = value;
    final after = transformPoint(newPoint, vpt);
    vpt[4] += before.x - after.x;
    vpt[5] += before.y - after.y;
    setViewportTransform(vpt);
  }

  /// Sets zoom level of this canvas instance
  /// @param {Number} value to set zoom to, less than 1 zooms out
  void setZoom(double value) {
    zoomToPoint(Point(0, 0), value);
  }

  /// Pan viewport so as to place point at top left corner of canvas
  /// @param {Point} point to move to
  void absolutePan(Point point) {
    final TMat2D vpt = <double>[...viewportTransform];
    vpt[4] = -point.x;
    vpt[5] = -point.y;
    return setViewportTransform(vpt);
  }

  /// Pans viewpoint relatively
  /// @param {Point} point (position vector) to move by
  void relativePan(Point point) {
    return absolutePan(
      Point(
        -point.x - viewportTransform[4],
        -point.y - viewportTransform[5],
      ),
    );
  }

  /// Returns &lt;canvas> element corresponding to this instance
  /// @return {HTMLCanvasElement}
  web.HTMLCanvasElement getElement() {
    return elements.lower.el;
  }

  /// Clears specified context of canvas element
  /// @param {CanvasRenderingContext2D} ctx Context to clear
  void clearContext(web.CanvasRenderingContext2D ctx) {
    ctx.clearRect(0, 0, width, height);
  }

  /// Returns context of canvas where objects are drawn
  /// @return {CanvasRenderingContext2D}
  web.CanvasRenderingContext2D getContext() {
    return elements.lower.ctx!;
  }

  /// Clears all contexts (background, main, top) of an instance
  void clear() {
    remove(getObjects());
    backgroundImage = null;
    overlayImage = null;
    backgroundColor = '';
    overlayColor = '';
    clearContext(getContext());
    fire('canvas:cleared');
    if (renderOnAddRemove) {
      requestRenderAll();
    }
  }

  /// Renders the canvas
  void renderAll() {
    cancelRequestedRender();
    if (destroyed) {
      return;
    }
    renderCanvas(getContext(), $objects);
  }

  /// Function created to be instance bound at initialization
  /// used in requestAnimationFrame rendering
  /// Let the fabricJS call it. If you call it manually you could have more
  /// animationFrame stacking on to of each other
  /// for an imperative rendering, use canvas.renderAll
  /// @private
  void renderAndReset() {
    nextRenderHandle = 0;
    renderAll();
  }

  /// Append a renderAll request to next animation frame.
  /// unless one is already in progress, in that case nothing is done
  /// a boolean flag will avoid appending more.
  void requestRenderAll() {
    if (nextRenderHandle == 0 && !disposed && !destroyed) {
      nextRenderHandle = requestAnimFrame((_) => renderAndReset());
    }
  }

  /// Calculate the position of the 4 corner of canvas with current viewportTransform.
  /// helps to determinate when an object is in the current rendering viewport
  TCornerPoint calcViewportBoundaries() {
    final width = this.width,
        height = this.height,
        iVpt = invertTransform(viewportTransform),
        a = transformPoint(Point(0, 0), iVpt),
        b = transformPoint(Point(width, height), iVpt),
        // we don't support vpt flipping
        // but the code is robust enough to mostly work with flipping
        min = a.min(b),
        max = a.max(b);
    return vptCoords = TCornerPoint(
      tl: min,
      tr: Point(max.x, min.y),
      bl: Point(min.x, max.y),
      br: max,
    );
  }

  void cancelRequestedRender() {
    if (nextRenderHandle != 0) {
      cancelAnimFrame(nextRenderHandle);
      nextRenderHandle = 0;
    }
  }

  void drawControls(web.CanvasRenderingContext2D ctx) {
    // Static canvas has no controls
  }

  /// Renders background, objects, overlay and controls.
  /// @param {CanvasRenderingContext2D} ctx
  /// @param {Array} objects to render
  void renderCanvas(
      web.CanvasRenderingContext2D ctx, List<FabricObject> objects) {
    if (destroyed) {
      return;
    }

    final v = viewportTransform, path = clipPath;
    calcViewportBoundaries();
    clearContext(ctx);
    ctx.imageSmoothingEnabled = imageSmoothingEnabled;
    // PORT NOTE: `ctx.patternQuality = this.patternQuality` is node-canvas
    // only and has no effect in the browser; not applied.
    fire('before:render', {'ctx': ctx});
    $renderBackground(ctx);

    ctx.save();
    //apply viewport transform once for all rendering process
    ctx.transform(v[0], v[1], v[2], v[3], v[4], v[5]);
    $renderObjects(ctx, objects);
    ctx.restore();
    if (!controlsAboveOverlay && !skipControlsDrawing) {
      drawControls(ctx);
    }
    if (path != null) {
      path.$set('canvas', this);
      // needed to setup a couple of variables
      // todo migrate to the newer one
      path.shouldCache();
      path.$transformDone = true;
      path.renderCache({'forClipping': true});
      drawClipPathOnCanvas(ctx, path);
    }
    $renderOverlay(ctx);
    if (controlsAboveOverlay && !skipControlsDrawing) {
      drawControls(ctx);
    }
    fire('after:render', {'ctx': ctx});

    final cleanupTask = $$cleanupTask;
    if (cleanupTask != null) {
      cleanupTask();
      $$cleanupTask = null;
    }
  }

  /// Paint the cached clipPath on the lowerCanvasEl
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void drawClipPathOnCanvas(
    web.CanvasRenderingContext2D ctx,
    FabricObject clipPath,
  ) {
    final v = viewportTransform;
    ctx.save();
    ctx.transform(v[0], v[1], v[2], v[3], v[4], v[5]);
    // DEBUG: uncomment this line, comment the following
    // ctx.globalAlpha = 0.4;
    ctx.globalCompositeOperation = 'destination-in';
    clipPath.transform(ctx);
    ctx.scale(1 / clipPath.zoomX!, 1 / clipPath.zoomY!);
    ctx.drawImage(
      clipPath.$cacheCanvas!,
      -clipPath.cacheTranslationX!,
      -clipPath.cacheTranslationY!,
    );
    ctx.restore();
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {Array} objects to render
  void $renderObjects(
      web.CanvasRenderingContext2D ctx, List<FabricObject> objects) {
    for (var i = 0, len = objects.length; i < len; ++i) {
      objects[i].render(ctx);
    }
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {string} property 'background' or 'overlay'
  void $renderBackgroundOrOverlay(
    web.CanvasRenderingContext2D ctx,
    String property,
  ) {
    final fill = getProperty('${property}Color'),
        object = getProperty('${property}Image') as FabricObject?,
        v = viewportTransform,
        needsVpt = getProperty('${property}Vpt') == true;
    final hasFill = _isTruthy(fill);
    if (!hasFill && object == null) {
      return;
    }
    final isAFiller = isFiller(fill);
    if (hasFill) {
      ctx.save();
      ctx.beginPath();
      ctx.moveTo(0, 0);
      ctx.lineTo(width, 0);
      ctx.lineTo(width, height);
      ctx.lineTo(0, height);
      ctx.closePath();
      ctx.fillStyle = isAFiller
          ? _fillerToLive(fill!, ctx /* this */)!
          : (fill as String).toJS;
      if (needsVpt) {
        ctx.transform(v[0], v[1], v[2], v[3], v[4], v[5]);
      }
      if (isAFiller) {
        ctx.transform(1, 0, 0, 1, _fillerOffsetX(fill!), _fillerOffsetY(fill));
        final m = _fillerTransform(fill);
        if (m != null) {
          ctx.transform(m[0], m[1], m[2], m[3], m[4], m[5]);
        }
      }
      ctx.fill();
      ctx.restore();
    }
    if (object != null) {
      ctx.save();
      final skipOffscreen = this.skipOffscreen;
      // if the object doesn't move with the viewport,
      // the offscreen concept does not apply;
      this.skipOffscreen = needsVpt;
      if (needsVpt) {
        ctx.transform(v[0], v[1], v[2], v[3], v[4], v[5]);
      }
      object.render(ctx);
      this.skipOffscreen = skipOffscreen;
      ctx.restore();
    }
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $renderBackground(web.CanvasRenderingContext2D ctx) {
    $renderBackgroundOrOverlay(ctx, 'background');
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $renderOverlay(web.CanvasRenderingContext2D ctx) {
    $renderBackgroundOrOverlay(ctx, 'overlay');
  }

  /// Returns coordinates of a center of canvas.
  /// @return {Point}
  Point getCenterPoint() {
    return Point(width / 2, height / 2);
  }

  /// Centers object horizontally in the canvas
  void centerObjectH(FabricObject object) {
    return $centerObject(
      object,
      Point(getCenterPoint().x, object.getCenterPoint().y),
    );
  }

  /// Centers object vertically in the canvas
  /// @param {FabricObject} object Object to center vertically
  void centerObjectV(FabricObject object) {
    return $centerObject(
      object,
      Point(object.getCenterPoint().x, getCenterPoint().y),
    );
  }

  /// Centers object vertically and horizontally in the canvas
  /// @param {FabricObject} object Object to center vertically and horizontally
  void centerObject(FabricObject object) {
    return $centerObject(object, getCenterPoint());
  }

  /// Centers object vertically and horizontally in the viewport
  /// @param {FabricObject} object Object to center vertically and horizontally
  void viewportCenterObject(FabricObject object) {
    return $centerObject(object, getVpCenter());
  }

  /// Centers object horizontally in the viewport, object.top is unchanged
  /// @param {FabricObject} object Object to center vertically and horizontally
  void viewportCenterObjectH(FabricObject object) {
    return $centerObject(
      object,
      Point(getVpCenter().x, object.getCenterPoint().y),
    );
  }

  /// Centers object Vertically in the viewport, object.top is unchanged
  /// @param {FabricObject} object Object to center vertically and horizontally
  void viewportCenterObjectV(FabricObject object) {
    return $centerObject(
      object,
      Point(object.getCenterPoint().x, getVpCenter().y),
    );
  }

  /// Calculate the point in canvas that correspond to the center of actual viewport.
  /// @return {Point} vpCenter, viewport center
  Point getVpCenter() {
    return transformPoint(
      getCenterPoint(),
      invertTransform(viewportTransform),
    );
  }

  /// @private
  /// @param {FabricObject} object Object to center
  /// @param {Point} center Center point
  void $centerObject(FabricObject object, Point center) {
    object.setXY(center, CENTER, CENTER);
    object.setCoords();
    if (renderOnAddRemove) {
      requestRenderAll();
    }
  }

  /// Returns dataless JSON representation of canvas
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {String} json string
  Map<String, dynamic> toDatalessJSON([List<String>? propertiesToInclude]) {
    return toDatalessObject(propertiesToInclude);
  }

  /// Returns object representation of canvas
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} object representation of an instance
  Map<String, dynamic> toObject([List<String>? propertiesToInclude]) {
    return $toObjectMethod('toObject', propertiesToInclude);
  }

  /// Returns Object representation of canvas
  /// this alias is provided because if you call JSON.stringify on an instance,
  /// the toJSON object will be invoked if it exists.
  /// Having a toJSON method means you can do JSON.stringify(myCanvas)
  /// JSON does not support additional properties because toJSON has its own signature
  /// @return {Object} JSON compatible object
  /// @see {@link http://fabric5.fabricjs.com/fabric-intro-part-3#serialization}
  /// @see {@link http://jsfiddle.net/fabricjs/pec86/|jsFiddle demo}
  /// @example <caption>JSON representation of canvas </caption>
  /// const json = canvas.toJSON();
  /// @example <caption>JSON representation of canvas </caption>
  /// const json = JSON.stringify(canvas);
  ///
  Map<String, dynamic> toJSON() {
    return toObject();
  }

  /// PORT NOTE: Dart's `jsonEncode` calls `toJson()` (lower case) on objects
  /// it can't encode directly; this alias makes `jsonEncode(canvas)` behave
  /// like `JSON.stringify(canvas)` in JS.
  Map<String, dynamic> toJson() => toJSON();

  /// Returns dataless object representation of canvas
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} object representation of an instance
  Map<String, dynamic> toDatalessObject([List<String>? propertiesToInclude]) {
    return $toObjectMethod('toDatalessObject', propertiesToInclude);
  }

  /// @private
  Map<String, dynamic> $toObjectMethod(
    TValidToObjectMethod methodName,
    List<String>? propertiesToInclude,
  ) {
    final clipPath = this.clipPath;
    final clipPathData = clipPath != null && !clipPath.excludeFromExport
        ? $toObject(clipPath, methodName, propertiesToInclude)
        : null;
    return <String, dynamic>{
      'version': VERSION,
      ...pick(this, propertiesToInclude ?? const <String>[]),
      'objects': $objects
          .where((object) => !object.excludeFromExport)
          .map((instance) =>
              $toObject(instance, methodName, propertiesToInclude))
          .toList(),
      ...$$serializeBgOverlay(methodName, propertiesToInclude),
      if (clipPathData != null) 'clipPath': clipPathData,
    };
  }

  /// @private
  Map<String, dynamic> $toObject(
    FabricObject instance,
    TValidToObjectMethod methodName,
    List<String>? propertiesToInclude,
  ) {
    bool? originalValue;

    if (!includeDefaultValues) {
      originalValue = instance.includeDefaultValues;
      instance.includeDefaultValues = false;
    }

    final props = propertiesToInclude ?? const <String>[];
    final object = methodName == 'toDatalessObject'
        ? instance.toDatalessObject(props)
        : instance.toObject(props);
    if (!includeDefaultValues) {
      instance.includeDefaultValues = originalValue == true;
    }
    return object;
  }

  /// @private
  Map<String, dynamic> $$serializeBgOverlay(
    TValidToObjectMethod methodName,
    List<String>? propertiesToInclude,
  ) {
    final data = <String, dynamic>{},
        bgImage = backgroundImage,
        overlayImage = this.overlayImage,
        bgColor = backgroundColor,
        overlayColor = this.overlayColor;

    if (isFiller(bgColor)) {
      if (!_fillerExcludeFromExport(bgColor!)) {
        data['background'] = _fillerToObject(bgColor, propertiesToInclude);
      }
    } else if (_isTruthy(bgColor)) {
      data['background'] = bgColor;
    }

    if (isFiller(overlayColor)) {
      if (!_fillerExcludeFromExport(overlayColor!)) {
        data['overlay'] = _fillerToObject(overlayColor, propertiesToInclude);
      }
    } else if (_isTruthy(overlayColor)) {
      data['overlay'] = overlayColor;
    }

    if (bgImage != null && !bgImage.excludeFromExport) {
      data['backgroundImage'] = $toObject(
        bgImage,
        methodName,
        propertiesToInclude,
      );
    }
    if (overlayImage != null && !overlayImage.excludeFromExport) {
      data['overlayImage'] = $toObject(
        overlayImage,
        methodName,
        propertiesToInclude,
      );
    }

    return data;
  }

  /* _TO_SVG_START_ */

  bool svgViewportTransformation = true;

  /// Returns SVG representation of canvas
  /// @param {Object} [options] Options object for SVG output
  /// @param {Boolean} [options.suppressPreamble=false] If true xml tag is not included
  /// @param {Object} [options.viewBox] SVG viewbox object
  /// @param {Number} [options.viewBox.x] x-coordinate of viewbox
  /// @param {Number} [options.viewBox.y] y-coordinate of viewbox
  /// @param {Number} [options.viewBox.width] Width of viewbox
  /// @param {Number} [options.viewBox.height] Height of viewbox
  /// @param {String} [options.encoding=UTF-8] Encoding of SVG output
  /// @param {String} [options.width] desired width of svg with or without units
  /// @param {String} [options.height] desired height of svg with or without units
  /// @param {Function} [reviver] Method for further parsing of svg elements, called after each fabric object converted into svg representation.
  /// @return {String} SVG string
  /// @see {@link http://fabric5.fabricjs.com/fabric-intro-part-3#serialization}
  /// @see {@link http://jsfiddle.net/fabricjs/jQ3ZZ/|jsFiddle demo}
  /// @example <caption>Normal SVG output</caption>
  /// var svg = canvas.toSVG();
  /// @example <caption>SVG output without preamble (without &lt;?xml ../>)</caption>
  /// var svg = canvas.toSVG({suppressPreamble: true});
  /// @example <caption>SVG output with viewBox attribute</caption>
  /// var svg = canvas.toSVG({
  ///   viewBox: {
  ///     x: 100,
  ///     y: 100,
  ///     width: 200,
  ///     height: 300
  ///   }
  /// });
  /// @example <caption>SVG output with different encoding (default: UTF-8)</caption>
  /// var svg = canvas.toSVG({encoding: 'ISO-8859-1'});
  /// @example <caption>Modify SVG output with reviver function</caption>
  /// var svg = canvas.toSVG(null, function(svg) {
  ///   return svg.replace('stroke-dasharray: ; stroke-linecap: butt; stroke-linejoin: miter; stroke-miterlimit: 10; ', '');
  /// });
  ///
  /// PORT NOTE: [options] is a `Map` (TS `TSVGExportOptions`) with keys
  /// `suppressPreamble` (bool), `viewBox` (Map with `x`, `y`, `width`,
  /// `height`), `encoding`, `width`, `height` (String) and `reviver`.
  String toSVG([Map<String, dynamic>? options, TSVGReviver? reviver]) {
    options ??= <String, dynamic>{};
    options['reviver'] = reviver;
    final markup = <String>[];

    $setSVGPreamble(markup, options);
    $setSVGHeader(markup, options);
    final clipPath = this.clipPath;
    if (clipPath != null) {
      markup.add(
        '<g clip-path="url(#${escapeXml(clipPath.clipPathId ?? '')})" >\n',
      );
    }
    $setSVGBgOverlayColor(markup, 'background');
    $setSVGBgOverlayImage(markup, 'backgroundImage', reviver);
    $setSVGObjects(markup, reviver);
    if (clipPath != null) {
      markup.add('</g>\n');
    }
    $setSVGBgOverlayColor(markup, 'overlay');
    $setSVGBgOverlayImage(markup, 'overlayImage', reviver);

    markup.add('</svg>');

    return markup.join('');
  }

  /// @private
  void $setSVGPreamble(List<String> markup, Map<String, dynamic> options) {
    if (options['suppressPreamble'] == true) {
      return;
    }
    final encoding = options['encoding'];
    markup.addAll([
      '<?xml version="1.0" encoding="',
      (encoding is String && encoding.isNotEmpty) ? encoding : 'UTF-8',
      '" standalone="no" ?>\n',
      '<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" ',
      '"http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">\n',
    ]);
  }

  /// @private
  void $setSVGHeader(List<String> markup, Map<String, dynamic> options) {
    final optWidth = options['width'], optHeight = options['height'];
    final width = _isTruthy(optWidth)
            ? (optWidth is num ? jsNumberToString(optWidth) : '$optWidth')
            : jsNumberToString(this.width),
        height = _isTruthy(optHeight)
            ? (optHeight is num ? jsNumberToString(optHeight) : '$optHeight')
            : jsNumberToString(this.height),
        NUM_FRACTION_DIGITS = config.NUM_FRACTION_DIGITS,
        optViewBox = options['viewBox'];
    String viewBox;
    if (optViewBox != null) {
      String n(Object? v) => v is num ? jsNumberToString(v) : '$v';
      viewBox =
          'viewBox="${n(optViewBox['x'])} ${n(optViewBox['y'])} ${n(optViewBox['width'])} ${n(optViewBox['height'])}" ';
    } else if (svgViewportTransformation) {
      final vpt = viewportTransform;
      String f(double v) => jsNumberToString(toFixed(v, NUM_FRACTION_DIGITS));
      viewBox =
          'viewBox="${f(-vpt[4] / vpt[0])} ${f(-vpt[5] / vpt[3])} ${f(this.width / vpt[0])} ${f(this.height / vpt[3])}" ';
    } else {
      viewBox =
          'viewBox="0 0 ${jsNumberToString(this.width)} ${jsNumberToString(this.height)}" ';
    }

    markup.addAll([
      '<svg ',
      'xmlns="http://www.w3.org/2000/svg" ',
      'xmlns:xlink="http://www.w3.org/1999/xlink" ',
      'version="1.1" ',
      'width="',
      width,
      '" ',
      'height="',
      height,
      '" ',
      viewBox,
      'xml:space="preserve">\n',
      '<desc>Created with Fabric.js ',
      VERSION,
      '</desc>\n',
      '<defs>\n',
      createSVGFontFacesMarkup(),
      createSVGRefElementsMarkup(),
      createSVGClipPathMarkup(options),
      '</defs>\n',
    ]);
  }

  String createSVGClipPathMarkup(Map<String, dynamic> options) {
    final clipPath = this.clipPath;
    if (clipPath != null) {
      clipPath.clipPathId = 'CLIPPATH_${uid()}';
      return '<clipPath id="${clipPath.clipPathId}" >\n${clipPath.toClipPathSVG(
        options['reviver'] as TSVGReviver?,
      )}</clipPath>\n';
    }
    return '';
  }

  /// Creates markup containing SVG referenced elements like patterns, gradients etc.
  /// @return {String}
  String createSVGRefElementsMarkup() {
    return ['background', 'overlay'].map((prop) {
      final fill = getProperty('${prop}Color');
      if (isFiller(fill)) {
        final shouldTransform = getProperty('${prop}Vpt') == true,
            vpt = viewportTransform;
        // otherwise circular dependency
        final object = TSize(
          width: width / (shouldTransform ? vpt[0] : 1),
          height: height / (shouldTransform ? vpt[3] : 1),
        );
        return _fillerToSVG(
          fill!,
          object,
          shouldTransform ? matrixToSVG(vpt) : '',
        );
      }
      // JS `[undefined].join('')` -> ''
      return '';
    }).join('');
  }

  /// Creates markup containing SVG font faces,
  /// font URLs for font faces must be collected by developers
  /// and are not extracted from the DOM by fabricjs
  /// @param {Array} objects Array of fabric objects
  /// @return {String}
  String createSVGFontFacesMarkup() {
    final objects = <FabricObject>[],
        fontList = <String, bool>{},
        fontPaths = config.fontPaths;

    void addObject(FabricObject object) {
      objects.add(object);
      if (isCollection(object)) {
        (object as Collection).$objects.forEach(addObject);
      }
    }

    $objects.forEach(addObject);

    for (final obj in objects) {
      if (!isTextObject(obj)) {
        continue;
      }
      final text = obj as FabricText;
      final Object? styles = text.styles;
      final fontFamily = text.fontFamily;
      if (fontList[fontFamily] == true || fontPaths[fontFamily] == null) {
        continue;
      }
      fontList[fontFamily] = true;
      if (styles == null) {
        continue;
      }
      if (styles is Map) {
        for (final styleRow in styles.values) {
          if (styleRow is! Map) continue;
          for (final style in styleRow.values) {
            final Object? ff = style is Map ? style['fontFamily'] : null;
            final family = ff is String ? ff : '';
            if (fontList[family] != true && fontPaths[family] != null) {
              fontList[family] = true;
            }
          }
        }
      }
    }

    final fontListMarkup = fontList.keys
        .map(
          (fontFamily) =>
              "\t\t@font-face {\n\t\t\tfont-family: '$fontFamily';\n\t\t\tsrc: url('${fontPaths[fontFamily]}');\n\t\t}\n",
        )
        .join('');

    if (fontListMarkup.isNotEmpty) {
      return '\t<style type="text/css"><![CDATA[\n$fontListMarkup]]></style>\n';
    }
    return '';
  }

  /// @private
  void $setSVGObjects(List<String> markup, [TSVGReviver? reviver]) {
    forEachObject((fabricObject, index, array) {
      if (fabricObject.excludeFromExport) {
        return;
      }
      $setSVGObject(markup, fabricObject, reviver);
    });
  }

  /// This is its own function because the Canvas ( non static ) requires extra code here
  /// @private
  void $setSVGObject(
    List<String> markup,
    FabricObject instance, [
    TSVGReviver? reviver,
  ]) {
    markup.add(instance.toSVG(reviver));
  }

  /// @private
  void $setSVGBgOverlayImage(
    List<String> markup,
    String property, [
    TSVGReviver? reviver,
  ]) {
    final bgOrOverlay = getProperty(property) as FabricObject?;
    if (bgOrOverlay != null && !bgOrOverlay.excludeFromExport) {
      markup.add(bgOrOverlay.toSVG(reviver));
    }
  }

  /// @TODO this seems to handle patterns but fail at gradients.
  /// @private
  void $setSVGBgOverlayColor(List<String> markup, String property) {
    final filler = getProperty('${property}Color');
    if (!_isTruthy(filler)) {
      return;
    }
    if (isFiller(filler)) {
      final repeat = filler is Pattern ? filler.repeat : '',
          finalWidth = width,
          finalHeight = height,
          shouldInvert = getProperty('${property}Vpt') == true,
          additionalTransform = shouldInvert
              ? matrixToSVG(invertTransform(viewportTransform))
              : '';
      final isAPattern = isPattern(filler!);
      final Object? source = filler is Pattern ? filler.source : null;
      final rectWidth =
          (repeat == 'repeat-y' || repeat == 'no-repeat') && isAPattern
              ? _sourceDimension(source, true)
              : finalWidth;
      final rectHeight =
          (repeat == 'repeat-x' || repeat == 'no-repeat') && isAPattern
              ? _sourceDimension(source, false)
              : finalHeight;
      markup.add(
        '<rect transform="$additionalTransform translate(${jsNumberToString(finalWidth / 2)},${jsNumberToString(finalHeight / 2)})" x="${jsNumberToString(_fillerOffsetX(filler) - finalWidth / 2)}" y="${jsNumberToString(_fillerOffsetY(filler) - finalHeight / 2)}" width="${jsNumberToString(rectWidth)}" height="${jsNumberToString(rectHeight)}" fill="url(#SVGID_${_fillerId(filler)})"></rect>\n',
      );
    } else {
      markup.addAll([
        '<rect x="0" y="0" width="100%" height="100%" ',
        'fill="',
        '$filler',
        '"',
        '></rect>\n',
      ]);
    }
  }
  /* _TO_SVG_END_ */

  /// Populates canvas with data from the specified JSON.
  /// JSON format must conform to the one of {@link fabric.Canvas#toJSON}
  ///
  /// **IMPORTANT**: It is recommended to abort loading tasks before calling this method to prevent race conditions and unnecessary networking
  ///
  /// @param {String|Object} json JSON string or object
  /// @param {Promise<FabricObject> | Promise<void> | void} [reviver] Method for further parsing of JSON elements, called after each fabric object created with the instance
  /// if creation was successfully or with defined error if not. If a FabricObject is returned in the reviver, and an error occurred, this instance will be used in place of that one witch generated error.
  /// @param {Object} [options] options
  /// @param {AbortSignal} [options.signal] see https://developer.mozilla.org/en-US/docs/Web/API/AbortController/signal
  /// @param {(url: string) => boolean | Promise<boolean>} [options.resourceValidator] validates an external resource URL before loading it; return `false` to skip it
  /// @return {Promise<Canvas | StaticCanvas>} instance
  /// @see {@link http://fabric5.fabricjs.com/fabric-intro-part-3#deserialization}
  /// @see {@link http://jsfiddle.net/fabricjs/fmgXt/|jsFiddle demo}
  /// @example <caption>loadFromJSON</caption>
  /// canvas.loadFromJSON(json).then((canvas) => canvas.requestRenderAll());
  /// @example <caption>loadFromJSON with reviver</caption>
  /// canvas.loadFromJSON(json, function(o, object, error) {
  ///   // `o` = json object
  ///   // `object` = fabric.Object instance or undefined
  ///   // `error` = FabricError or undefined
  ///   // ... do some stuff ...
  ///   if(error){
  ///      return new FabricText('placeholder-object');
  ///   }
  /// }).then((canvas) => {
  ///   ... canvas is restored, add your code.
  /// });
  ///
  /// PORT NOTE: [json] is a JSON `String` or a `Map`; [reviver] is the
  /// `EnlivenObjectOptions.reviver` function (see util/misc/object_enlive.dart);
  /// [options] is a `Map` (`signal`, `resourceValidator`, ...).
  Future<StaticCanvas> loadFromJSON(
    Object? json, [
    Function? reviver,
    Map<String, dynamic>? options,
  ]) async {
    if (json == null || (json is String && json.isEmpty)) {
      throw FabricError('`json` is undefined');
    }
    options ??= <String, dynamic>{};

    // parse json if it wasn't already
    final Map<String, dynamic> serialized = Map<String, dynamic>.of(
      json is String
          ? jsonDecode(json) as Map<String, dynamic>
          : (json as Map).cast<String, dynamic>(),
    );
    final objects = (serialized.remove('objects') as List?) ?? <dynamic>[];
    final backgroundImage = serialized['backgroundImage'],
        background = serialized['background'],
        overlayImage = serialized['overlayImage'],
        overlay = serialized['overlay'],
        clipPath = serialized['clipPath'];
    final renderOnAddRemove = this.renderOnAddRemove;
    this.renderOnAddRemove = false;

    try {
      final results = await Future.wait<dynamic>([
        enlivenObjects<FabricObject>(objects, <String, dynamic>{
          'reviver': reviver,
          ...options,
        }),
        enlivenObjectEnlivables(
          <String, dynamic>{
            'backgroundImage': backgroundImage,
            'backgroundColor': background,
            'overlayImage': overlayImage,
            'overlayColor': overlay,
            'clipPath': clipPath,
          },
          options,
        ),
      ], eagerError: true);
      final enlived = (results[0] as List).cast<FabricObject>();
      final enlivedMap = results[1] as Map<String, dynamic>;
      clear();
      add(enlived);
      // PORT NOTE: TS assigns the raw serialized `backgroundImage`,
      // `overlayImage` and `clipPath` here and overwrites them right after
      // with the enlived instances (`this.set(enlivedMap)`). The Dart fields
      // are typed (`FabricObject?`) and can't hold the raw maps, so those
      // keys are skipped; the end result is the same.
      set(Map<String, dynamic>.of(serialized)
        ..remove('backgroundImage')
        ..remove('overlayImage')
        ..remove('clipPath'));
      set(enlivedMap);
      return this;
    } finally {
      // also restore it when loading is rejected or aborted
      this.renderOnAddRemove = renderOnAddRemove;
    }
  }

  /// Clones canvas instance
  /// @param {string[]} [properties] Array of properties to include in the cloned canvas and children
  Future<StaticCanvas> clone([List<String>? properties]) {
    final data = toObject(properties);
    final canvas = cloneWithoutData();
    return canvas.loadFromJSON(data);
  }

  /// Clones canvas instance without cloning existing data.
  /// This essentially copies canvas dimensions since loadFromJSON does not affect canvas size.
  StaticCanvas cloneWithoutData() {
    final el = dom.createCanvasElementFor(TSize(width: width, height: height));
    return constructorCreate(el);
  }

  /// Exports canvas element to a dataurl image. Note that when multiplier is used, cropping is scaled appropriately
  /// @param {Object} [options] Options object
  /// @param {String} [options.format=png] The format of the output image. Either "jpeg" or "png"
  /// @param {Number} [options.quality=1] Quality level (0..1). Only used for jpeg.
  /// @param {Number} [options.multiplier=1] Multiplier to scale by, to have consistent
  /// @param {Number} [options.left] Cropping left offset. Introduced in v1.2.14
  /// @param {Number} [options.top] Cropping top offset. Introduced in v1.2.14
  /// @param {Number} [options.width] Cropping width. Introduced in v1.2.14
  /// @param {Number} [options.height] Cropping height. Introduced in v1.2.14
  /// @param {Boolean} [options.enableRetinaScaling] Enable retina scaling for clone image. Introduce in 2.0.0
  /// @param {(object: fabric.Object) => boolean} [options.filter] Function to filter objects.
  /// @return {String} Returns a data: URL containing a representation of the object in the format specified by options.format
  /// @see {@link https://jsfiddle.net/xsjua1rd/ demo}
  /// @example <caption>Generate jpeg dataURL with lower quality</caption>
  /// var dataURL = canvas.toDataURL({
  ///   format: 'jpeg',
  ///   quality: 0.8
  /// });
  /// @example <caption>Generate cropped png dataURL (clipping of canvas)</caption>
  /// var dataURL = canvas.toDataURL({
  ///   format: 'png',
  ///   left: 100,
  ///   top: 100,
  ///   width: 200,
  ///   height: 200
  /// });
  /// @example <caption>Generate double scaled png dataURL</caption>
  /// var dataURL = canvas.toDataURL({
  ///   format: 'png',
  ///   multiplier: 2
  /// });
  /// @example <caption>Generate dataURL with objects that overlap a specified object</caption>
  /// var myObject;
  /// var dataURL = canvas.toDataURL({
  ///   filter: (object) => object.isContainedWithinObject(myObject) || object.intersectsWithObject(myObject)
  /// });
  String toDataURL([TDataUrlOptions<FabricObject>? options]) {
    options ??= TDataUrlOptions<FabricObject>();
    final format = options.format ?? 'png',
        quality = options.quality ?? 1,
        multiplier = options.multiplier ?? 1,
        enableRetinaScaling = options.enableRetinaScaling ?? false;
    final finalMultiplier =
        multiplier * (enableRetinaScaling ? getRetinaScaling() : 1);

    return dom.toDataURL(
      toCanvasElement(finalMultiplier, options),
      format,
      quality,
    );
  }

  Future<web.Blob?> toBlob([TDataUrlOptions<FabricObject>? options]) {
    options ??= TDataUrlOptions<FabricObject>();
    final format = options.format ?? 'png',
        quality = options.quality ?? 1,
        multiplier = options.multiplier ?? 1,
        enableRetinaScaling = options.enableRetinaScaling ?? false;
    final finalMultiplier =
        multiplier * (enableRetinaScaling ? getRetinaScaling() : 1);

    return dom.toBlob(
      toCanvasElement(finalMultiplier, options),
      format,
      quality,
    );
  }

  /// Create a new HTMLCanvas element painted with the current canvas content.
  /// No need to resize the actual one or repaint it.
  /// Will transfer object ownership to a new canvas, paint it, and set everything back.
  /// This is an intermediary step used to get to a dataUrl but also it is useful to
  /// create quick image copies of a canvas without passing for the dataUrl string
  /// @param {Number} [multiplier] a zoom factor.
  /// @param {Object} [options] Cropping informations
  /// @param {Number} [options.left] Cropping left offset.
  /// @param {Number} [options.top] Cropping top offset.
  /// @param {Number} [options.width] Cropping width.
  /// @param {Number} [options.height] Cropping height.
  /// @param {(object: fabric.Object) => boolean} [options.filter] Function to filter objects.
  web.HTMLCanvasElement toCanvasElement([
    double multiplier = 1,
    TToCanvasElementOptions<FabricObject>? options,
  ]) {
    final optWidth = options?.width,
        optHeight = options?.height,
        left = options?.left,
        top = options?.top,
        filter = options?.filter;
    final scaledWidth =
            (_isTruthyNum(optWidth) ? optWidth! : width) * multiplier,
        scaledHeight =
            (_isTruthyNum(optHeight) ? optHeight! : height) * multiplier,
        zoom = getZoom(),
        originalWidth = width,
        originalHeight = height,
        originalSkipControlsDrawing = skipControlsDrawing,
        newZoom = zoom * multiplier,
        vp = viewportTransform,
        translateX = (vp[4] - (left ?? 0)) * multiplier,
        translateY = (vp[5] - (top ?? 0)) * multiplier,
        newVp = <double>[newZoom, 0, 0, newZoom, translateX, translateY],
        originalRetina = enableRetinaScaling,
        canvasEl = dom.createCanvasElementFor(TSize(
          width: scaledWidth,
          height: scaledHeight,
        )),
        objectsToRender = filter != null
            ? $objects.where((obj) => filter(obj)).toList()
            : $objects;
    enableRetinaScaling = false;
    viewportTransform = newVp;
    width = scaledWidth;
    height = scaledHeight;
    skipControlsDrawing = true;
    try {
      calcViewportBoundaries();
      renderCanvas(
        canvasEl.getContext('2d') as web.CanvasRenderingContext2D,
        objectsToRender,
      );
    } finally {
      viewportTransform = vp;
      width = originalWidth;
      height = originalHeight;
      calcViewportBoundaries();
      enableRetinaScaling = originalRetina;
      skipControlsDrawing = originalSkipControlsDrawing;
    }
    return canvasEl;
  }

  /// Waits until rendering has settled to destroy the canvas
  /// @returns {Promise<boolean>} a promise resolving to `true` once the canvas has been destroyed or to `false` if the canvas has was already destroyed
  /// @throws if aborted by a consequent call
  Future<bool> dispose() {
    if (!disposed) {
      elements.cleanupDOM(TSize(width: width, height: height));
    }
    runningAnimations.cancelByCanvas(this);
    disposed = true;
    final completer = Completer<bool>();
    final task = _CleanupTask(
      () {
        destroy();
        completer.complete(true);
      },
      ([Object? reason]) {
        if (!completer.isCompleted) {
          completer.completeError(reason ?? 'aborted');
        }
      },
    );
    final previousTask = $$cleanupTask;
    if (previousTask != null) {
      previousTask.kill('aborted');
    }

    if (destroyed) {
      completer.complete(false);
    } else if (nextRenderHandle != 0) {
      $$cleanupTask = task;
    } else {
      // errors thrown by the executor reject the promise in JS
      try {
        task();
      } catch (error, stackTrace) {
        if (!completer.isCompleted) {
          completer.completeError(error, stackTrace);
        }
      }
    }
    return completer.future;
  }

  /// Clears the canvas element, disposes objects and frees resources.
  ///
  /// Invoked as part of the **async** operation of {@link dispose}.
  ///
  /// **CAUTION**:
  ///
  /// This method is **UNSAFE**.
  /// You may encounter a race condition using it if there's a requested render.
  /// Call this method only if you are sure rendering has settled.
  /// Consider using {@link dispose} as it is **SAFE**
  ///
  /// @private
  void destroy() {
    destroyed = true;
    cancelRequestedRender();
    forEachObject((object, index, array) => object.dispose());
    $objects = <FabricObject>[];
    final backgroundImage = this.backgroundImage;
    if (backgroundImage != null) {
      backgroundImage.dispose();
    }
    this.backgroundImage = null;
    final overlayImage = this.overlayImage;
    if (overlayImage != null) {
      overlayImage.dispose();
    }
    this.overlayImage = null;
    elements.dispose();
  }

  /// Returns a string representation of an instance
  /// @return {String} string representation of an instance
  @override
  String toString() {
    return '#<Canvas (${jsNumberToString(complexity())}): { objects: ${$objects.length} }>';
  }
}

// -----------------------------------------------------------------------------
// private helpers (JS semantics / TFiller union access)

/// JS truthiness for the values used here (`''`, `null`, `0`, `false`, NaN).
bool _isTruthy(Object? value) {
  if (value == null) return false;
  if (value is bool) return value;
  if (value is String) return value.isNotEmpty;
  if (value is num) return value != 0 && !value.isNaN;
  return true;
}

bool _isTruthyNum(double? value) => value != null && value != 0 && !value.isNaN;

JSAny? _fillerToLive(Object filler, web.CanvasRenderingContext2D ctx) {
  if (filler is Gradient) return filler.toLive(ctx);
  if (filler is Pattern) return filler.toLive(ctx);
  return null;
}

double _fillerOffsetX(Object filler) {
  if (filler is Gradient) return filler.offsetX;
  if (filler is Pattern) return filler.offsetX;
  return 0;
}

double _fillerOffsetY(Object filler) {
  if (filler is Gradient) return filler.offsetY;
  if (filler is Pattern) return filler.offsetY;
  return 0;
}

/// TS: `fill.gradientTransform || fill.patternTransform`
TMat2D? _fillerTransform(Object filler) {
  if (filler is Gradient) return filler.gradientTransform;
  if (filler is Pattern) return filler.patternTransform;
  return null;
}

bool _fillerExcludeFromExport(Object filler) {
  if (filler is Gradient) return filler.excludeFromExport == true;
  if (filler is Pattern) return filler.excludeFromExport == true;
  return false;
}

Map<String, dynamic>? _fillerToObject(
    Object filler, List<String>? propertiesToInclude) {
  if (filler is Gradient) {
    return filler.toObject(propertiesToInclude ?? const <String>[]);
  }
  if (filler is Pattern) {
    return filler.toObject(propertiesToInclude ?? const <String>[]);
  }
  return null;
}

Object? _fillerId(Object filler) {
  if (filler is Gradient) return filler.id;
  if (filler is Pattern) return filler.id;
  return null;
}

String _fillerToSVG(Object filler, TSize object, String additionalTransform) {
  if (filler is Gradient) {
    // PORT NOTE: TS passes a fake object literal
    // `{ isType: () => false, width, height }` ("otherwise circular
    // dependency"); Dart needs a real `FabricObject` for the typed signature,
    // so a bare instance carrying only width/height is used.
    return filler.toSVG(
      FabricObject(<String, dynamic>{
        'width': object.width,
        'height': object.height,
      }),
      additionalTransform: additionalTransform,
    );
  }
  if (filler is Pattern) {
    return filler.toSVG(object);
  }
  return '';
}

/// `(filler.source as HTMLImageElement).width / height`
double _sourceDimension(Object? source, bool isWidth) {
  if (source == null) return 0;
  final jsSource = source as JSObject;
  if (jsSource.isA<web.HTMLImageElement>()) {
    final img = jsSource as web.HTMLImageElement;
    return (isWidth ? img.width : img.height).toDouble();
  }
  if (jsSource.isA<web.HTMLCanvasElement>()) {
    final canvas = jsSource as web.HTMLCanvasElement;
    return (isWidth ? canvas.width : canvas.height).toDouble();
  }
  return 0;
}
