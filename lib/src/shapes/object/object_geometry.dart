// Port of fabric.js `src/shapes/Object/ObjectGeometry.ts`.

import '../../canvas/static_canvas.dart';
import '../../common_methods.dart';
import '../../constants.dart';
import '../../intersection.dart';
import '../../point.dart';
import '../../typedefs.dart';
import '../../util/misc/bounding_box_from_points.dart';
import '../../util/misc/matrix.dart';
import '../../util/misc/object_transforms.dart';
import '../../util/misc/radians_degrees_conversion.dart';
import '../../util/misc/resolve_origin.dart';
import '../group.dart';

/// TS: `type TMatrixCache = { key: number[]; value: TMat2D }`
class TMatrixCache {
  TMatrixCache({required this.key, required this.value});

  List<double> key;
  TMat2D value;
}

/// TS: `type TACoords = TCornerPoint`
typedef TACoords = TCornerPoint;

bool _sameKey(List<double> cacheKey, List<double> key) {
  // TS: cache.key.every((x, i) => x === key[i])
  for (var i = 0; i < cacheKey.length; i++) {
    if (i >= key.length || cacheKey[i] != key[i]) {
      return false;
    }
  }
  return true;
}

class ObjectGeometry extends CommonMethods {
  // #region Geometry

  double padding = 0;

  /// Describe object's corner position in scene coordinates.
  /// The coordinates are derived from the following:
  /// left, top, width, height, scaleX, scaleY, skewX, skewY, angle, strokeWidth.
  /// The coordinates do not depend on viewport changes.
  /// The coordinates get updated with {@link setCoords}.
  /// You can calculate them without updating with {@link calcACoords()}
  TACoords? aCoords;

  /// storage cache for object transform matrix
  TMatrixCache? ownMatrixCache;

  /// storage cache for object full transform matrix
  TMatrixCache? matrixCache;

  /// A Reference of the Canvas where the object is actually added
  /// @type StaticCanvas | Canvas;
  /// @default undefined
  /// @private
  StaticCanvas? canvas;

  // #region Origin

  double top = 0;
  double left = 0;
  double width = 0;
  double height = 0;
  bool flipX = false;
  bool flipY = false;
  double scaleX = 1;
  double scaleY = 1;
  double skewX = 0;
  double skewY = 0;

  /// @deprecated please use 'center' as value in new projects
  /// `String` ('left' | 'center' | 'right') or `num`.
  Object originX = CENTER;

  /// @deprecated please use 'center' as value in new projects
  /// `String` ('top' | 'center' | 'bottom') or `num`.
  Object originY = CENTER;
  double angle = 0;
  double strokeWidth = 1;
  bool strokeUniform = false;

