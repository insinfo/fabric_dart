// Port of fabric.js `src/util/misc/findScaleTo.ts`.

import 'dart:math' as math;

import '../../typedefs.dart';

/// Finds the scale for the object source to fit inside the object destination,
/// keeping aspect ratio intact.
/// respect the total allowed area for the cache.
/// @param {TSize} source natural unscaled size of the object
/// @param {TSize} destination natural unscaled size of the object
/// @return {Number} scale factor to apply to source to fit into destination
double findScaleToFit(TSize source, TSize destination) => math.min(
      destination.width / source.width,
      destination.height / source.height,
    );

/// Finds the scale for the object source to cover entirely the object destination,
/// keeping aspect ratio intact.
/// respect the total allowed area for the cache.
/// @param {TSize} source natural unscaled size of the object
/// @param {TSize} destination natural unscaled size of the object
/// @return {Number} scale factor to apply to source to cover destination
double findScaleToCover(TSize source, TSize destination) => math.max(
      destination.width / source.width,
      destination.height / source.height,
    );
