// Port of vanilla-context-menu 1.4.2 (MIT, Stan Georgian) — normalizePozition.
import 'package:web/web.dart' as web;

/// Result of [normalizePozition].
class NormalizedPosition {
  const NormalizedPosition(
      {required this.normalizedX, required this.normalizedY});

  final double normalizedX;
  final double normalizedY;
}

/// Keeps a menu of the size of [contextMenu] opened at ([x], [y]) inside
/// [scope]: when it would overflow the right/bottom edge of the scope it is
/// moved left/up so that it ends at that edge.
NormalizedPosition normalizePozition(
    ({double x, double y}) mouse, web.Element contextMenu, web.Element scope) {
  final x = mouse.x;
  final y = mouse.y;

  // compute what is the mouse position relative to the container element
  // (scope)
  final rect = scope.getBoundingClientRect();
  final scopeOffsetX = rect.left;
  final scopeOffsetY = rect.top;

  final scopeX = x - scopeOffsetX;
  final scopeY = y - scopeOffsetY;

  // check if the element will go out of bounds
  final outOfBoundsOnX = scopeX + contextMenu.clientWidth > scope.clientWidth;
  final outOfBoundsOnY = scopeY + contextMenu.clientHeight > scope.clientHeight;

  var normalizedX = x;
  var normalizedY = y;

  // normalize on X
  if (outOfBoundsOnX) {
    normalizedX = scopeOffsetX + scope.clientWidth - contextMenu.clientWidth;
  }

  // normalize on Y
  if (outOfBoundsOnY) {
    normalizedY = scopeOffsetY + scope.clientHeight - contextMenu.clientHeight;
  }

  return NormalizedPosition(normalizedX: normalizedX, normalizedY: normalizedY);
}

/// JS `Number.prototype.toString` for the pixel values written to styles
/// (`100` instead of Dart's `100.0`).
String jsNumberToString(num v) {
  if (v is int) return v.toString();
  final d = v.toDouble();
  if (d.isNaN) return 'NaN';
  if (d.isInfinite) return d > 0 ? 'Infinity' : '-Infinity';
  if (d == d.truncateToDouble() && d.abs() < 1e21) return d.toInt().toString();
  return d.toString();
}
