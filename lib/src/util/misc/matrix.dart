// Port of fabric.js `src/util/misc/matrix.ts`.

import 'dart:math' as math;

import '../../constants.dart';
import '../../point.dart';
import '../../typedefs.dart';
import '../../common_methods.dart' show toDoubleOrNull;
import 'cos.dart';
import 'radians_degrees_conversion.dart';
import 'sin.dart';

/// TS: `TRotateMatrixArgs & TTranslateMatrixArgs & TScaleMatrixArgs`.
///
/// PORT NOTE: the TS types `TRotateMatrixArgs` (`{angle?}`),
/// `TTranslateMatrixArgs` (`{translateX?, translateY?}`) and
/// `TScaleMatrixArgs` (`{scaleX?, scaleY?, flipX?, flipY?, skewX?, skewY?}`)
/// are all aliases of this single class in Dart. Fields are read-only so that
/// [TQrDecomposeOut] (non nullable, mutable) can be passed where it is
/// expected (TS passes the `qrDecompose` output to `calcDimensionsMatrix`).
class TComposeMatrixArgs {
  const TComposeMatrixArgs({
    this.translateX,
    this.translateY,
    this.angle,
    this.scaleX,
    this.scaleY,
    this.flipX,
    this.flipY,
    this.skewX,
    this.skewY,
  });

  /// Builds the args from a JS-like options map
  /// (`{angle, scaleX, scaleY, flipX, flipY, skewX, skewY, translateX, translateY}`).
  factory TComposeMatrixArgs.fromMap(Map<String, dynamic> map) =>
      TComposeMatrixArgs(
        translateX: toDoubleOrNull(map['translateX']),
        translateY: toDoubleOrNull(map['translateY']),
        angle: toDoubleOrNull(map['angle']),
        scaleX: toDoubleOrNull(map['scaleX']),
        scaleY: toDoubleOrNull(map['scaleY']),
        flipX: map['flipX'] as bool?,
        flipY: map['flipY'] as bool?,
        skewX: toDoubleOrNull(map['skewX']),
        skewY: toDoubleOrNull(map['skewY']),
      );

  final double? translateX;
  final double? translateY;
  final TDegree? angle;
  final double? scaleX;
  final double? scaleY;
  final bool? flipX;
  final bool? flipY;
  final TDegree? skewX;
  final TDegree? skewY;
}

/// TS: `{ angle?: TDegree }`
typedef TRotateMatrixArgs = TComposeMatrixArgs;

/// TS: `{ translateX?: number; translateY?: number }`
typedef TTranslateMatrixArgs = TComposeMatrixArgs;

/// TS: `{ scaleX?, scaleY?, flipX?, flipY?, skewX?, skewY? }`
typedef TScaleMatrixArgs = TComposeMatrixArgs;

/// TS: `Required<Omit<TComposeMatrixArgs, 'flipX' | 'flipY'>>`
class TQrDecomposeOut implements TComposeMatrixArgs {
  TQrDecomposeOut({
    required this.angle,
    required this.scaleX,
    required this.scaleY,
    required this.skewX,
    required this.skewY,
    required this.translateX,
    required this.translateY,
  });

  @override
  TDegree angle;
  @override
  double scaleX;
  @override
  double scaleY;
  @override
  TDegree skewX;
  @override
  TDegree skewY;
  @override
  double translateX;
  @override
  double translateY;

  @override
  bool? get flipX => null;
  @override
  bool? get flipY => null;

  /// JS object representation (same keys, same order as TS).
  Map<String, dynamic> toMap() => {
        'angle': angle,
        'scaleX': scaleX,
        'scaleY': scaleY,
        'skewX': skewX,
        'skewY': skewY,
        'translateX': translateX,
        'translateY': translateY,
      };
}

bool isIdentityMatrix(TMat2D mat) {
  for (var index = 0; index < mat.length; index++) {
    if (mat[index] != iMatrix[index]) return false;
  }
  return true;
}

/// Apply transform t to point p
/// @deprecated use (Point#transform)
/// @param  {Point | XY} p The point to transform
/// @param  {Array} t The transform
/// @param  {Boolean} [ignoreOffset] Indicates that the offset should not be applied
/// @return {Point} The transformed point
Point transformPoint(XY p, TMat2D t, [bool ignoreOffset = false]) =>
    Point.fromXY(p).transform(t, ignoreOffset);

