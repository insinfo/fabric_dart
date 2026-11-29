// Port of fabric.js `src/shapes/Object/Object.ts`.
//
// PORT NOTES:
// * The TS class `FabricObject` of this module is named [BaseFabricObject]
//   (see PORTING_GUIDE §3).
// * `clone()` uses the class registry (`classRegistry.getClass(constructorType)
//   .fromObject`) instead of `this.constructor.fromObject`, because Dart has no
//   polymorphic statics. Custom subclasses must be registered to be cloned.
// * `(this.constructor as typeof FabricObject).colorProperties` is exposed as
//   [BaseFabricObject.constructorColorProperties].
// * Style declarations passed to `$setStrokeStyles` / `$setFillStyles` are
//   `Map<String, dynamic>` (TS passes `this` or a text style declaration).

import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../cache.dart';
import '../../canvas/canvas.dart';
import '../../canvas/static_canvas.dart';
import '../../class_registry.dart';
import '../../collection.dart';
import '../../common_methods.dart';
import '../../config.dart';
import '../../constants.dart';
import '../../env/index.dart';
import '../../gradient/gradient.dart';
import '../../pattern/pattern.dart';
import '../../point.dart';
import '../../shadow.dart';
import '../../typedefs.dart';
import '../../util/animation/animate.dart';
import '../../util/animation/animation_registry.dart';
import '../../util/internals/console.dart';
import '../../util/internals/js_compat.dart' show jsRound;
import '../../util/misc/cap_value.dart';
import '../../util/misc/dom.dart' as dom;
import '../../util/misc/matrix.dart';
import '../../util/misc/object_enlive.dart';
import '../../util/misc/object_transforms.dart';
import '../../util/misc/pick.dart';
import '../../util/misc/plane_change.dart';
import '../../util/misc/to_fixed.dart';
import '../group.dart';
import '../image.dart';
import 'default_values.dart' as dv;
import 'fabric_object.dart';
import 'object_geometry.dart';

/// TS: `type Ancestors = [FabricObject | Group] | [FabricObject | Group, ...Group[]] | Group[]`
typedef Ancestors = List<BaseFabricObject>;

/// Signature of [BaseFabricObject.$fromObject] (TS `static _fromObject`).
typedef TFromObjectImpl = Future<T> Function<T>(
  Map<String, dynamic> object, {
  Map<String, dynamic>? options,
  String? extraParam,
  T Function(Map<String, dynamic> options)? create,
  T Function(dynamic extra, Map<String, dynamic> options)? createWithExtra,
});

/// TS: `type AncestryComparison`
class AncestryComparison {
  AncestryComparison({
    required this.common,
    required this.fork,
    required this.otherFork,
  });

  /// common ancestors of `this` and`other`(may include`this` | `other`)
  Ancestors common;

  /// ancestors that are of `this` only
  Ancestors fork;

  /// ancestors that are of `other` only
  Ancestors otherFork;
}

/// TS: `type ObjectToCanvasElementOptions`
class ObjectToCanvasElementOptions {
  ObjectToCanvasElementOptions({
    this.format,
    this.multiplier,
    this.left,
    this.top,
    this.width,
    this.height,
    this.enableRetinaScaling,
    this.withoutTransform,
    this.withoutShadow,
    this.viewportTransform,
    this.canvasProvider,
    this.quality,
  });

  /// Builds the options from a JS-like options map.
  factory ObjectToCanvasElementOptions.fromMap(Map<String, dynamic> map) =>
      ObjectToCanvasElementOptions(
        format: map['format'] as String?,
        multiplier: toDoubleOrNull(map['multiplier']),
        left: toDoubleOrNull(map['left']),
        top: toDoubleOrNull(map['top']),
        width: toDoubleOrNull(map['width']),
        height: toDoubleOrNull(map['height']),
        enableRetinaScaling: map['enableRetinaScaling'] as bool?,
        withoutTransform: map['withoutTransform'] as bool?,
        withoutShadow: map['withoutShadow'] as bool?,
        viewportTransform: map['viewportTransform'] as bool?,
        canvasProvider: map['canvasProvider'] as StaticCanvas Function(
            web.HTMLCanvasElement el)?,
        quality: toDoubleOrNull(map['quality']),
      );

  ImageFormat? format;

  /// Multiplier to scale by
  double? multiplier;

  /// Cropping left offset. Introduced in v1.2.14
  double? left;

  /// Cropping top offset. Introduced in v1.2.14
  double? top;

  /// Cropping width. Introduced in v1.2.14
  double? width;

  /// Cropping height. Introduced in v1.2.14
  double? height;

  /// Enable retina scaling for clone image. Introduce in 1.6.4
  bool? enableRetinaScaling;

  /// Remove current object transform ( no scale , no angle, no flip, no skew ). Introduced in 2.3.4
  bool? withoutTransform;

  /// Remove current object shadow. Introduced in 2.4.2
  bool? withoutShadow;

  /// Account for canvas viewport transform
  bool? viewportTransform;

  /// Function to create the output canvas to export onto
  StaticCanvas Function(web.HTMLCanvasElement el)? canvasProvider;

  /// TS `toDataURLOptions.quality` (only used by toDataURL / toBlob).
  double? quality;
}

/// TS: `type toDataURLOptions = ObjectToCanvasElementOptions & { quality?: number }`
typedef ToDataURLOptions = ObjectToCanvasElementOptions;

/// TS: `type DrawContext = { parentClipPaths, width, height, cacheTranslationX,
/// cacheTranslationY, zoomX, zoomY } | Record<string, never>`.
/// The empty TS object `{}` is `DrawContext()`.
class DrawContext {
  DrawContext({
    this.parentClipPaths,
    this.width,
    this.height,
    this.cacheTranslationX,
    this.cacheTranslationY,
    this.zoomX,
    this.zoomY,
  });

  List<FabricObject>? parentClipPaths;
  double? width;
  double? height;
  double? cacheTranslationX;
  double? cacheTranslationY;
  double? zoomX;
  double? zoomY;
}

/// Offsets returned by `_applyPatternGradientTransform`.
typedef TPatternOffsets = ({double offsetX, double offsetY});

bool _truthy(Object? value) {
  if (value == null || value == false) return false;
  if (value is num) return value != 0 && !value.isNaN;
  if (value is String) return value.isNotEmpty;
  return true;
}

bool _isFiller(Object? value) => value is Gradient || value is Pattern;

/// PORT NOTE: TS stores whatever value is assigned to a numeric property and
/// coerces it later with `Number(value)` (e.g. `getSafeSvgStyleNumber`), so an
/// unparsable string behaves as `NaN`. Dart fields are typed, so strings are
/// coerced on assignment with the same JS `Number()` semantics (instead of
/// silently falling back to a default) to keep that observable behavior.
double _jsNumber(Object? value, double fallback) {
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 0;
    return double.tryParse(trimmed) ?? double.nan;
  }
  return toDouble(value, fallback);
}

/// Root object class from which all 2d shape classes inherit from
/// @see {@link http://fabric5.fabricjs.com/fabric-intro-part-1#objects}
///
/// @fires added
/// @fires removed
///
/// @fires selected
/// @fires deselected
///
/// @fires rotating
/// @fires scaling
/// @fires moving
/// @fires skewing
/// @fires modified
///
/// @fires mousedown
/// @fires mouseup
/// @fires mouseover
/// @fires mouseout
/// @fires mousewheel
/// @fires mousedblclick
///
/// @fires dragover
/// @fires dragenter
/// @fires dragleave
/// @fires drop
class BaseFabricObject extends ObjectGeometry {
  double minScaleLimit = 0;

  double opacity = 1;

  /// 'fill' | 'stroke'
  String paintFirst = FILL;

  /// `String`, `Gradient`, `Pattern` or `null`.
  Object? fill = 'rgb(0,0,0)';

  /// CanvasFillRule
  String fillRule = 'nonzero';

  /// `String`, `Gradient`, `Pattern` or `null`.
  Object? stroke;
  List<double>? strokeDashArray;
  double strokeDashOffset = 0;

  /// CanvasLineCap
  String strokeLineCap = 'butt';

  /// CanvasLineJoin
  String strokeLineJoin = 'miter';
  double strokeMiterLimit = 4;

  /// GlobalCompositeOperation
  String globalCompositeOperation = 'source-over';
  String backgroundColor = '';

  Shadow? shadow;

  bool visible = true;

  bool includeDefaultValues = true;
  bool excludeFromExport = false;

  bool objectCaching = true;

  FabricObject? clipPath;
  bool inverted = false;
  bool absolutePositioned = false;
  bool centeredRotation = true;
  bool centeredScaling = false;

  /// This list of properties is used to check if the state of an object is changed.
  /// This state change now is only used for children of groups to understand if a group
  /// needs its cache regenerated during a .set call
  /// @type Array
  static List<String> stateProperties = dv.stateProperties;

  /// TS: `(this.constructor as typeof FabricObject).stateProperties`
  List<String> get constructorStateProperties =>
      BaseFabricObject.stateProperties;

