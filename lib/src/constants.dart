// Port of fabric.js `src/constants.ts`.
// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:math' as math;

import 'typedefs.dart';

/// TS: `version` from package.json.
const String VERSION = '7.5.0-beta.1';

void noop([Object? a, Object? b, Object? c, Object? d]) {}

const double halfPI = math.pi / 2;
const double quarterPI = math.pi / 4;
const double twoMathPi = math.pi * 2;
const double PiBy180 = math.pi / 180;

/// Identity matrix. Unmodifiable (TS: `Object.freeze([1, 0, 0, 1, 0, 0])`).
/// Use `[...iMatrix]` / `List.of(iMatrix)` to get a mutable copy
/// (TS: `iMatrix.concat()`).
const TMat2D iMatrix = <double>[1, 0, 0, 1, 0, 0];
const double DEFAULT_SVG_FONT_SIZE = 16;
const double ALIASING_LIMIT = 2;

/* "magic number" for bezier approximations of arcs (http://itc.ktu.lt/itc354/Riskus354.pdf) */
const double kRect = 1 - 0.5522847498;

const String CENTER = 'center';
const String LEFT = 'left';
const String TOP = 'top';
const String BOTTOM = 'bottom';
const String RIGHT = 'right';
const String NONE = 'none';
const String HEIGHT = 'height';

final RegExp reNewline = RegExp(r'\r?\n');

const String MOVING = 'moving';
const String SCALING = 'scaling';
const String ROTATING = 'rotating';
const String ROTATE = 'rotate';
const String SKEWING = 'skewing';
const String RESIZING = 'resizing';
const String MODIFY_POLY = 'modifyPoly';
const String MODIFY_PATH = 'modifyPath';
const String CHANGED = 'changed';
const String SCALE = 'scale';
const String SCALE_X = 'scaleX';
const String SCALE_Y = 'scaleY';
const String SKEW_X = 'skewX';
const String SKEW_Y = 'skewY';
const String FILL = 'fill';
const String STROKE = 'stroke';
const String MODIFIED = 'modified';

const String LTR = 'ltr';
const String RTL = 'rtl';

const String NORMAL = 'normal';