  /// Object containing this object.
  /// can influence its size and position
  Group? group;

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'padding':
        return padding;
      case 'aCoords':
        return aCoords;
      case 'ownMatrixCache':
        return ownMatrixCache;
      case 'matrixCache':
        return matrixCache;
      case 'canvas':
        return canvas;
      case 'top':
        return top;
      case 'left':
        return left;
      case 'width':
        return width;
      case 'height':
        return height;
      case 'flipX':
        return flipX;
      case 'flipY':
        return flipY;
      case 'scaleX':
        return scaleX;
      case 'scaleY':
        return scaleY;
      case 'skewX':
        return skewX;
      case 'skewY':
        return skewY;
      case 'originX':
        return originX;
      case 'originY':
        return originY;
      case 'angle':
        return angle;
      case 'strokeWidth':
        return strokeWidth;
      case 'strokeUniform':
        return strokeUniform;
      case 'group':
        return group;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'padding':
        padding = toDouble(value);
        break;
      case 'aCoords':
        aCoords = value as TACoords?;
        break;
      case 'ownMatrixCache':
        ownMatrixCache = value as TMatrixCache?;
        break;
      case 'matrixCache':
        matrixCache = value as TMatrixCache?;
        break;
      case 'canvas':
        canvas = value as StaticCanvas?;
        break;
      case 'top':
        top = toDouble(value);
        break;
      case 'left':
        left = toDouble(value);
        break;
      case 'width':
        width = toDouble(value);
        break;
      case 'height':
        height = toDouble(value);
        break;
      case 'flipX':
        flipX = value == true;
        break;
      case 'flipY':
        flipY = value == true;
        break;
      case 'scaleX':
        scaleX = toDouble(value, 1);
        break;
      case 'scaleY':
        scaleY = toDouble(value, 1);
        break;
      case 'skewX':
        skewX = toDouble(value);
        break;
      case 'skewY':
        skewY = toDouble(value);
        break;
      case 'originX':
        originX = value ?? CENTER;
        break;
      case 'originY':
        originY = value ?? CENTER;
        break;
      case 'angle':
        angle = toDouble(value);
        break;
      case 'strokeWidth':
        strokeWidth = toDouble(value);
        break;
      case 'strokeUniform':
        strokeUniform = value == true;
        break;
      case 'group':
        group = value as Group?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  bool hasProperty(String key) {
    switch (key) {
      case 'padding':
      case 'aCoords':
      case 'ownMatrixCache':
      case 'matrixCache':
      case 'canvas':
      case 'top':
      case 'left':
      case 'width':
      case 'height':
      case 'flipX':
      case 'flipY':
      case 'scaleX':
      case 'scaleY':
      case 'skewX':
      case 'skewY':
      case 'originX':
      case 'originY':
      case 'angle':
      case 'strokeWidth':
      case 'strokeUniform':
      case 'group':
        return true;
      default:
        return super.hasProperty(key);
    }
  }

  /// @returns {number} x position according to object's originX property in canvas coordinate plane
  double getX() {
    return getXY().x;
  }

  /// @param {number} value x position according to object's originX property in canvas coordinate plane
  void setX(double value) {
    setXY(getXY().setX(value));
  }

  /// @returns {number} y position according to object's originY property in canvas coordinate plane
  double getY() {
    return getXY().y;
  }

  /// @param {number} value y position according to object's originY property in canvas coordinate plane
  void setY(double value) {
    setXY(getXY().setY(value));
  }

  /// @returns {number} x position according to object's originX property in parent's coordinate plane\
  /// if parent is canvas then this property is identical to {@link getX}
  double getRelativeX() {
    return left;
  }

  /// @param {number} value x position according to object's originX property in parent's coordinate plane\
  /// if parent is canvas then this method is identical to {@link setX}
  void setRelativeX(double value) {
    left = value;
  }

  /// @returns {number} y position according to object's originY property in parent's coordinate plane\
  /// if parent is canvas then this property is identical to {@link getY}
  double getRelativeY() {
    return top;
  }

  /// @param {number} value y position according to object's originY property in parent's coordinate plane\
  /// if parent is canvas then this property is identical to {@link setY}
  void setRelativeY(double value) {
    top = value;
  }

  /// @returns {Point} x position according to object's originX originY properties in canvas coordinate plane
  Point getXY() {
    final relativePosition = getRelativeXY();
    return group != null
        ? transformPoint(relativePosition, group!.calcTransformMatrix())
        : relativePosition;
  }

  /// Set an object position to a particular point, the point is intended in absolute ( canvas ) coordinate.
  /// You can specify originX and originY values,
  /// that otherwise are the object's current values.
  /// @example <caption>Set object's bottom left corner to point (5,5) on canvas</caption>
  /// object.setXY(new Point(5, 5), 'left', 'bottom').
  /// @param {Point} point position in scene coordinate plane
  /// @param {TOriginX} [originX] Horizontal origin: 'left', 'center' or 'right'
  /// @param {TOriginY} [originY] Vertical origin: 'top', 'center' or 'bottom'
  void setXY(Point point, [Object? originX, Object? originY]) {
    if (group != null) {
      point = transformPoint(
        point,
        invertTransform(group!.calcTransformMatrix()),
      );
    }
    setRelativeXY(point, originX, originY);
  }

  /// @returns {Point} x,y position according to object's originX originY properties in parent's coordinate plane
  Point getRelativeXY() {
    return Point(left, top);
  }

