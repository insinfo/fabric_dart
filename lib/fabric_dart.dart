/// Fabric for Dart — pure-Dart port of Fabric.js (7.5.0-beta.1).
///
/// Mirrors `packages/core/src/index.ts`. The TS namespaces are separate
/// libraries, to be imported with a prefix:
///
/// ```dart
/// import 'package:fabric_dart/fabric_dart.dart';
/// import 'package:fabric_dart/util.dart' as util;
/// import 'package:fabric_dart/filters.dart' as filters;
/// import 'package:fabric_dart/controls_utils.dart' as controlsUtils;
/// ```
library;

export 'src/env/index.dart';
export 'src/cache.dart' show cache;
export 'src/constants.dart' show VERSION, iMatrix;
export 'src/config.dart' show config, Configuration;
export 'src/class_registry.dart';
export 'src/util/animation/animation_registry.dart' show runningAnimations;

export 'src/typedefs.dart';
export 'src/event_type_defs.dart';

export 'src/observable.dart';
export 'src/common_methods.dart';

export 'src/canvas/static_canvas.dart';
export 'src/canvas/static_canvas_options.dart';
export 'src/canvas/canvas.dart';
export 'src/canvas/canvas_options.dart';
export 'src/canvas/dom_managers/canvas_dom_manager.dart';
export 'src/canvas/dom_managers/static_canvas_dom_manager.dart';

export 'src/point.dart';
export 'src/intersection.dart';
export 'src/color/color.dart';
export 'src/color/typedefs.dart';

export 'src/gradient/index.dart';
export 'src/pattern/index.dart';
export 'src/shadow.dart';

export 'src/brushes/base_brush.dart';
export 'src/brushes/typedefs.dart';
export 'src/brushes/pencil_brush.dart';
export 'src/brushes/circle_brush.dart';
export 'src/brushes/spray_brush.dart';
export 'src/brushes/pattern_brush.dart';
export 'src/filters/gl_probes/gl_probe.dart';
export 'src/filters/gl_probes/web_gl_probe.dart';

export 'src/util/path/typedefs.dart';

export 'src/shapes/object/fabric_object.dart';
export 'src/shapes/object/object.dart';
export 'src/shapes/object/interactive_object.dart';
export 'src/shapes/object/types/index.dart';
export 'src/shapes/line.dart';
export 'src/shapes/circle.dart';
export 'src/shapes/triangle.dart';
export 'src/shapes/ellipse.dart';
export 'src/shapes/rect.dart';
export 'src/shapes/path.dart';
export 'src/shapes/polyline.dart';
export 'src/shapes/polygon.dart';
export 'src/shapes/text/text.dart';
export 'src/shapes/i_text/i_text.dart';
export 'src/shapes/textbox.dart';
export 'src/shapes/text/styled_text.dart';
export 'src/shapes/group.dart';
export 'src/layout_manager/index.dart';
export 'src/shapes/active_selection.dart';
export 'src/shapes/image.dart';
export 'src/collection.dart';

export 'src/parser/load_svg_from_string.dart';
export 'src/parser/load_svg_from_url.dart';
export 'src/parser/parse_svg_document.dart';

export 'src/controls/control.dart';

export 'src/filters/index.dart';
