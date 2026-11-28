// Port of fabric.js `src/util/path/typedefs.ts`.
//
// PORT NOTE — representation of parsed path commands:
// TS models every parsed command as a tuple such as `['M', x, y]` or
// `['C', cp1x, cp1y, cp2x, cp2y, x, y]` and the type system narrows the tuple by
// its first element. Dart has no tuple literal types, so (as the most faithful
// representation, compatible with the JSON produced by fabric.js) every parsed
// command is a `List<Object>` where index `0` is the command letter (`String`)
// and every following item is a `double`. All the TS tuple aliases below are
// therefore plain `typedef`s of `List<Object>` and the path data arrays are
// `List<List<Object>>`. The `is...Cmd` helpers in `typechecks.dart` still work
// on length + letter exactly like in TS.
//
// Command *strings* (`TMoveToCommand`, `TArcCommand`...) are template literal
// types in TS: in Dart they are plain `String`.
//
// The segment info types (`TPathSegmentInfoCommon`, `TCurveInfo`,
// `TEndPathInfo`) are object literal types in TS and become classes here.
// `TPathSegmentInfo` (a union in TS) is the base class
// [TPathSegmentInfoCommon]; use `is TCurveInfo` / `is TEndPathInfo` to narrow.

import '../../point.dart';

/// TS: `TPathSegmentInfoCommon<C>`
class TPathSegmentInfoCommon {
  TPathSegmentInfoCommon({
    required this.x,
    required this.y,
    this.command,
    required this.length,
  });

  double x;
  double y;
  String? command;
  double length;
}

/// TS: `TCurveInfo<C>`
class TCurveInfo extends TPathSegmentInfoCommon {
  TCurveInfo({
    required super.x,
    required super.y,
    super.command,
    required super.length,
    required this.iterator,
    required this.angleFinder,
  });

  /// Get the Point a certain percent distance along the curve
  /// @param pct
  Point Function(double pct) iterator;

  /// Get the angle to a percent
  /// @param pct
  double Function(double pct) angleFinder;
}

/// TS: `TEndPathInfo`
class TEndPathInfo extends TPathSegmentInfoCommon {
  TEndPathInfo({
    required super.x,
    required super.y,
    super.command,
    required super.length,
    required this.destX,
    required this.destY,
  });

  double destX;
  double destY;
}

/// Relevant info to calculate path length/points on path
/// for each command type in a simplified parsed path.
/// TS: `TPathSegmentInfo` (union of `TPathSegmentCommandInfo` values).
typedef TPathSegmentInfo = TPathSegmentInfoCommon;

/// A parsed command of any length (even impossible ones)
typedef TParsedCommand = List<Object>;

/// Begin parsed SVG path commands
/// Read about commands at https://developer.mozilla.org/en-US/docs/Web/SVG/Tutorial/Paths|MDN
typedef TParsedAbsoluteMoveToCommand = List<Object>;
typedef TParsedRelativeMoveToCommand = List<Object>;
typedef TParsedMoveToCommand = List<Object>;
typedef TMoveToCommand = String;

typedef TParsedAbsoluteLineCommand = List<Object>;
typedef TParsedRelativeLineCommand = List<Object>;
typedef TParsedLineCommand = List<Object>;
typedef TLineCommand = String;

typedef TParsedAbsoluteHorizontalLineCommand = List<Object>;
typedef TParsedRelativeHorizontalLineCommand = List<Object>;
typedef TParsedHorizontalLineCommand = List<Object>;
typedef THorizontalLineCommand = String;

typedef TParsedAbsoluteVerticalLineCommand = List<Object>;
typedef TParsedRelativeVerticalLineCommand = List<Object>;
typedef TParsedVerticalLineCommand = List<Object>;
typedef TVerticalLineCommand = String;

typedef TParsedAbsoluteClosePathCommand = List<Object>;
typedef TParsedRelativeClosePathCommand = List<Object>;
typedef TParsedClosePathCommand = List<Object>;
typedef TClosePathCommand = String;

typedef TParsedAbsoluteCubicCurveCommand = List<Object>;
typedef TParsedRelativeCubicCurveCommand = List<Object>;
typedef TParsedCubicCurveCommand = List<Object>;
typedef TCubicCurveCommand = String;

typedef TParsedAbsoluteCubicCurveShortcutCommand = List<Object>;
typedef TParsedRelativeCubicCurveShortcutCommand = List<Object>;
typedef TParsedCubicCurveShortcutCommand = List<Object>;
typedef TCubicCurveShortcutCommand = String;

typedef TParsedAbsoluteQuadraticCurveCommand = List<Object>;
typedef TParsedRelativeQuadraticCurveCommand = List<Object>;
typedef TParsedQuadraticCurveCommand = List<Object>;
typedef TQuadraticCurveCommand = String;

typedef TParsedAbsoluteQuadraticCurveShortcutCommand = List<Object>;
typedef TParsedRelativeQuadraticCurveShortcutCommand = List<Object>;
typedef TParsedQuadraticCurveShortcutCommand = List<Object>;
typedef TQuadraticCurveShortcutCommand = String;

typedef TParsedAbsoluteArcCommand = List<Object>;
typedef TParsedRelativeArcCommand = List<Object>;
typedef TParsedArcCommand = List<Object>;
typedef TArcCommand = String;

/// End parsed path commands

/// Any old valid SVG path command
typedef TComplexParsedCommand = List<Object>;

/// A series of path commands
typedef TComplexPathData = List<TComplexParsedCommand>;

/// Any SVG command that all Fabric functions can understand
typedef TSimpleParsedCommand = List<Object>;

/// TS: `'L' | 'M' | 'C' | 'Q' | 'Z'`
typedef TSimpleParseCommandType = String;

/// TS: union of all the command letters.
typedef TComplexParsedCommandType = String;

/// A series of simple paths
typedef TSimplePathData = List<TSimpleParsedCommand>;

/// A point (vector) and angle between the vector and x-axis
/// TS: `TPointAngle = XY & { angle: TRadian }`
class TPointAngle implements XY {
  TPointAngle({required this.x, required this.y, required this.angle});

  @override
  double x;
  @override
  double y;
  double angle;

  @override
  String toString() => 'TPointAngle(x: $x, y: $y, angle: $angle)';
}
