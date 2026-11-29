// Port of fabric.js `src/util/path/index.ts`.

import 'dart:math' as math;

import '../../cache.dart';
import '../../config.dart';
import '../../constants.dart' show halfPI, PiBy180;
import '../../parser/js_compat.dart';
import '../../point.dart';
import '../../typedefs.dart';
import '../misc/cos.dart';
import '../misc/matrix.dart' show multiplyTransformMatrices, transformPoint;
import '../misc/sin.dart';
import '../misc/to_fixed.dart';
import 'regex.dart';
import 'typedefs.dart';

export 'regex.dart';
export 'typechecks.dart';
export 'typedefs.dart';

/// Reads the numeric item [i] of a parsed command (`List<Object>`).
/// JSON data may contain `int`s, so they are converted to `double`.
double _n(List<Object> cmd, int i) => (cmd[i] as num).toDouble();

/// Commands that may be repeated
const Map<String, String> _repeatedCommands = {
  'm': 'l',
  'M': 'L',
};

/// Convert an arc of a rotated ellipse to a Bezier Curve
/// @param {TRadian} theta1 start of the arc
/// @param {TRadian} theta2 end of the arc
/// @param cosTh cosine of the angle of rotation
/// @param sinTh sine of the angle of rotation
/// @param rx x-axis radius (before rotation)
/// @param ry y-axis radius (before rotation)
/// @param cx1 center x of the ellipse
/// @param cy1 center y of the ellipse
/// @param mT
/// @param fromX starting point of arc x
/// @param fromY starting point of arc y
TParsedAbsoluteCubicCurveCommand _segmentToBezier(
  TRadian theta1,
  TRadian theta2,
  double cosTh,
  double sinTh,
  double rx,
  double ry,
  double cx1,
  double cy1,
  double mT,
  double fromX,
  double fromY,
) {
  final costh1 = cos(theta1),
      sinth1 = sin(theta1),
      costh2 = cos(theta2),
      sinth2 = sin(theta2),
      toX = cosTh * rx * costh2 - sinTh * ry * sinth2 + cx1,
      toY = sinTh * rx * costh2 + cosTh * ry * sinth2 + cy1,
      cp1X = fromX + mT * (-cosTh * rx * sinth1 - sinTh * ry * costh1),
      cp1Y = fromY + mT * (-sinTh * rx * sinth1 + cosTh * ry * costh1),
      cp2X = toX + mT * (cosTh * rx * sinth2 + sinTh * ry * costh2),
      cp2Y = toY + mT * (sinTh * rx * sinth2 - cosTh * ry * costh2);

  return <Object>['C', cp1X, cp1Y, cp2X, cp2Y, toX, toY];
}

/// Adapted from http://dxr.mozilla.org/mozilla-central/source/dom/svg/SVGPathDataParser.cpp
/// by Andrea Bogazzi code is under MPL. if you don't have a copy of the license you can take it here
/// http://mozilla.org/MPL/2.0/
/// @param toX
/// @param toY
/// @param rx
/// @param ry
/// @param {number} large 0 or 1 flag
/// @param {number} sweep 0 or 1 flag
/// @param rotateX
List<TParsedAbsoluteCubicCurveCommand> _arcToSegments(
  double toX,
  double toY,
  double rx,
  double ry,
  double large,
  double sweep,
  TRadian rotateX,
) {
  double fromX = 0, fromY = 0, root = 0;
  const PI = math.pi;
  final theta = rotateX * PiBy180,
      sinTheta = sin(theta),
      cosTh = cos(theta),
      px = 0.5 * (-cosTh * toX - sinTheta * toY),
      py = 0.5 * (-cosTh * toY + sinTheta * toX),
      rx2 = math.pow(rx, 2).toDouble(),
      ry2 = math.pow(ry, 2).toDouble(),
      py2 = math.pow(py, 2).toDouble(),
      px2 = math.pow(px, 2).toDouble(),
      pl = rx2 * ry2 - rx2 * py2 - ry2 * px2;
  var rx0 = rx.abs();
  var ry0 = ry.abs();

  if (pl < 0) {
    final s = math.sqrt(1 - pl / (rx2 * ry2));
    rx0 *= s;
    ry0 *= s;
  } else {
    root =
        (large == sweep ? -1.0 : 1.0) * math.sqrt(pl / (rx2 * py2 + ry2 * px2));
  }

  final cx = (root * rx0 * py) / ry0,
      cy = (-root * ry0 * px) / rx0,
      cx1 = cosTh * cx - sinTheta * cy + toX * 0.5,
      cy1 = sinTheta * cx + cosTh * cy + toY * 0.5;
  var mTheta = _calcVectorAngle(1, 0, (px - cx) / rx0, (py - cy) / ry0);
  var dtheta = _calcVectorAngle(
    (px - cx) / rx0,
    (py - cy) / ry0,
    (-px - cx) / rx0,
    (-py - cy) / ry0,
  );

  if (sweep == 0 && dtheta > 0) {
    dtheta -= 2 * PI;
  } else if (sweep == 1 && dtheta < 0) {
    dtheta += 2 * PI;
  }

  // Convert into cubic bezier segments <= 90deg
  final segments = ((dtheta / PI) * 2).abs().ceil(),
      result = <TParsedAbsoluteCubicCurveCommand>[],
      mDelta = dtheta / segments,
      mT = ((8 / 3) * math.sin(mDelta / 4) * math.sin(mDelta / 4)) /
          math.sin(mDelta / 2);
  var th3 = mTheta + mDelta;

  for (var i = 0; i < segments; i++) {
    result.add(_segmentToBezier(
      mTheta,
      th3,
      cosTh,
      sinTheta,
      rx0,
      ry0,
      cx1,
      cy1,
      mT,
      fromX,
      fromY,
    ));
    fromX = result[i][5] as double;
    fromY = result[i][6] as double;
    mTheta = th3;
    th3 += mDelta;
  }
  return result;
}