  /// As {@link setXY}, but in current parent's coordinate plane (the current group if any or the canvas)
  /// @param {Point} point position according to object's originX originY properties in parent's coordinate plane
  /// @param {TOriginX} [originX] Horizontal origin: 'left', 'center' or 'right'
  /// @param {TOriginY} [originY] Vertical origin: 'top', 'center' or 'bottom'
  void setRelativeXY(Point point, [Object? originX, Object? originY]) {
    setPositionByOrigin(
        point, originX ?? this.originX, originY ?? this.originY);
  }

  /// @deprecated intermidiate method to be removed, do not use
  bool isStrokeAccountedForInDimensions() {
    return false;
  }

  /// @return {Point[]} [tl, tr, br, bl] in the scene plane
  List<Point> getCoords() {
    final a = aCoords ??= calcACoords();
    final group = this.group;
    if (group != null) {
      final t = group.calcTransformMatrix();
      // PERF: no `map` + closure + `toList` (TS `coords.map(p => transformPoint(p, t))`)
      return <Point>[
        transformPoint(a.tl, t),
        transformPoint(a.tr, t),
        transformPoint(a.br, t),
        transformPoint(a.bl, t),
      ];
    }
    return <Point>[a.tl, a.tr, a.br, a.bl];
  }

  /// Checks if object intersects with the scene rect formed by tl and br
  bool intersectsWithRect(Point tl, Point br) {
    final intersection = Intersection.intersectPolygonRectangle(
      getCoords(),
      tl,
      br,
    );
    return intersection.status == 'Intersection';
  }

  /// Checks if object intersects with another object
  /// @param {Object} other Object to test
  /// @return {Boolean} true if object intersects with another object
  bool intersectsWithObject(ObjectGeometry other) {
    final intersection = Intersection.intersectPolygonPolygon(
      getCoords(),
      other.getCoords(),
    );

    return intersection.status == 'Intersection' ||
        intersection.status == 'Coincident' ||
        other.isContainedWithinObject(this) ||
        isContainedWithinObject(other);
  }

  /// Checks if object is fully contained within area of another object
  /// @param {Object} other Object to test
  /// @return {Boolean} true if object is fully contained within area of another object
  bool isContainedWithinObject(ObjectGeometry other) {
    final points = getCoords();
    // PERF: loop instead of `every` + closure
    for (var i = 0; i < points.length; i++) {
      if (!other.containsPoint(points[i])) {
        return false;
      }
    }
    return true;
  }

  /// Checks if object is fully contained within the scene rect formed by tl and br
  bool isContainedWithinRect(Point tl, Point br) {
    final rect = getBoundingRect();
    final left = rect.left, top = rect.top, width = rect.width;
    final height = rect.height;
    return left >= tl.x &&
        left + width <= br.x &&
        top >= tl.y &&
        top + height <= br.y;
  }

  bool isOverlapping(ObjectGeometry other) {
    return intersectsWithObject(other) ||
        isContainedWithinObject(other) ||
        other.isContainedWithinObject(this);
  }

  /// Checks if point is inside the object
  /// @param {Point} point Point to check against
  /// @return {Boolean} true if point is inside the object
  bool containsPoint(Point point) {
    return Intersection.isPointInPolygon(point, getCoords());
  }

  /// Checks if object is contained within the canvas with current viewportTransform
  /// the check is done stopping at first point that appears on screen
  /// @return {Boolean} true if object is fully or partially contained within canvas
  bool isOnScreen() {
    final canvas = this.canvas;
    if (canvas == null) {
      return false;
    }
    final vptCoords = canvas.vptCoords;
    final tl = vptCoords.tl, br = vptCoords.br;
    final points = getCoords();
    // if some point is on screen, the object is on screen.
    if (points.any(
      (point) =>
          point.x <= br.x &&
          point.x >= tl.x &&
          point.y <= br.y &&
          point.y >= tl.y,
    )) {
      return true;
    }
    // no points on screen, check intersection with absolute coordinates
    if (intersectsWithRect(tl, br)) {
      return true;
    }
    // check if the object is so big that it contains the entire viewport
    return containsPoint(tl.midPointFrom(br));
  }

