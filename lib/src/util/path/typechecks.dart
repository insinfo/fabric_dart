// Port of fabric.js `src/util/path/typechecks.ts`.
import 'typedefs.dart';

/// TS type guard: `cmd is TParsedAbsoluteMoveToCommand`
bool isAbsMoveToCmd(TComplexParsedCommand cmd) {
  return cmd.length == 3 && cmd[0] == 'M';
}

/// TS type guard: `cmd is TParsedRelativeMoveToCommand`
bool isRelMoveToCmd(TComplexParsedCommand cmd) {
  return cmd.length == 3 && cmd[0] == 'm';
}

/// TS type guard: `cmd is TParsedAbsoluteLineCommand`
bool isAbsLineCmd(TComplexParsedCommand cmd) {
  return cmd.length == 3 && cmd[0] == 'L';
}

/// TS type guard: `cmd is TParsedRelativeLineCommand`
bool isRelLineCmd(TComplexParsedCommand cmd) {
  return cmd.length == 3 && cmd[0] == 'l';
}

/// TS type guard: `cmd is TParsedLineCommand`
bool isLineCommand(TComplexParsedCommand cmd) {
  return isAbsLineCmd(cmd) || isRelLineCmd(cmd);
}

/// TS type guard: `cmd is TParsedAbsoluteHorizontalLineCommand`
bool isAbsHorizontalLineCmd(TComplexParsedCommand cmd) {
  return cmd.length == 2 && cmd[0] == 'H';
}

/// TS type guard: `cmd is TParsedRelativeHorizontalLineCommand`
bool isRelHorizontalLineCmd(TComplexParsedCommand cmd) {
  return cmd.length == 2 && cmd[0] == 'h';
}

/// TS type guard: `cmd is TParsedAbsoluteVerticalLineCommand`
bool isAbsVerticalLineCmd(TComplexParsedCommand cmd) {
  return cmd.length == 2 && cmd[0] == 'V';
}

/// TS type guard: `cmd is TParsedRelativeVerticalLineCommand`
bool isRelVerticalLineCmd(TComplexParsedCommand cmd) {
  return cmd.length == 2 && cmd[0] == 'v';
}

/// TS type guard: `cmd is TParsedAbsoluteClosePathCommand`
bool isAbsClosePathCmd(TComplexParsedCommand cmd) {
  return cmd.length == 1 && cmd[0] == 'Z';
}

/// TS type guard: `cmd is TParsedRelativeClosePathCommand`
bool isRelClosePathCmd(TComplexParsedCommand cmd) {
  return cmd.length == 1 && cmd[0] == 'z';
}

/// TS type guard: `cmd is TParsedClosePathCommand`
bool isClosePathCommand(TComplexParsedCommand cmd) {
  return cmd.length == 1 && (cmd[0] == 'z' || cmd[0] == 'Z');
}

/// TS type guard: `cmd is TParsedAbsoluteCubicCurveCommand`
bool isAbsCubicCurveCmd(TComplexParsedCommand cmd) {
  return cmd.length == 7 && cmd[0] == 'C';
}

/// TS type guard: `cmd is TParsedRelativeCubicCurveCommand`
bool isRelCubicCurveCmd(TComplexParsedCommand cmd) {
  return cmd.length == 7 && cmd[0] == 'c';
}

/// TS type guard: `cmd is TParsedAbsoluteCubicCurveShortcutCommand`
bool isAbsCubicCurveShortcutCmd(TComplexParsedCommand cmd) {
  return cmd.length == 5 && cmd[0] == 'S';
}

/// TS type guard: `cmd is TParsedRelativeCubicCurveShortcutCommand`
bool isRelCubicCurveShortcutCmd(TComplexParsedCommand cmd) {
  return cmd.length == 5 && cmd[0] == 's';
}

/// TS type guard: `cmd is TParsedAbsoluteQuadraticCurveCommand`
bool isAbsQuadraticCurveCmd(TComplexParsedCommand cmd) {
  return cmd.length == 5 && cmd[0] == 'Q';
}

/// TS type guard: `cmd is TParsedRelativeQuadraticCurveCommand`
bool isRelQuadraticCurveCmd(TComplexParsedCommand cmd) {
  return cmd.length == 5 && cmd[0] == 'q';
}

/// TS type guard: `cmd is TParsedAbsoluteQuadraticCurveShortcutCommand`
bool isAbsQuadraticCurveShortcutCmd(TComplexParsedCommand cmd) {
  return cmd.length == 3 && cmd[0] == 'T';
}

/// TS type guard: `cmd is TParsedRelativeQuadraticCurveShortcutCommand`
bool isRelQuadraticCurveShortcutCmd(TComplexParsedCommand cmd) {
  return cmd.length == 3 && cmd[0] == 't';
}

/// TS type guard: `cmd is TParsedAbsoluteArcCommand`
bool isAbsArcCmd(TComplexParsedCommand cmd) {
  return cmd.length == 8 && cmd[0] == 'A';
}

/// TS type guard: `cmd is TParsedRelativeArcCommand`
bool isRelArcCmd(TComplexParsedCommand cmd) {
  return cmd.length == 8 && cmd[0] == 'a';
}
