// Port of fabric.js `src/Pattern/Pattern.ts`.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import '../config.dart';
import '../parser/js_compat.dart';
import '../typedefs.dart';
import '../util/internals/console.dart';
import '../util/internals/if_na_n.dart';
import '../util/internals/uid.dart';
import '../util/lang_string.dart';
import '../util/misc/object_enlive.dart';
import '../util/misc/pick.dart';
import '../util/misc/to_fixed.dart';
import 'types.dart';

/// @see http://fabric5.fabricjs.com/patterns demo
/// @see http://fabric5.fabricjs.com/dynamic-patterns demo
///
/// PORT NOTE: extends [CommonMethods] (TS: plain class) to get the
/// string-keyed property access used by `Object.assign(this, options)` and
/// `pick` (`toObject(propertiesToInclude)`).
class Pattern extends CommonMethods {
  static const String classType = 'Pattern';

  /// TS: `(this.constructor as typeof Pattern).type`
  String get constructorType => classType;

  /// Legacy identifier of the class. Prefer using this.constructor.type 'Pattern'
  /// or utils like isPattern, or instance of to indentify a pattern in your code.
  /// Will be removed in future versiones
  /// @TODO add sustainable warning message
  /// @type string
  /// @deprecated
  String get type => 'pattern';

  set type(String value) {
    log('warn', 'Setting type has no effect', value);
  }

  /// @type PatternRepeat
  /// @defaults
  PatternRepeat repeat = 'repeat';

  /// Pattern horizontal offset from object's left/top corner
  /// @type Number
  double offsetX = 0;

  /// Pattern vertical offset from object's left/top corner
  /// @type Number
  double offsetY = 0;

  /// @type TCrossOrigin
  TCrossOrigin crossOrigin = '';

  /// transform matrix to change the pattern, imported from svgs.
  /// @todo verify if using the identity matrix as default makes the rest of the code more easy
  /// @type Array
  TMat2D? patternTransform;

  /// The actual pixel source of the pattern
  /// (`HTMLImageElement`, `HTMLCanvasElement`, ...).
  web.CanvasImageSource? source;

  /// If true, this object will not be exported during the serialization of a canvas
  /// @type boolean
  bool? excludeFromExport;

  /// ID used for SVG export functionalities
  /// @type number
  late Object id;