/// @private
/// Calculate the angle between two vectors
/// @param ux u endpoint x
/// @param uy u endpoint y
/// @param vx v endpoint x
/// @param vy v endpoint y
TRadian _calcVectorAngle(double ux, double uy, double vx, double vy) {
  final ta = math.atan2(uy, ux), tb = math.atan2(vy, vx);
  if (tb >= ta) {
    return tb - ta;
  } else {
    return 2 * math.pi - (ta - tb);
  }
}

// functions for the Cubic beizer
// taken from: https://github.com/konvajs/konva/blob/7.0.5/src/shapes/Path.ts#L350
double _CB1(double t) => t * t * t;
double _CB2(double t) => 3 * t * t * (1 - t);
double _CB3(double t) => 3 * t * (1 - t) * (1 - t);
double _CB4(double t) => (1 - t) * (1 - t) * (1 - t);

/// Calculate bounding box of a cubic Bezier curve
/// Taken from http://jsbin.com/ivomiq/56/edit (no credits available)
/// TODO: can we normalize this with the starting points set at 0 and then translated the bbox?
/// @param {number} begx starting point
/// @param {number} begy
/// @param {number} cp1x first control point
/// @param {number} cp1y
/// @param {number} cp2x second control point
/// @param {number} cp2y
/// @param {number} endx end of bezier
/// @param {number} endy
/// @return {TRectBounds} the rectangular bounds
TRectBounds getBoundsOfCurve(
  double begx,
  double begy,
  double cp1x,
  double cp1y,
  double cp2x,
  double cp2y,
  double endx,
  double endy,
) {
  String? argsString;
  if (config.cachesBoundsOfCurve) {
    argsString = [begx, begy, cp1x, cp1y, cp2x, cp2y, endx, endy]
        .map(jsNumToString)
        .join(',');
    final cached = cache.boundsOfCurveCache[argsString];
    if (cached != null) {
      return cached;
    }
  }

  final tvalues = <double>[];

  var b = 6 * begx - 12 * cp1x + 6 * cp2x;
  var a = -3 * begx + 9 * cp1x - 9 * cp2x + 3 * endx;
  var c = 3 * cp1x - 3 * begx;

  for (var i = 0; i < 2; ++i) {
    if (i > 0) {
      b = 6 * begy - 12 * cp1y + 6 * cp2y;
      a = -3 * begy + 9 * cp1y - 9 * cp2y + 3 * endy;
      c = 3 * cp1y - 3 * begy;
    }

    if (a.abs() < 1e-12) {
      if (b.abs() < 1e-12) {
        continue;
      }
      final t = -c / b;
      if (0 < t && t < 1) {
        tvalues.add(t);
      }
      continue;
    }
    final b2ac = b * b - 4 * c * a;
    if (b2ac < 0) {
      continue;
    }
    final sqrtb2ac = math.sqrt(b2ac);
    final t1 = (-b + sqrtb2ac) / (2 * a);
    if (0 < t1 && t1 < 1) {
      tvalues.add(t1);
    }
    final t2 = (-b - sqrtb2ac) / (2 * a);
    if (0 < t2 && t2 < 1) {
      tvalues.add(t2);
    }
  }

  var j = tvalues.length;
  final jlen = j;
  // TS: `bounds = [[0, 0], [0, 0]]` grown by index assignment up to jlen + 1.
  final boundsX = List<double>.filled(jlen + 2, 0);
  final boundsY = List<double>.filled(jlen + 2, 0);
  final iterator = _getPointOnCubicBezierIterator(
    begx,
    begy,
    cp1x,
    cp1y,
    cp2x,
    cp2y,
    endx,
    endy,
  );
  while (j-- > 0) {
    final p = iterator(tvalues[j]);
    boundsX[j] = p.x;
    boundsY[j] = p.y;
  }

  boundsX[jlen] = begx;
  boundsY[jlen] = begy;
  boundsX[jlen + 1] = endx;
  boundsY[jlen + 1] = endy;
  final TRectBounds result = [
    Point(boundsX.reduce(math.min), boundsY.reduce(math.min)),
    Point(boundsX.reduce(math.max), boundsY.reduce(math.max)),
  ];
  if (config.cachesBoundsOfCurve) {
    cache.boundsOfCurveCache[argsString!] = result;
  }
  return result;
}