  /// Checks if object is partially contained within the canvas with current viewportTransform
  /// @return {Boolean} true if object is partially contained within canvas
  bool isPartiallyOnScreen() {
    final canvas = this.canvas;
    if (canvas == null) {
      return false;
    }
    final vptCoords = canvas.vptCoords;
    final tl = vptCoords.tl, br = vptCoords.br;
    if (intersectsWithRect(tl, br)) {
      return true;
    }
    final allPointsAreOutside = getCoords().every(
      (point) =>
          (point.x >= br.x || point.x <= tl.x) &&
          (point.y >= br.y || point.y <= tl.y),
    );
    // check if the object is so big that it contains the entire viewport
    return allPointsAreOutside && containsPoint(tl.midPointFrom(br));
  }

  /// Returns coordinates of object's bounding rectangle (left, top, width, height)
  /// the box is intended as aligned to axis of canvas.
  /// @return {Object} Object with left, top, width, height properties
  TBBox getBoundingRect() {
    return makeBoundingBoxFromPoints(getCoords());
  }

  /// Returns width of an object's bounding box counting transformations
  /// @todo shouldn't this account for group transform and return the actual size in canvas coordinate plane?
  /// @return {Number} width value
  double getScaledWidth() {
    return $getTransformedDimensions().x;
  }

  /// Returns height of an object bounding box counting transformations
  /// @todo shouldn't this account for group transform and return the actual size in canvas coordinate plane?
  /// @return {Number} height value
  double getScaledHeight() {
    return $getTransformedDimensions().y;
  }

  /// Scales an object (equally by x and y)
  /// @param {Number} value Scale factor
  /// @return {void}
  void scale(double value) {
    $set(SCALE_X, value);
    $set(SCALE_Y, value);
    setCoords();
  }

  /// Scales an object to a given width, with respect to bounding box (scaling by x/y equally)
  /// @param {Number} value New width value
  /// @return {void}
  void scaleToWidth(double value) {
    // adjust to bounding rect factor so that rotated shapes would fit as well
    final boundingRectFactor = getBoundingRect().width / getScaledWidth();
    return scale(value / width / boundingRectFactor);
  }

  /// Scales an object to a given height, with respect to bounding box (scaling by x/y equally)
  /// @param {Number} value New height value
  /// @return {void}
  void scaleToHeight(double value) {
    // adjust to bounding rect factor so that rotated shapes would fit as well
    final boundingRectFactor = getBoundingRect().height / getScaledHeight();
    return scale(value / height / boundingRectFactor);
  }

  double getCanvasRetinaScaling() {
    final value = canvas?.getRetinaScaling();
    // TS: this.canvas?.getRetinaScaling() || 1
    if (value == null || value == 0 || value.isNaN) {
      return 1;
    }
    return value.toDouble();
  }

  /// Returns the object angle relative to canvas counting also the group property
  /// @returns {TDegree}
  double getTotalAngle() {
    return group != null
        ? radiansToDegrees(calcPlaneRotation(calcTransformMatrix()))
        : angle;
  }

  /// Retrieves viewportTransform from Object's canvas if available
  /// @return {TMat2D}
  TMat2D getViewportTransform() {
    return canvas?.viewportTransform ?? List<double>.of(iMatrix);
  }

  /// Calculates the coordinates of the 4 corner of the bbox, in absolute coordinates.
  /// those never change with zoom or viewport changes.
  /// @return {TCornerPoint}
  TCornerPoint calcACoords() {
    final rotateMatrix = createRotateMatrix(TRotateMatrixArgs(angle: angle)),
        center = getRelativeCenterPoint(),
        tMatrix = createTranslateMatrix(center.x, center.y),
        // PERF: both matrices were just created (see multiplyFreshTransformMatrices)
        finalMatrix = multiplyFreshTransformMatrices(tMatrix, rotateMatrix),
        dim = $getTransformedDimensions(),
        w = dim.x / 2,
        h = dim.y / 2;
    // PERF: `Point.transform` directly (`transformPoint` copies the point
    // first; the result is the same).
    return TCornerPoint(
      // corners
      tl: Point(-w, -h).transform(finalMatrix),
      tr: Point(w, -h).transform(finalMatrix),
      bl: Point(-w, h).transform(finalMatrix),
      br: Point(w, h).transform(finalMatrix),
    );
  }