  /// Constructor
  /// @param {Object} [options] Options object
  /// @param {option.source} [source] the pattern source, eventually empty or a drawable
  Pattern([PatternOptions? options]) : super() {
    id = uid();
    assign(options);
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'type':
        return type;
      case 'repeat':
        return repeat;
      case 'offsetX':
        return offsetX;
      case 'offsetY':
        return offsetY;
      case 'crossOrigin':
        return crossOrigin;
      case 'patternTransform':
        return patternTransform;
      case 'source':
        return source;
      case 'excludeFromExport':
        return excludeFromExport;
      case 'id':
        return id;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'type':
        type = value.toString();
        break;
      case 'repeat':
        repeat = value as String;
        break;
      case 'offsetX':
        offsetX = toDouble(value);
        break;
      case 'offsetY':
        offsetY = toDouble(value);
        break;
      case 'crossOrigin':
        crossOrigin = value as String?;
        break;
      case 'patternTransform':
        patternTransform = toDoubleListOrNull(value);
        break;
      case 'source':
        source = value as web.CanvasImageSource?;
        break;
      case 'excludeFromExport':
        excludeFromExport = value as bool?;
        break;
      case 'id':
        id = value!;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  bool hasProperty(String key) {
    switch (key) {
      case 'type':
      case 'repeat':
      case 'offsetX':
      case 'offsetY':
      case 'crossOrigin':
      case 'id':
        return true;
      case 'patternTransform':
        return patternTransform != null;
      case 'source':
        return source != null;
      case 'excludeFromExport':
        return excludeFromExport != null;
      default:
        return super.hasProperty(key);
    }
  }

  /// @returns true if source is an <img> element
  ///
  /// TS duck typing: `typeof source.src === 'string'`.
  bool isImageSource() {
    final s = source;
    return s != null && s.getProperty('src'.toJS).typeofEquals('string');
  }

  /// @returns true if source is a <canvas> element
  ///
  /// TS duck typing: `!!source.toDataURL`.
  bool isCanvasSource() {
    final s = source;
    return s != null && s.has('toDataURL');
  }

  String sourceToString() {
    return isImageSource()
        ? (source as web.HTMLImageElement).src
        : isCanvasSource()
            ? (source as web.HTMLCanvasElement).toDataURL()
            : '';
  }

  /// Returns an instance of CanvasPattern
  /// @param {CanvasRenderingContext2D} ctx Context to create pattern
  /// @return {CanvasPattern}
  web.CanvasPattern? toLive(web.CanvasRenderingContext2D ctx) {
    final s = source;
    if (
        // if the image failed to load, return, and allow rest to continue loading
        s == null ||
            // if an image
            (isImageSource() &&
                (!jsTruthy(s.getProperty<JSAny?>('complete'.toJS)?.dartify()) ||
                    s.getProperty<JSAny?>('naturalWidth'.toJS)?.dartify() ==
                        0 ||
                    s.getProperty<JSAny?>('naturalHeight'.toJS)?.dartify() ==
                        0))) {
      return null;
    }

    return ctx.createPattern(s, repeat)!;
  }

  /// Returns object representation of a pattern
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {object} Object representation of a pattern instance
  Map<String, dynamic> toObject([List<String> propertiesToInclude = const []]) {
    return {
      ...pick(this, propertiesToInclude),
      'type': 'pattern',
      'source': sourceToString(),
      'repeat': repeat,
      'crossOrigin': crossOrigin,
      'offsetX': toFixed(offsetX, config.NUM_FRACTION_DIGITS),
      'offsetY': toFixed(offsetY, config.NUM_FRACTION_DIGITS),
      'patternTransform':
          patternTransform != null ? [...patternTransform!] : null,
    };
  }

  /// Reads a numeric property (`width`/`height`) of the source.
  double _sourceDim(String name) {
    final v = source?.getProperty<JSAny?>(name.toJS)?.dartify();
    return v is num ? v.toDouble() : double.nan;
  }

  /* _TO_SVG_START_ */
  /// Returns SVG representation of a pattern
  String toSVG(TSize size) {
    final width = size.width, height = size.height;
    final repeat = this.repeat, id = this.id;
    final patternOffsetX = ifNaN(offsetX / width, 0),
        patternOffsetY = ifNaN(offsetY / height, 0),
        patternWidth = repeat == 'repeat-y' || repeat == 'no-repeat'
            ? 1 + (patternOffsetX.isNaN ? 0 : patternOffsetX).abs()
            : ifNaN(_sourceDim('width') / width, 0),
        patternHeight = repeat == 'repeat-x' || repeat == 'no-repeat'
            ? 1 + (patternOffsetY.isNaN ? 0 : patternOffsetY).abs()
            : ifNaN(_sourceDim('height') / height, 0);

    return [
      '<pattern id="SVGID_${escapeXml(jsToString(id))}" x="${jsNumToString(patternOffsetX)}" y="${jsNumToString(patternOffsetY)}" width="${jsNumToString(patternWidth)}" height="${jsNumToString(patternHeight)}">',
      '<image x="0" y="0" width="${jsNumToString(_sourceDim('width'))}" height="${jsNumToString(_sourceDim('height'))}" xlink:href="${escapeXml(sourceToString())}"></image>',
      '</pattern>',
      '',
    ].join('\n');
  }
  /* _TO_SVG_END_ */

  /// [options] TS `Abortable` (`signal`).
  static Future<Pattern> fromObject(
    SerializedPatternOptions object, [
    Map<String, dynamic>? options,
  ]) async {
    final otherOptions = Map<String, dynamic>.of(object)
      ..remove('type')
      ..remove('source')
      ..remove('patternTransform');
    final source = object['source'] as String;
    final patternTransform = object['patternTransform'];
    final img = await loadImage(source, {
      ...?options,
      'crossOrigin': otherOptions['crossOrigin'],
    });
    return Pattern({
      ...otherOptions,
      'patternTransform': patternTransform != null
          ? List<double>.of(toDoubleList(patternTransform))
          : null,
      'source': img,
    });
  }
}