/// Converts arc to a bunch of cubic Bezier curves, or to a single line for the
/// degenerate arcs that SVG defines as straight
/// @param {number} fx starting point x
/// @param {number} fy starting point y
/// @param {TParsedArcCommand} coords Arc command
List<TSimpleParsedCommand> fromArcToBeziers(
  double fx,
  double fy,
  TParsedArcCommand coords,
) {
  final rx = _n(coords, 1),
      ry = _n(coords, 2),
      rot = _n(coords, 3),
      large = _n(coords, 4),
      sweep = _n(coords, 5),
      tx = _n(coords, 6),
      ty = _n(coords, 7);
  // SVG 2 §9.5.1: an arc whose endpoints coincide is dropped, and one with a
  // zero radius is drawn as a line to its endpoint
  if (tx == fx && ty == fy) {
    return [];
  }
  if (rx == 0 || ry == 0) {
    return [
      <Object>['L', tx, ty]
    ];
  }
  final segsNorm = _arcToSegments(tx - fx, ty - fy, rx, ry, large, sweep, rot);

  for (var i = 0, len = segsNorm.length; i < len; i++) {
    segsNorm[i][1] = _n(segsNorm[i], 1) + fx;
    segsNorm[i][2] = _n(segsNorm[i], 2) + fy;
    segsNorm[i][3] = _n(segsNorm[i], 3) + fx;
    segsNorm[i][4] = _n(segsNorm[i], 4) + fy;
    segsNorm[i][5] = _n(segsNorm[i], 5) + fx;
    segsNorm[i][6] = _n(segsNorm[i], 6) + fy;
  }
  return segsNorm;
}

