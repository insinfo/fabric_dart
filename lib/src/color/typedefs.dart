// Port of fabric.js `src/color/typedefs.ts`.

/// RGB format: `[red, green, blue]`
typedef TRGBColorSource = List<double>;

/// RGBA format: `[red, green, blue, alpha]`
typedef TRGBAColorSource = List<double>;

/// TS: `string | TRGBColorSource | TRGBAColorSource | Color`
/// (Dart: `String`, `List<num>` or `Color`).
typedef TColorArg = Object;
