// Port of fabric.js `src/parser/elements_parser.ts`.

import 'package:web/web.dart' as web;

import '../class_registry.dart';
import '../constants.dart' show CENTER, FILL, STROKE;
import '../gradient/gradient.dart';
import '../point.dart';
import '../shapes/group.dart';
import '../shapes/image.dart';
import '../shapes/object/fabric_object.dart';
import '../util/misc/matrix.dart'
    show invertTransform, multiplyTransformMatrices, qrDecompose;
import '../util/transform_matrix_removal.dart';
import 'get_css_rules.dart';
import 'get_gradient_defs.dart';
import 'get_tag_name.dart';
import 'js_compat.dart';
import 'parse_transform_attribute.dart';
import 'typedefs.dart';

FabricClassEntry? _findTag(web.Element el) =>
    classRegistry.getSVGClass(getTagName(el).toLowerCase());

/// Result of [ElementsParser.extractPropertyDefinition].
/// TS: `{ def: ..., id: string }`.
class _PropertyDefinition<T> {
  _PropertyDefinition(this.def, this.id);
  final T def;
  final String id;
}

/// PORT NOTE: during SVG parsing `clipPath` (and `fill`/`stroke`) may still be
/// the raw `url(#id)` string produced by `parseAttributes` (TS type
/// `NotParsedFabricObject`). Those values are therefore read and written via
/// the dynamic property system (`getProperty`/`setProperty`), never through
/// the typed `FabricObject.clipPath` field, until they are resolved.
/// Contract expected from `BaseFabricObject.setProperty/getProperty`: a
/// `String` written to `clipPath` is kept (e.g. in `extraProperties`) and
/// returned by `getProperty('clipPath')` while the typed field stays `null`.
class ElementsParser {
  late List<web.Element> elements;

  /// TS: `LoadImageOptions & ParsedViewboxTransform`
  late Map<String, dynamic> options;
  TSvgReviverCallback? reviver;
  late RegExp regexUrl;
  late web.Document doc;
  late Map<String, List<web.Element>> clipPaths;
  late Map<String, web.Element> gradientDefs;
  late CSSRules cssRules;

  ElementsParser(
    List<web.Element> elements,
    Map<String, dynamic> options,
    TSvgReviverCallback? reviver,
    web.Document doc,
    Map<String, List<web.Element>> clipPaths,
  ) {
    this.elements = elements;
    this.options = options;
    this.reviver = reviver;
    regexUrl = RegExp(r'''^url\(['"]?#([^'"]+)['"]?\)''');
    this.doc = doc;
    this.clipPaths = clipPaths;
    gradientDefs = getGradientDefs(doc);
    cssRules = getCSSRules(doc);
  }

  Future<List<FabricObject?>> parse() {
    return Future.wait(
      elements.map((element) => createObject(element)),
    );
  }

  Future<FabricObject?> createObject(web.Element el) async {
    final klass = _findTag(el);
    if (klass != null) {
      final obj = await klass.fromElement!(
        el,
        options,
        cssRules,
      ) as FabricObject;
      resolveGradient(obj, el, FILL);
      resolveGradient(obj, el, STROKE);
      if (obj is FabricImage && obj.$originalElement != null) {
        removeTransformMatrixForSvgParsing(
          obj,
          obj.parsePreserveAspectRatioAttribute(),
        );
      } else {
        removeTransformMatrixForSvgParsing(obj);
      }
      await resolveClipPath(obj, el);
      reviver?.call(el, obj);
      return obj;
    }
    return null;
  }

  /// TS overloads: storage is `Record<string, SVGGradientElement>` for
  /// `fill`/`stroke` and `Record<string, Element[]>` for `clipPath`.
  _PropertyDefinition<T>? extractPropertyDefinition<T>(
    FabricObject obj,
    String property,
    Map<String, T> storage,
  ) {
    final value = obj.getProperty(property);
    if (value is! String) {
      return null;
    }
    final regex = regexUrl;
    final match = regex.firstMatch(value);
    if (match == null) {
      return null;
    }
    // we passed the regex test, so we know is not null;
    final id = match.group(1)!;
    // @todo fix this
    final def = storage[id];
    return def != null ? _PropertyDefinition<T>(def, id) : null;
  }

  void resolveGradient(FabricObject obj, web.Element el, String property) {
    final gradientDefinition = extractPropertyDefinition<web.Element>(
      obj,
      property,
      gradientDefs,
    );
    if (gradientDefinition != null) {
      final opacityAttr = el.getAttribute('$property-opacity');
      final gradient = Gradient.fromElement(gradientDefinition.def, obj, {
        ...options,
        'opacity': opacityAttr,
      });
      obj.set(property, gradient);
    }
  }

