// Port of fabric.js `src/shapes/Object/FabricObjectSVGExportMixin.ts`.
//
// PORT NOTE: `applyMixins(FabricObject, [FabricObjectSVGExportMixin])` becomes
// `mixin FabricObjectSVGExportMixin on InteractiveFabricObject`
// (see PORTING_GUIDE §9). The options of `_createBaseSVGMarkup` /
// `_createBaseClipPathSVGMarkup` are named parameters.

import '../../constants.dart';
import '../../gradient/gradient.dart';
import '../../pattern/pattern.dart';
import '../../typedefs.dart';
import '../../util/internals/js_compat.dart' show jsNumToString;
import '../../util/internals/svg_export_check.dart';
import '../../util/internals/uid.dart';
import '../../util/lang_string.dart';
import '../../util/misc/svg_export.dart';
import '../../util/misc/svg_parsing.dart';
import 'fabric_object.dart';
import 'interactive_object.dart';

mixin FabricObjectSVGExportMixin on InteractiveFabricObject {
  /// When an object is being exported as SVG as a clippath, a reference inside the SVG is needed.
  /// This reference is a UID in the fabric namespace and is temporary stored here.
  /// @type {String}
  String? clipPathId;

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'clipPathId':
        return clipPathId;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'clipPathId':
        clipPathId = value?.toString();
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  bool hasProperty(String key) =>
      key == 'clipPathId' || super.hasProperty(key);

  /// Returns styles-string for svg-export
  /// @param {Boolean} skipShadow a boolean to skip shadow filter output
  /// @return {String}
  String getSvgStyles([bool skipShadow = false]) {
    final strokeDashArray = this.strokeDashArray;
    final fillRule = getSafeSvgStyleToken(this.fillRule),
        strokeWidth = getSafeSvgStyleNumber(this.strokeWidth),
        strokeDashArrayStr = strokeDashArray == null
            ? NONE
            : strokeDashArray.every((value) => value.isFinite)
                ? strokeDashArray.map(jsNumToString).join(' ')
                : '',
        strokeDashOffset = getSafeSvgStyleNumber(this.strokeDashOffset),
        strokeLineCap = getSafeSvgStyleToken(this.strokeLineCap),
        strokeLineJoin = getSafeSvgStyleToken(this.strokeLineJoin),
        strokeMiterLimit = getSafeSvgStyleNumber(this.strokeMiterLimit),
        opacity = getSafeSvgStyleNumber(this.opacity),
        visibility = visible ? '' : ' visibility: hidden;',
        filter = skipShadow ? '' : getSvgFilter(),
        fill = colorPropToSVG(FILL, this.fill),
        stroke = colorPropToSVG(STROKE, this.stroke);

    return <String>[
      stroke,
      strokeWidth.isNotEmpty ? 'stroke-width: $strokeWidth; ' : '',
      strokeDashArrayStr.isNotEmpty
          ? 'stroke-dasharray: $strokeDashArrayStr; '
          : '',
      strokeLineCap.isNotEmpty ? 'stroke-linecap: $strokeLineCap; ' : '',
      strokeDashOffset.isNotEmpty
          ? 'stroke-dashoffset: $strokeDashOffset; '
          : '',
      strokeLineJoin.isNotEmpty ? 'stroke-linejoin: $strokeLineJoin; ' : '',
      strokeMiterLimit.isNotEmpty
          ? 'stroke-miterlimit: $strokeMiterLimit; '
          : '',
      fill,
      fillRule.isNotEmpty ? 'fill-rule: $fillRule; ' : '',
      opacity.isNotEmpty ? 'opacity: $opacity;' : '',
      filter,
      visibility,
    ].map((v) => escapeXml(v)).join('');
  }

  /// Returns filter for svg shadow
  /// @return {String}
  String getSvgFilter() {
    return shadow != null
        ? 'filter: url(#SVGID_${escapeXml(shadow!.id)});'
        : '';
  }

  /// Returns id attribute for svg output
  /// @return {String}
  String getSvgCommons() {
    final id = getProperty('id');
    final clipPath = this.clipPath;
    return <String>[
      _truthy(id) ? 'id="${escapeXml(_jsString(id))}" ' : '',
      clipPath != null
          ? 'clip-path="url(#${escapeXml(clipPath.clipPathId ?? 'undefined')})" '
          : '',
    ].join('');
  }

  /// Returns transform-string for svg-export
  /// @param {Boolean} use the full transform or the single object one.
  /// @return {String}
  String getSvgTransform([bool full = false, String additionalTransform = '']) {
    final transform = full ? calcTransformMatrix() : calcOwnMatrix(),
        svgTransform = 'transform="${matrixToSVG(transform)}';
    return '$svgTransform$additionalTransform" ';
  }

  /// Returns svg representation of an instance
  /// This function is implemented in each subclass
  /// This is just because typescript otherwise cryies all the time
  /// @return {Array} an array of strings with the specific svg representation
  /// of the instance
  List<String> $toSVG([TSVGReviver? reviver]) {
    return <String>[''];
  }

  /// Returns svg representation of an instance
  /// @param {TSVGReviver} [reviver] Method for further parsing of svg representation.
  /// @return {String} svg representation of an instance
  String toSVG([TSVGReviver? reviver]) {
    return $createBaseSVGMarkup($toSVG(reviver), reviver: reviver);
  }

  /// Returns svg clipPath representation of an instance
  /// @param {TSVGReviver} [reviver] Method for further parsing of svg representation.
  /// @return {String} svg representation of an instance
  String toClipPathSVG([TSVGReviver? reviver]) {
    return '\t' +
        $createBaseClipPathSVGMarkup($toSVG(reviver), reviver: reviver);
  }

  /// @private
  String $createBaseClipPathSVGMarkup(
    List<String> objectMarkup, {
    TSVGReviver? reviver,
    String additionalTransform = '',
  }) {
    final commonPieces = <String>[
          getSvgTransform(true, additionalTransform),
          getSvgCommons(),
        ].join(''),
        // insert commons in the markup, style and svgCommons
        index = objectMarkup.indexOf('COMMON_PARTS');
    _setAt(objectMarkup, index, commonPieces);
    return reviver != null
        ? reviver(objectMarkup.join(''))
        : objectMarkup.join('');
  }

  /// @private
  String $createBaseSVGMarkup(
    List<String> objectMarkup, {
    bool noStyle = false,
    TSVGReviver? reviver,
    bool withShadow = false,
    String? additionalTransform,
  }) {
    final styleInfo = noStyle ? '' : 'style="${getSvgStyles()}" ',
        shadowInfo = withShadow ? 'style="${getSvgFilter()}" ' : '',
        clipPath = this.clipPath,
        vectorEffect =
            strokeUniform ? 'vector-effect="non-scaling-stroke" ' : '',
        absoluteClipPath = clipPath != null && clipPath.absolutePositioned,
        stroke = this.stroke,
        fill = this.fill,
        shadow = this.shadow,
        markup = <String>[],
        // insert commons in the markup, style and svgCommons
        index = objectMarkup.indexOf('COMMON_PARTS');
    String? clipPathMarkup;
    if (clipPath != null) {
      clipPath.clipPathId = 'CLIPPATH_${uid()}';
      clipPathMarkup =
          '<clipPath id="${clipPath.clipPathId}" >\n${clipPath.toClipPathSVG(reviver)}</clipPath>\n';
    }
    if (absoluteClipPath) {
      markup.addAll(<String>['<g ', shadowInfo, getSvgCommons(), ' >\n']);
    }
    markup.addAll(<String>[
      '<g ',
      getSvgTransform(false),
      absoluteClipPath ? '' : shadowInfo + getSvgCommons(),
      ' >\n',
    ]);
    final commonPieces = <String>[
      styleInfo,
      vectorEffect,
      noStyle ? '' : addPaintOrder(),
      ' ',
      additionalTransform != null && additionalTransform.isNotEmpty
          ? 'transform="$additionalTransform" '
          : '',
    ].join('');
    _setAt(objectMarkup, index, commonPieces);
    if (fill is Gradient) {
      markup.add(fill.toSVG(this as FabricObject));
    } else if (fill is Pattern) {
      markup.add(fill.toSVG(TSize(width: width, height: height)));
    }
    if (stroke is Gradient) {
      markup.add(stroke.toSVG(this as FabricObject));
    } else if (stroke is Pattern) {
      markup.add(stroke.toSVG(TSize(width: width, height: height)));
    }
    if (shadow != null) {
      markup.add(shadow.toSVG(this as FabricObject));
    }
    if (clipPath != null) {
      markup.add(clipPathMarkup!);
    }
    markup.add(objectMarkup.join(''));
    markup.add('</g>\n');
    if (absoluteClipPath) markup.add('</g>\n');
    return reviver != null ? reviver(markup.join('')) : markup.join('');
  }

  String addPaintOrder() {
    return paintFirst == FILL
        ? ''
        : ' paint-order="${escapeXml(paintFirst)}" ';
  }
}

/// TS `array[index] = value` where `index` may be `-1` (indexOf miss): JS
/// creates a property "-1" that `join` ignores, so it is a no-op here.
void _setAt(List<String> list, int index, String value) {
  if (index >= 0 && index < list.length) {
    list[index] = value;
  }
}

bool _truthy(Object? value) {
  if (value == null || value == false) return false;
  if (value is num) return value != 0 && !value.isNaN;
  if (value is String) return value.isNotEmpty;
  return true;
}

/// JS `String(value)`.
String _jsString(Object? value) =>
    value is num ? jsNumToString(value) : value.toString();
