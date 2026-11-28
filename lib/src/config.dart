// Port of fabric.js `src/config.ts`.
// ignore_for_file: non_constant_identifier_names

import 'common_methods.dart' show toDouble, toDoubleOrNull;

/// TS: `TConfiguration = Partial<BaseConfiguration>` → a `Map<String, dynamic>`
/// with the same keys.
typedef TConfiguration = Map<String, dynamic>;

class BaseConfiguration {
  /// Browser-specific constant to adjust CanvasRenderingContext2D.shadowBlur value,
  /// which is unitless and not rendered equally across browsers.
  ///
  /// Values that work quite well (as of October 2017) are:
  /// - Chrome: 1.5
  /// - Edge: 1.75
  /// - Firefox: 0.9
  /// - Safari: 0.95
  ///
  /// @since 2.0.0
  /// @type Number
  /// @default 1
  double browserShadowBlurConstant = 1;

  /// Pixel per Inch as a default value set to 96. Can be changed for more realistic conversion.
  double DPI = 96;

  /// Device Pixel Ratio
  /// @see https://developer.apple.com/library/safari/documentation/AudioVideo/Conceptual/HTML-canvas-guide/SettingUptheCanvas/SettingUptheCanvas.html
  double? devicePixelRatio;

  /// Pixel limit for cache canvases. 1Mpx , 4Mpx should be fine.
  /// @since 1.7.14
  /// @type Number
  double perfLimitSizeTotal = 2097152;

  /// Pixel limit for cache canvases width or height. IE fixes the maximum at 5000
  /// @since 1.7.14
  /// @type Number
  double maxCacheSideLimit = 4096;

  /// Lowest pixel limit for cache canvases, set at 256PX
  /// @since 1.7.14
  /// @type Number
  double minCacheSideLimit = 256;

  /// When 'true', style information is not retained when copy/pasting text, making
  /// pasted text use destination style.
  /// Defaults to 'false'.
  /// @type Boolean
  /// @deprecated
  bool disableStyleCopyPaste = false;

  /// Enable webgl for filtering picture is available
  /// A filtering backend will be initialized, this will both take memory and
  /// time since a default 2048x2048 canvas will be created for the gl context
  /// @since 2.0.0
  /// @type Boolean
  bool enableGLFiltering = true;

  /// if webgl is enabled and available, textureSize will determine the size
  /// of the canvas backend
  ///
  /// In order to support old hardware set to `2048` to avoid OOM
  ///
  /// @since 2.0.0
  /// @type Number
  int textureSize = 4096;

  /// Skip performance testing of setupGLContext and force the use of putImageData that seems to be the one that works best on
  /// Chrome + old hardware. if your users are experiencing empty images after filtering you may try to force this to true
  /// this has to be set before instantiating the filtering backend ( before filtering the first image )
  /// @type Boolean
  /// @default false
  bool forceGLPutImageData = false;

  /// If disabled boundsOfCurveCache is not used. For apps that make heavy usage of pencil drawing probably disabling it is better
  /// With the standard behaviour of fabric to translate all curves in absolute commands and by not subtracting the starting point from
  /// the curve is very hard to hit any cache.
  /// Enable only if you know why it could be useful.
  /// Candidate for removal/simplification
  /// @default false
  bool cachesBoundsOfCurve = false;

  /// Map of font files
  /// Map<fontFamily, pathToFile> of font files
  Map<String, String> fontPaths = <String, String>{};

  /// Defines the number of fraction digits to use when serializing object values.
  /// Used in exporting methods (`toObject`, `toJSON`, `toSVG`)
  /// You can use it to increase/decrease precision of such values like left, top, scaleX, scaleY, etc.
  int NUM_FRACTION_DIGITS = 4;

  /// Dynamic read by TS key (TS: `config[key]`).
  Object? getProperty(String key) {
    switch (key) {
      case 'browserShadowBlurConstant':
        return browserShadowBlurConstant;
      case 'DPI':
        return DPI;
      case 'devicePixelRatio':
        return devicePixelRatio;
      case 'perfLimitSizeTotal':
        return perfLimitSizeTotal;
      case 'maxCacheSideLimit':
        return maxCacheSideLimit;
      case 'minCacheSideLimit':
        return minCacheSideLimit;
      case 'disableStyleCopyPaste':
        return disableStyleCopyPaste;
      case 'enableGLFiltering':
        return enableGLFiltering;
      case 'textureSize':
        return textureSize;
      case 'forceGLPutImageData':
        return forceGLPutImageData;
      case 'cachesBoundsOfCurve':
        return cachesBoundsOfCurve;
      case 'fontPaths':
        return fontPaths;
      case 'NUM_FRACTION_DIGITS':
        return NUM_FRACTION_DIGITS;
    }
    return null;
  }

  /// Dynamic write by TS key (TS: `config[key] = value`).
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'browserShadowBlurConstant':
        browserShadowBlurConstant = toDouble(value, 1);
        break;
      case 'DPI':
        DPI = toDouble(value, 96);
        break;
      case 'devicePixelRatio':
        devicePixelRatio = toDoubleOrNull(value);
        break;
      case 'perfLimitSizeTotal':
        perfLimitSizeTotal = toDouble(value);
        break;
      case 'maxCacheSideLimit':
        maxCacheSideLimit = toDouble(value);
        break;
      case 'minCacheSideLimit':
        minCacheSideLimit = toDouble(value);
        break;
      case 'disableStyleCopyPaste':
        disableStyleCopyPaste = value == true;
        break;
      case 'enableGLFiltering':
        enableGLFiltering = value == true;
        break;
      case 'textureSize':
        textureSize = toDouble(value).toInt();
        break;
      case 'forceGLPutImageData':
        forceGLPutImageData = value == true;
        break;
      case 'cachesBoundsOfCurve':
        cachesBoundsOfCurve = value == true;
        break;
      case 'fontPaths':
        fontPaths = Map<String, String>.from((value as Map?) ?? const {});
        break;
      case 'NUM_FRACTION_DIGITS':
        NUM_FRACTION_DIGITS = toDouble(value).toInt();
        break;
    }
  }

  static const List<String> keys = [
    'browserShadowBlurConstant',
    'DPI',
    'devicePixelRatio',
    'perfLimitSizeTotal',
    'maxCacheSideLimit',
    'minCacheSideLimit',
    'disableStyleCopyPaste',
    'enableGLFiltering',
    'textureSize',
    'forceGLPutImageData',
    'cachesBoundsOfCurve',
    'fontPaths',
    'NUM_FRACTION_DIGITS',
  ];
}

class Configuration extends BaseConfiguration {
  Configuration([TConfiguration? config]) {
    configure(config);
  }

  /// TS: `Object.assign(this, config)`.
  void configure([TConfiguration? config]) {
    if (config == null) return;
    config.forEach(setProperty);
  }

  /// Map<fontFamily, pathToFile> of font files
  void addFonts([Map<String, String> paths = const {}]) {
    fontPaths = {
      ...fontPaths,
      ...paths,
    };
  }

  void removeFonts([List<String> fontFamilys = const []]) {
    for (final fontFamily in fontFamilys) {
      fontPaths.remove(fontFamily);
    }
  }

  void clearFonts() {
    fontPaths = {};
  }

  void restoreDefaults([List<String>? keys]) {
    final defaults = BaseConfiguration();
    final config = <String, dynamic>{
      for (final key in keys ?? BaseConfiguration.keys)
        key: defaults.getProperty(key),
    };
    configure(config);
  }
}

final Configuration config = Configuration();