/// This function takes a parsed SVG path and makes it simpler for fabricJS logic.
/// Simplification consist of:
/// - All commands converted to absolute (lowercase to uppercase)
/// - S converted to C
/// - T converted to Q
/// - A converted to C
/// @param {TComplexPathData} path the array of commands of a parsed SVG path for `Path`
/// @return {TSimplePathData} the simplified array of commands of a parsed SVG path for `Path`
/// TODO: figure out how to remove the type assertions in a nice way
TSimplePathData makePathSimpler(TComplexPathData path) {
  // x and y represent the last point of the path, AKA the previous command point.
  // we add them to each relative command to make it an absolute comment.
  // we also swap the v V h H with L, because are easier to transform.
  double x = 0, y = 0;
  // x1 and y1 represent the last point of the subpath. the subpath is started with
  // m or M command. When a z or Z command is drawn, x and y need to be reset to
  // the last x1 and y1.
  double x1 = 0, y1 = 0;
  // previous will host the letter of the previous command, to handle S and T.
  // controlX and controlY will host the previous reflected control point
  final TSimplePathData destinationPath = [];
  String? previous;
  // placeholders
  double controlX = 0, controlY = 0;
  for (final parsedCommand in path) {
    final TComplexParsedCommand current = List<Object>.of(parsedCommand);
    // numeric arguments as doubles (JSON may contain ints)
    for (var i = 1; i < current.length; i++) {
      final v = current[i];
      if (v is num) current[i] = v.toDouble();
    }
    double c(int i) => current[i] as double;
    void add(int i, double v) => current[i] = c(i) + v;
    TSimpleParsedCommand? converted;
    final letter = current[0]; // first letter
    switch (letter) {
      case 'l': // lineto, relative
      case 'L':
        if (letter == 'l') {
          add(1, x);
          add(2, y);
        }
        x = c(1);
        y = c(2);
        converted = <Object>['L', x, y];
        break;
      case 'h': // horizontal lineto, relative
      case 'H':
        if (letter == 'h') {
          add(1, x);
        }
        x = c(1);
        converted = <Object>['L', x, y];
        break;
      case 'v': // vertical lineto, relative
      case 'V':
        if (letter == 'v') {
          add(1, y);
        }
        y = c(1);
        converted = <Object>['L', x, y];
        break;
      case 'm': // moveTo, relative
      case 'M':
        if (letter == 'm') {
          add(1, x);
          add(2, y);
        }
        x = c(1);
        y = c(2);
        x1 = c(1);
        y1 = c(2);
        converted = <Object>['M', x, y];
        break;
      case 'c': // bezierCurveTo, relative
      case 'C':
        if (letter == 'c') {
          add(1, x);
          add(2, y);
          add(3, x);
          add(4, y);
          add(5, x);
          add(6, y);
        }
        controlX = c(3);
        controlY = c(4);
        x = c(5);
        y = c(6);
        converted = <Object>['C', c(1), c(2), controlX, controlY, x, y];
        break;
      case 's': // shorthand cubic bezierCurveTo, relative
      case 'S':
        if (letter == 's') {
          add(1, x);
          add(2, y);
          add(3, x);
          add(4, y);
        }
        // would be sScC but since we are swapping sSc for C, we check just that.
        if (previous == 'C') {
          // calculate reflection of previous control points
          controlX = 2 * x - controlX;
          controlY = 2 * y - controlY;
        } else {
          // If there is no previous command or if the previous command was not a C, c, S, or s,
          // the control point is coincident with the current point
          controlX = x;
          controlY = y;
        }
        x = c(3);
        y = c(4);
        converted = <Object>['C', controlX, controlY, c(1), c(2), x, y];
        // converted[3] and converted[4] are NOW the second control point.
        // we keep it for the next reflection.
        controlX = converted[3] as double;
        controlY = converted[4] as double;
        break;
      case 'q': // quadraticCurveTo, relative
      case 'Q':
        if (letter == 'q') {
          add(1, x);
          add(2, y);
          add(3, x);
          add(4, y);
        }
        controlX = c(1);
        controlY = c(2);
        x = c(3);
        y = c(4);
        converted = <Object>['Q', controlX, controlY, x, y];
        break;
      case 't': // shorthand quadraticCurveTo, relative
      case 'T':
        if (letter == 't') {
          add(1, x);
          add(2, y);
        }
        if (previous == 'Q') {
          // calculate reflection of previous control point
          controlX = 2 * x - controlX;
          controlY = 2 * y - controlY;
        } else {
          // If there is no previous command or if the previous command was not a Q, q, T or t,
          // assume the control point is coincident with the current point
          controlX = x;
          controlY = y;
        }
        x = c(1);
        y = c(2);
        converted = <Object>['Q', controlX, controlY, x, y];
        break;
      case 'a':
      case 'A':
        if (letter == 'a') {
          add(6, x);
          add(7, y);
        }
        fromArcToBeziers(x, y, current).forEach(destinationPath.add);
        x = c(6);
        y = c(7);
        break;
      case 'z':
      case 'Z':
        x = x1;
        y = y1;
        converted = <Object>['Z'];
        break;
      default:
    }
    if (converted != null) {
      destinationPath.add(converted);
      previous = converted[0] as String;
    } else {
      previous = '';
    }
  }
  return destinationPath;
}

// todo verify if we can just use the point class here
/// Calc length from point x1,y1 to x2,y2
/// @param {number} x1 starting point x
/// @param {number} y1 starting point y
/// @param {number} x2 starting point x
/// @param {number} y2 starting point y
/// @return {number} length of segment
double _calcLineLength(double x1, double y1, double x2, double y2) =>
    math.sqrt((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1));

/// Get an iterator that takes a percentage and returns a point
/// @param {number} begx
/// @param {number} begy
/// @param {number} cp1x
/// @param {number} cp1y
/// @param {number} cp2x
/// @param {number} cp2y
/// @param {number} endx
/// @param {number} endy
Point Function(double pct) _getPointOnCubicBezierIterator(
  double begx,
  double begy,
  double cp1x,
  double cp1y,
  double cp2x,
  double cp2y,
  double endx,
  double endy,
) =>
    (double pct) {
      final c1 = _CB1(pct), c2 = _CB2(pct), c3 = _CB3(pct), c4 = _CB4(pct);
      return Point(
        endx * c1 + cp2x * c2 + cp1x * c3 + begx * c4,
        endy * c1 + cp2y * c2 + cp1y * c3 + begy * c4,
      );
    };

double _QB1(double t) => t * t;
double _QB2(double t) => 2 * t * (1 - t);
double _QB3(double t) => (1 - t) * (1 - t);