  /// List of properties to consider when checking if cache needs refresh
  /// Those properties are checked by
  /// calls to Object.set(key, value). If the key is in this list, the object is marked as dirty
  /// and refreshed at the next render
  /// @type Array
  static List<String> cacheProperties = dv.cacheProperties;

  /// TS: `(this.constructor as typeof FabricObject).cacheProperties`
  List<String> get constructorCacheProperties =>
      BaseFabricObject.cacheProperties;

  /// When set to `true`, object's cache will be rerendered next render call.
  /// since 1.7.0
  /// @type Boolean
  /// @default true
  bool dirty = true;

  /// Quick access for the _cacheCanvas rendering context
  /// This is part of the objectCaching feature
  /// since 1.7.0
  /// @type boolean
  /// @default undefined
  /// @private
  web.CanvasRenderingContext2D? $cacheContext;

  /// A reference to the HTMLCanvasElement that is used to contain the cache of the object
  /// this canvas element is resized and cleared as needed
  /// Is marked private, you can read it, don't use it since it is handled by fabric
  /// since 1.7.0
  /// @type HTMLCanvasElement
  /// @default undefined
  /// @private
  web.HTMLCanvasElement? $cacheCanvas;

  /// zoom level used on the cacheCanvas to draw the cache, X axe
  /// since 1.7.0
  /// @type number
  /// @default undefined
  /// @private
  double? zoomX;

  /// zoom level used on the cacheCanvas to draw the cache, Y axe
  /// since 1.7.0
  /// @type number
  /// @default undefined
  /// @private
  double? zoomY;

  /// zoom level used on the cacheCanvas to draw the cache, Y axe
  /// since 1.7.0
  /// @type number
  /// @default undefined
  /// @private
  double? cacheTranslationX;

  /// translation of the cacheCanvas away from the center, for subpixel accuracy and crispness
  /// since 1.7.0
  /// @type number
  /// @default undefined
  /// @private
  double? cacheTranslationY;

  /// Indicate if the object is sitting on a cache dedicated to it
  /// or is part of a larger cache for many object ( a group for example)
  /// @type number
  /// @default undefined
  /// @private
  bool? ownCaching;

  /// Private. indicates if the object inside a group is on a transformed context or not
  /// or is part of a larger cache for many object ( a group for example)
  /// @type boolean
  /// @default undefined
  /// @private
  bool? $transformDone;

  // #region Object stacking methods

  /// A reference to the parent of the object
  /// Used to keep the original parent ref when the object has been added to an ActiveSelection, hence loosing the `group` ref
  Group? parent;

  static Map<String, dynamic> ownDefaults = dv.fabricObjectDefaultValues;

  /// TS: `(this.constructor as typeof X).ownDefaults`
  Map<String, dynamic> get constructorOwnDefaults =>
      BaseFabricObject.ownDefaults;

  static Map<String, dynamic> getDefaults() {
    return BaseFabricObject.ownDefaults;
  }

  /// TS: `(this.constructor as typeof FabricObject).getDefaults()`
  Map<String, dynamic> constructorGetDefaults() =>
      BaseFabricObject.getDefaults();

  /// The class type.
  /// This is used for serialization and deserialization purposes and internally it can be used
  /// to identify classes.
  /// When we transform a class in a plain JS object we need a way to recognize which class it was,
  /// and the type is the way we do that. It has no other purposes and you should not give one.
  /// Hard to reach on instances and please do not use to drive instance's logic (this.constructor.type).
  /// To idenfity a class use instanceof class ( instanceof Rect ).
  /// We do not do that in fabricJS code because we want to try to have code splitting possible.
  static const String classType = 'FabricObject';

  /// TS: `(this.constructor as typeof FabricObject).type`
  String get constructorType => classType;

  /// Legacy identifier of the class. Prefer using utils like isType or instanceOf
  /// Will be removed in fabric 7 or 8.
  /// The setter exists to avoid type errors in old code and possibly current deserialization code.
  /// DO NOT build new code around this type value
  /// @TODO add sustainable warning message
  /// @type string
  /// @deprecated
  String get type {
    final name = constructorType;
    if (name == 'FabricObject') {
      return 'object';
    }
    return name.toLowerCase();
  }

  set type(String value) {
    log('warn', 'Setting type has no effect', value);
  }

