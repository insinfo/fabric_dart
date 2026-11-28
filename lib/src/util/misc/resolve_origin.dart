// Port of fabric.js `src/util/misc/resolveOrigin.ts`.

const Map<String, double> _originOffset = {
  'left': -0.5,
  'top': -0.5,
  'center': 0,
  'bottom': 0.5,
  'right': 0.5,
};

/// Resolves origin value relative to center
/// @private
/// @param {TOriginX | TOriginY} originValue originX / originY
/// @returns number
///
/// [originValue] is a `String` (`'left'`, `'center'`...) or a `num`.
double resolveOrigin(Object originValue) => originValue is String
    ? (_originOffset[originValue] ?? double.nan)
    : (originValue as num) - 0.5;