double Function(double pct) _getTangentCubicIterator(
  double p1x,
  double p1y,
  double p2x,
  double p2y,
  double p3x,
  double p3y,
  double p4x,
  double p4y,
) =>
    (double pct) {
      final qb1 = _QB1(pct),
          qb2 = _QB2(pct),
          qb3 = _QB3(pct),
          tangentX =
              3 * (qb3 * (p2x - p1x) + qb2 * (p3x - p2x) + qb1 * (p4x - p3x)),
          tangentY =
              3 * (qb3 * (p2y - p1y) + qb2 * (p3y - p2y) + qb1 * (p4y - p3y));
      return math.atan2(tangentY, tangentX);
    };

Point Function(double pct) _getPointOnQuadraticBezierIterator(
  double p1x,
  double p1y,
  double p2x,
  double p2y,
  double p3x,
  double p3y,
) =>
    (double pct) {
      final c1 = _QB1(pct), c2 = _QB2(pct), c3 = _QB3(pct);
      return Point(
        p3x * c1 + p2x * c2 + p1x * c3,
        p3y * c1 + p2y * c2 + p1y * c3,
      );
    };

double Function(double pct) _getTangentQuadraticIterator(
  double p1x,
  double p1y,
  double p2x,
  double p2y,
  double p3x,
  double p3y,
) =>
    (double pct) {
      final invT = 1 - pct,
          tangentX = 2 * (invT * (p2x - p1x) + pct * (p3x - p2x)),
          tangentY = 2 * (invT * (p2y - p1y) + pct * (p3y - p2y));
      return math.atan2(tangentY, tangentX);
    };

// this will run over a path segment (a cubic or quadratic segment) and approximate it
// with 100 segments. This will good enough to calculate the length of the curve
double _pathIterator(
  Point Function(double pct) iterator,
  double x1,
  double y1,
) {
  var tempP = Point(x1, y1);
  double tmpLen = 0;
  for (var perc = 1; perc <= 100; perc += 1) {
    final p = iterator(perc / 100);
    tmpLen += _calcLineLength(tempP.x, tempP.y, p.x, p.y);
    tempP = p;
  }
  return tmpLen;
}

/// Given a pathInfo, and a distance in pixels, find the percentage from 0 to 1
/// that correspond to that pixels run over the path.
/// The percentage will be then used to find the correct point on the canvas for the path.
/// @param {Array} segInfo fabricJS collection of information on a parsed path
/// @param {number} distance from starting point, in pixels.
/// @return {TPointAngle} info object with x and y ( the point on canvas ) and angle, the tangent on that point;
TPointAngle _findPercentageForDistance(TCurveInfo segInfo, double distance) {
  double perc = 0, tmpLen = 0;
  XY tempP = Point(segInfo.x, segInfo.y);
  XY p = Point(tempP.x, tempP.y);
  double nextLen;
  var nextStep = 0.01;
  double lastPerc = 0;
  // nextStep > 0.0001 covers 0.00015625 that 1/64th of 1/100
  // the path
  final iterator = segInfo.iterator, angleFinder = segInfo.angleFinder;
  while (tmpLen < distance && nextStep > 0.0001) {
    p = iterator(perc);
    lastPerc = perc;
    nextLen = _calcLineLength(tempP.x, tempP.y, p.x, p.y);
    // compare tmpLen each cycle with distance, decide next perc to test.
    if (nextLen + tmpLen > distance) {
      // we discard this step and we make smaller steps.
      perc -= nextStep;
      nextStep /= 2;
    } else {
      tempP = p;
      perc += nextStep;
      tmpLen += nextLen;
    }
  }
  return TPointAngle(x: p.x, y: p.y, angle: angleFinder(lastPerc));
}