  /// Constructor
  /// @param {Object} [options] Options object
  BaseFabricObject([Map<String, dynamic>? options]) : super() {
    assign(BaseFabricObject.ownDefaults);
    setOptions(options);
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'type':
        return type;
      case 'minScaleLimit':
        return minScaleLimit;
      case 'opacity':
        return opacity;
      case 'paintFirst':
        return paintFirst;
      case 'fill':
        return fill;
      case 'fillRule':
        return fillRule;
      case 'stroke':
        return stroke;
      case 'strokeDashArray':
        return strokeDashArray;
      case 'strokeDashOffset':
        return strokeDashOffset;
      case 'strokeLineCap':
        return strokeLineCap;
      case 'strokeLineJoin':
        return strokeLineJoin;
      case 'strokeMiterLimit':
        return strokeMiterLimit;
      case 'globalCompositeOperation':
        return globalCompositeOperation;
      case 'backgroundColor':
        return backgroundColor;
      case 'shadow':
        return shadow;
      case 'visible':
        return visible;
      case 'includeDefaultValues':
        return includeDefaultValues;
      case 'excludeFromExport':
        return excludeFromExport;
      case 'objectCaching':
        return objectCaching;
      case 'clipPath':
        return clipPath ?? extraProperties['clipPath'];
      case 'inverted':
        return inverted;
      case 'absolutePositioned':
        return absolutePositioned;
      case 'centeredRotation':
        return centeredRotation;
      case 'centeredScaling':
        return centeredScaling;
      case 'dirty':
        return dirty;
      case '_cacheContext':
        return $cacheContext;
      case '_cacheCanvas':
        return $cacheCanvas;
      case 'zoomX':
        return zoomX;
      case 'zoomY':
        return zoomY;
      case 'cacheTranslationX':
        return cacheTranslationX;
      case 'cacheTranslationY':
        return cacheTranslationY;
      case 'ownCaching':
        return ownCaching;
      case '_transformDone':
        return $transformDone;
      case 'parent':
        return parent;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'type':
        type = value.toString();
        break;
      case 'minScaleLimit':
        minScaleLimit = toDouble(value);
        break;
      case 'opacity':
        opacity = _jsNumber(value, 1);
        break;
      case 'paintFirst':
        paintFirst = (value ?? FILL) as String;
        break;
      case 'fill':
        fill = value;
        break;
      case 'fillRule':
        fillRule = (value ?? 'nonzero') as String;
        break;
      case 'stroke':
        stroke = value;
        break;
      case 'strokeDashArray':
        strokeDashArray = value is List
            ? value.map((e) => _jsNumber(e, 0)).toList()
            : toDoubleListOrNull(value);
        break;
      case 'strokeDashOffset':
        strokeDashOffset = _jsNumber(value, 0);
        break;
      case 'strokeLineCap':
        strokeLineCap = (value ?? 'butt') as String;
        break;
      case 'strokeLineJoin':
        strokeLineJoin = (value ?? 'miter') as String;
        break;
      case 'strokeMiterLimit':
        strokeMiterLimit = _jsNumber(value, 4);
        break;
      case 'globalCompositeOperation':
        globalCompositeOperation = (value ?? 'source-over') as String;
        break;
      case 'backgroundColor':
        backgroundColor = (value ?? '') as String;
        break;
      case 'shadow':
        shadow = value as Shadow?;
        break;
      case 'visible':
        visible = identical(value, true);
        break;
      case 'includeDefaultValues':
        includeDefaultValues = identical(value, true);
        break;
      case 'excludeFromExport':
        excludeFromExport = identical(value, true);
        break;
      case 'objectCaching':
        objectCaching = identical(value, true);
        break;
      case 'clipPath':
        // PORT NOTE: during SVG parsing fabric temporarily stores the raw
        // `url(#id)` string in `clipPath` (ElementsParser resolves it later).
        // The typed field can't hold a String, so it is parked in
        // extraProperties and returned by getProperty('clipPath').
        if (value is FabricObject?) {
          extraProperties.remove('clipPath');
          clipPath = value;
        } else {
          clipPath = null;
          extraProperties['clipPath'] = value;
        }
        break;
      case 'inverted':
        inverted = identical(value, true);
        break;
      case 'absolutePositioned':
        absolutePositioned = identical(value, true);
        break;
      case 'centeredRotation':
        centeredRotation = identical(value, true);
        break;
      case 'centeredScaling':
        centeredScaling = identical(value, true);
        break;
      case 'dirty':
        dirty = identical(value, true);
        break;
      case '_cacheContext':
        $cacheContext = value as web.CanvasRenderingContext2D?;
        break;
      case '_cacheCanvas':
        $cacheCanvas = value as web.HTMLCanvasElement?;
        break;
      case 'zoomX':
        zoomX = toDoubleOrNull(value);
        break;
      case 'zoomY':
        zoomY = toDoubleOrNull(value);
        break;
      case 'cacheTranslationX':
        cacheTranslationX = toDoubleOrNull(value);
        break;
      case 'cacheTranslationY':
        cacheTranslationY = toDoubleOrNull(value);
        break;
      case 'ownCaching':
        ownCaching = value as bool?;
        break;
      case '_transformDone':
        $transformDone = value as bool?;
        break;
      case 'parent':
        parent = value as Group?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static const Set<String> _ownKeys = <String>{
    'type',
    'minScaleLimit',
    'opacity',
    'paintFirst',
    'fill',
    'fillRule',
    'stroke',
    'strokeDashArray',
    'strokeDashOffset',
    'strokeLineCap',
    'strokeLineJoin',
    'strokeMiterLimit',
    'globalCompositeOperation',
    'backgroundColor',
    'shadow',
    'visible',
    'includeDefaultValues',
    'excludeFromExport',
    'objectCaching',
    'clipPath',
    'inverted',
    'absolutePositioned',
    'centeredRotation',
    'centeredScaling',
    'dirty',
    '_cacheContext',
    '_cacheCanvas',
    'zoomX',
    'zoomY',
    'cacheTranslationX',
    'cacheTranslationY',
    'ownCaching',
    '_transformDone',
    'parent',
  };

  @override
  bool hasProperty(String key) =>
      _ownKeys.contains(key) || super.hasProperty(key);

  /// Create a the canvas used to keep the cached copy of the object
  /// @private
  void $createCacheCanvas() {
    $cacheCanvas = dom.createCanvasElement();
    $cacheContext =
        $cacheCanvas!.getContext('2d') as web.CanvasRenderingContext2D?;
    $updateCacheCanvas();
    // if canvas gets created, is empty, so dirty.
    dirty = true;
  }

  /// Limit the cache dimensions so that X * Y do not cross config.perfLimitSizeTotal
  /// and each side do not cross fabric.cacheSideLimit
  /// those numbers are configurable so that you can get as much detail as you want
  /// making bargain with performances.
  /// It mutates the input object dims.
  /// @param {TCacheCanvasDimensions} dims
  /// @return {TCacheCanvasDimensions} dims
  ///
  /// PORT NOTE: the TS ad-hoc `capped` flag is not represented on
  /// [TCacheCanvasDimensions]; nothing in the core reads it.
  TCacheCanvasDimensions $limitCacheSize(TCacheCanvasDimensions dims) {
    final width = dims.width,
        height = dims.height,
        max = config.maxCacheSideLimit.toDouble(),
        min = config.minCacheSideLimit.toDouble();
    if (width <= max &&
        height <= max &&
        width * height <= config.perfLimitSizeTotal) {
      if (width < min) {
        dims.width = min;
      }
      if (height < min) {
        dims.height = min;
      }
      return dims;
    }
    final ar = width / height,
        lim = cache.limitDimsByArea(ar),
        limX = lim[0],
        limY = lim[1],
        x = capValue(min, limX, max),
        y = capValue(min, limY, max);
    if (width > x) {
      dims.zoomX /= width / x;
      dims.width = x;
    }
    if (height > y) {
      dims.zoomY /= height / y;
      dims.height = y;
    }
    return dims;
  }

  /// Return the dimension and the zoom level needed to create a cache canvas
  /// big enough to host the object to be cached.
  /// @private
  /// @return {TCacheCanvasDimensions} Informations about the object to be cached
  TCacheCanvasDimensions $getCacheCanvasDimensions() {
    final objectScale = getTotalObjectScaling(),
        // calculate dimensions without skewing
        dim = $getTransformedDimensions(
            const <String, dynamic>{'skewX': 0, 'skewY': 0}),
        neededX = (dim.x * objectScale.x) / scaleX,
        neededY = (dim.y * objectScale.y) / scaleY;
    return TCacheCanvasDimensions(
      // for sure this ALIASING_LIMIT is slightly creating problem
      // in situation in which the cache canvas gets an upper limit
      // also objectScale contains already scaleX and scaleY
      width: (neededX + ALIASING_LIMIT).ceilToDouble(),
      height: (neededY + ALIASING_LIMIT).ceilToDouble(),
      zoomX: objectScale.x,
      zoomY: objectScale.y,
      x: neededX,
      y: neededY,
    );
  }

  /// Update width and height of the canvas for cache
  /// returns true or false if canvas needed resize.
  /// @private
  /// @return {Boolean} true if the canvas has been resized
  bool $updateCacheCanvas() {
    final canvas = $cacheCanvas, context = $cacheContext;
    if (canvas == null || context == null) {
      return false;
    }
    final dims = $limitCacheSize($getCacheCanvasDimensions()),
        width = dims.width,
        height = dims.height,
        zoomX = dims.zoomX,
        zoomY = dims.zoomY,
        x = dims.x,
        y = dims.y,
        dimensionsChanged = width != canvas.width || height != canvas.height,
        zoomChanged = this.zoomX != zoomX || this.zoomY != zoomY;

    final shouldRedraw = dimensionsChanged || zoomChanged;

    if (shouldRedraw) {
      if (width != canvas.width || height != canvas.height) {
        canvas.width = width.toInt();
        canvas.height = height.toInt();
      } else {
        context.setTransform(1.toJS, 0, 0, 1, 0, 0);
        context.clearRect(0, 0, canvas.width, canvas.height);
      }
      final drawingWidth = x / 2;
      final drawingHeight = y / 2;
      cacheTranslationX =
          jsRound(canvas.width / 2 - drawingWidth) + drawingWidth;
      cacheTranslationY =
          jsRound(canvas.height / 2 - drawingHeight) + drawingHeight;
      context.translate(cacheTranslationX!, cacheTranslationY!);
      context.scale(zoomX, zoomY);
      this.zoomX = zoomX;
      this.zoomY = zoomY;
      return true;
    }
    return false;
  }

  /// Sets object's properties from options, for class constructor only.
  /// Needs to be overridden for different defaults.
  /// @protected
  /// @param {Object} [options] Options object
  void setOptions([Map<String, dynamic>? options]) {
    $setOptions(options ?? <String, dynamic>{});
  }

  /// Transforms context when rendering an object
  /// @param {CanvasRenderingContext2D} ctx Context
  void transform(web.CanvasRenderingContext2D ctx) {
    final canvas = this.canvas;
    final needFullTransform =
        (group != null && group!.$transformDone != true) ||
            // PORT NOTE: TS `canvas.contextTop` is `undefined` while
            // `Canvas.toCanvasElement` runs (upper ctx detached); the Dart
            // `contextTop` getter would throw, so read the nullable ctx.
            (group != null &&
                canvas is Canvas &&
                ctx == canvas.elements.$upper?.ctx);
    final m = calcTransformMatrix(!needFullTransform);
    ctx.transform(m[0], m[1], m[2], m[3], m[4], m[5]);
  }

  /// Return the object scale factor counting also the group scaling
  /// @return {Point}
  Point getObjectScaling() {
    // if the object is a top level one, on the canvas, we go for simple aritmetic
    // otherwise the complex method with angles will return approximations and decimals
    // and will likely kill the cache when not needed
    // https://github.com/fabricjs/fabric.js/issues/7157
    if (group == null) {
      return Point(scaleX.abs(), scaleY.abs());
    }
    // if we are inside a group total zoom calculation is complex, we defer to generic matrices
    final options = qrDecompose(calcTransformMatrix());
    return Point(options.scaleX.abs(), options.scaleY.abs());
  }

  /// Return the object scale factor counting also the group scaling, zoom and retina
  /// @return {Object} object with scaleX and scaleY properties
  Point getTotalObjectScaling() {
    final scale = getObjectScaling();
    final canvas = this.canvas;
    if (canvas != null) {
      final zoom = canvas.getZoom();
      final retina = getCanvasRetinaScaling();
      return scale.scalarMultiply(zoom * retina);
    }
    return scale;
  }

  /// Return the object opacity counting also the group property
  /// @return {Number}
  double getObjectOpacity() {
    var opacity = this.opacity;
    if (group != null) {
      opacity *= group!.getObjectOpacity();
    }
    return opacity;
  }

  /// Makes sure the scale is valid and modifies it if necessary
  /// @todo: this is a control action issue, not a geometry one
  /// @private
  /// @param {Number} value, unconstrained
  /// @return {Number} constrained value;
  double $constrainScale(double value) {
    if (value.abs() < minScaleLimit) {
      if (value < 0) {
        return -minScaleLimit;
      } else {
        return minScaleLimit;
      }
    } else if (value == 0) {
      return 0.0001;
    }
    return value;
  }

  /// Handles setting values on the instance and handling internal side effects
  /// @protected
  /// @param {String} key
  /// @param {*} value
  @override
  dynamic $set(String key, Object? value) {
    if (key == SCALE_X || key == SCALE_Y) {
      value = $constrainScale(toDouble(value));
    }
    if (key == SCALE_X && (value as double) < 0) {
      flipX = !flipX;
      value = value * -1;
    } else if (key == 'scaleY' && (value as double) < 0) {
      flipY = !flipY;
      value = value * -1;
      // i don't like this automatic initialization here
    } else if (key == 'shadow' && _truthy(value) && value is! Shadow) {
      value = Shadow(value);
    }

    final isChanged = getProperty(key) != value;
    setProperty(key, value);

    // invalidate caches
    if (isChanged && _containsKey(constructorCacheProperties, key)) {
      dirty = true;
    }
    // a dirty child makes the parent dirty.
    // but a non dirty child does not make the parent not dirty.
    // the parent could be dirty for some other reason.
    if (parent != null &&
        (dirty ||
            (isChanged && _containsKey(constructorStateProperties, key)))) {
      parent!.$set('dirty', true);
    }

    return this;
  }

  /// `list.contains(key)` with typed string compares (PORT NOTE (perf):
  /// `List.contains` goes through the generic `==` interceptor per item).
  static bool _containsKey(List<String> list, String key) {
    for (var i = 0; i < list.length; i++) {
      if (list[i] == key) return true;
    }
    return false;
  }

  /// return if the object would be visible in rendering
  /// @return {Boolean}
  bool isNotVisible() {
    return opacity == 0 ||
        (!_truthy(width) && !_truthy(height) && strokeWidth == 0) ||
        !visible;
  }

  /// Renders an object on a specified context
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void render(web.CanvasRenderingContext2D ctx) {
    // do not render if width/height are zeros or object is not visible
    if (isNotVisible()) {
      return;
    }
    final canvas = this.canvas;
    if (canvas != null &&
        canvas.skipOffscreen &&
        group == null &&
        !isOnScreen()) {
      return;
    }
    ctx.save();
    $setupCompositeOperation(ctx);
    drawSelectionBackground(ctx);
    transform(ctx);
    $setOpacity(ctx);
    $setShadow(ctx);
    if (shouldCache()) {
      renderCache();
      drawCacheOnCanvas(ctx);
    } else {
      $removeCacheCanvas();
      drawObject(ctx, false, DrawContext());
      dirty = false;
    }
    ctx.restore();
  }

  void drawSelectionBackground(web.CanvasRenderingContext2D ctx) {
    /* no op */
  }

  /// TS: `renderCache(options?: { forClipping?: boolean })`
  void renderCache([Map<String, dynamic>? options]) {
    options = options ?? <String, dynamic>{};
    if ($cacheCanvas == null || $cacheContext == null) {
      $createCacheCanvas();
    }
    if (isCacheDirty() && $cacheContext != null) {
      final cacheCanvas = $cacheCanvas!;
      drawObject(
        $cacheContext!,
        options['forClipping'] as bool?,
        DrawContext(
          zoomX: zoomX,
          zoomY: zoomY,
          cacheTranslationX: cacheTranslationX,
          cacheTranslationY: cacheTranslationY,
          width: cacheCanvas.width.toDouble(),
          height: cacheCanvas.height.toDouble(),
          parentClipPaths: <FabricObject>[],
        ),
      );
      dirty = false;
    }
  }

  /// Remove cacheCanvas and its dimensions from the objects
  void $removeCacheCanvas() {
    $cacheCanvas = null;
    $cacheContext = null;
  }

  /// return true if the object will draw a stroke
  /// Does not consider text styles. This is just a shortcut used at rendering time
  /// We want it to be an approximation and be fast.
  /// wrote to avoid extra caching, it has to return true when stroke happens,
  /// can guess when it will not happen at 100% chance, does not matter if it misses
  /// some use case where the stroke is invisible.
  /// @since 3.0.0
  /// @returns Boolean
  bool hasStroke() {
    return _truthy(stroke) && stroke != 'transparent' && strokeWidth != 0;
  }

  /// return true if the object will draw a fill
  /// Does not consider text styles. This is just a shortcut used at rendering time
  /// We want it to be an approximation and be fast.
  /// wrote to avoid extra caching, it has to return true when fill happens,
  /// can guess when it will not happen at 100% chance, does not matter if it misses
  /// some use case where the fill is invisible.
  /// @since 3.0.0
  /// @returns Boolean
  bool hasFill() {
    return _truthy(fill) && fill != 'transparent';
  }

  /// When returns `true`, force the object to have its own cache, even if it is inside a group
  /// it may be needed when your object behave in a particular way on the cache and always needs
  /// its own isolated canvas to render correctly.
  /// Created to be overridden
  /// since 1.7.12
  /// @returns Boolean
  bool needsItsOwnCache() {
    // TODO re-evaluate this shadow condition
    if (paintFirst == STROKE && hasFill() && hasStroke() && shadow != null) {
      return true;
    }
    if (clipPath != null) {
      return true;
    }
    return false;
  }

  /// Decide if the object should cache or not. Create its own cache level
  /// objectCaching is a global flag, wins over everything
  /// needsItsOwnCache should be used when the object drawing method requires
  /// a cache step.
  /// Generally you do not cache objects in groups because the group outside is cached.
  /// Read as: cache if is needed, or if the feature is enabled but we are not already caching.
  /// @return {Boolean}
  bool shouldCache() {
    ownCaching = (objectCaching && (parent == null || !parent!.isOnACache())) ||
        needsItsOwnCache();
    return ownCaching!;
  }

  /// Check if this object will cast a shadow with an offset.
  /// used by Group.shouldCache to know if child has a shadow recursively
  /// @return {Boolean}
  /// @deprecated
  bool willDrawShadow() {
    return shadow != null && (shadow!.offsetX != 0 || shadow!.offsetY != 0);
  }

  /// Execute the drawing operation for an object clipPath
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {FabricObject} clipPath
  void drawClipPathOnCache(
    web.CanvasRenderingContext2D ctx,
    BaseFabricObject clipPath,
    web.HTMLCanvasElement canvasWithClipPath,
  ) {
    ctx.save();
    // DEBUG: uncomment this line, comment the following
    // ctx.globalAlpha = 0.4
    if (clipPath.inverted) {
      ctx.globalCompositeOperation = 'destination-out';
    } else {
      ctx.globalCompositeOperation = 'destination-in';
    }
    ctx.setTransform(1.toJS, 0, 0, 1, 0, 0);
    ctx.drawImage(canvasWithClipPath, 0, 0);
    ctx.restore();
  }

  /// Execute the drawing operation for an object on a specified context
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {boolean} forClipping apply clipping styles
  /// @param {DrawContext} context additional context for rendering
  void drawObject(
    web.CanvasRenderingContext2D ctx,
    bool? forClipping,
    DrawContext context,
  ) {
    final originalFill = fill, originalStroke = stroke;
    if (forClipping == true) {
      fill = 'black';
      stroke = '';
      $setClippingProperties(ctx);
    } else {
      $renderBackground(ctx);
    }
    fire('before:render', <String, dynamic>{'ctx': ctx});
    $render(ctx);
    $drawClipPath(ctx, clipPath, context);
    fill = originalFill;
    stroke = originalStroke;
  }

  web.HTMLCanvasElement _createClipPathLayer(
    BaseFabricObject clipPath,
    DrawContext context,
  ) {
    final canvas = dom.createCanvasElementFor(
        TSize(width: context.width!, height: context.height!));
    final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
    ctx.translate(context.cacheTranslationX!, context.cacheTranslationY!);
    ctx.scale(context.zoomX!, context.zoomY!);
    clipPath.$cacheCanvas = canvas;
    for (final prevClipPath in context.parentClipPaths!) {
      prevClipPath.transform(ctx);
    }
    context.parentClipPaths!.add(clipPath as FabricObject);
    if (clipPath.absolutePositioned) {
      final m = invertTransform(calcTransformMatrix());
      ctx.transform(m[0], m[1], m[2], m[3], m[4], m[5]);
    }
    clipPath.transform(ctx);
    clipPath.drawObject(ctx, true, context);
    return canvas;
  }

  /// Prepare clipPath state and cache and draw it on instance's cache
  /// @param {CanvasRenderingContext2D} ctx
  /// @param {FabricObject} clipPath
  void $drawClipPath(
    web.CanvasRenderingContext2D ctx,
    BaseFabricObject? clipPath,
    DrawContext context,
  ) {
    if (clipPath == null) {
      return;
    }
    // needed to setup _transformDone
    // TODO find a better solution?
    clipPath.$transformDone = true;
    final canvas = _createClipPathLayer(clipPath, context);
    drawClipPathOnCache(ctx, clipPath, canvas);
  }

  /// Paint the cached copy of the object on the target context.
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void drawCacheOnCanvas(web.CanvasRenderingContext2D ctx) {
    ctx.scale(1 / zoomX!, 1 / zoomY!);
    ctx.drawImage(
      $cacheCanvas!,
      -cacheTranslationX!,
      -cacheTranslationY!,
    );
  }

  /// Check if cache is dirty and if is dirty clear the context.
  /// This check has a big side effect, it changes the underlying cache canvas if necessary.
  /// Do not call this method on your own to check if the cache is dirty, because if it is,
  /// it is also going to wipe the cache. This is badly designed and needs to be fixed.
  /// @param {Boolean} skipCanvas skip canvas checks because this object is painted
  /// on parent canvas.
  bool isCacheDirty([bool skipCanvas = false]) {
    if (isNotVisible()) {
      return false;
    }
    final canvas = $cacheCanvas;
    final ctx = $cacheContext;
    if (canvas != null && ctx != null && !skipCanvas && $updateCacheCanvas()) {
      // in this case the context is already cleared.
      return true;
    } else {
      if (dirty || (clipPath != null && clipPath!.absolutePositioned)) {
        if (canvas != null && ctx != null && !skipCanvas) {
          ctx.save();
          ctx.setTransform(1.toJS, 0, 0, 1, 0, 0);
          ctx.clearRect(0, 0, canvas.width, canvas.height);
          ctx.restore();
        }
        return true;
      }
    }
    return false;
  }

  /// Draws a background for the object big as its untransformed dimensions
  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $renderBackground(web.CanvasRenderingContext2D ctx) {
    if (backgroundColor.isEmpty) {
      return;
    }
    final dim = $getNonTransformedDimensions();
    ctx.fillStyle = backgroundColor.toJS;

    ctx.fillRect(-dim.x / 2, -dim.y / 2, dim.x, dim.y);
    // if there is background color no other shadows
    // should be casted
    $removeShadow(ctx);
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $setOpacity(web.CanvasRenderingContext2D ctx) {
    if (group != null && group!.$transformDone != true) {
      ctx.globalAlpha = getObjectOpacity();
    } else {
      ctx.globalAlpha *= opacity;
    }
  }

  /// The style declaration of this object used by [$setStrokeStyles] /
  /// [$setFillStyles] (TS passes `this`).
  Map<String, dynamic> $ownStyleDeclaration() => <String, dynamic>{
        'stroke': stroke,
        'strokeWidth': strokeWidth,
        'strokeLineCap': strokeLineCap,
        'strokeDashOffset': strokeDashOffset,
        'strokeLineJoin': strokeLineJoin,
        'strokeMiterLimit': strokeMiterLimit,
        'fill': fill,
      };

  /// TS: `_setStrokeStyles(ctx, decl: Pick<this, 'stroke' | 'strokeWidth' |
  /// 'strokeLineCap' | 'strokeDashOffset' | 'strokeLineJoin' | 'strokeMiterLimit'>)`
  void $setStrokeStyles(
    web.CanvasRenderingContext2D ctx,
    Map<String, dynamic> decl,
  ) {
    final stroke = decl['stroke'];
    if (_truthy(stroke)) {
      ctx.lineWidth = toDouble(decl['strokeWidth']);
      ctx.lineCap = decl['strokeLineCap'] as String;
      ctx.lineDashOffset = toDouble(decl['strokeDashOffset']);
      ctx.lineJoin = decl['strokeLineJoin'] as String;
      ctx.miterLimit = toDouble(decl['strokeMiterLimit']);
      if (_isFiller(stroke)) {
        if ((stroke is Gradient &&
                (stroke.gradientUnits == 'percentage' ||
                    stroke.gradientTransform != null)) ||
            (stroke is Pattern && stroke.patternTransform != null)) {
          // need to transform gradient in a pattern.
          // this is a slow process. If you are hitting this codepath, and the object
          // is not using caching, you should consider switching it on.
          // we need a canvas as big as the current object caching canvas.
          $applyPatternForTransformedGradient(ctx, stroke!);
        } else {
          // is a simple gradient or pattern
          ctx.strokeStyle = _toLive(stroke!, ctx)!;
          $applyPatternGradientTransform(ctx, stroke);
        }
      } else {
        // is a color
        ctx.strokeStyle = (stroke as String).toJS;
      }
    }
  }

  /// TS: `_setFillStyles(ctx, { fill }: Pick<this, 'fill'>)`
  void $setFillStyles(
    web.CanvasRenderingContext2D ctx,
    Map<String, dynamic> decl,
  ) {
    final fill = decl['fill'];
    if (_truthy(fill)) {
      if (_isFiller(fill)) {
        ctx.fillStyle = _toLive(fill!, ctx)!;
        $applyPatternGradientTransform(ctx, fill);
      } else {
        ctx.fillStyle = (fill as String).toJS;
      }
    }
  }

  static JSAny? _toLive(Object filler, web.CanvasRenderingContext2D ctx) {
    if (filler is Gradient) {
      return filler.toLive(ctx) as JSAny?;
    }
    if (filler is Pattern) {
      return filler.toLive(ctx) as JSAny?;
    }
    return null;
  }

  void $setClippingProperties(web.CanvasRenderingContext2D ctx) {
    ctx.globalAlpha = 1;
    ctx.strokeStyle = 'transparent'.toJS;
    ctx.fillStyle = '#000000'.toJS;
  }

  /// @private
  /// Sets line dash
  /// @param {CanvasRenderingContext2D} ctx Context to set the dash line on
  /// @param {Array} dashArray array representing dashes
  void $setLineDash(web.CanvasRenderingContext2D ctx,
      [List<double>? dashArray]) {
    if (dashArray == null || dashArray.isEmpty) {
      return;
    }
    ctx.setLineDash(dashArray.map((e) => e.toJS).toList().toJS);
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $setShadow(web.CanvasRenderingContext2D ctx) {
    final currentShadow = shadow;
    if (currentShadow == null) {
      return;
    }

    final canvas = this.canvas,
        retinaScaling = getCanvasRetinaScaling(),
        vpt = canvas?.viewportTransform ?? iMatrix,
        sx = vpt[0],
        sy = vpt[3],
        multX = sx * retinaScaling,
        multY = sy * retinaScaling,
        scaling = currentShadow.nonScaling ? Point(1, 1) : getObjectScaling();
    ctx.shadowColor = currentShadow.color;
    ctx.shadowBlur = (currentShadow.blur *
            config.browserShadowBlurConstant *
            (multX + multY) *
            (scaling.x + scaling.y)) /
        4;
    ctx.shadowOffsetX = currentShadow.offsetX * multX * scaling.x;
    ctx.shadowOffsetY = currentShadow.offsetY * multY * scaling.y;
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $removeShadow(web.CanvasRenderingContext2D ctx) {
    if (shadow == null) {
      return;
    }

    ctx.shadowColor = '';
    ctx.shadowBlur = ctx.shadowOffsetX = ctx.shadowOffsetY = 0;
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {TFiller} filler {@link Pattern} or {@link Gradient}
  TPatternOffsets $applyPatternGradientTransform(
    web.CanvasRenderingContext2D ctx,
    Object? filler,
  ) {
    if (!_isFiller(filler)) {
      return (offsetX: 0, offsetY: 0);
    }
    final TMat2D? t;
    final double fOffsetX, fOffsetY;
    final bool percentage;
    if (filler is Gradient) {
      t = filler.gradientTransform;
      fOffsetX = filler.offsetX;
      fOffsetY = filler.offsetY;
      percentage = filler.gradientUnits == 'percentage';
    } else {
      final pattern = filler as Pattern;
      t = pattern.patternTransform;
      fOffsetX = pattern.offsetX;
      fOffsetY = pattern.offsetY;
      percentage = false;
    }
    var offsetX = -width / 2 + fOffsetX, offsetY = -height / 2 + fOffsetY;
    // TS: (...) || 0
    if (offsetX.isNaN) offsetX = 0;
    if (offsetY.isNaN) offsetY = 0;

    if (percentage) {
      ctx.transform(width, 0, 0, height, offsetX, offsetY);
    } else {
      ctx.transform(1, 0, 0, 1, offsetX, offsetY);
    }
    if (t != null) {
      ctx.transform(t[0], t[1], t[2], t[3], t[4], t[5]);
    }
    return (offsetX: offsetX, offsetY: offsetY);
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $renderPaintInOrder(web.CanvasRenderingContext2D ctx) {
    if (paintFirst == STROKE) {
      $renderStroke(ctx);
      $renderFill(ctx);
    } else {
      $renderFill(ctx);
      $renderStroke(ctx);
    }
  }

  /// @private
  /// function that actually render something on the context.
  /// empty here to allow Obects to work on tests to benchmark fabric functionalites
  /// not related to rendering
  /// @param {CanvasRenderingContext2D} _ctx Context to render on
  void $render(web.CanvasRenderingContext2D ctx) {
    // placeholder to be overridden
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $renderFill(web.CanvasRenderingContext2D ctx) {
    if (!_truthy(fill)) {
      return;
    }

    ctx.save();
    $setFillStyles(ctx, $ownStyleDeclaration());
    if (fillRule == 'evenodd') {
      ctx.fill('evenodd'.toJS);
    } else {
      ctx.fill();
    }
    ctx.restore();
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $renderStroke(web.CanvasRenderingContext2D ctx) {
    if (!_truthy(stroke) || strokeWidth == 0) {
      return;
    }

    if (shadow != null && !shadow!.affectStroke) {
      $removeShadow(ctx);
    }

    ctx.save();
    if (strokeUniform) {
      final scaling = getObjectScaling();
      ctx.scale(1 / scaling.x, 1 / scaling.y);
    }
    $setLineDash(ctx, strokeDashArray);
    $setStrokeStyles(ctx, $ownStyleDeclaration());
    ctx.stroke();
    ctx.restore();
  }

  /// This function try to patch the missing gradientTransform on canvas gradients.
  /// transforming a context to transform the gradient, is going to transform the stroke too.
  /// we want to transform the gradient but not the stroke operation, so we create
  /// a transformed gradient on a pattern and then we use the pattern instead of the gradient.
  /// this method has drawbacks: is slow, is in low resolution, needs a patch for when the size
  /// is limited.
  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {Gradient} filler
  void $applyPatternForTransformedGradient(
    web.CanvasRenderingContext2D ctx,
    Object filler,
  ) {
    final dims = $limitCacheSize($getCacheCanvasDimensions()),
        retinaScaling = getCanvasRetinaScaling(),
        width = dims.x / scaleX / retinaScaling,
        height = dims.y / scaleY / retinaScaling,
        pCanvas = dom.createCanvasElementFor(TSize(
          // in case width and height are less than 1px, we have to round up.
          // since the pattern is no-repeat, this is fine
          width: width.ceilToDouble(),
          height: height.ceilToDouble(),
        ));

    final pCtx = pCanvas.getContext('2d') as web.CanvasRenderingContext2D?;
    if (pCtx == null) {
      return;
    }
    pCtx.beginPath();
    pCtx.moveTo(0, 0);
    pCtx.lineTo(width, 0);
    pCtx.lineTo(width, height);
    pCtx.lineTo(0, height);
    pCtx.closePath();
    pCtx.translate(width / 2, height / 2);
    pCtx.scale(
      dims.zoomX / scaleX / retinaScaling,
      dims.zoomY / scaleY / retinaScaling,
    );
    $applyPatternGradientTransform(pCtx, filler);
    pCtx.fillStyle = _toLive(filler, ctx)!;
    pCtx.fill();
    ctx.translate(
      -this.width / 2 - strokeWidth / 2,
      -this.height / 2 - strokeWidth / 2,
    );
    ctx.scale(
      (retinaScaling * scaleX) / dims.zoomX,
      (retinaScaling * scaleY) / dims.zoomY,
    );
    ctx.strokeStyle = pCtx.createPattern(pCanvas, 'no-repeat') ?? ''.toJS;
  }

  /// This function is an helper for svg import. it returns the center of the object in the svg
  /// untransformed coordinates
  /// It doesn't matter where the objects origin are, svg has left and top in the top left corner,
  /// And this method is only run once on the object after the fromElement parser.
  /// @private
  /// @return {Point} center point from element coordinates
  Point $findCenterFromElement() {
    return Point(left + width / 2, top + height / 2);
  }

  /// Clones an instance.
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @returns {Promise<FabricObject>}
  Future<BaseFabricObject> clone(
      [List<String> propertiesToInclude = const <String>[]]) async {
    final objectForm = toObject(propertiesToInclude);
    final result =
        await classRegistry.getClass(constructorType).fromObject!(objectForm);
    return result as BaseFabricObject;
  }

  /// Creates an instance of Image out of an object
  /// makes use of toCanvasElement.
  /// Once this method was based on toDataUrl and loadImage, so it also had a quality
  /// and format option. toCanvasElement is faster and produce no loss of quality.
  /// If you need to get a real Jpeg or Png from an object, using toDataURL is the right way to do it.
  /// toCanvasElement and then toBlob from the obtained canvas is also a good option.
  /// @todo fix the export type, it could not be Image but the type that getClass return for 'image'.
  /// @param {ObjectToCanvasElementOptions} [options] for clone as image, passed to toDataURL
  /// @return {FabricImage} Object cloned as image.
  FabricImage cloneAsImage([ObjectToCanvasElementOptions? options]) {
    final canvasEl = toCanvasElement(options);
    // TODO: how to import Image w/o an import cycle?
    final imageClass = classRegistry.getClass('image');
    return Function.apply(imageClass.create!, <Object?>[canvasEl])
        as FabricImage;
  }

  /// Converts an object into a HTMLCanvas element
  /// @param {ObjectToCanvasElementOptions} options Options object
  /// @return {HTMLCanvasElement} Returns DOM element <canvas> with the FabricObject
  web.HTMLCanvasElement toCanvasElement(
      [ObjectToCanvasElementOptions? options]) {
    options ??= ObjectToCanvasElementOptions();
    final origParams = saveObjectTransform(this),
        originalGroup = group,
        originalShadow = shadow;
    final double retinaScaling =
        options.enableRetinaScaling == true ? getDevicePixelRatio() : 1.0;
    final multiplier =
        (_truthy(options.multiplier) ? options.multiplier! : 1) * retinaScaling;
    final StaticCanvas Function(web.HTMLCanvasElement el) canvasProvider =
        options.canvasProvider ??
            ((web.HTMLCanvasElement el) => StaticCanvas(el, <String, dynamic>{
                  'enableRetinaScaling': false,
                  'renderOnAddRemove': false,
                  'skipOffscreen': false,
                }));
    group = null;
    if (options.withoutTransform == true) {
      resetObjectTransform(this);
    }
    if (options.withoutShadow == true) {
      shadow = null;
    }
    if (options.viewportTransform == true) {
      sendObjectToPlane(this, getViewportTransform());
    }

    setCoords();
    final el = dom.createCanvasElement(),
        boundingRect = getBoundingRect(),
        shadowOffset = Point();
    final currentShadow = shadow;

    if (currentShadow != null) {
      final shadowBlur = currentShadow.blur;
      final scaling =
          currentShadow.nonScaling ? Point(1, 1) : getObjectScaling();
      // consider non scaling shadow.
      shadowOffset.x = 2 *
          jsRound(currentShadow.offsetX.abs() + shadowBlur) *
          scaling.x.abs();
      shadowOffset.y = 2 *
          jsRound(currentShadow.offsetY.abs() + shadowBlur) *
          scaling.y.abs();
    }
    final width = boundingRect.width + shadowOffset.x,
        height = boundingRect.height + shadowOffset.y;
    // if the current width/height is not an integer
    // we need to make it so.
    el.width = width.ceil();
    el.height = height.ceil();
    final canvas = canvasProvider(el);
    if (options.format == 'jpeg') {
      canvas.backgroundColor = '#fff';
    }
    setPositionByOrigin(
      Point(canvas.width / 2, canvas.height / 2),
      CENTER,
      CENTER,
    );
    final originalCanvas = this.canvas;
    // static canvas and canvas have both an array of InteractiveObjects
    canvas.$objects = <FabricObject>[this as FabricObject];
    set('canvas', canvas);
    setCoords();
    final canvasEl = canvas.toCanvasElement(
      _truthy(multiplier) ? multiplier : 1,
      TToCanvasElementOptions<FabricObject>(
        left: options.left,
        top: options.top,
        width: options.width,
        height: options.height,
      ),
    );
    set('canvas', originalCanvas);
    shadow = originalShadow;
    if (originalGroup != null) {
      group = originalGroup;
    }
    set(origParams);
    setCoords();
    // canvas.dispose will call image.dispose that will nullify the elements
    // since this canvas is a simple element for the process, we remove references
    // to objects in this way in order to avoid object trashing.
    canvas.$objects = <FabricObject>[];
    // since render has settled it is safe to destroy canvas
    canvas.destroy();
    return canvasEl;
  }

  /// Converts an object into a data-url-like string
  /// @param {Object} options Options object
  /// @param {String} [options.format=png] The format of the output image. Either "jpeg" or "png"
  /// @param {Number} [options.quality=1] Quality level (0..1). Only used for jpeg.
  /// @return {String} Returns a data: URL containing a representation of the object in the format specified by options.format
  String toDataURL([ToDataURLOptions? options]) {
    options ??= ObjectToCanvasElementOptions();
    return dom.toDataURL(
      toCanvasElement(options),
      _truthy(options.format) ? options.format! : 'png',
      options.quality ?? 1,
    );
  }

  Future<web.Blob?> toBlob([ToDataURLOptions? options]) {
    options ??= ObjectToCanvasElementOptions();
    return dom.toBlob(
      toCanvasElement(options),
      _truthy(options.format) ? options.format! : 'png',
      options.quality ?? 1,
    );
  }

  /// Checks if the instance is of any of the specified types.
  /// We use this to filter a list of objects for the `getObjects` function.
  ///
  /// For detecting an instance type `instanceOf` is a better check,
  /// but to avoid to make specific classes a dependency of generic code
  /// internally we use this.
  ///
  /// This compares both the static class `type` and the instance's own `type` property
  /// against the provided list of types.
  ///
  /// PORT NOTE: TS rest parameter `...types` is a `List<String>`.
  ///
  /// @param types - A list of type strings to check against.
  /// @returns `true` if the object's type or class type matches any in the list, otherwise `false`.
  bool isType(List<String> types) {
    return types.contains(constructorType) || types.contains(type);
  }

  /// Returns complexity of an instance
  /// @return {Number} complexity of this instance (is 1 unless subclassed)
  int complexity() {
    return 1;
  }

  /// Returns a JSON representation of an instance
  /// @return {Object} JSON
  Map<String, dynamic> toJSON() {
    // delegate, not alias
    return toObject();
  }

  /// Sets "angle" of an instance with centered rotation
  /// @param {TDegree} angle Angle value (in degrees)
  void rotate(double angle) {
    final centeredRotation = this.centeredRotation,
        originX = this.originX,
        originY = this.originY;

    if (centeredRotation) {
      final c = getRelativeCenterPoint();
      this.originX = CENTER;
      this.originY = CENTER;
      left = c.x;
      top = c.y;
    }

    set('angle', angle);

    if (centeredRotation) {
      final p = getPositionByOrigin(originX, originY);
      left = p.x;
      top = p.y;
      this.originX = originX;
      this.originY = originY;
    }
  }

  /// This callback function is called by the parent group of an object every
  /// time a non-delegated property changes on the group. It is passed the key
  /// and value as parameters. Not adding in this function's signature to avoid
  /// Travis build error about unused variables.
  void setOnGroup([String? key, Object? value]) {
    // implemented by sub-classes, as needed.
  }

  /// Sets canvas globalCompositeOperation for specific object
  /// custom composition operation for the particular object can be specified using globalCompositeOperation property
  /// @param {CanvasRenderingContext2D} ctx Rendering canvas context
  void $setupCompositeOperation(web.CanvasRenderingContext2D ctx) {
    if (globalCompositeOperation.isNotEmpty) {
      ctx.globalCompositeOperation = globalCompositeOperation;
    }
  }

  /// cancel instance's running animations
  /// override if necessary to dispose artifacts such as `clipPath`
  void dispose() {
    runningAnimations.cancelByTarget(this);
    off();
    $set('canvas', null);
    // clear caches
    if ($cacheCanvas != null) {
      getEnv().dispose($cacheCanvas!);
    }
    $cacheCanvas = null;
    $cacheContext = null;
  }

  // #region Animation methods

  /// List of properties to consider for animating colors.
  /// @type String[]
  static List<String> colorProperties = <String>[
    FILL,
    STROKE,
    'backgroundColor'
  ];

  /// TS: `(this.constructor as typeof FabricObject).colorProperties`
  List<String> get constructorColorProperties =>
      BaseFabricObject.colorProperties;

  /// Animates object's properties
  /// @param {Record<string, number | number[] | TColorArg>} animatable map of keys and end values
  /// @param {Partial<AnimationOptions<T>>} options
  /// @see {@link http://fabric5.fabricjs.com/fabric-intro-part-2#animation}
  /// @return {Record<string, TAnimation<T>>} map of animation contexts
  ///
  /// As object — multiple properties
  ///
  /// object.animate({ left: ..., top: ... });
  /// object.animate({ left: ..., top: ... }, { duration: ... });
  Map<String, AnimationBase> animate(
    Map<String, Object> animatable, [
    Map<String, dynamic>? options,
  ]) {
    final acc = <String, AnimationBase>{};
    animatable.forEach((key, endValue) {
      acc[key] = $animate(key, endValue, options);
    });
    return acc;
  }

  /// @private
  /// @param {String} key Property to animate
  /// @param {String} to Value to animate to
  /// @param {Object} [options] Options object
  AnimationBase $animate(
    String key,
    Object endValue, [
    Map<String, dynamic>? options,
  ]) {
    options ??= <String, dynamic>{};
    final path = key.split('.');
    final propIsColor = constructorColorProperties.contains(path.last);
    final abort = options['abort'] as Function?,
        startValue = options['startValue'],
        onChange = options['onChange'] as Function?,
        onComplete = options['onComplete'] as Function?;

    Object? readPath() {
      Object? deep = this;
      for (final k in path) {
        deep = _getDeep(deep, k);
      }
      return deep;
    }

    final animationOptions = <String, dynamic>{
      ...options,
      'target': this,
      // path.reduce... is the current value in case start value isn't provided
      'startValue': startValue ?? readPath(),
      'endValue': endValue,
      'abort': abort,
      'onChange':
          (Object? value, double valueProgress, double durationProgress) {
        Object? deep = this;
        for (var index = 0; index < path.length; index++) {
          if (index == path.length - 1) {
            _setDeep(deep, path[index], value);
          }
          deep = _getDeep(deep, path[index]);
        }
        if (onChange != null) {
          Function.apply(
              onChange, <Object?>[value, valueProgress, durationProgress]);
        }
      },
      'onComplete':
          (Object? value, double valueProgress, double durationProgress) {
        setCoords();
        if (onComplete != null) {
          Function.apply(
              onComplete, <Object?>[value, valueProgress, durationProgress]);
        }
      },
    };

    return propIsColor
        ? animateColor(animationOptions)
        : animate$(animationOptions);
  }

  static Object? _getDeep(Object? deep, String key) {
    if (deep is CommonMethods) return deep.getProperty(key);
    if (deep is Map) return deep[key];
    if (deep is List) {
      final i = int.tryParse(key);
      return i != null && i >= 0 && i < deep.length ? deep[i] : null;
    }
    return null;
  }

  static void _setDeep(Object? deep, String key, Object? value) {
    if (deep is CommonMethods) {
      deep.setProperty(key, value);
    } else if (deep is Map) {
      deep[key] = value;
    } else if (deep is List) {
      final i = int.tryParse(key);
      if (i != null) deep[i] = value;
    }
  }

  /// Checks if object is descendant of target
  /// Should be used instead of {@link Group.contains} or {@link StaticCanvas.contains} for performance reasons
  /// @param {TAncestor} target
  /// @returns {boolean}
  bool isDescendantOf(Object target) {
    final parent = this.parent, group = this.group;
    return identical(parent, target) ||
        identical(group, target) ||
        // walk up
        (parent != null && parent.isDescendantOf(target)) ||
        (group != null &&
            !identical(group, parent) &&
            group.isDescendantOf(target));
  }

  /// @returns {Group[]} ancestors (excluding `ActiveSelection`) from bottom to top
  List<Group> getAncestors() {
    final ancestors = <Group>[];
    var parent = this.parent;
    while (parent != null) {
      ancestors.add(parent);
      parent = parent.parent;
    }
    return ancestors;
  }

  /// Compare ancestors
  ///
  /// @param {StackedObject} other
  /// @returns {AncestryComparison} an object that represent the ancestry situation.
  AncestryComparison findCommonAncestors(BaseFabricObject other) {
    if (identical(this, other)) {
      return AncestryComparison(
        fork: <BaseFabricObject>[],
        otherFork: <BaseFabricObject>[],
        common: <BaseFabricObject>[this, ...getAncestors()],
      );
    }
    final ancestors = getAncestors();
    final otherAncestors = other.getAncestors();
    //  if `this` has no ancestors and `this` is top ancestor of `other` we must handle the following case
    if (ancestors.isEmpty &&
        otherAncestors.isNotEmpty &&
        identical(this, otherAncestors[otherAncestors.length - 1])) {
      return AncestryComparison(
        fork: <BaseFabricObject>[],
        otherFork: <BaseFabricObject>[
          other,
          ...otherAncestors.sublist(0, otherAncestors.length - 1),
        ],
        common: <BaseFabricObject>[this],
      );
    }
    //  compare ancestors
    for (var i = 0; i < ancestors.length; i++) {
      final ancestor = ancestors[i];
      if (identical(ancestor, other)) {
        return AncestryComparison(
          fork: <BaseFabricObject>[this, ...ancestors.sublist(0, i)],
          otherFork: <BaseFabricObject>[],
          common: <BaseFabricObject>[...ancestors.sublist(i)],
        );
      }
      for (var j = 0; j < otherAncestors.length; j++) {
        if (identical(this, otherAncestors[j])) {
          return AncestryComparison(
            fork: <BaseFabricObject>[],
            otherFork: <BaseFabricObject>[
              other,
              ...otherAncestors.sublist(0, j)
            ],
            common: <BaseFabricObject>[this, ...ancestors],
          );
        }
        if (identical(ancestor, otherAncestors[j])) {
          return AncestryComparison(
            fork: <BaseFabricObject>[this, ...ancestors.sublist(0, i)],
            otherFork: <BaseFabricObject>[
              other,
              ...otherAncestors.sublist(0, j)
            ],
            common: <BaseFabricObject>[...ancestors.sublist(i)],
          );
        }
      }
    }
    // nothing shared
    return AncestryComparison(
      fork: <BaseFabricObject>[this, ...ancestors],
      otherFork: <BaseFabricObject>[other, ...otherAncestors],
      common: <BaseFabricObject>[],
    );
  }

  ///
  /// @param {StackedObject} other
  /// @returns {boolean}
  bool hasCommonAncestors(BaseFabricObject other) {
    final commonAncestors = findCommonAncestors(other);
    return commonAncestors.common.isNotEmpty;
  }

  ///
  /// @param {FabricObject} other object to compare against
  /// @returns {boolean | undefined} if objects do not share a common ancestor or they are strictly equal it is impossible to determine which is in front of the other; in such cases the function returns `undefined`
  bool? isInFrontOf(BaseFabricObject other) {
    if (identical(this, other)) {
      return null;
    }
    final ancestorData = findCommonAncestors(other);

    if (ancestorData.fork.any((o) => identical(o, other))) {
      return true;
    }
    if (ancestorData.otherFork.any((o) => identical(o, this))) {
      return false;
    }
    // if there isn't a common ancestor, we take the canvas.
    // if there is no canvas, there is nothing to compare
    final Object? firstCommonAncestor =
        ancestorData.common.isNotEmpty ? ancestorData.common[0] : canvas;
    if (firstCommonAncestor == null) {
      return null;
    }
    final headOfFork = ancestorData.fork.isNotEmpty
            ? ancestorData.fork.removeLast()
            : null,
        headOfOtherFork = ancestorData.otherFork.isNotEmpty
            ? ancestorData.otherFork.removeLast()
            : null,
        objects = (firstCommonAncestor as Collection).$objects,
        thisIndex = objects.indexWhere((o) => identical(o, headOfFork)),
        otherIndex = objects.indexWhere((o) => identical(o, headOfOtherFork));
    return thisIndex > -1 && thisIndex > otherIndex;
  }

  // #region Serialization

  /// Define a list of custom properties that will be serialized when
  /// instance.toObject() gets called
  static List<String> customProperties = <String>[];

  /// TS: `(this.constructor as typeof FabricObject).customProperties`
  List<String> get constructorCustomProperties =>
      BaseFabricObject.customProperties;

  /// Returns an object representation of an instance
  /// @param {string[]} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} Object representation of an instance
  Map<String, dynamic> toObject(
      [List<String> propertiesToInclude = const <String>[]]) {
    final propertiesToSerialize = <String>[
      ...propertiesToInclude,
      ...BaseFabricObject.customProperties,
      ...constructorCustomProperties,
    ];
    Map<String, dynamic>? clipPathData;
    final NUM_FRACTION_DIGITS = config.NUM_FRACTION_DIGITS.toInt();
    final clipPath = this.clipPath,
        fill = this.fill,
        stroke = this.stroke,
        shadow = this.shadow,
        strokeDashArray = this.strokeDashArray;
    if (clipPath != null && !clipPath.excludeFromExport) {
      clipPathData = clipPath.toObject(
        <String>[...propertiesToSerialize, 'inverted', 'absolutePositioned'],
      );
    }
    // PORT NOTE (perf): TS builds `{...pick(this, props), type, ...}`; the
    // picked map is filled in place instead (same keys, same order: keys
    // already picked keep their position and get the new value, like a
    // spread followed by literal keys).
    final n = NUM_FRACTION_DIGITS;
    final object = pick(this, propertiesToSerialize);
    object['type'] = constructorType;
    object['version'] = VERSION;
    object['originX'] = originX;
    object['originY'] = originY;
    object['left'] = toFixed(left, n);
    object['top'] = toFixed(top, n);
    object['width'] = toFixed(width, n);
    object['height'] = toFixed(height, n);
    object['fill'] = _serializeFiller(fill);
    object['stroke'] = _serializeFiller(stroke);
    object['strokeWidth'] = toFixed(strokeWidth, n);
    object['strokeDashArray'] =
        strokeDashArray != null ? List<double>.of(strokeDashArray) : null;
    object['strokeLineCap'] = strokeLineCap;
    object['strokeDashOffset'] = strokeDashOffset;
    object['strokeLineJoin'] = strokeLineJoin;
    object['strokeUniform'] = strokeUniform;
    object['strokeMiterLimit'] = toFixed(strokeMiterLimit, n);
    object['scaleX'] = toFixed(scaleX, n);
    object['scaleY'] = toFixed(scaleY, n);
    object['angle'] = toFixed(angle, n);
    object['flipX'] = flipX;
    object['flipY'] = flipY;
    object['opacity'] = toFixed(opacity, n);
    object['shadow'] = shadow?.toObject();
    object['visible'] = visible;
    object['backgroundColor'] = backgroundColor;
    object['fillRule'] = fillRule;
    object['paintFirst'] = paintFirst;
    object['globalCompositeOperation'] = globalCompositeOperation;
    object['skewX'] = toFixed(skewX, n);
    object['skewY'] = toFixed(skewY, n);
    if (clipPathData != null) object['clipPath'] = clipPathData;

    return includeDefaultValues ? object : $removeDefaultValues(object);
  }

  static Object? _serializeFiller(Object? filler) {
    // TS: isSerializableFiller(filler) ? filler.toObject() : filler
    if (filler is Gradient) return filler.toObject();
    if (filler is Pattern) return filler.toObject();
    return filler;
  }

  /// Returns (dataless) object representation of an instance
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} Object representation of an instance
  Map<String, dynamic> toDatalessObject(
      [List<String> propertiesToInclude = const <String>[]]) {
    // will be overwritten by subclasses
    return toObject(propertiesToInclude);
  }

  /// @private
  /// @param {Object} object
  Map<String, dynamic> $removeDefaultValues(Map<String, dynamic> object) {
    // getDefaults() ( get from static ownDefaults ) should win over prototype since anyway they get assigned to instance
    // ownDefault vs prototype is swappable only if you change all the fabric objects consistently.
    // PORT NOTE: Dart has no prototype, the static defaults are always used.
    final baseValues = constructorGetDefaults();

    final result = <String, dynamic>{};
    object.forEach((key, value) {
      bool keep;
      if (key == LEFT || key == TOP || key == 'type') {
        keep = true;
      } else if (!baseValues.containsKey(key)) {
        // JS: value !== undefined
        keep = true;
      } else {
        final baseValue = baseValues[key];
        keep = !_jsStrictEquals(value, baseValue) &&
            // basically a check for [] === []
            !(value is List &&
                baseValue is List &&
                value.isEmpty &&
                baseValue.isEmpty);
      }
      if (keep) {
        result[key] = value;
      }
    });
    return result;
  }

  static bool _jsStrictEquals(Object? a, Object? b) {
    if (a is num && b is num) return a == b;
    if (a is String && b is String) return a == b;
    if (a is bool && b is bool) return a == b;
    return identical(a, b);
  }

  /// Returns a string representation of an instance
  /// @return {String}
  @override
  String toString() {
    return '#<$constructorType>';
  }

  ///
  /// @param {Function} klass
  /// @param {object} object
  /// @param {object} [options]
  /// @param {string} [options.extraParam] property to pass as first argument to the constructor
  /// @param {AbortSignal} [options.signal] handle aborting, see https://developer.mozilla.org/en-US/docs/Web/API/AbortController/signal
  /// @returns {Promise<FabricObject>}
  ///
  /// PORT NOTE: replaces TS `static _fromObject` (which uses `new this(...)`).
  /// Without [extraParam], [create] is used; with it, [createWithExtra].
  /// Like the TS static it is reassignable (e.g. the data-updaters extension
  /// wraps it: `BaseFabricObject.$fromObject = wrapper(...)`); every
  /// `Klass.fromObject` reads it at call time. Default: [$defaultFromObject].
  static TFromObjectImpl $fromObject = $defaultFromObject;

  /// Default implementation of [$fromObject].
  static Future<T> $defaultFromObject<T>(
    Map<String, dynamic> object, {
    Map<String, dynamic>? options,
    String? extraParam,
    T Function(Map<String, dynamic> options)? create,
    T Function(dynamic extra, Map<String, dynamic> options)? createWithExtra,
  }) async {
    final serializedObjectOptions = Map<String, dynamic>.of(object)
      ..remove('type');
    // PORT NOTE (perf): enlivenObjectEnlivables always resolves with a new
    // map, so it is used directly (TS mutates it too).
    final enlivedObjectOptions =
        await enlivenObjectEnlivables(serializedObjectOptions, options);
    // from the resulting enlived options, extract options.extraParam to arg0
    // to avoid accidental overrides later
    if (extraParam != null && extraParam.isNotEmpty) {
      enlivedObjectOptions.remove(extraParam);
      return createWithExtra!(
        serializedObjectOptions[extraParam],
        enlivedObjectOptions,
      );
    } else {
      return create!(enlivedObjectOptions);
    }
  }

  ///
  /// @param {object} object
  /// @param {object} [options]
  /// @param {AbortSignal} [options.signal] handle aborting, see https://developer.mozilla.org/en-US/docs/Web/API/AbortController/signal
  /// @returns {Promise<FabricObject>}
  static Future<BaseFabricObject> fromObject(Map<String, dynamic> object,
      [Map<String, dynamic>? options]) {
    return BaseFabricObject.$fromObject<BaseFabricObject>(
      object,
      options: options,
      create: (o) => BaseFabricObject(o),
    );
  }
}
