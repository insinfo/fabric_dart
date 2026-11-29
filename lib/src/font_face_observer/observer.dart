// Port of Font Face Observer 2.3.0 (BSD-2-Clause, Bram Stein) — src/observer.js.
//
// PORT NOTE: the Promise polyfill bundled in front of the minified build is not
// ported: Dart `Future`s are used instead.
import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'dom.dart' as dom;
import 'ruler.dart';

/// Font descriptors accepted by [FontFaceObserver] (`{style, weight,
/// stretch}` in JS). Every descriptor defaults to `'normal'`.
class FontFaceObserverDescriptors {
  const FontFaceObserverDescriptors({this.style, this.weight, this.stretch});

  /// e.g. `'normal'`, `'italic'`.
  final String? style;

  /// e.g. `'normal'`, `'bold'`, `400` (a `String` or a `num`).
  final Object? weight;

  /// e.g. `'normal'`, `'condensed'`.
  final String? stretch;
}

/// Font load observer (`FontFaceObserver` in JS).
///
/// ```dart
/// final font = FontFaceObserver('Output Sans',
///     const FontFaceObserverDescriptors(weight: 300, style: 'italic'));
/// await font.load();
/// ```
class FontFaceObserver {
  /// @param family font-family name (required)
  /// @param descriptors an object describing the variation (optional). The
  /// object can contain `weight`, `style`, and `stretch` properties. If a
  /// property is not present it will default to `normal`.
  /// @param context the window the font is observed in (defaults to the
  /// current `window`).
  FontFaceObserver(this.family,
      [FontFaceObserverDescriptors? descriptors, web.Window? context])
      : style = _orNormal(descriptors?.style),
        weight = _orNormal(descriptors?.weight),
        stretch = _orNormal(descriptors?.stretch),
        context = context ?? web.window;

  static String _orNormal(Object? value) {
    // JS `value || 'normal'`.
    if (value == null || value == '' || value == 0) return 'normal';
    return value.toString();
  }

  final String family;
  final String style;
  final String weight;
  final String stretch;
  final web.Window context;

  static const int DEFAULT_TIMEOUT = 3000;

  static bool? HAS_WEBKIT_FALLBACK_BUG;

  static bool? HAS_SAFARI_10_BUG;

  static bool? SUPPORTS_STRETCH;

  static bool? SUPPORTS_NATIVE_FONT_LOADING;

  /// @return
  static String getUserAgent() => web.window.navigator.userAgent;

  /// @return
  static String getNavigatorVendor() => web.window.navigator.vendor;

  /// Returns true if this browser is WebKit and it has the fallback bug which
  /// is present in WebKit 536.11 and earlier.
  static bool hasWebKitFallbackBug() {
    if (HAS_WEBKIT_FALLBACK_BUG == null) {
      final match = RegExp(r'AppleWebKit\/([0-9]+)(?:\.([0-9]+))')
          .firstMatch(getUserAgent());
      HAS_WEBKIT_FALLBACK_BUG = match != null &&
          (int.parse(match.group(1)!) < 536 ||
              (int.parse(match.group(1)!) == 536 &&
                  int.parse(match.group(2)!) <= 11));
    }
    return HAS_WEBKIT_FALLBACK_BUG!;
  }

  /// Returns true if the browser has the Safari 10 bugs. The native font load
  /// API in Safari 10 has two bugs that cause the document.fonts.load and
  /// FontFace.prototype.load methods to return promises that don't reliably
  /// get settled.
  static bool hasSafari10Bug(web.Window context) {
    if (HAS_SAFARI_10_BUG == null) {
      if (supportsNativeFontLoading(context) &&
          RegExp('Apple').hasMatch(getNavigatorVendor())) {
        final match =
            RegExp(r'AppleWebKit\/([0-9]+)(?:\.([0-9]+))(?:\.([0-9]+))')
                .firstMatch(getUserAgent());
        HAS_SAFARI_10_BUG = match != null && int.parse(match.group(1)!) < 603;
      } else {
        HAS_SAFARI_10_BUG = false;
      }
    }
    return HAS_SAFARI_10_BUG!;
  }

  /// Returns true if the browser supports the native font loading API.
  static bool supportsNativeFontLoading(web.Window context) {
    SUPPORTS_NATIVE_FONT_LOADING ??=
        (context.document as JSObject).getProperty<JSAny?>('fonts'.toJS) !=
            null;
    return SUPPORTS_NATIVE_FONT_LOADING!;
  }

  /// Returns true if the browser supports font-style in the font short-hand
  /// syntax.
  static bool supportsStretch() {
    if (SUPPORTS_STRETCH == null) {
      final div = web.document.createElement('div') as web.HTMLElement;
      try {
        div.style.font = 'condensed 100px sans-serif';
      } catch (_) {}
      SUPPORTS_STRETCH = div.style.font != '';
    }
    return SUPPORTS_STRETCH!;
  }

  /// @param family
  /// @return
  String getStyle(String family) {
    return [
      style,
      weight,
      supportsStretch() ? stretch : '',
      '100px',
      family,
    ].join(' ');
  }