/// Run over a parsed and simplified path and extract some information (length of each command and starting point)
/// @param {TSimplePathData} path parsed path commands
/// @return {TPathSegmentInfo[]} path commands information
List<TPathSegmentInfo> getPathSegmentsInfo(TSimplePathData path) {
  double totalLength = 0,
      //x2 and y2 are the coords of segment start
      //x1 and y1 are the coords of the current point
      x1 = 0,
      y1 = 0,
      x2 = 0,
      y2 = 0;
  Point Function(double pct) iterator;
  TPathSegmentInfo? tempInfo;
  final info = <TPathSegmentInfo>[];
  for (final current in path) {
    final command = current[0] as String;
    switch (command //first letter
        ) {
      case 'M':
        tempInfo =
            TPathSegmentInfoCommon(x: x1, y: y1, command: command, length: 0);
        tempInfo.x = x2 = x1 = _n(current, 1);
        tempInfo.y = y2 = y1 = _n(current, 2);
        break;
      case 'L':
        tempInfo =
            TPathSegmentInfoCommon(x: x1, y: y1, command: command, length: 0);
        tempInfo.length =
            _calcLineLength(x1, y1, _n(current, 1), _n(current, 2));
        x1 = _n(current, 1);
        y1 = _n(current, 2);
        break;
      case 'C':
        iterator = _getPointOnCubicBezierIterator(
          x1,
          y1,
          _n(current, 1),
          _n(current, 2),
          _n(current, 3),
          _n(current, 4),
          _n(current, 5),
          _n(current, 6),
        );
        tempInfo = TCurveInfo(
          x: x1,
          y: y1,
          command: command,
          length: 0,
          iterator: iterator,
          angleFinder: _getTangentCubicIterator(
            x1,
            y1,
            _n(current, 1),
            _n(current, 2),
            _n(current, 3),
            _n(current, 4),
            _n(current, 5),
            _n(current, 6),
          ),
        );
        tempInfo.length = _pathIterator(iterator, x1, y1);

        x1 = _n(current, 5);
        y1 = _n(current, 6);
        break;
      case 'Q':
        iterator = _getPointOnQuadraticBezierIterator(
          x1,
          y1,
          _n(current, 1),
          _n(current, 2),
          _n(current, 3),
          _n(current, 4),
        );
        tempInfo = TCurveInfo(
          x: x1,
          y: y1,
          command: command,
          length: 0,
          iterator: iterator,
          angleFinder: _getTangentQuadraticIterator(
            x1,
            y1,
            _n(current, 1),
            _n(current, 2),
            _n(current, 3),
            _n(current, 4),
          ),
        );
        tempInfo.length = _pathIterator(iterator, x1, y1);
        x1 = _n(current, 3);
        y1 = _n(current, 4);
        break;
      case 'Z':
        // we add those in order to ease calculations later
        tempInfo = TEndPathInfo(
          x: x1,
          y: y1,
          command: command,
          length: _calcLineLength(x1, y1, x2, y2),
          destX: x2,
          destY: y2,
        );
        x1 = x2;
        y1 = y2;
        break;
    }
    totalLength += tempInfo!.length;
    info.add(tempInfo);
  }
  info.add(TPathSegmentInfoCommon(length: totalLength, x: x1, y: y1));
  return info;
}

/// Get the point on the path that is distance along the path
/// @param path
/// @param distance
/// @param infos
TPointAngle? getPointOnPath(
  TSimplePathData path,
  double distance, [
  List<TPathSegmentInfo>? infos,
]) {
  infos ??= getPathSegmentsInfo(path);
  var i = 0;
  while (distance - infos[i].length > 0 && i < infos.length - 2) {
    distance -= infos[i].length;
    i++;
  }
  final segInfo = infos[i],
      segPercent = distance / segInfo.length,
      segment = path[i];

  switch (segInfo.command) {
    case 'M':
      return TPointAngle(x: segInfo.x, y: segInfo.y, angle: 0);
    case 'Z':
      final endInfo = segInfo as TEndPathInfo;
      final p = Point(segInfo.x, segInfo.y).lerp(
        Point(endInfo.destX, endInfo.destY),
        segPercent,
      );
      return TPointAngle(
        x: p.x,
        y: p.y,
        angle: math.atan2(endInfo.destY - segInfo.y, endInfo.destX - segInfo.x),
      );
    case 'L':
      final p = Point(segInfo.x, segInfo.y).lerp(
        Point(_n(segment, 1), _n(segment, 2)),
        segPercent,
      );
      return TPointAngle(
        x: p.x,
        y: p.y,
        angle:
            math.atan2(_n(segment, 2) - segInfo.y, _n(segment, 1) - segInfo.x),
      );
    case 'C':
      return _findPercentageForDistance(segInfo as TCurveInfo, distance);
    case 'Q':
      return _findPercentageForDistance(segInfo as TCurveInfo, distance);
    default:
    // throw Error('Invalid command');
  }
  return null;
}

final RegExp _regExpArcCommandPoints = RegExp(reArcCommandPoints);

/// Number of parameters of the (lower case) command [lowerCode], `0` when
/// the code unit is not a path command (`[mzlhvcsqta]`, case-insensitive).
int _commandLength(int lowerCode) {
  switch (lowerCode) {
    case 0x6d: // m
    case 0x6c: // l
    case 0x74: // t
      return 2;
    case 0x68: // h
    case 0x76: // v
      return 1;
    case 0x63: // c
      return 6;
    case 0x73: // s
    case 0x71: // q
      return 4;
    case 0x61: // a
      return 7;
    case 0x7a: // z
      return -1;
    default:
      return 0;
  }
}

