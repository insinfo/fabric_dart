// Port of fabric.js `src/typedefs.ts`.
//
// TS object-literal types become Dart classes with mutable fields and named
// constructor parameters (see doc/PORTING_GUIDE.md §6). Pure type aliases
// (`TDegree`, `TOriginX`, string literal unions, ...) become `typedef`s.
//
// PORT NOTE: `TClassProperties<T>`, `Constructor<T>`, `Nominal`, `TAxisKey`
// are TS-only type machinery and have no Dart equivalent.

import 'dart:async';

import 'package:web/web.dart' as web;

import 'point.dart';

/// Angle in degrees (TS nominal `TDegree`).
typedef TDegree = double;

/// Angle in radians (TS nominal `TRadian`).
typedef TRadian = double;

/// `'x' | 'y'`
typedef TAxis = String;

/// TS: `Gradient<'linear'> | Gradient<'radial'> | Pattern`.
/// Dart has no union types: use `isFiller` (util/type_assertions.dart) to check.
typedef TFiller = Object;

/// TS: `{ width: number; height: number }`
class TSize {
  TSize({required this.width, required this.height});

  double width;
  double height;

  Map<String, dynamic> toMap() => {'width': width, 'height': height};

  @override
  String toString() => 'TSize(width: $width, height: $height)';
}

/// TS: `{ left: number; top: number } & TSize`
class TBBox extends TSize {
  TBBox({
    required this.left,
    required this.top,
    required super.width,
    required super.height,
  });

  double left;
  double top;

  @override
  Map<String, dynamic> toMap() =>
      {'left': left, 'top': top, 'width': width, 'height': height};

  @override
  String toString() =>
      'TBBox(left: $left, top: $top, width: $width, height: $height)';
}

/// `${number}%`
typedef Percent = String;

/// In order to support webp on node canvas a workaround is needed and is shared here:
/// https://github.com/Automattic/node-canvas/issues/1258
///
/// `'jpeg' | 'png' | 'webp'`
typedef ImageFormat = String;

/// `'linearGradient' | 'radialGradient' | 'stop'`
typedef SVGElementName = String;

/// `'mm' | 'cm' | 'in' | 'pt' | 'pc' | 'em'`
typedef SupportedSVGUnit = String;

/// A transform matrix.
/// Basically a matrix in the form
/// [ a c e ]
/// [ b d f ]
/// [ 0 0 1 ]
/// For more details, see (https://developer.mozilla.org/en-US/docs/Web/SVG/Attribute/transform#matrix)
///
/// Always 6 items: `[a, b, c, d, e, f]`.
typedef TMat2D = List<double>;

/// An invalid keyword and an empty string will be handled as the `anonymous` keyword.
/// @see https://developer.mozilla.org/en-US/docs/HTML/CORS_settings_attributes
///
/// `'' | 'anonymous' | 'use-credentials' | null`
typedef TCrossOrigin = String?;

/// `'center' | 'left' | 'right' | number` (String or num).
typedef TOriginX = Object;

/// `'center' | 'top' | 'bottom' | number` (String or num).
typedef TOriginY = Object;

/// TS: `{ tl: Point; tr: Point; bl: Point; br: Point }`
class TCornerPoint {
  TCornerPoint({
    required this.tl,
    required this.tr,
    required this.bl,
    required this.br,
  });

  Point tl;
  Point tr;
  Point bl;
  Point br;

  /// Access by key (`'tl' | 'tr' | 'bl' | 'br'`), TS: `coords[key]`.
  Point operator [](String key) {
    switch (key) {
      case 'tl':
        return tl;
      case 'tr':
        return tr;
      case 'bl':
        return bl;
      case 'br':
        return br;
    }
    throw ArgumentError.value(key, 'key');
  }

  void operator []=(String key, Point value) {
    switch (key) {
      case 'tl':
        tl = value;
        break;
      case 'tr':
        tr = value;
        break;
      case 'bl':
        bl = value;
        break;
      case 'br':
        br = value;
        break;
      default:
        throw ArgumentError.value(key, 'key');
    }
  }

  /// TS: `Object.values(coords)` order.
  List<Point> get values => [tl, tr, bl, br];
}

typedef TSVGReviver = String Function(String markup);

/// `'toDatalessObject' | 'toObject'`
typedef TValidToObjectMethod = String;

/// TS: `TSize & { zoomX, zoomY, x, y }`
class TCacheCanvasDimensions extends TSize {
  TCacheCanvasDimensions({
    required super.width,
    required super.height,
    required this.zoomX,
    required this.zoomY,
    required this.x,
    required this.y,
  });

  // width and height in `TCacheCanvasDimensions` include a small ALIASING_LIMIT of 1 or 2 px.
  // zoomX X scaling value of the object (including parents and viewport scaling)
  double zoomX;
  // zoomY Y scaling value of the object (including parents and viewport scaling)
  double zoomY;
  // Similar to width and height, but they take care of the real size including non scaling stroke
  double x;
  double y;
}

/// TS: `[min: XY, max: XY]` (always 2 items).
typedef TRectBounds = List<XY>;

/// TS: `TToCanvasElementOptions<T>`
class TToCanvasElementOptions<T> {
  TToCanvasElementOptions({
    this.left,
    this.top,
    this.width,
    this.height,
    this.filter,
  });

  double? left;
  double? top;
  double? width;
  double? height;
  bool Function(T object)? filter;
}

/// TS: `TDataUrlOptions<T>`
class TDataUrlOptions<T> extends TToCanvasElementOptions<T> {
  TDataUrlOptions({
    super.left,
    super.top,
    super.width,
    super.height,
    super.filter,
    this.multiplier,
    this.format,
    this.quality,
    this.enableRetinaScaling,
  });

  double? multiplier;
  ImageFormat? format;
  double? quality;
  bool? enableRetinaScaling;
}

/// TS: `Abortable`. Most APIs receive it inside an options `Map`
/// (`options['signal']`, `options['resourceValidator']`).
class Abortable {
  Abortable({this.signal, this.resourceValidator});

  /// handle aborting
  /// @see https://developer.mozilla.org/en-US/docs/Web/API/AbortController/signal
  web.AbortSignal? signal;

  /// Validates a URL before Fabric loads it as an external resource.
  /// Return `false` to skip the resource. May return `bool` or `Future<bool>`.
  FutureOr<bool> Function(String url)? resourceValidator;

  Map<String, dynamic> toMap() => {
        if (signal != null) 'signal': signal,
        if (resourceValidator != null) 'resourceValidator': resourceValidator,
      };
}

/// TS: `TOptions<T> = Partial<T> & Record<string, any>`.
typedef TOptions<T> = Map<String, dynamic>;