  /// Sets corner and controls position coordinates based on current angle, width and height, left and top.
  /// aCoords are used to quickly find an object on the canvas.
  /// See {@link https://github.com/fabricjs/fabric.js/wiki/When-to-call-setCoords} and {@link http://fabric5.fabricjs.com/fabric-gotchas}
  void setCoords() {
    aCoords = calcACoords();
  }

  List<double> transformMatrixKey([bool skipGroup = false]) {
    final group = this.group;
    if (skipGroup || group == null) {
      // PERF: no intermediate list + `addAll` when there is no prefix.
      return <double>[
        top,
        left,
        width,
        height,
        scaleX,
        scaleY,
        angle,
        strokeWidth,
        skewX,
        skewY,
        flipX ? 1 : 0,
        flipY ? 1 : 0,
        resolveOrigin(originX),
        resolveOrigin(originY),
      ];
    }
    final prefix = group.transformMatrixKey(skipGroup);
    prefix.addAll(<double>[
      top,
      left,
      width,
      height,
      scaleX,
      scaleY,
      angle,
      strokeWidth,
      skewX,
      skewY,
      flipX ? 1 : 0,
      flipY ? 1 : 0,
      resolveOrigin(originX),
      resolveOrigin(originY),
    ]);

    return prefix;
  }

  /// calculate transform matrix that represents the current transformations from the
  /// object's properties.
  /// @param {Boolean} [skipGroup] return transform matrix for object not counting parent transformations
  /// There are some situation in which this is useful to avoid the fake rotation.
  /// @return {TMat2D} transform matrix for the object
  TMat2D calcTransformMatrix([bool skipGroup = false]) {
    var matrix = calcOwnMatrix();
    if (skipGroup || group == null) {
      return matrix;
    }
    final key = transformMatrixKey(skipGroup), cache = matrixCache;
    if (cache != null && _sameKey(cache.key, key)) {
      return cache.value;
    }
    if (group != null) {
      matrix = multiplyTransformMatrices(
        group!.calcTransformMatrix(false),
        matrix,
      );
    }
    matrixCache = TMatrixCache(key: key, value: matrix);
    return matrix;
  }

  /// calculate transform matrix that represents the current transformations from the
  /// object's properties, this matrix does not include the group transformation
  /// @return {TMat2D} transform matrix for the object
  TMat2D calcOwnMatrix() {
    final key = transformMatrixKey(true), cache = ownMatrixCache;
    if (cache != null && _sameKey(cache.key, key)) {
      return cache.value;
    }
    final center = getRelativeCenterPoint(),
        options = TComposeMatrixArgs(
          angle: angle,
          translateX: center.x,
          translateY: center.y,
          scaleX: scaleX,
          scaleY: scaleY,
          skewX: skewX,
          skewY: skewY,
          flipX: flipX,
          flipY: flipY,
        ),
        value = composeMatrix(options);
    ownMatrixCache = TMatrixCache(key: key, value: value);
    return value;
  }

  /// Calculate object dimensions from its properties
  /// @private
  /// @returns {Point} dimensions
  Point $getNonTransformedDimensions() {
    return Point(width, height).scalarAdd(strokeWidth);
  }

  /// Calculate object dimensions for controls box, including padding and canvas zoom.
  /// and active selection
  /// @private
  /// @param {object} [options] transform options (same keys as
  /// [$getTransformedDimensions])
  /// @returns {Point} dimensions
  Point $calculateCurrentDimensions([Map<String, dynamic>? options]) {
    final vpt = canvas?.viewportTransform;
    final dim = $getTransformedDimensions(options ?? const <String, dynamic>{});
    if (vpt != null) {
      return dim
          .multiply(Point(calcPlaneZoom(vpt), calcPlaneScaleY(vpt)))
          .scalarAdd(2 * padding);
    }
    return dim.scalarAdd(2 * padding);
  }