/// Index of the first path command letter in `s[i, end)`, or [end].
///
/// PORT NOTE: replaces the global search of `rePathCommand`
/// (`/[mzlhvcsqta][^mzlhvcsqta]*/gi`): every match starts at a command letter
/// and ends right before the next one.
int _nextCommand(String s, int i, int end) {
  while (i < end && _commandLength(s.codeUnitAt(i) | 0x20) == 0) {
    i++;
  }
  return i;
}

/// The numbers of `s[i, end)`, as `s.substring(i, end).match(/reNum/g)`
/// followed by `parseFloat` of every match.
///
/// PORT NOTE: hand written scanner equivalent to the global search of
/// `reNum` (`[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?`): where no number
/// starts the search moves on by one character, like `RegExp#exec`.
List<double> _scanNumbers(String s, int i, int end) {
  final out = <double>[];
  while (i < end) {
    final value = scanJsDecimal(s, i, end);
    final next = scanJsNumberEnd;
    if (next < 0) {
      i++;
    } else {
      out.add(value);
      i = next;
    }
  }
  return out;
}

///
/// @param {string} pathString
/// @return {TComplexPathData} An array of SVG path commands
/// @example <caption>Usage</caption>
/// parsePath('M 3 4 Q 3 5 2 1 4 0 Q 9 12 2 1 4 0') === [
///   ['M', 3, 4],
///   ['Q', 3, 5, 2, 1, 4, 0],
///   ['Q', 9, 12, 2, 1, 4, 0],
/// ];
TComplexPathData parsePath(String pathString) {
  final TComplexPathData chain = [];
  final len = pathString.length;
  // PORT NOTE: `pathString.match(rePathCommand)` is replaced by a scan for
  // the command letters (see [_nextCommand]).
  var cmdStart = _nextCommand(pathString, 0, len);
  while (cmdStart < len) {
    final cmdEnd = _nextCommand(pathString, cmdStart + 1, len);
    // take match string and save the first letter as the command
    final commandLetter = pathString[cmdStart];
    final commandLength =
        _commandLength(pathString.codeUnitAt(cmdStart) | 0x20);
    // in case of Z we have very little to do
    if (commandLength < 0) {
      chain.add(<Object>[commandLetter]);
      cmdStart = cmdEnd;
      continue;
    }

    List<double> paramArr;
    if (commandLength == 7) {
      // the arc command ha some peculariaties that requires a special regex other than numbers
      // it is possible to avoid using a space between the sweep and large arc flags, making them either
      // 00, 01, 10 or 11, making them identical to a plain number for the regex reMyNum
      // reset the regexp
      paramArr = <double>[];
      final matchStr = pathString.substring(cmdStart, cmdEnd);
      for (final out in _regExpArcCommandPoints.allMatches(matchStr)) {
        for (var g = 1; g <= out.groupCount; g++) {
          paramArr.add(parseFloat(out.group(g)!));
        }
      }
    } else {
      paramArr = _scanNumbers(pathString, cmdStart + 1, cmdEnd);
    }

    // inspect the length of paramArr, if is longer than commandLength
    // we are dealing with repeated commands
    final totalLength = paramArr.length;
    final correctLength = totalLength - (totalLength % commandLength);
    for (var i = 0; i < correctLength; i += commandLength) {
      final transformedCommand = _repeatedCommands[commandLetter];
      final TComplexParsedCommand newCommand = <Object>[
        i > 0 && transformedCommand != null
            ? transformedCommand
            : commandLetter,
      ];
      for (var j = 0; j < commandLength; j++) {
        newCommand.add(paramArr[i + j]);
      }
      chain.add(newCommand);
    }
    // missing parameters are an error in the path data,
    // keep the commands before it and ignore the rest as SVG renderers do
    if (correctLength < totalLength || totalLength == 0) {
      return chain;
    }
    cmdStart = cmdEnd;
  }
  return chain;
}