/// Invert transformation t
/// @param {Array} t The transform
/// @return {Array} The inverted transform
TMat2D invertTransform(TMat2D t) {
  // PERF: each entry is read once into a local (fewer interceptor/bounds
  // checked list reads) and `Point(t[4], t[5]).transform(r, true)` is
  // computed inline, with the same operations in the same order.
  final t0 = t[0], t1 = t[1], t2 = t[2], t3 = t[3];
  final a = 1 / (t0 * t3 - t1 * t2);
  final r0 = a * t3, r1 = -a * t1, r2 = -a * t2, r3 = a * t0;
  final t4 = t[4], t5 = t[5];
  return <double>[
    r0,
    r1,
    r2,
    r3,
    -(r0 * t4 + r2 * t5 + 0),
    -(r1 * t4 + r3 * t5 + 0),
  ];
}

/// Multiply matrix A by matrix B to nest transformations
/// @param  {TMat2D} a First transformMatrix
/// @param  {TMat2D} b Second transformMatrix
/// @param  {Boolean} is2x2 flag to multiply matrices as 2x2 matrices
/// @return {TMat2D} The product of the two transform matrices
TMat2D multiplyTransformMatrices(TMat2D a, TMat2D b, [bool? is2x2]) {
  // PERF: each entry is read once into a local (fewer interceptor/bounds
  // checked list reads); same operations in the same order as the TS.
  final a0 = a[0], a1 = a[1], a2 = a[2], a3 = a[3];
  final b0 = b[0], b1 = b[1], b2 = b[2], b3 = b[3];
  if (is2x2 == true) {
    return <double>[
      a0 * b0 + a2 * b1,
      a1 * b0 + a3 * b1,
      a0 * b2 + a2 * b3,
      a1 * b2 + a3 * b3,
      0,
      0,
    ];
  }
  final b4 = b[4], b5 = b[5];
  return <double>[
    a0 * b0 + a2 * b1,
    a1 * b0 + a3 * b1,
    a0 * b2 + a2 * b3,
    a1 * b2 + a3 * b3,
    a0 * b4 + a2 * b5 + a[4],
    a1 * b4 + a3 * b5 + a[5],
  ];
}

/// PERF: same as [multiplyTransformMatrices], called only with matrices
/// created by the helpers of this library (list literals). dart2js then knows
/// the concrete list class of the arguments and indexes them directly, while
/// [multiplyTransformMatrices] receives every kind of `List<double>` and reads
/// through the interceptor. Do not call it with other lists (it would still
/// be correct, only slower everywhere).
TMat2D _multiplyFresh(TMat2D a, TMat2D b, bool is2x2) {
  final a0 = a[0], a1 = a[1], a2 = a[2], a3 = a[3];
  final b0 = b[0], b1 = b[1], b2 = b[2], b3 = b[3];
  if (is2x2) {
    return <double>[
      a0 * b0 + a2 * b1,
      a1 * b0 + a3 * b1,
      a0 * b2 + a2 * b3,
      a1 * b2 + a3 * b3,
      0,
      0,
    ];
  }
  final b4 = b[4], b5 = b[5];
  return <double>[
    a0 * b0 + a2 * b1,
    a1 * b0 + a3 * b1,
    a0 * b2 + a2 * b3,
    a1 * b2 + a3 * b3,
    a0 * b4 + a2 * b5 + a[4],
    a1 * b4 + a3 * b5 + a[5],
  ];
}

/// Internal (not exported by `util/index.dart`): `multiplyTransformMatrices(a, b)`
/// for two matrices just created by [createTranslateMatrix] /
/// [createRotateMatrix] / [createScaleMatrix] (see [_multiplyFresh]).
TMat2D multiplyFreshTransformMatrices(TMat2D a, TMat2D b) =>
    _multiplyFresh(a, b, false);

/// Internal (not exported by `util/index.dart`):
/// `multiplyTransformMatrixArray([a, b, c])` (that is `a(b(c))`) for three
/// matrices just created by [createTranslateMatrix] / [createRotateMatrix] /
/// [createScaleMatrix] (see [_multiplyFresh]).
TMat2D multiplyFreshTransformMatrices3(TMat2D a, TMat2D b, TMat2D c) =>
    _multiplyFresh(a, _multiplyFresh(b, c, false), false);

