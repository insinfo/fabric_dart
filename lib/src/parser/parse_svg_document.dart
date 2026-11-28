// Port of fabric.js `src/parser/parseSVGDocument.ts`.

import 'package:web/web.dart' as web;

import '../util/internals/console.dart';
import 'apply_viewbox_transform.dart';
import 'constants.dart' show svgValidTagNamesRegEx;
import 'elements_parser.dart';
import 'get_tag_name.dart';
import 'has_invalid_ancestor.dart';
import 'parse_use_directives.dart';
import 'typedefs.dart';

bool _isValidSvgTag(web.Element el) =>
    svgValidTagNamesRegEx.hasMatch(getTagName(el));

SVGParsingOutput createEmptyResponse() => SVGParsingOutput(
      objects: [],
      elements: [],
      options: {},
      allElements: [],
    );

List<web.Element> _collectionToList(web.HTMLCollection collection) => [
      for (var i = 0; i < collection.length; i++) collection.item(i)!,
    ];

/// Parses an SVG document, converts it to an array of corresponding fabric.* instances and passes them to a callback
/// @param {HTMLElement} doc SVG document to parse
/// @param {TSvgParsedCallback} callback Invoked when the parsing is done, with null if parsing wasn't possible with the list of svg nodes.
/// @param {TSvgReviverCallback} [reviver] Extra callback for further parsing of SVG elements, called after each fabric object has been created.
/// Takes as input the original svg element and the generated `FabricObject` as arguments. Used to inspect extra properties not parsed by fabric,
/// or extra custom manipulation
/// @param {Object} [options] Object containing options for parsing
/// @param {String} [options.crossOrigin] crossOrigin setting to use for external resources
/// @param {AbortSignal} [options.signal] handle aborting, see https://developer.mozilla.org/en-US/docs/Web/API/AbortController/signal
/// @return {SVGParsingOutput}
/// SVGParsingOutput also receives `allElements` array as the last argument. This is the full list of svg nodes available in the document.
/// You may want to use it if you are trying to regroup the objects as they were originally grouped in the SVG. ( This was the reason why it was added )
///
/// [options] is the TS `LoadImageOptions` (`{ crossOrigin, signal }`) as a Map.
Future<SVGParsingOutput> parseSVGDocument(
  web.Document doc, [
  TSvgReviverCallback? reviver,
  Map<String, dynamic>? options,
]) async {
  final crossOrigin = options?['crossOrigin'];
  final signal = options?['signal'] as web.AbortSignal?;
  if (signal != null && signal.aborted) {
    log('log', SignalAbortedError('parseSVGDocument'));
    // this is an unhappy path, we dont care about speed
    return createEmptyResponse();
  }
  final documentElement = doc.documentElement!;
  parseUseDirectives(doc);

  final descendants =
      _collectionToList(documentElement.getElementsByTagName('*'));
  final parsedOptions = <String, dynamic>{
    ...applyViewboxTransform(documentElement),
    'crossOrigin': crossOrigin,
    'signal': signal,
  };
  final elements = descendants.where((el) {
    applyViewboxTransform(el);
    return _isValidSvgTag(el) &&
        !hasInvalidAncestor(
            el); // http://www.w3.org/TR/SVG/struct.html#DefsElement
  }).toList();
  if (elements.isEmpty) {
    return createEmptyResponse()
      ..options = parsedOptions
      ..allElements = descendants;
  }
  final localClipPaths = <String, List<web.Element>>{};
  descendants.where((el) => getTagName(el) == 'clipPath').forEach((el) {
    el.setAttribute('originalTransform', el.getAttribute('transform') ?? '');
    final id = el.getAttribute('id')!;
    localClipPaths[id] = _collectionToList(el.getElementsByTagName('*'))
        .where((el) => _isValidSvgTag(el))
        .toList();
  });

  // Precedence of rules:   style > class > attribute
  final elementParser = ElementsParser(
    elements,
    parsedOptions,
    reviver,
    doc,
    localClipPaths,
  );

  final instances = await elementParser.parse();

  return SVGParsingOutput(
    objects: instances,
    elements: elements,
    options: parsedOptions,
    allElements: descendants,
  );
}
