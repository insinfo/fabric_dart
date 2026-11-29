// Port of fabric.js `src/util/lang_string.ts`.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import '../env/index.dart';
import 'internals/js_compat.dart';

/// Capitalizes a string
/// @param {String} string String to capitalize
/// @param {Boolean} [firstLetterOnly] If true only first letter is capitalized
/// and other letters stay untouched, if false first letter is capitalized
/// and other letters are converted to lowercase.
/// @return {String} Capitalized version of a string
String capitalize(String string, [bool firstLetterOnly = false]) {
  if (string.isEmpty) return '';
  return '${string[0].toUpperCase()}${firstLetterOnly ? string.substring(1) : string.substring(1).toLowerCase()}';
}

/// Escapes XML in a string
/// @param {String} string String to escape
/// @return {String} Escaped version of a string
///
/// [stringOrNumber] is a `String` or a `num` (numbers are printed like JS).
String escapeXml(Object stringOrNumber) =>
    (stringOrNumber is num ? jsNumToString(stringOrNumber) : '$stringOrNumber')
        .replaceAll('&', '&amp;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');

/// `Intl.Segmenter` instance (`false` in TS when unavailable).
JSObject? _segmenter;
bool _segmenterChecked = false;

JSObject? _getSegmenter() {
  if (!_segmenterChecked) {
    _segmenterChecked = true;
    final window = getFabricWindow() as JSObject;
    if (window.has('Intl')) {
      final intl = window['Intl'] as JSObject;
      if (intl.has('Segmenter')) {
        final ctor = intl['Segmenter'] as JSFunction;
        final options = JSObject()..['granularity'] = 'grapheme'.toJS;
        _segmenter = ctor.callAsConstructor<JSObject>(null, options);
      }
    }
  }
  return _segmenter;
}

/// Divide a string in the user perceived single units
/// @param {String} textstring String to escape
/// @return {Array} array containing the graphemes
List<String> graphemeSplit(String textstring) {
  final segmenter = _getSegmenter();
  if (segmenter != null) {
    // PORT NOTE (perf): Latin-1 only strings are split without the
    // segmenter. In U+0000..U+00FF every code unit is its own extended
    // grapheme cluster except CR LF (UAX #29 GB3), so the result is the same.
    final latin1 = _latin1GraphemeSplit(textstring);
    if (latin1 != null) return latin1;
    final segments =
        segmenter.callMethod<JSObject>('segment'.toJS, textstring.toJS);
    final array = (globalContext['Array'] as JSObject)
        .callMethod<JSArray<JSObject>>('from'.toJS, segments);
    return array.toDart.map((s) => (s['segment'] as JSString).toDart).toList();
  }

  //Fallback
  return _graphemeSplitImpl(textstring);
}

/// Grapheme split of a string made only of U+0000..U+00FF code units
/// (`null` when another code unit is found).
List<String>? _latin1GraphemeSplit(String textstring) {
  final length = textstring.length;
  final graphemes = <String>[];
  for (var i = 0; i < length; i++) {
    final code = textstring.codeUnitAt(i);
    if (code > 0xff) return null;
    if (code == 0x0d &&
        i + 1 < length &&
        textstring.codeUnitAt(i + 1) == 0x0a) {
      graphemes.add('\r\n');
      i++;
    } else {
      graphemes.add(textstring[i]);
    }
  }
  return graphemes;
}

List<String> _graphemeSplitImpl(String textstring) {
  final graphemes = <String>[];
  for (var i = 0; i < textstring.length; i++) {
    final chr = _getWholeChar(textstring, i);
    if (chr == null) {
      continue;
    }
    graphemes.add(chr);
  }
  return graphemes;
}

// taken from mdn in the charAt doc page.
// Returns `null` where TS returns `false`.
String? _getWholeChar(String str, int i) {
  if (i >= str.length) {
    return ''; // Position not found
  }
  final code = str.codeUnitAt(i);
  if (code < 0xd800 || code > 0xdfff) {
    return str[i];
  }

  // High surrogate (could change last hex to 0xDB7F to treat high private
  // surrogates as single characters)
  if (0xd800 <= code && code <= 0xdbff) {
    if (str.length <= i + 1) {
      throw 'High surrogate without following low surrogate';
    }
    final next = str.codeUnitAt(i + 1);
    if (0xdc00 > next || next > 0xdfff) {
      throw 'High surrogate without following low surrogate';
    }
    return str[i] + str[i + 1];
  }
  // Low surrogate (0xDC00 <= code && code <= 0xDFFF)
  if (i == 0) {
    throw 'Low surrogate without preceding high surrogate';
  }
  final prev = str.codeUnitAt(i - 1);

  // (could change last hex to 0xDB7F to treat high private
  // surrogates as single characters)
  if (0xd800 > prev || prev > 0xdbff) {
    throw 'Low surrogate without preceding high surrogate';
  }
  // We can pass over low surrogates now as the second component
  // in a pair which we have already processed
  return null;
}
