// Port of fabric.js `src/parser/getSvgRegex.ts`.

/// TS: `new RegExp('^(' + arr.join('|') + ')\b', 'i')`
RegExp getSvgRegex(List<String> arr) {
  return RegExp('^(' + arr.join('|') + r')\b', caseSensitive: false);
}