/// Multiplies the matrices array such that a matrix defines the plane for the rest of the matrices **after** it
///
/// `multiplyTransformMatrixArray([A, B, C, D])` is equivalent to `A(B(C(D)))`
///
/// @param matrices an array of matrices (null entries are skipped)
/// @param [is2x2] flag to multiply matrices as 2x2 matrices
/// @returns the multiplication product
TMat2D multiplyTransformMatrixArray(List<TMat2D?> matrices, [bool? is2x2]) {
  TMat2D? product;
  for (var i = matrices.length - 1; i >= 0; i--) {
    final curr = matrices[i];
    product = curr != null && product != null
        ? multiplyTransformMatrices(curr, product, is2x2)
        : curr ?? product;
  }
  return product ?? List<double>.of(iMatrix);
}

TRadian calcPlaneRotation(TMat2D m) => math.atan2(m[1], m[0]);

/// Returns the uniform scale (zoom) magnitude of a 2D affine matrix,
/// computed as the length of the image of the unit X basis vector.
double calcPlaneZoom(TMat2D m) => math.sqrt(m[0] * m[0] + m[1] * m[1]);

/// Returns the Y-axis scale magnitude of a 2D affine matrix,
/// computed as the length of the image of the unit Y basis vector.
/// We do not support non uniform zooming on the viewport but to make things work
/// we need to have a function that can return the value on Y axis.
/// Bug reports and features will be planned with zoom being just a number
/// that is the same for both axis
double calcPlaneScaleY(TMat2D m) => math.sqrt(m[2] * m[2] + m[3] * m[3]);

/// Decomposes standard 2x3 matrix into transform components
/// @param  {TMat2D} a transformMatrix
/// @return {Object} Components of transform
TQrDecomposeOut qrDecompose(TMat2D a) {
  final angle = calcPlaneRotation(a),
      denom = math.pow(a[0], 2) + math.pow(a[1], 2),
      scaleX = math.sqrt(denom),
      scaleY = (a[0] * a[3] - a[2] * a[1]) / scaleX,
      skewX = math.atan2(a[0] * a[2] + a[1] * a[3], denom.toDouble());
  final tx = a[4], ty = a[5];
  return TQrDecomposeOut(
    angle: radiansToDegrees(angle),
    scaleX: scaleX,
    scaleY: scaleY,
    skewX: radiansToDegrees(skewX),
    skewY: 0,
    // TS: `a[4] || 0` (NaN -> 0)
    translateX: tx.isNaN ? 0 : tx,
    translateY: ty.isNaN ? 0 : ty,
  );
}

/// Generate a translation matrix
///
/// A translation matrix in the form of
/// [ 1 0 x ]
/// [ 0 1 y ]
/// [ 0 0 1 ]
///
/// See (https://developer.mozilla.org/en-US/docs/Web/SVG/Attribute/transform#translate) for more details
///
/// @param {number} x translation on X axis
/// @param {number} [y] translation on Y axis
/// @returns {TMat2D} matrix
TMat2D createTranslateMatrix(num x, [num y = 0]) =>
    <double>[1, 0, 0, 1, x.toDouble(), y.toDouble()];

/// Generate a rotation matrix around around a point (x,y), defaulting to (0,0)
///
/// A matrix in the form of
/// [cos(a) -sin(a) -x*cos(a)+y*sin(a)+x]
/// [sin(a)  cos(a) -x*sin(a)-y*cos(a)+y]
/// [0       0      1                 ]
///
///
/// @param {TDegree} angle rotation in degrees
/// @param {XY} [pivotPoint] pivot point to rotate around
/// @returns {TMat2D} matrix
TMat2D createRotateMatrix([
  TRotateMatrixArgs args = const TComposeMatrixArgs(),
  XY? pivotPoint,
]) {
  final angle = args.angle ?? 0;
  final x = pivotPoint?.x ?? 0, y = pivotPoint?.y ?? 0;
  final angleRadiant = degreesToRadians(angle),
      cosValue = cos(angleRadiant),
      sinValue = sin(angleRadiant);
  return <double>[
    cosValue,
    sinValue,
    -sinValue,
    cosValue,
    x - (cosValue * x - sinValue * y),
    y - (sinValue * x + cosValue * y),
  ];
}

