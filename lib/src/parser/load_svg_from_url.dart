// Port of fabric.js `src/parser/loadSVGFromURL.ts`.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../util/internals/console.dart';
import 'load_svg_from_string.dart';
import 'parse_svg_document.dart' show createEmptyResponse;
import 'typedefs.dart';

/// Takes url corresponding to an SVG document, and parses it into a set of fabric objects.
/// Note that SVG is fetched via fetch API, so it needs to conform to SOP (Same Origin Policy)
/// @param {string} url where the SVG is
/// @param {TSvgParsedCallback} callback Invoked when the parsing is done, with null if parsing wasn't possible with the list of svg nodes.
/// TSvgParsedCallback also receives `allElements` array as the last argument. This is the full list of svg nodes available in the document.
/// You may want to use it if you are trying to regroup the objects as they were originally grouped in the SVG. ( This was the reason why it was added )
/// @param {TSvgReviverCallback} [reviver] Extra callback for further parsing of SVG elements, called after each fabric object has been created.
/// Takes as input the original svg element and the generated `FabricObject` as arguments. Used to inspect extra properties not parsed by fabric,
/// or extra custom manipulation
/// @param {Object} [options] Object containing options for parsing
/// @param {String} [options.crossOrigin] crossOrigin setting to use for external resources
/// @param {AbortSignal} [options.signal] handle aborting, see https://developer.mozilla.org/en-US/docs/Web/API/AbortController/signal
Future<SVGParsingOutput> loadSVGFromURL(
  String url, [
  TSvgReviverCallback? reviver,
  Map<String, dynamic>? options,
]) async {
  options ??= {};
  try {
    final signal = options['signal'] as web.AbortSignal?;
    final init = web.RequestInit();
    if (signal != null) init.signal = signal;
    final response = await web.window
        .fetch(url.replaceFirst(RegExp(r'^\n\s*'), '').trim().toJS, init)
        .toDart;
    if (!response.ok) {
      throw FabricError('HTTP error! status: ${response.status}');
    }
    final svgText = (await response.text().toDart).toDart;
    return await loadSVGFromString(svgText, reviver, options);
  } catch (_) {
    // this is an unhappy path, we dont care about speed
    return createEmptyResponse();
  }
}
