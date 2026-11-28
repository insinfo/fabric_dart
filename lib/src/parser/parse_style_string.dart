// Port of fabric.js `src/parser/parseStyleString.ts`.

/// Takes a style string and parses it in one that has only defined values
/// and lowercases properties
/// @param style
/// @param oStyle
void parseStyleString(String style, Map<String, dynamic> oStyle) {
  style.replaceFirst(RegExp(r';\s*$'), '').split(';').forEach((chunk) {
    final parts = chunk.split(':');
    // skip empty or blank declarations, e.g. `fill:red; ;` or `style=" "`
    if (parts.length < 2) return;
    final attr = parts[0];
    final value = parts[1];
    oStyle[attr.trim().toLowerCase()] = value.trim();
  });
}