/// Generate a scale matrix around the point (0,0)
///
/// A matrix in the form of
/// [x 0 0]
/// [0 y 0]
/// [0 0 1]
///
/// (https://developer.mozilla.org/en-US/docs/Web/SVG/Attribute/transform#scale)
///
/// @param {number} x scale on X axis
/// @param {number} [y] scale on Y axis
/// @returns {TMat2D} matrix
TMat2D createScaleMatrix(num x, [num? y]) =>
    <double>[x.toDouble(), 0, 0, (y ?? x).toDouble(), 0, 0];

double angleToSkew(TDegree angle) => math.tan(degreesToRadians(angle));

TDegree skewToAngle(TRadian value) => radiansToDegrees(math.atan(value));

/// Generate a skew matrix for the X axis
///
/// A matrix in the form of
/// [1 x 0]
/// [0 1 0]
/// [0 0 1]
///
/// (https://developer.mozilla.org/en-US/docs/Web/SVG/Attribute/transform#skewx)
///
/// @param {TDegree} skewValue translation on X axis
/// @returns {TMat2D} matrix
TMat2D createSkewXMatrix(TDegree skewValue) =>
    <double>[1, 0, angleToSkew(skewValue), 1, 0, 0];

/// Generate a skew matrix for the Y axis
///
/// A matrix in the form of
/// [1 0 0]
/// [y 1 0]
/// [0 0 1]
///
/// (https://developer.mozilla.org/en-US/docs/Web/SVG/Attribute/transform#skewy)
///
/// @param {TDegree} skewValue translation on Y axis
/// @returns {TMat2D} matrix
TMat2D createSkewYMatrix(TDegree skewValue) =>
    <double>[1, angleToSkew(skewValue), 0, 1, 0, 0];

/// Returns a transform matrix starting from an object of the same kind of
/// the one returned from qrDecompose, useful also if you want to calculate some
/// transformations from an object that is not enlived yet.
/// is called DimensionsTransformMatrix because those properties are the one that influence
/// the size of the resulting box of the object.
/// @param  {Object} options
/// @param  {Number} [options.scaleX]
/// @param  {Number} [options.scaleY]
/// @param  {Boolean} [options.flipX]
/// @param  {Boolean} [options.flipY]
/// @param  {Number} [options.skewX]
/// @param  {Number} [options.skewY]
/// @return {Number[]} transform matrix
TMat2D calcDimensionsMatrix(TScaleMatrixArgs options) {
  final scaleX = options.scaleX ?? 1,
      scaleY = options.scaleY ?? 1,
      flipX = options.flipX ?? false,
      flipY = options.flipY ?? false,
      skewX = options.skewX ?? 0,
      skewY = options.skewY ?? 0;
  var matrix = createScaleMatrix(
    flipX ? -scaleX : scaleX,
    flipY ? -scaleY : scaleY,
  );
  // TS: `if (skewX)` (0 and NaN are falsy)
  if (skewX != 0 && !skewX.isNaN) {
    matrix = _multiplyFresh(matrix, createSkewXMatrix(skewX), true);
  }
  if (skewY != 0 && !skewY.isNaN) {
    matrix = _multiplyFresh(matrix, createSkewYMatrix(skewY), true);
  }
  return matrix;
}

/// Returns a transform matrix starting from an object of the same kind of
/// the one returned from qrDecompose, useful also if you want to calculate some
/// transformations from an object that is not enlived yet
/// Before changing this function look at: src/benchmarks/calcTransformMatrix.mjs
/// @param  {Object} options
/// @param  {Number} [options.angle]
/// @param  {Number} [options.scaleX]
/// @param  {Number} [options.scaleY]
/// @param  {Boolean} [options.flipX]
/// @param  {Boolean} [options.flipY]
/// @param  {Number} [options.skewX]
/// @param  {Number} [options.skewY]
/// @param  {Number} [options.translateX]
/// @param  {Number} [options.translateY]
/// @return {Number[]} transform matrix
TMat2D composeMatrix(TComposeMatrixArgs options) {
  final translateX = options.translateX ?? 0,
      translateY = options.translateY ?? 0,
      angle = options.angle ?? 0;
  var matrix = createTranslateMatrix(translateX, translateY);
  if (angle != 0 && !angle.isNaN) {
    matrix = _multiplyFresh(
        matrix, createRotateMatrix(TComposeMatrixArgs(angle: angle)), false);
  }
  final scaleMatrix = calcDimensionsMatrix(options);
  if (!isIdentityMatrix(scaleMatrix)) {
    matrix = _multiplyFresh(matrix, scaleMatrix, false);
  }
  return matrix;
}
