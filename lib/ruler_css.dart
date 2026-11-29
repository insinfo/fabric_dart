/// Opt-in stylesheet of the ruler.js 1.0.1 port (ruler.css). Only this library
/// references the CSS string, so it is tree-shaken away from applications that
/// do not import it.
///
/// ```dart
/// import 'package:fabric_dart/ruler_css.dart';
///
/// injectRulerCss(); // once; idempotent
/// ```
library;

export 'src/ruler/ruler_css.dart';