  /// Calculate object bounding box dimensions from its properties scale, skew.
  /// This bounding box is aligned with object angle and not with canvas axis or screen.
  /// @param {Object} [options]
  /// @param {Number} [options.scaleX]
  /// @param {Number} [options.scaleY]
  /// @param {Number} [options.skewX]
  /// @param {Number} [options.skewY]
  /// @private
  /// @returns {Point} dimensions
  Point $getTransformedDimensions(
      [Map<String, dynamic> options = const <String, dynamic>{}]) {
    if (options.isEmpty) {
      // PERF: the usual call (no options): same computation reading the
      // properties directly (no closure / map lookups).
      return _transformedDimensions(scaleX, scaleY, skewX, skewY, width, height,
          this.strokeWidth, false, false);
    }
    double opt(String key, double fallback) =>
        options.containsKey(key) ? toDouble(options[key]) : fallback;
    // if scaleX or scaleY are negative numbers,
    // this will return dimensions that are negative.
    // and this will break assumptions around the codebase
    final dimScaleX = opt('scaleX', scaleX),
        dimScaleY = opt('scaleY', scaleY),
        dimSkewX = opt('skewX', skewX),
        dimSkewY = opt('skewY', skewY),
        dimWidth = opt('width', width),
        dimHeight = opt('height', height);
    // stroke is applied before/after transformations are applied according to `strokeUniform`
    final strokeWidth = opt('strokeWidth', this.strokeWidth);
    return _transformedDimensions(
      dimScaleX,
      dimScaleY,
      dimSkewX,
      dimSkewY,
      dimWidth,
      dimHeight,
      strokeWidth,
      options['flipX'] == true,
      options['flipY'] == true,
    );
  }

  /// Body of [$getTransformedDimensions] once the options are resolved.
  Point _transformedDimensions(
    double dimScaleX,
    double dimScaleY,
    double dimSkewX,
    double dimSkewY,
    double dimWidth,
    double dimHeight,
    double strokeWidth,
    bool optFlipX,
    bool optFlipY,
  ) {
    var preScalingStrokeValue = strokeWidth, postScalingStrokeValue = 0.0;

    if (strokeUniform) {
      preScalingStrokeValue = 0;
      postScalingStrokeValue = strokeWidth;
    }
    final dimX = dimWidth + preScalingStrokeValue,
        dimY = dimHeight + preScalingStrokeValue,
        noSkew = dimSkewX == 0 && dimSkewY == 0;
    Point finalDimensions;
    if (noSkew) {
      finalDimensions = Point(dimX * dimScaleX, dimY * dimScaleY);
    } else {
      finalDimensions = sizeAfterTransform(
        dimX,
        dimY,
        calcDimensionsMatrix(TScaleMatrixArgs(
          scaleX: dimScaleX,
          scaleY: dimScaleY,
          skewX: dimSkewX,
          skewY: dimSkewY,
          flipX: optFlipX,
          flipY: optFlipY,
        )),
      );
    }

    return finalDimensions.scalarAdd(postScalingStrokeValue);
  }

  /// Translates the coordinates from a set of origin to another (based on the object's dimensions)
  /// @param {Point} point The point which corresponds to the originX and originY params
  /// @param {TOriginX} fromOriginX Horizontal origin: 'left', 'center' or 'right'
  /// @param {TOriginY} fromOriginY Vertical origin: 'top', 'center' or 'bottom'
  /// @param {TOriginX} toOriginX Horizontal origin: 'left', 'center' or 'right'
  /// @param {TOriginY} toOriginY Vertical origin: 'top', 'center' or 'bottom'
  /// @return {Point}
  Point translateToGivenOrigin(
    Point point,
    Object fromOriginX,
    Object fromOriginY,
    Object toOriginX,
    Object toOriginY,
  ) {
    var x = point.x, y = point.y;
    final offsetX = resolveOrigin(toOriginX) - resolveOrigin(fromOriginX),
        offsetY = resolveOrigin(toOriginY) - resolveOrigin(fromOriginY);

    // TS: if (offsetX || offsetY) — NaN is falsy
    if ((offsetX != 0 && !offsetX.isNaN) || (offsetY != 0 && !offsetY.isNaN)) {
      final dim = $getTransformedDimensions();
      x += offsetX * dim.x;
      y += offsetY * dim.y;
    }

    return Point(x, y);
  }