///
/// Converts points to a smooth SVG path
/// @param {XY[]} points Array of points
/// @param {number} [correction] Apply a correction to the path (usually we use `width / 1000`). If value is undefined 0 is used as the correction value.
/// @return {(string|number)[][]} An array of SVG path commands
TSimplePathData getSmoothPathFromPoints(
  List<Point> points, [
  double correction = 0,
]) {
  // TS: `new Point(undefined)` falls back to the default `(0, 0)`.
  var p1 = points.isNotEmpty ? Point.fromXY(points[0]) : Point(),
      p2 = points.length > 1 ? Point.fromXY(points[1]) : Point();
  double multSignX = 1, multSignY = 0;
  final TSimplePathData path = [];
  final len = points.length, manyPoints = len > 2;

  if (manyPoints) {
    multSignX = points[2].x < p2.x
        ? -1
        : points[2].x == p2.x
            ? 0
            : 1;
    multSignY = points[2].y < p2.y
        ? -1
        : points[2].y == p2.y
            ? 0
            : 1;
  }
  path.add(<Object>[
    'M',
    p1.x - multSignX * correction,
    p1.y - multSignY * correction,
  ]);
  int i;
  for (i = 1; i < len; i++) {
    if (!p1.eq(p2)) {
      final midPoint = p1.midPointFrom(p2);
      // p1 is our bezier control point
      // midpoint is our endpoint
      // start point is p(i-1) value.
      path.add(<Object>['Q', p1.x, p1.y, midPoint.x, midPoint.y]);
    }
    p1 = points[i];
    if (i + 1 < points.length) {
      p2 = points[i + 1];
    }
  }
  if (manyPoints) {
    multSignX = p1.x > points[i - 2].x
        ? 1
        : p1.x == points[i - 2].x
            ? 0
            : -1;
    multSignY = p1.y > points[i - 2].y
        ? 1
        : p1.y == points[i - 2].y
            ? 0
            : -1;
  }
  path.add(<Object>[
    'L',
    p1.x + multSignX * correction,
    p1.y + multSignY * correction,
  ]);
  return path;
}

/// Transform a path by transforming each segment.
/// it has to be a simplified path or it won't work.
/// WARNING: this depends from pathOffset for correct operation
/// @param {TSimplePathData} path fabricJS parsed and simplified path commands
/// @param {TMat2D} transform matrix that represent the transformation
/// @param {Point} [pathOffset] `Path.pathOffset`
/// @returns {TSimplePathData} the transformed path
TSimplePathData transformPath(
  TSimplePathData path,
  TMat2D transform, [
  Point? pathOffset,
]) {
  if (pathOffset != null) {
    transform = multiplyTransformMatrices(transform, <double>[
      1,
      0,
      0,
      1,
      -pathOffset.x,
      -pathOffset.y,
    ]);
  }
  return path.map((pathSegment) {
    final TSimpleParsedCommand newSegment = List<Object>.of(pathSegment);
    for (var i = 1; i < pathSegment.length - 1; i += 2) {
      // TODO: is there a way to get around casting to any?
      final p = transformPoint(
        Point(_n(pathSegment, i), _n(pathSegment, i + 1)),
        transform,
      );
      newSegment[i] = p.x;
      newSegment[i + 1] = p.y;
    }
    return newSegment;
  }).toList();
}

/// Returns an array of path commands to create a regular polygon
/// @param {number} numVertexes
/// @param {number} radius
/// @returns {TSimplePathData} An array of SVG path commands
TSimplePathData getRegularPolygonPath(int numVertexes, double radius) {
  final interiorAngle = (math.pi * 2) / numVertexes;
  // rotationAdjustment rotates the path by 1/2 the interior angle so that the polygon always has a flat side on the bottom
  // This isn't strictly necessary, but it's how we tend to think of and expect polygons to be drawn
  var rotationAdjustment = -halfPI;
  if (numVertexes % 2 == 0) {
    rotationAdjustment += interiorAngle / 2;
  }
  final d = List<List<Object>>.filled(numVertexes + 1, const <Object>[]);
  for (var i = 0; i < numVertexes; i++) {
    final rad = i * interiorAngle + rotationAdjustment;
    final p = Point(cos(rad), sin(rad)).scalarMultiply(radius);
    d[i] = <Object>[i == 0 ? 'M' : 'L', p.x, p.y];
  }
  d[numVertexes] = <Object>['Z'];
  return d;
}

/// Join path commands to go back to svg format
/// @param {TSimplePathData} pathData fabricJS parsed path commands
/// @param {number} fractionDigits number of fraction digits to "leave"
/// @return {String} joined path 'M 0 0 L 20 30'
String joinPath(TSimplePathData pathData, [int? fractionDigits]) {
  // PORT NOTE: same string as the nested `map`/`join(' ')` of the TS, built
  // in a single buffer.
  final buffer = StringBuffer();
  for (var s = 0; s < pathData.length; s++) {
    if (s > 0) buffer.write(' ');
    final segment = pathData[s];
    for (var i = 0; i < segment.length; i++) {
      final arg = segment[i];
      if (i > 0) {
        buffer.write(' ');
        if (fractionDigits != null) {
          buffer.write(toFixedString(arg as num, fractionDigits));
          continue;
        }
      }
      buffer.write(jsToString(arg));
    }
  }
  return buffer.toString();
}
