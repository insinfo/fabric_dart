// Port of fabric.js `src/cache.ts`.

import 'dart:math' as math;

import 'config.dart';
import 'typedefs.dart';
import 'util/internals/js_compat.dart';

/// Map<char, width>
typedef TextCouplesCache = Map<String, double>;

/// Map<fontStyleCacheKey, TextCouplesCache>
typedef FamilyCache = Map<String, TextCouplesCache>;

class Cache {
  /// Cache of widths of chars in text rendering.
  Map<String, FamilyCache> charWidthsCache = <String, FamilyCache>{};

  /// @return {Object} reference to cache
  ///
  /// [style] is a map with the `fontFamily` (String), `fontStyle` (String)
  /// and `fontWeight` (String or num) keys (TS destructured object).
  TextCouplesCache getFontCache(Map<String, dynamic> style) {
    var fontFamily = '${style['fontFamily']}';
    final fontStyle = '${style['fontStyle']}';
    final Object? fontWeight = style['fontWeight'];
    fontFamily = fontFamily.toLowerCase();
    final cache = charWidthsCache;
    if (!cache.containsKey(fontFamily)) {
      cache[fontFamily] = <String, TextCouplesCache>{};
    }
    final fontCache = cache[fontFamily]!;
    final weight =
        fontWeight is num ? jsNumToString(fontWeight) : '$fontWeight';
    final cacheKey = '${fontStyle.toLowerCase()}_${weight.toLowerCase()}';
    if (!fontCache.containsKey(cacheKey)) {
      fontCache[cacheKey] = <String, double>{};
    }
    return fontCache[cacheKey]!;
  }

  /// Clear char widths cache for the given font family or all the cache if no
  /// fontFamily is specified.
  /// Use it if you know you are loading fonts in a lazy way and you are not waiting
  /// for custom fonts to load properly when adding text objects to the canvas.
  /// If a text object is added when its own font is not loaded yet, you will get wrong
  /// measurement and so wrong bounding boxes.
  /// After the font cache is cleared, either change the textObject text content or call
  /// initDimensions() to trigger a recalculation
  /// @param {String} [fontFamily] font family to clear
  void clearFontCache([String? fontFamily]) {
    if (fontFamily != null && fontFamily.isNotEmpty) {
      charWidthsCache.remove(fontFamily.toLowerCase());
    } else {
      charWidthsCache = <String, FamilyCache>{};
    }
  }

  /// Given current aspect ratio, determines the max width and height that can
  /// respect the total allowed area for the cache.
  /// @param {number} ar aspect ratio
  /// @return {number[]} Limited dimensions X and Y
  List<double> limitDimsByArea(double ar) {
    final perfLimitSizeTotal = config.perfLimitSizeTotal;
    final roughWidth = math.sqrt(perfLimitSizeTotal * ar);
    // we are not returning a point on purpose, to avoid circular dependencies
    // this is an internal utility
    return [
      roughWidth.floorToDouble(),
      (perfLimitSizeTotal / roughWidth).floorToDouble(),
    ];
  }

  /// This object keeps the results of the boundsOfCurve calculation mapped by the joined arguments necessary to calculate it.
  /// It does speed up calculation, if you parse and add always the same paths, but in case of heavy usage of freedrawing
  /// you do not get any speed benefit and you get a big object in memory.
  /// The object was a private variable before, while now is appended to the lib so that you have access to it and you
  /// can eventually clear it.
  /// It was an internal variable, is accessible since version 2.3.4
  Map<String, TRectBounds> boundsOfCurveCache = <String, TRectBounds>{};
}

final Cache cache = Cache();
