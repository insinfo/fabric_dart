// Port of ruler.js 1.0.1 (MIT, Maor Frankel) — options (`defaultOptions`).
import 'package:web/web.dart' as web;

/// Options of [Ruler] (the JS options object merged over `defaultOptions`).
class RulerOptions {
  RulerOptions({
    required this.container,
    this.rulerHeight = 15,
    this.fontFamily = 'arial',
    this.fontSize = '8px',
    this.strokeStyle = 'gray',
    List<String>? sides,
    List<String>? cornerSides,
    this.lineWidth = 1,
    this.enableMouseTracking = true,
    this.enableToolTip = true,
  })  : sides = sides ?? ['top', 'left'],
        cornerSides = cornerSides ?? ['TL'];

  /// Element to apply the rulers on (the "stage").
  web.HTMLElement container;

  /// Thickness of the rulers.
  num rulerHeight;

  /// Font of the points.
  String fontFamily;
  String fontSize;
  String strokeStyle;

  /// Sides with a ruler: `'top'` and/or `'left'`.
  List<String> sides;

  /// Corners: `'TL'`, `'TR'`, `'BL'`, `'BR'`.
  List<String> cornerSides;
  num lineWidth;

  /// Shows a tracker of the mouse position on the rulers.
  bool enableMouseTracking;

  /// Shows the position tooltip while dragging a guide.
  bool enableToolTip;
}

/// A guide as returned by `getGuides` / accepted by `setGuides`
/// (`{posX, posY, dimension}`). The coordinate that does not apply to the
/// guide's dimension is `NaN`, as in the JS.
class RulerGuide {
  const RulerGuide(
      {required this.posX, required this.posY, required this.dimension});

  final num posX;
  final num posY;

  /// `Ruler.VERTICAL` (1) or `Ruler.HORIZONTAL` (2).
  final int dimension;

  @override
  String toString() =>
      'RulerGuide(posX: $posX, posY: $posY, dimension: $dimension)';
}
