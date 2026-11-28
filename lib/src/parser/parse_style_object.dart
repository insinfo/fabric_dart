// Port of fabric.js `src/parser/parseStyleObject.ts`.

/// Takes a style object and parses it in one that has only defined values
/// and lowercases properties
/// @param style
/// @param oStyle
void parseStyleObject(
  Map<String, dynamic> style,
  Map<String, dynamic> oStyle,
) {
  style.forEach((prop, value) {
    if (value == null) {
      return;
    }
    oStyle[prop.toLowerCase()] = value;
  });
}
