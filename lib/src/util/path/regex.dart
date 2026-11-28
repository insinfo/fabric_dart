// Port of fabric.js `src/util/path/regex.ts`.

import '../../parser/constants.dart' show reNum;

const String _commaWsp = r'\s*,?\s*';

/// p for param
/// using "bad naming" here because it makes the regex much easier to read
/// p is a number that is preceded by an arbitrary number of spaces, maybe 0,
/// a comma or not, and then possibly more spaces or not.
const String _p = '$_commaWsp($reNum)';

// const reMoveToCommand = `(M) ?(?:${p}${p} ?)+`;
// const reLineCommand = `(L) ?(?:${p}${p} ?)+`;
// const reHorizontalLineCommand = `(H) ?(?:${p} ?)+`;
// const reVerticalLineCommand = `(V) ?(?:${p} ?)+`;
// const reClosePathCommand = String.raw`(Z)\s*`;
// const reCubicCurveCommand = `(C) ?(?:${p}${p}${p}${p}${p}${p} ?)+`;
// const reCubicCurveShortcutCommand = `(S) ?(?:${p}${p}${p}${p} ?)+`;
// const reQuadraticCurveCommand = `(Q) ?(?:${p}${p}${p}${p} ?)+`;
// const reQuadraticCurveShortcutCommand = `(T) ?(?:${p}${p} ?)+`;

const String reArcCommandPoints =
    '$_p$_p$_p$_commaWsp([01])$_commaWsp([01])$_p$_p';
// const reArcCommand = `(A) ?(?:${reArcCommandPoints} ?)+`;

const String rePathCommand = '[mzlhvcsqta][^mzlhvcsqta]*';