  /// Translates the coordinates from origin to center coordinates (based on the object's dimensions)
  /// @param {Point} point The point which corresponds to the originX and originY params
  /// @param {TOriginX} originX Horizontal origin: 'left', 'center' or 'right'
  /// @param {TOriginY} originY Vertical origin: 'top', 'center' or 'bottom'
  /// @return {Point}
  Point translateToCenterPoint(Point point, Object originX, Object originY) {
    if (originX == CENTER && originY == CENTER) {
      return point;
    }
    final p = translateToGivenOrigin(
      point,
      originX,
      originY,
      CENTER,
      CENTER,
    );
    if (angle != 0 && !angle.isNaN) {
      return p.rotate(degreesToRadians(angle), point);
    }
    return p;
  }

  /// Translates the coordinates from center to origin coordinates (based on the object's dimensions)
  /// @param {Point} center The point which corresponds to center of the object
  /// @param {OriginX} originX Horizontal origin: 'left', 'center' or 'right'
  /// @param {OriginY} originY Vertical origin: 'top', 'center' or 'bottom'
  /// @return {Point}
  Point translateToOriginPoint(Point center, Object originX, Object originY) {
    final p = translateToGivenOrigin(
      center,
      CENTER,
      CENTER,
      originX,
      originY,
    );
    if (angle != 0 && !angle.isNaN) {
      return p.rotate(degreesToRadians(angle), center);
    }
    return p;
  }

  /// Returns the center coordinates of the object relative to canvas
  /// @return {Point}
  Point getCenterPoint() {
    final relCenter = getRelativeCenterPoint();
    return group != null
        ? transformPoint(relCenter, group!.calcTransformMatrix())
        : relCenter;
  }

  /// Returns the center coordinates of the object relative to it's parent
  /// @return {Point}
  Point getRelativeCenterPoint() {
    return translateToCenterPoint(Point(left, top), originX, originY);
  }

  /// Alias of {@link getPositionByOrigin}
  /// @deprecated use {@link getPositionByOrigin} instead
  Point getPointByOrigin(Object originX, Object originY) {
    return getPositionByOrigin(originX, originY);
  }

  /// This function is the mirror of {@link setPositionByOrigin}
  /// Returns the position of the object based on specified origin.
  /// Take an object that has left, top set to 100, 100 with origin 'left', 'top'.
  /// Return the values of left top ( wrapped in a point ) that you would need to keep
  /// the same position if origin where different ( ex: center, bottom )
  /// Alternatively you can use this to also find which point in the parent plane is a specific origin
  /// ( where is the bottom right corner of my object? )
  /// @param {TOriginX} originX Horizontal origin: 'left', 'center' or 'right'
  /// @param {TOriginY} originY Vertical origin: 'top', 'center' or 'bottom'
  /// @return {Point}
  Point getPositionByOrigin(Object originX, Object originY) {
    return translateToOriginPoint(getRelativeCenterPoint(), originX, originY);
  }

  /// Sets the position of the object taking into consideration the object's origin
  /// @param {Point} pos The new position of the object
  /// @param {TOriginX} originX Horizontal origin: 'left', 'center' or 'right'
  /// @param {TOriginY} originY Vertical origin: 'top', 'center' or 'bottom'
  /// @return {void}
  void setPositionByOrigin(Point pos, Object originX, Object originY) {
    final center = translateToCenterPoint(pos, originX, originY),
        position = translateToOriginPoint(center, this.originX, this.originY);
    set(<String, dynamic>{'left': position.x, 'top': position.y});
  }

  /// @private
  Point $getLeftTopCoords() {
    return getPositionByOrigin(LEFT, TOP);
  }

  /// An utility method to position the object by its left top corner.
  /// Useful to reposition objects since now the default origin is center/center
  /// Places the left/top corner of the object bounding box in p.
  void positionByLeftTop(Point p) {
    return setPositionByOrigin(p, LEFT, TOP);
  }
}
