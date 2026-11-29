// Port of fabric.js `src/gradient/Gradient.ts`.

import 'package:web/web.dart' as web;

import '../color/color.dart';
import '../common_methods.dart';
import '../constants.dart' show iMatrix;
import '../parser/js_compat.dart';
import '../parser/parse_transform_attribute.dart';
import '../shapes/object/fabric_object.dart';
import '../shapes/path.dart';
import '../typedefs.dart';
import '../util/internals/svg_export_check.dart';
import '../util/internals/uid.dart';
import '../util/lang_string.dart';
import '../util/misc/svg_export.dart';
import '../util/type_assertions.dart';
import 'constants.dart';
import 'parser/misc.dart';
import 'parser/parse_color_stops.dart';
import 'parser/parse_coords.dart';
import 'typedefs.dart';

/// Gradient class
/// @class Gradient
/// @see http://fabric5.fabricjs.com/fabric-intro-part-2#gradients
///
/// PORT NOTE: extends [CommonMethods] (TS: plain class) only to get the
/// string-keyed property access (`getProperty`/`setProperty`) that `pick`
/// (`toObject(propertiesToInclude)`) and custom user properties need.
/// The TS generic `<S, T extends GradientType>` is dropped: [type] is a String.
class Gradient extends CommonMethods {
  /// Horizontal offset for aligning gradients coming from SVG when outside pathgroups
  /// @type Number
  /// @default 0
  double offsetX = 0;

  /// Vertical offset for aligning gradients coming from SVG when outside pathgroups
  /// @type Number
  /// @default 0
  double offsetY = 0;

  /// A transform matrix to apply to the gradient before painting.
  /// Imported from svg gradients, is not applied with the current transform in the center.
  /// Before this transform is applied, the origin point is at the top left corner of the object
  /// plus the addition of offsetY and offsetX.
  /// @type Number[]
  /// @default null
  TMat2D? gradientTransform;

  /// coordinates units for coords.
  /// If `pixels`, the number of coords are in the same unit of width / height.
  /// If set as `percentage` the coords are still a number, but 1 means 100% of width
  /// for the X and 100% of the height for the y. It can be bigger than 1 and negative.
  /// allowed values pixels or percentage.
  /// @type GradientUnits
  /// @default 'pixels'
  GradientUnits gradientUnits = 'pixels';

  /// Gradient type linear or radial
  /// @type GradientType
  /// @default 'linear'
  GradientType type = 'linear';

  /// Defines how the gradient is located in space and spread
  /// @type GradientCoords
  GradientCoords coords = {};

  /// Defines how many colors a gradient has and how they are located on the axis
  /// defined by coords
  /// @type GradientCoords
  List<ColorStop> colorStops = [];

  /// If true, this object will not be exported during the serialization of a canvas
  /// @type boolean
  bool? excludeFromExport;

  /// ID used for SVG export functionalities
  /// @type number | string
  late Object id;

  static const String classType = 'Gradient';

  /// TS: `(this.constructor as typeof Gradient).type`
  String get constructorType => classType;