  // TODO: resolveClipPath could be run once per clippath with minor work per object.
  // is a refactor that i m not sure is worth on this code
  Future<void> resolveClipPath(
    FabricObject obj,
    web.Element usingElement, [
    web.Element? exactOwner,
    Set<String>? processedClipPaths,
  ]) async {
    processedClipPaths ??= <String>{};
    // clipPath already resolved to a FabricObject — nothing to do
    final objClipPath = obj.getProperty('clipPath');
    if (objClipPath is! String) {
      return;
    }
    final clipPathDefinition = extractPropertyDefinition<List<web.Element>>(
      obj,
      'clipPath',
      clipPaths,
    );
    if (clipPathDefinition != null &&
        !processedClipPaths.contains(clipPathDefinition.id)) {
      final clipPathElements = clipPathDefinition.def;
      final objTransformInv = invertTransform(obj.calcTransformMatrix());
      final clipPathTag = clipPathElements[0].parentElement!;
      var clipPathOwner = usingElement;
      while (exactOwner == null &&
          clipPathOwner.parentElement != null &&
          clipPathOwner.getAttribute('clip-path') != objClipPath) {
        clipPathOwner = clipPathOwner.parentElement!;
      }
      // move the clipPath tag as sibling to the real element that is using it
      clipPathOwner.parentElement!.appendChild(clipPathTag);

      // this multiplication order could be opposite.
      // but i don't have an svg to test it
      // at the first SVG that has a transform on both places and is misplaced
      // try to invert this multiplication order
      final finalTransform = parseTransformAttribute(
        '${clipPathOwner.getAttribute('transform') ?? ''} ${clipPathTag.getAttribute('originalTransform') ?? ''}',
      );

      clipPathTag.setAttribute(
        'transform',
        'matrix(${finalTransform.map(jsNumToString).join(',')})',
      );

      final updatedProcessedClipPaths = Set<String>.of(processedClipPaths);
      updatedProcessedClipPaths.add(clipPathDefinition.id);

      final container = await Future.wait(
        clipPathElements.map((clipPathElement) async {
          final enlivedClippath = await _findTag(clipPathElement)!
              .fromElement!(clipPathElement, options, cssRules) as FabricObject;
          removeTransformMatrixForSvgParsing(enlivedClippath);
          // TS: `enlivedClippath.fillRule = enlivedClippath.clipRule!;`
          // PORT NOTE: when `clipRule` is missing TS assigns `undefined`,
          // which the canvas treats as the default fill rule (`nonzero`).
          enlivedClippath.setProperty(
            'fillRule',
            enlivedClippath.getProperty('clipRule') ?? 'nonzero',
          );
          // TS: `delete enlivedClippath.clipRule;`
          enlivedClippath.extraProperties.remove('clipRule');

          // Resolve clipPath on elements inside the clipPath definition
          // This prevents nested elements from having unresolved clipPath strings
          await resolveClipPath(
            enlivedClippath,
            clipPathElement,
            null,
            updatedProcessedClipPaths,
          );

          return enlivedClippath;
        }),
      );
      final FabricObject clipPath =
          container.length == 1 ? container[0] : Group(container);
      final gTransform = multiplyTransformMatrices(
        objTransformInv,
        clipPath.calcTransformMatrix(),
      );
      // When the same clipPath id is referenced by an outer ancestor too
      // (e.g. <g clip-path="#m"><g clip-path="#m" transform="..."></g></g>),
      // it must be applied as a chained clipPath on the materialized group so
      // the two coord contexts both contribute to the final clip region.
      var outerClipPathOwner = clipPathOwner.parentElement;
      while (outerClipPathOwner != null &&
          outerClipPathOwner.getAttribute('clip-path') != objClipPath) {
        outerClipPathOwner = outerClipPathOwner.parentElement;
      }
      if (outerClipPathOwner != null &&
          clipPath.getProperty('clipPath') == null) {
        clipPath.setProperty('clipPath', objClipPath);
      }
      if (clipPath.getProperty('clipPath') != null) {
        await resolveClipPath(
          clipPath,
          outerClipPathOwner ?? clipPathOwner,
          outerClipPathOwner ??
              ((clipPathTag.getAttribute('clip-path') ?? '').isNotEmpty
                  ? clipPathOwner
                  : null),
          outerClipPathOwner != null
              ? processedClipPaths
              : updatedProcessedClipPaths,
        );
      }
      final d = qrDecompose(gTransform);
      clipPath.set({
        'flipX': false,
        'flipY': false,
      });
      clipPath.set({
        'scaleX': d.scaleX,
        'scaleY': d.scaleY,
        'angle': d.angle,
        'skewX': d.skewX,
        'skewY': 0.0,
      });
      clipPath.setPositionByOrigin(
        Point(d.translateX, d.translateY),
        CENTER,
        CENTER,
      );
      // drop the unresolved `url(#id)` string (see class PORT NOTE)
      obj.extraProperties.remove('clipPath');
      obj.setProperty('clipPath', clipPath);
    } else {
      // if clip-path does not resolve to any element, delete the property.
      obj.setProperty('clipPath', null);
      obj.extraProperties.remove('clipPath');
      return;
    }
  }
}
