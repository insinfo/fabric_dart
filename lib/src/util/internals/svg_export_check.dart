// Port of fabric.js `src/util/internals/svgExportCheck.ts`.

import 'js_compat.dart';

final RegExp _unsafeSvgStyleValueRegex = RegExp(
  r'[\u0000-\u001F\u007F;<>\\]|\/\*|\*\/|url\s*\(|expression\s*\(|(?:java|vb)script\s*:|data\s*:|@import\b',
  caseSensitive: false,
  unicode: true,
);

bool isSafeSvgStyleValue(Object? value) =>
    value is String &&
    value.trim().isNotEmpty &&
    !_unsafeSvgStyleValueRegex.hasMatch(value);

String getSafeSvgStyleNumber(Object? value, [String fallback = '']) {
  final numeric = jsNumber(value);
  return numeric.isFinite ? jsNumToString(numeric) : fallback;
}

String getSafeSvgStyleToken(Object? value, [String fallback = '']) =>
    value is String && isSafeSvgStyleValue(value) ? value : fallback;