  /// [options] keys: `type`, `gradientUnits`, `coords`, `colorStops`
  /// (list of `ColorStop` or `{offset, color}` maps), `offsetX`, `offsetY`,
  /// `gradientTransform`, `id`.
  Gradient([GradientOptions? options]) : super() {
    final opts = options ?? const <String, dynamic>{};
    final type = (opts['type'] as String?) ?? 'linear';
    final gradientUnits = (opts['gradientUnits'] as String?) ?? 'pixels';
    final coords = (opts['coords'] as Map?) ?? const {};
    final colorStops = (opts['colorStops'] as List?) ?? const [];
    final offsetX = opts['offsetX'] ?? 0;
    final offsetY = opts['offsetY'] ?? 0;
    final gradientTransform = opts['gradientTransform'];
    final id = opts['id'];
    this.type = type;
    this.gradientUnits = gradientUnits;
    this.coords = <String, dynamic>{
      ...(type == 'radial' ? radialDefaultCoords : linearDefaultCoords),
      for (final e in coords.entries)
        e.key as String: e.value is num ? (e.value as num).toDouble() : e.value,
    };
    // TS keeps the same array instance (`Object.assign`).
    this.colorStops = colorStops is List<ColorStop>
        ? colorStops
        : colorStops.map((s) => ColorStop.from(s as Object)).toList();
    this.offsetX = toDouble(offsetX);
    this.offsetY = toDouble(offsetY);
    this.gradientTransform = toDoubleListOrNull(gradientTransform);
    this.id = jsTruthy(id) ? '${jsToString(id)}_${uid()}' : uid();
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'offsetX':
        return offsetX;
      case 'offsetY':
        return offsetY;
      case 'gradientTransform':
        return gradientTransform;
      case 'gradientUnits':
        return gradientUnits;
      case 'type':
        return type;
      case 'coords':
        return coords;
      case 'colorStops':
        return colorStops;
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
      case 'offsetX':
        offsetX = toDouble(value);
        break;
      case 'offsetY':
        offsetY = toDouble(value);
        break;
      case 'gradientTransform':
        gradientTransform = toDoubleListOrNull(value);
        break;
      case 'gradientUnits':
        gradientUnits = value as String;
        break;
      case 'type':
        type = value as String;
        break;
      case 'coords':
        coords = Map<String, dynamic>.from(value as Map);
        break;
      case 'colorStops':
        colorStops = (value as List)
            .map((s) => s is ColorStop ? s : ColorStop.from(s as Object))
            .toList();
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
      case 'offsetX':
      case 'offsetY':
      case 'gradientUnits':
      case 'type':
      case 'coords':
      case 'colorStops':
      case 'id':
        return true;
      case 'gradientTransform':
        return gradientTransform != null;
      case 'excludeFromExport':
        return excludeFromExport != null;
      default:
        return super.hasProperty(key);
    }
  }

  /// Adds another colorStop
  /// @param {Record<string, string>} colorStop Object with offset and color
  /// @return {Gradient} thisArg
  Gradient addColorStop(Map<String, String> colorStops) {
    for (final position in colorStops.keys) {
      this.colorStops.add(ColorStop(
            offset: parseFloat(position),
            color: colorStops[position]!,
          ));
    }
    return this;
  }

  /// Returns object representation of a gradient
  /// @param {string[]} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {object}
  Map<String, dynamic> toObject([List<String> propertiesToInclude = const []]) {
    return {
      // TS: `pick(this, propertiesToInclude)`
      for (final key in propertiesToInclude)
        if (hasProperty(key)) key: getProperty(key),
      'type': type,
      'coords': {...coords},
      'colorStops': colorStops.map((colorStop) => colorStop.toMap()).toList(),
      'offsetX': offsetX,
      'offsetY': offsetY,
      'gradientUnits': gradientUnits,
      // TS: `undefined` when missing (omitted by JSON.stringify)
      if (gradientTransform != null)
        'gradientTransform': [...gradientTransform!],
    };
  }

  /* _TO_SVG_START_ */
  /// Returns SVG representation of an gradient
  /// @param {FabricObject} object Object to create a gradient for
  /// @return {String} SVG representation of an gradient (linear/radial)
  String toSVG(FabricObject object, {String? additionalTransform}) {
    final preTransform = additionalTransform;
    final markup = <Object>[];
    final TMat2D transform = gradientTransform != null
        ? List<double>.of(gradientTransform!)
        : List<double>.of(iMatrix);
    final gradientUnits =
        this.gradientUnits == 'pixels' ? 'userSpaceOnUse' : 'objectBoundingBox';
    // colorStops must be sorted ascending, and guarded against deep mutations
    final colorStops = _stableSort(
        this.colorStops.map((colorStop) => colorStop.clone()).toList(),
        (a, b) => a.offset.compareTo(b.offset));

    var offsetX = -this.offsetX, offsetY = -this.offsetY;
    if (gradientUnits == 'objectBoundingBox') {
      offsetX /= object.width;
      offsetY /= object.height;
    } else {
      offsetX += object.width / 2;
      offsetY += object.height / 2;
    }
    // todo what about polygon/polyline?
    if (isPath(object) && this.gradientUnits != 'percentage') {
      final pathOffset = (object as Path).pathOffset;
      offsetX -= pathOffset.x;
      offsetY -= pathOffset.y;
    }
    transform[4] -= offsetX;
    transform[5] -= offsetY;

    final commonAttributes = [
      'id="SVGID_${escapeXml(jsToString(id))}"',
      'gradientUnits="$gradientUnits"',
      'gradientTransform="${preTransform != null && preTransform.isNotEmpty ? '$preTransform ' : ''}${matrixToSVG(transform)}"',
      '',
    ].join(' ');

    double sanitizeCoord(Object? value) => parseFloat(jsToString(value));

    if (type == 'linear') {
      final sx1 = sanitizeCoord(coords['x1']);
      final sy1 = sanitizeCoord(coords['y1']);
      final sx2 = sanitizeCoord(coords['x2']);
      final sy2 = sanitizeCoord(coords['y2']);
      markup.addAll([
        '<linearGradient ',
        commonAttributes,
        ' x1="',
        sx1,
        '" y1="',
        sy1,
        '" x2="',
        sx2,
        '" y2="',
        sy2,
        '">\n',
      ]);
    } else if (type == 'radial') {
      final sx1 = sanitizeCoord(coords['x1']);
      final sy1 = sanitizeCoord(coords['y1']);
      final sx2 = sanitizeCoord(coords['x2']);
      final sy2 = sanitizeCoord(coords['y2']);
      final sr1 = sanitizeCoord(coords['r1']);
      final sr2 = sanitizeCoord(coords['r2']);
      final needsSwap = sr1 > sr2;
      // svg radial gradient has just 1 radius. the biggest.
      markup.addAll([
        '<radialGradient ',
        commonAttributes,
        ' cx="',
        needsSwap ? sx1 : sx2,
        '" cy="',
        needsSwap ? sy1 : sy2,
        '" r="',
        needsSwap ? sr1 : sr2,
        '" fx="',
        needsSwap ? sx2 : sx1,
        '" fy="',
        needsSwap ? sy2 : sy1,
        '">\n',
      ]);
      if (needsSwap) {
        // svg goes from internal to external radius. if radius are inverted, swap color stops.
        final reversed = colorStops.reversed.toList(); //  mutates array
        colorStops
          ..clear()
          ..addAll(reversed);
        for (final colorStop in colorStops) {
          colorStop.offset = 1 - colorStop.offset;
        }
      }
      final minRadius = sr1 < sr2 ? sr1 : sr2;
      if (minRadius > 0) {
        // i have to shift all colorStops and add new one in 0.
        final maxRadius = sr1 > sr2 ? sr1 : sr2,
            percentageShift = minRadius / maxRadius;
        for (final colorStop in colorStops) {
          colorStop.offset += percentageShift * (1 - colorStop.offset);
        }
      }
    }
    for (final colorStop in colorStops) {
      final color = colorStop.color, offset = colorStop.offset;
      final rawColor = color;
      // `escapeXml` protects the SVG attribute, but the value is also embedded in
      // a CSS declaration, so reject tokens that can break either context.
      final serializedColor =
          isSafeSvgStyleValue(rawColor) ? rawColor : Color(rawColor).toRgba();
      markup.add(
        '<stop offset="${jsNumToString(offset * 100)}%" style="stop-color:${escapeXml(serializedColor)};"/>\n',
      );
    }

    markup.addAll([
      type == 'linear' ? '</linearGradient>' : '</radialGradient>',
      '\n',
    ]);

    return markup.map(jsToString).join('');
  }
  /* _TO_SVG_END_ */

  /// Returns an instance of CanvasGradient
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @return {CanvasGradient}
  web.CanvasGradient toLive(web.CanvasRenderingContext2D ctx) {
    final x1 = toDouble(coords['x1'], double.nan),
        y1 = toDouble(coords['y1'], double.nan),
        x2 = toDouble(coords['x2'], double.nan),
        y2 = toDouble(coords['y2'], double.nan),
        r1 = toDouble(coords['r1'], double.nan),
        r2 = toDouble(coords['r2'], double.nan);
    final gradient = type == 'linear'
        ? ctx.createLinearGradient(x1, y1, x2, y2)
        : ctx.createRadialGradient(x1, y1, r1, x2, y2, r2);

    for (final colorStop in colorStops) {
      gradient.addColorStop(colorStop.offset, colorStop.color);
    }

    return gradient;
  }

  /// [options] is accepted for registry compatibility (`FromObjectFn`) and
  /// ignored, like in TS.
  ///
  /// PORT NOTE: reassignable like the TS static (the data-updaters extension
  /// wraps it). Default: [$defaultFromObject]. The class registry keeps the
  /// value read at registration: whoever reassigns it must also update the
  /// registry entries (TS registers the class itself).
  static Future<Gradient> Function(
    Map<String, dynamic> options, [
    Map<String, dynamic>? _,
  ]) fromObject = $defaultFromObject;

  /// Default implementation of [fromObject].
  static Future<Gradient> $defaultFromObject(
    Map<String, dynamic> options, [
    Map<String, dynamic>? _,
  ]) async {
    final colorStops = options['colorStops'] as List?;
    final gradientTransform = options['gradientTransform'] as List?;
    return Gradient({
      ...options,
      'colorStops': colorStops
          ?.map((colorStop) => ColorStop.from(colorStop as Object))
          .toList(),
      'gradientTransform': gradientTransform != null
          ? toDoubleList(gradientTransform).toList()
          : null,
    });
  }

  /* _FROM_SVG_START_ */
  /// Returns Gradient instance from an SVG element
  /// @param {SVGGradientElement} el SVG gradient element
  /// @param {FabricObject} instance
  /// @param {String} opacity A fill-opacity or stroke-opacity attribute to multiply to each stop's opacity.
  /// @param {SVGOptions} svgOptions an object containing the size of the SVG in order to parse correctly gradients
  /// that uses gradientUnits as 'userSpaceOnUse' and percentages.
  /// @return {Gradient} Gradient instance
  /// @see http://www.w3.org/TR/SVG/pservers.html#LinearGradientElement
  /// @see http://www.w3.org/TR/SVG/pservers.html#RadialGradientElement
  ///
  ///  @example
  ///
  ///  <linearGradient id="linearGrad1">
  ///    <stop offset="0%" stop-color="white"/>
  ///    <stop offset="100%" stop-color="black"/>
  ///  </linearGradient>
  ///
  ///  OR
  ///
  ///  <linearGradient id="linearGrad2">
  ///    <stop offset="0" style="stop-color:rgb(255,255,255)"/>
  ///    <stop offset="1" style="stop-color:rgb(0,0,0)"/>
  ///  </linearGradient>
  ///
  ///  OR
  ///
  ///  <radialGradient id="radialGrad1">
  ///    <stop offset="0%" stop-color="white" stop-opacity="1" />
  ///    <stop offset="50%" stop-color="black" stop-opacity="0.5" />
  ///    <stop offset="100%" stop-color="white" stop-opacity="1" />
  ///  </radialGradient>
  ///
  ///  OR
  ///
  ///  <radialGradient id="radialGrad2">
  ///    <stop offset="0" stop-color="rgb(255,255,255)" />
  ///    <stop offset="0.5" stop-color="rgb(0,0,0)" />
  ///    <stop offset="1" stop-color="rgb(255,255,255)" />
  ///  </radialGradient>
  ///
  static Gradient fromElement(
    web.Element el,
    FabricObject instance,
    SVGOptions svgOptions,
  ) {
    final gradientUnits = parseGradientUnits(el);
    final center = instance.$findCenterFromElement();
    final id = el.getAttribute('id');
    Object? orOption(String a, String b) =>
        jsTruthy(svgOptions[a]) ? svgOptions[a] : svgOptions[b];
    return Gradient({
      'id': id != null && id.isNotEmpty ? id : null,
      'type': parseType(el),
      'coords': parseCoords(
        el,
        TSize(
          width: toDouble(orOption('viewBoxWidth', 'width'), double.nan),
          height: toDouble(orOption('viewBoxHeight', 'height'), double.nan),
        ),
      ),
      'colorStops': parseColorStops(el, svgOptions['opacity']),
      'gradientUnits': gradientUnits,
      'gradientTransform': parseTransformAttribute(
        el.getAttribute('gradientTransform') ?? '',
      ),
      ...(gradientUnits == 'pixels'
          ? {
              'offsetX': instance.width / 2 - center.x,
              'offsetY': instance.height / 2 - center.y,
            }
          : {
              'offsetX': 0,
              'offsetY': 0,
            }),
    });
  }
  /* _FROM_SVG_END_ */
}

/// JS `Array.prototype.sort` is stable, Dart's `List.sort` is not guaranteed
/// to be: sort with the original index as tie breaker.
List<T> _stableSort<T>(List<T> list, int Function(T a, T b) compare) {
  final indexed = List.generate(list.length, (i) => MapEntry(i, list[i]));
  indexed.sort((a, b) {
    final r = compare(a.value, b.value);
    return r != 0 ? r : a.key.compareTo(b.key);
  });
  return indexed.map((e) => e.value).toList();
}