  /// @param text optional test string (defaults to `'BESbswy'`)
  /// @param timeout optional timeout in milliseconds (defaults to 3000)
  /// @return completes with this observer when the font is available, or
  /// fails with a [TimeoutException] (`"<timeout>ms timeout exceeded"`).
  Future<FontFaceObserver> load([String? text, int? timeout]) {
    final that = this;
    final testString = (text == null || text.isEmpty) ? 'BESbswy' : text;
    Timer? timeoutId;
    final timeoutValue =
        (timeout == null || timeout == 0) ? DEFAULT_TIMEOUT : timeout;
    final start = _now();

    final completer = Completer<FontFaceObserver>();
    void resolve(FontFaceObserver value) {
      if (!completer.isCompleted) completer.complete(value);
    }

    void reject(Object error, [StackTrace? stackTrace]) {
      if (!completer.isCompleted) completer.completeError(error, stackTrace);
    }

    if (supportsNativeFontLoading(context) && !hasSafari10Bug(context)) {
      final loader = Completer<void>();
      void check() {
        final now = _now();

        if (now - start >= timeoutValue) {
          if (!loader.isCompleted) {
            loader.completeError(
                TimeoutException('${timeoutValue}ms timeout exceeded'));
          }
        } else {
          context.document.fonts
              .load(that.getStyle('"${that.family}"'), testString)
              .toDart
              .then((fonts) {
            if (fonts.length >= 1) {
              if (!loader.isCompleted) loader.complete();
            } else {
              Timer(const Duration(milliseconds: 25), check);
            }
          }, onError: (Object e, StackTrace s) {
            if (!loader.isCompleted) loader.completeError(e, s);
          });
        }
      }

      check();

      final timer = Completer<void>();
      timeoutId = Timer(Duration(milliseconds: timeoutValue), () {
        timer.completeError(
            TimeoutException('${timeoutValue}ms timeout exceeded'));
      });

      Future.any([timer.future, loader.future]).then((_) {
        timeoutId?.cancel();
        resolve(that);
      }, onError: reject);
    } else {
      dom.waitForBody(() {
        final rulerA = Ruler(testString);
        final rulerB = Ruler(testString);
        final rulerC = Ruler(testString);

        var widthA = -1;
        var widthB = -1;
        var widthC = -1;

        var fallbackWidthA = -1;
        var fallbackWidthB = -1;
        var fallbackWidthC = -1;

        final container = web.document.createElement('div') as web.HTMLElement;

        /// @private
        void removeContainer() {
          container.parentNode?.removeChild(container);
        }

        /// @private
        ///
        /// If metric compatible fonts are detected, one of the widths will be
        /// -1. This is because a metric compatible font won't trigger a scroll
        /// event. We work around this by considering a font loaded if at least
        /// two of the widths are the same. Because we have three widths, this
        /// still prevents false positives.
        ///
        /// Cases:
        /// 1) Font loads: both a, b and c are called and have the same value.
        /// 2) Font fails to load: resize callback is never called and timeout
        ///    happens.
        /// 3) WebKit bug: both a, b and c are called and have the same value,
        ///    but the values are equal to one of the last resort fonts, we
        ///    ignore this and continue waiting until we get new values (or a
        ///    timeout).
        void check() {
          if ((widthA != -1 && widthB != -1) ||
              (widthA != -1 && widthC != -1) ||
              (widthB != -1 && widthC != -1)) {
            if (widthA == widthB || widthA == widthC || widthB == widthC) {
              // All values are the same, so the browser has most likely loaded
              // the web font

              if (hasWebKitFallbackBug()) {
                // Except if the browser has the WebKit fallback bug, in which
                // case we check to see if all values are set to one of the last
                // resort fonts.

                if ((widthA == fallbackWidthA &&
                        widthB == fallbackWidthA &&
                        widthC == fallbackWidthA) ||
                    (widthA == fallbackWidthB &&
                        widthB == fallbackWidthB &&
                        widthC == fallbackWidthB) ||
                    (widthA == fallbackWidthC &&
                        widthB == fallbackWidthC &&
                        widthC == fallbackWidthC)) {
                  // The width we got matches some of the known last resort
                  // fonts, so let's assume we're dealing with the last resort
                  // font.
                  return;
                }
              }
              removeContainer();
              timeoutId?.cancel();
              resolve(that);
            }
          }
        }

        // This ensures the scroll direction is correct.
        container.dir = 'ltr';

        rulerA.setFont(that.getStyle('sans-serif'));
        rulerB.setFont(that.getStyle('serif'));
        rulerC.setFont(that.getStyle('monospace'));

        container.append(rulerA.getElement());
        container.append(rulerB.getElement());
        container.append(rulerC.getElement());

        that.context.document.body!.append(container);

        fallbackWidthA = rulerA.getWidth();
        fallbackWidthB = rulerB.getWidth();
        fallbackWidthC = rulerC.getWidth();

        void checkForTimeout() {
          final now = _now();

          if (now - start >= timeoutValue) {
            removeContainer();
            reject(TimeoutException('${timeoutValue}ms timeout exceeded'));
          } else {
            // JS `document.hidden === true || document.hidden === undefined`.
            final hidden = that.context.document.hidden;
            if (hidden == true) {
              widthA = rulerA.getWidth();
              widthB = rulerB.getWidth();
              widthC = rulerC.getWidth();
              check();
            }
            timeoutId =
                Timer(const Duration(milliseconds: 50), checkForTimeout);
          }
        }

        checkForTimeout();

        rulerA.onResize((width) {
          widthA = width;
          check();
        });

        rulerA.setFont(that.getStyle('"${that.family}",sans-serif'));

        rulerB.onResize((width) {
          widthB = width;
          check();
        });

        rulerB.setFont(that.getStyle('"${that.family}",serif'));

        rulerC.onResize((width) {
          widthC = width;
          check();
        });

        rulerC.setFont(that.getStyle('"${that.family}",monospace'));
      });
    }

    return completer.future;
  }

  static int _now() => DateTime.now().millisecondsSinceEpoch;
}
