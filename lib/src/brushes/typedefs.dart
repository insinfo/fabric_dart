// Port of fabric.js `src/brushes/typedefs.ts`.

import '../event_type_defs.dart';

/// TS: `TEvent & { pointer: Point }` — keys `e` (`web.Event`) and
/// `pointer` (`Point`).
typedef TBrushEventData = TEvent;

/// TS: `type CircleBrushPoint`
class CircleBrushPoint {
  CircleBrushPoint({
    required this.x,
    required this.y,
    required this.radius,
    required this.fill,
  });

  double x;
  double y;
  double radius;
  String fill;
}

/// TS: `type SprayBrushPoint`
class SprayBrushPoint {
  SprayBrushPoint({
    required this.x,
    required this.y,
    required this.width,
    required this.opacity,
  });

  double x;
  double y;
  double width;
  double opacity;
}
